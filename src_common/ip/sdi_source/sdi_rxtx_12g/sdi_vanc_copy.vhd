
--*******************************************************************************************************************
--  Description:
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/09/18  ZK          First draft
--  1.2     2020/12/12  ligx        vid_data width extend to 80 bit for uhd in all link on 12g sdi
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.anc_extract_pkg.all;

entity sdi_vanc_copy is
port (
    iCOPY_EN    : in    std_logic;
    iVID_CLK    : in    std_logic;                           -- 297M@12G; 148M@SD/3G/6G; 74M@HD
    iVID_CLK_EN : in    std_logic;                           -- 148M@12G; 74M@6G; 27M@SD; '1'@HD/3G;              
    iVID_DATA   : in    std_logic_vector(79 downto 0);      -- b[9:0] for SD; b[19:0] for HD/3G; b[79:0] for 6G/12G; Y on higher 10b
    iVID_STD    : in    std_logic_vector(7 downto 0);
    oVID_DATA   : out   std_logic_vector(79 downto 0)
);
end sdi_vanc_copy;

architecture RTL of sdi_vanc_copy is
    
    signal info_dout        : std_logic_vector(95 downto 0);
    signal info_fvh         : std_logic_vector(2 downto 0);
    signal vid_data_dly     : std_logic_vector(79 downto 0);
    signal payload_val      : std_logic;
    signal payload_val_d    : std_logic;
    
    signal payload_cnt      : std_logic_vector(3 downto 0);
    signal pl_copy          : std_logic; 
    
    signal anc_dmx_y0c1         : std_logic;
    signal anc_dmx_control      : tANC_DMX_CONTROL;
    signal anc_dmx_pkg_pres     : tANC_DMX_INFO;
    signal anc_dmx_ig_pkg_pres  : tANC_DMX_INFO;
    signal anc_dmx_pkg_line1    : tANC_DMX_LINE_NUM;
    signal anc_dmx_pkg_line2    : tANC_DMX_LINE_NUM;
    signal anc_dmx_pkg_cs_err   : tANC_DMX_INFO;
    signal anc_dmx_err_cnt_clr  : tANC_DMX_INFO;
    signal anc_dmx_err_cnt      : tANC_DMX_DID;
    signal anc_did              : tANC_DMX_DID;
    signal anc_sdid             : tANC_DMX_DID;   
    signal anc_sdid_ignore      : tANC_DMX_INFO;
    signal anc_dmx_data_valid   : tANC_DMX_INFO;
    signal anc_dmx_data         : std_logic_vector(7 downto 0);
    
--    signal link1_Y              : std_logic_vector(9 downto 0);
--    signal link1_C              : std_logic_vector(9 downto 0);
--    signal link2_Y              : std_logic_vector(9 downto 0);
--    signal link2_C              : std_logic_vector(9 downto 0);
--    signal vid_data_in_lnk1     : std_logic_vector(39 downto 0);    
--    attribute mark_debug        : string;
--    attribute mark_debug of payload_cnt         : signal is "true";
--    attribute mark_debug of pl_copy             : signal is "true";
--    attribute mark_debug of payload_val         : signal is "true";
--    attribute mark_debug of link1_Y             : signal is "true";
--    attribute mark_debug of link1_C             : signal is "true";  
--    attribute mark_debug of link2_Y             : signal is "true";
--    attribute mark_debug of link2_C             : signal is "true"; 
--     attribute mark_debug of iVID_CLK_EN        : signal is "true"; 
--    attribute mark_debug of vid_data_in_lnk1    : signal is "true";  
--    attribute mark_debug of oVID_DATA           : signal is "true";
begin
    
    -- link 1: active area flag
    -- 4 clocks delay for HD/3G
--    link1_vid_info: entity work.video_info
--    generic map(
--        gSD525_CRRCT=> '0',   -- '1' enable SD525 VANC correction block
--        gSD525_MODE => '0',   -- '0': 480 active lines; '1': 487 active lines
--        gSD_BUS_20b => '0'    -- '0': 27MHz with 10b; '1':13.5MHz with 20b
--        )
--    port map(
--        iSTD_4K     => '0',
--        iSTD_SD     => '0',
--        iCLK        => iVID_CLK,
--        iCLK_EN     => iVID_CLK_EN,                    -- 27M(13.5MHz)/74M/148M
--        iVID_IN     => (conv_std_logic_vector(0,96-20) & iVID_DATA(19 downto 0)),
--        iALPHA_IN   => (others=>'0'),
--        oVID_OUT    => info_dout,
--        oALPHA_OUT  => open,
--        oVID_YnC    => open,
--        oVID_TRS    => open,
--        oVID_FVH    => info_fvh
--    );   
--    vid_data_dly(19 downto 0)   <= info_dout(19 downto 0);

    delay_link234: entity work.pipe_delay
    generic map(
        gBUS_WID    => 80,
        gDELAYS     => 9
    )
    port map(
        iCLK        => iVID_CLK,
        iCLK_EN     => iVID_CLK_EN,
        -- bus delay
        iDIN_BUS    => iVID_DATA,
        oDOUT_BUS   => vid_data_dly,
        -- bit delay
        iDIN_BIT    => '0',
        oDOUT_BIT   => open
    );
