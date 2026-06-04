--*******************************************************************************************************************
-- Description:
--      convert 1080p to 1080i/2 (eg, 1080p/25 -> 1080i/25, rather than 1080i/50)
--      extract odd lines in progressive active video for odd field, even lines for even field
--      
--      The usage of iSQD_MODE='1'
--      When the input signal is 1080p converted from Quad Link SQD, the line number is in the following order:
--          line number in timing:   L42, L43,  L44, L45,  L46, L47, ...,  L1118, L1119, L1120, L1121
--          line in picture content: L1,  L541, L2,  L542, L3,  L543, ... ,L539,  L1079, L540,  L1080      
--      Therefore, when coverting to the odd field of 1080i, it is necessary to capture the odd line in picture content,
--      equivalent to the timing lines L42, L43, L46, L47, ... , L1118, L1119.
--      Similarly, for converting to even field, it should capture the timing lines L44, L45, L48, L49, ..., L1120, L1121
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2019/01/14  ZK          Initial version
--  1.2     2019/02/23  ZK          Add one VANC line at end of field 1 to make the format completely correct
--  1.3     2019/02/24  ZK          Add SQD mode   
--  1.4     2025/05/27  CW          Add fvh output 
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.smpte_4k_pkg.all;

entity p2i_convert is
port (
    iP2I_EN     : in    std_logic;
    iSQD_MODE   : in    std_logic;
    iVID_CLK    : in    std_logic;
    iVID_CLK_EN : in    std_logic;
    iVID_DIN    : in    std_logic_vector(19 downto 0);
    iVID_STD    : in    std_logic_vector(8 downto 0);
    oVID_CLK_EN : out   std_logic;
    oVID_DOUT   : out   std_logic_vector(19 downto 0);
    oVID_FVH    : out   std_logic_vector(2 downto 0);    
    oVID_STD    : out   std_logic_vector(8 downto 0)
);
end p2i_convert;

architecture RTL of p2i_convert is

    signal std_1080p        : std_logic;
    signal std_conv         : std_logic_vector(8 downto 0);
    signal conv_en          : std_logic;

    signal vcnt_1080p       : std_logic_vector(10 downto 0);
    signal vid_1080p        : std_logic_vector(19 downto 0); 
    signal trs_1080p        : std_logic;
    
    signal vcnt_1080p_start : std_logic;
    signal vcnt_1080p_start_d:std_logic;
    signal vcnt_1080p_end   : std_logic;
    signal trs_f_1080i      : std_logic;
    signal trs_p            : std_logic_vector(3 downto 0);
    signal vid_line_en      : std_logic;
    signal vid_dout         : std_logic_vector(19 downto 0);
    signal vid_fvh         : std_logic_vector(2 downto 0);

    attribute keep : string;       -- 声明keep属性类型
    attribute keep of std_1080p, std_conv, conv_en: signal is "true";  -- 应用属性到信号
    attribute keep of vcnt_1080p, vid_1080p, trs_1080p: signal is "true";  -- 应用属性到信号
    attribute keep of vcnt_1080p_start, vcnt_1080p_start_d, vcnt_1080p_end: signal is "true";  -- 应用属性到信号
    attribute keep of trs_f_1080i, trs_p, vid_line_en,vid_dout: signal is "true";  -- 应用属性到信号

 
 
    
--    attribute mark_debug    : string;
--    attribute mark_debug of iVID_CLK_EN     : signal is "true";
--    attribute mark_debug of iVID_DIN        : signal is "true";
--    attribute mark_debug of oVID_CLK_EN     : signal is "true";
--    attribute mark_debug of oVID_DOUT       : signal is "true";
--    attribute mark_debug of vcnt_1080p      : signal is "true";
--    attribute mark_debug of vid_1080p       : signal is "true";
--    attribute mark_debug of trs_1080p       : signal is "true";
--    attribute mark_debug of vcnt_1080p_start: signal is "true";
--    attribute mark_debug of trs_f_1080i     : signal is "true";
--    attribute mark_debug of vid_line_en     : signal is "true";
--    attribute mark_debug of vid_dout        : signal is "true";
    
