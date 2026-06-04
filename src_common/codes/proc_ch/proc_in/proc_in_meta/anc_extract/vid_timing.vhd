-----------------------------------------------------------------------------------------
--                     
-- Description:
--
--  *****************************************************************************************************************
--                                 __    __    __    __    __    __    __    __    __    __    __    __    __    __
--      iVID_CLK (Enable)   :   __/  \__/  \__/  \__/  \__/  \__/  \__/  \__/  \__/  \__/  \__/  \__/  \__/  \__/
--
--      iVID_DIN            :   --/-3FF-\-000-/-000-\-EAV-/-----------------/-3FF-\-000-/-000-\-SAV-/--------------
--
--      oHCNT_OUT           :   --/-XXX-\-----------------------------------------------------------/- 0 -\- 1 -/--
--
--      oVCNT_OUT           :   -----------   N   --------\-----   N+1    -----------------------------------------
--                                                                                             _____
--      oSAV                :   ______________________________________________________________/     \______________
--                                                   _____
--      oEAV                :   ____________________/     \________________________________________________________
--                                                         ________________________________________________________
--      oFIELD              :   __________________________/
--                              __________________________
--      oVBLKG              :                             \________________________________________________________
--                              __________________________                                           ______________
--      oACTHOR             :                             \_________________________________________/
--                                                         _____
--      oFRM_RST            :   __________________________/     \________________________________________________________
--
--  *****************************************************************************************************************
--
-- Limitations:
--
-- Rev  Author          Date            Changes
-- ---- -------------- ---------- ---------------------------------------------------
-- 1.1  ZK              2017/07/24      Initial Version
-------------------------------------------------------------------------------------

library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.std_logic_arith.all;
use IEEE.std_logic_unsigned.all;

library work;
use work.smpteHD3g_pkg.all;

entity vid_timing is 
port (
    iVID_CLK    : in    std_logic;
    iVID_CLK_EN : in    std_logic;         
    iVID_DIN    : in    std_logic_vector(9 downto 0);       -- y/c at hd, affect oANC_FLAG
    iVID_STD    : in    std_logic_vector(7 downto 0);     
    oHCNT_OUT   : out   std_logic_vector(12 downto 0);      -- Hcnt
    oVCNT_OUT   : out   std_logic_vector(10 downto 0);      -- Vcnt
    oSAV        : out   std_logic;                          -- One Clock High
    oEAV        : out   std_logic;                          -- One Clock High
    oANC_FLAG   : out   std_logic;                          -- One Clock High
    oFIELD      : out   std_logic;                          -- F bit
    oVBLKG      : out   std_logic;                          -- V bit
    oACTHOR     : out   std_logic;                          -- Not (H bit)
    oFRM_RST    : out   std_logic                           -- Frame Header (One Clock High)
    );
end vid_timing;

architecture rtl of vid_timing is      

    --  -----------------------------------------
    --  -- Input Timing Info
    --  -----------------------------------------
    signal std_625i     : std_logic;
    signal std_525i     : std_logic;
    signal std_1080i    : std_logic;
    signal std_1080p    : std_logic;
    signal std_720p     : std_logic;
    signal vid_std_i    : std_logic;
    signal hi_all_ones  : std_logic_vector(6 downto 0);
    signal hi_all_zereos: std_logic_vector(4 downto 0);
    signal trs_flag     : std_logic;
    signal anc_flag     : std_logic;
    signal sav_flag     : std_logic;
    signal eav_flag     : std_logic;
    signal rx_trs_f     : std_logic;
    signal rx_trs_v     : std_logic;
    signal rx_trs_h     : std_logic;
    signal rx_trs_v_d   : std_logic;
    signal rx_trs_h_d   : std_logic;
    
    --  -----------------------------------------
    --  -- Line Counter
    --  -----------------------------------------
    signal vid_frm_rst  : std_logic;
    signal line_cnt     : std_logic_vector(10 downto 0);
    signal line_cnt_top : std_logic_vector(10 downto 0);

    --  -----------------------------------------
    --  -- Pixel Counter
    --  -----------------------------------------
    signal pix_cnt      : std_logic_vector(12 downto 0);
    