--    vid_data_in_lnk1 <= iVID_DATA(39 downto 0);
--    link1_Y <= vid_data_dly(19 downto 10);
--    link1_C <= vid_data_dly(9 downto 0);
--    link2_Y <= vid_data_dly(39 downto 30);
--    link2_C <= vid_data_dly(29 downto 20);
    
    -- 1. SMPTE 352M Video Payload
    anc_dmx_y0c1            <= '0';
    anc_dmx_control(0)      <= "00";    -- bypass
    anc_dmx_ig_pkg_pres(0)  <= '0';
    anc_dmx_err_cnt_clr(0)  <= '0';
    anc_did(0)              <= x"41";
    anc_sdid(0)             <= x"01";
    anc_sdid_ignore(0)      <= '0';
    
    st352payload_det: entity work.anc_extract_top
        port map(
            -- Video Interface
            iVID_CLK        => iVID_CLK,                      
            iVID_CLK_EN     => iVID_CLK_EN,     -- 148M/74M/27M    
            iVID_DIN        => iVID_DATA(19 downto 0),       -- low 10 bits for SD
            iVID_STD        => iVID_STD,
            iVID_PRES       => '1',
            oVID_DOUT       => open,       -- Output with ANC Data Bypassed/Removed/Deleted
            
            -- ANC Extraction Control & Feedback
           iDMX_Y0C1        => anc_dmx_y0c1,                    -- select to extract from Y stream or C stream for all ANC data (useless in SD)
            iCONTROL        => anc_dmx_control,                 -- "00": bypass; "01": remove (replaced by 0x40/0x200); "10": delete (DID is replaced by 0x180); "11": unused
            oPKG_PRES       => anc_dmx_pkg_pres,                -- report presence of package (update every frame)
            iIG_PKG_PRES    => anc_dmx_ig_pkg_pres,
            oPKG_LINE1      => open,               -- report line location of the package in field 1
            oPKG_LINE2      => open,               -- report line location of the package in field 2
            oPKG_CS_ERR     => open,              -- report if there is CS error (updated every frame)
            iERR_CNT_CLR    => anc_dmx_err_cnt_clr,             -- to clear cs error counter
            oERR_CNT        => open,                 -- cs error counter
            
            -- ANC Package Info
            iDID            => anc_did,                         -- DID
            iSDID           => anc_sdid,                        -- SDID for type 2
            iSDID_IG        => anc_sdid_ignore,                 -- '1' to ignore SDID
            -- ANC_OUT
            oANC_DATA_VALID => anc_dmx_data_valid,              -- Must be combined with iVID_CLK_EN
            oANC_DATA       => open
        );
    payload_val <= anc_dmx_data_valid(0);
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                payload_val_d <= payload_val;
                if(payload_val = '1') and (payload_val_d = '0') then
                    pl_copy <= '1';
                elsif(pl_copy = '1') and (payload_cnt < x"A") then
                    payload_cnt <= payload_cnt + '1';
                else
                    pl_copy     <= '0';
                    payload_cnt <= (others=>'0');
                end if;                
            end if;
       end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                if (iCOPY_EN='0') then
                    oVID_DATA   <= iVID_DATA;
                else
                    if (pl_copy = '1') then  -- ST352 Payload copy
                        oVID_DATA   <= vid_data_dly(19 downto 10) & vid_data_dly(19 downto 10) & vid_data_dly(19 downto 10) & vid_data_dly(19 downto 10) & 
                                       vid_data_dly(19 downto 10) & vid_data_dly(19 downto 10) & vid_data_dly(19 downto 10) & vid_data_dly(19 downto 10);
                    else
                        oVID_DATA   <= vid_data_dly;
                    end if;
                end if;
            end if;
        end if;
    end process;
    
end RTL;