begin

    -----------------------------------------------
    --     standard
    -----------------------------------------------
    with iVID_STD select
    std_1080p   <= '1' when vidStd_1080p_23 | vidStd_1080p_24 | vidStd_1080p_25 | vidStd_1080p_29 | vidStd_1080p_30 | vidStd_1080p_50 | vidStd_1080p_59 | vidStd_1080p_60,
                   '0' when others;
    
    with iVID_STD select
    std_conv    <=  vidStd_1080psf_23 when vidStd_1080p_23,
                    vidStd_1080psf_24 when vidStd_1080p_24,
                    vidStd_1080i_50   when vidStd_1080p_25, 
                    vidStd_1080i_59   when vidStd_1080p_29,
                    vidStd_1080i_60   when vidStd_1080p_30,
                    vidStd_1080i_50   when vidStd_1080p_50, 
                    vidStd_1080i_59   when vidStd_1080p_59,
                    vidStd_1080i_60   when vidStd_1080p_60,
                    iVID_STD when others;
   
    conv_en     <= iP2I_EN and std_1080p;
    
    -----------------------------------------------
    --     extract video lines and revise TRS 
    -----------------------------------------------
    
    vnum_1080p: entity work.timing_1080p
    port map (
        iVID_CLK    => iVID_CLK,
        iVID_CLK_EN => iVID_CLK_EN,
        iVID_DIN    => iVID_DIN,
        
        oVCNT       => vcnt_1080p,
        oVID_DOUT   => vid_1080p,
        oVID_TRS    => trs_1080p
    );
    
    vcnt_1080p_start    <= '1' when vcnt_1080p=conv_std_logic_vector(1,11) else '0';
    vcnt_1080p_end      <= '1' when vcnt_1080p=conv_std_logic_vector(1125,11) else '0';

    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                vcnt_1080p_start_d  <= vcnt_1080p_start;
                if (vcnt_1080p_start='1' and vcnt_1080p_start_d='0') then
                    trs_f_1080i <= (not trs_f_1080i);
                end if;
            end if;
        end if;
    end process;
    
    trs_p(3)<= vid_1080p(7) xor vid_1080p(6);
    trs_p(2)<= trs_f_1080i xor vid_1080p(6);
    trs_p(1)<= trs_f_1080i xor vid_1080p(7);
    trs_p(0)<= trs_f_1080i xor vid_1080p(7) xor vid_1080p(6);
    
    oVID_STD    <= iVID_STD when conv_en='0' else std_conv;
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                if (conv_en='0') then
                    vid_line_en <= '1';
                    vid_dout    <= iVID_DIN;
                else
                    if (trs_1080p='1') then
                        vid_dout(19 downto 10)  <= '1' & trs_f_1080i & vid_1080p(7 downto 6) & trs_p & "00";
                        vid_dout(9 downto 0)    <= '1' & trs_f_1080i & vid_1080p(7 downto 6) & trs_p & "00";
                        vid_fvh                 <= trs_f_1080i & vid_1080p(7 downto 6);
                    else
                        vid_dout    <= vid_1080p;
                        vid_fvh     <= vid_fvh;
                    end if;

                    -- Active video starts from line 42
                    if (vcnt_1080p_start='1') then      -- always ignore line 1
                        vid_line_en <= '0';
                    elsif (iSQD_MODE='0' and (vcnt_1080p(0)=trs_f_1080i)) or        -- normal 1080p signal
                          (iSQD_MODE='1' and (vcnt_1080p(1)=not trs_f_1080i)) or   -- SQD 1080p signal
                          (vcnt_1080p_end='1' and trs_f_1080i='0') then             -- both mode, append one more VANC line at end of field 1  
                        vid_line_en <= '1';
                    else
                        vid_line_en <= '0';
                    end if;
                end if;
            end if;
        end if;
    end process;

    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            oVID_CLK_EN <= iVID_CLK_EN and vid_line_en;
            oVID_DOUT   <= vid_dout;
            oVID_FVH    <= vid_fvh;
        end if;
    end process;
    
end RTL;