begin

    --  -----------------------------------------
    --  -- Input Timing Info
    --  -----------------------------------------
    -- video standard
    with iVID_STD select
        std_625i    <= '1' when vidStd_SD_625, 
                       '0' when others;
    with iVID_STD select
        std_525i    <= '1' when vidStd_SD_525, 
                       '0' when others;
    with iVID_STD select
        std_1080i   <= '1' when vidStd_1080i_30 | vidStd_1080i_29 | vidStd_1080i_25 |  
                                vidStd_1080psf_30 | vidStd_1080psf_29 | vidStd_1080psf_25 | vidStd_1080psf_24 | vidStd_1080psf_23, 
                       '0' when others;
    with iVID_STD select
        std_1080p   <= '1' when vidStd_1080p_60 | vidStd_1080p_59 | vidStd_1080p_50 |
                                vidStd_1080p_30 | vidStd_1080p_29 | vidStd_1080p_25 | vidStd_1080p_24 | vidStd_1080p_23, 
                       '0' when others;                          
    with iVID_STD select
        std_720p    <= '1' when vidStd_720p_60 | vidStd_720p_59 | vidStd_720p_50 |
                                vidStd_720p_30 | vidStd_720p_29 | vidStd_720p_25 | vidStd_720p_24 | vidStd_720p_23, 
                       '0' when others;
    vid_std_i   <= std_625i or std_525i or std_1080i;
                       
    hi_all_ones(0)  <= '1' when iVID_DIN(9 downto 2)=x"FF" else '0';
    hi_all_zereos(0)<= '1' when iVID_DIN(9 downto 2)=x"00" else '0';  
    process(iVID_CLK)
    begin
        if(iVID_CLK'event and iVID_CLK = '1')then
            if (iVID_CLK_EN='1') then
                hi_all_ones(6 downto 1)     <= hi_all_ones(5 downto 1) & hi_all_ones(0);
                hi_all_zereos(4 downto 1)   <= hi_all_zereos(3 downto 1) & hi_all_zereos(0);
                
                if (trs_flag='1') then
                    rx_trs_f<= iVID_DIN(8);
                    rx_trs_v<= iVID_DIN(7);
                    rx_trs_h<= iVID_DIN(6);
                end if;
                rx_trs_v_d  <= rx_trs_v;
                rx_trs_h_d  <= rx_trs_h;
            end if;
        end if;
    end process;
    trs_flag    <= hi_all_ones(3) and hi_all_zereos(2) and hi_all_zereos(1);
    anc_flag    <= hi_all_zereos(3) and hi_all_ones(2) and hi_all_ones(1);
    -- header line:  L1:525;  L624:625; L1122:1080p; L746:720p; L1124:1080i; L1121:1035i
    vid_frm_rst <= rx_trs_v and (not rx_trs_v_d) and (not (rx_trs_f xor vid_std_i));
    eav_flag    <= trs_flag and iVID_DIN(6);
    sav_flag    <= trs_flag and (not iVID_DIN(6));
    
    --  -----------------------------------------
    --  -- Line Counter
    --  -----------------------------------------
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                if (vid_frm_rst='1') then
                    if (std_625i='1') then
                        line_cnt    <= conv_std_logic_vector(624,11);
                    elsif (std_525i='1') then
                        line_cnt    <= conv_std_logic_vector(1,11);
                    elsif (std_1080i='1') then
                        line_cnt    <= conv_std_logic_vector(1124,11);
                    elsif (std_1080p='1') then
                        line_cnt    <= conv_std_logic_vector(1122,11);
                    elsif (std_720p='1') then
                        line_cnt    <= conv_std_logic_vector(746,11);
                    else
                        line_cnt    <= conv_std_logic_vector(1,11);
                    end if;
                elsif (eav_flag='1') then
                    if (line_cnt=line_cnt_top) then
                        line_cnt    <= conv_std_logic_vector(1,11);
                    else
                        line_cnt    <= line_cnt + '1';
                    end if;
                end if;
            end if;
        end if;
    end process;
    line_cnt_top<= conv_std_logic_vector(625,11) when std_625i='1' else
                   conv_std_logic_vector(525,11) when std_525i='1' else
                   conv_std_logic_vector(1125,11) when std_1080i='1' else
                   conv_std_logic_vector(1125,11) when std_1080p='1' else
                   conv_std_logic_vector(750,11) when std_720p='1' else
                   conv_std_logic_vector(0,11);

    --  -----------------------------------------
    --  -- Pixel Counter
    --  ----------------------------------------- 
    process(iVID_CLK)
    begin
        if(iVID_CLK'event and iVID_CLK = '1')then
            if (iVID_CLK_EN='1') then
                if (sav_flag='1') then
                    pix_cnt <= (others=>'0');
                else
                    pix_cnt <= pix_cnt + '1';
                end if;
            end if;
        end if;
    end process;

    --  -----------------------------------------
    --  -- Outputs
    --  -----------------------------------------
    oHCNT_OUT   <= pix_cnt;
    oVCNT_OUT   <= line_cnt;
    oSAV        <= sav_flag;
    oEAV        <= eav_flag;
    oANC_FLAG   <= anc_flag;
    oFIELD      <= rx_trs_f;
    oVBLKG      <= rx_trs_v;
    oACTHOR     <= not rx_trs_h;
    oFRM_RST    <= vid_frm_rst;
    
end rtl;

