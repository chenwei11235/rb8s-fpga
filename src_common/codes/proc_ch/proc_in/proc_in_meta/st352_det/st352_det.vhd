-------------------------------------------------------------------------------------
--                     
-- Description:
--      SMPTE 352M Video Payload Detector
--
-- Limitations:
--
-- ---- -------------- ---------- ---------------------------------------------------
-- Rev  Author          Date            Changes
-- ---- -------------- ---------- ---------------------------------------------------
-- 1.1  KZ              2017/07/24      Initial Version
-------------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

library work;
use work.anc_extract_pkg.all;

entity st352_det is 
port 
( 
    iVID_CLK    : in    std_logic;
    iVID_CLK_EN : in    std_logic;
    iVID_PRES   : in    std_logic;
    iVID_STD    : in    std_logic_vector(7 downto 0);
    iVID_DATA   : in    std_logic_vector(19 downto 0);
    oVID_DATA   : out   std_logic_vector(19 downto 0);
    oDSCR_PRES  : out   std_logic;                      -- presence
    oDSCR_DATA  : out   std_logic_vector(31 downto 0)   -- msb:lsb <-> byte 4:1
    );
end st352_det;

architecture rtl of st352_det is

    attribute keep  : string;
    
    component anc_extract_top
    port (
        -- Video Interface
        iVID_CLK        : in    std_logic;                      
        iVID_CLK_EN     : in    std_logic;                      -- 148M/74M/27M    
        iVID_DIN        : in    std_logic_vector(19 downto 0);  -- low 10 bits for SD
        iVID_STD        : in    std_logic_vector(7 downto 0);
        iVID_PRES       : in    std_logic;
        oVID_DOUT       : out   std_logic_vector(19 downto 0);  -- Output with ANC Data Bypassed/Removed/Deleted
        
        -- ANC Extraction Control & Feedback
        iDMX_Y0C1       : in    std_logic;                      -- select to extract from Y stream or C stream for all ANC data (useless in SD)
        iCONTROL        : in    tANC_DMX_CONTROL;               -- "00": bypass; "01": remove (replaced by 0x040/0x200); "10": delete (DID is replaced by 0x180); "11": unused
        oPKG_PRES       : out   tANC_DMX_INFO;                  -- report presence of package (updated every frame)
        iIG_PKG_PRES    : in    tANC_DMX_INFO;                  -- '1': line number feedback will not be cleared if packet is not detected every frame 
        oPKG_LINE1      : out   tANC_DMX_LINE_NUM;              -- report line location of the package in field 1
        oPKG_LINE2      : out   tANC_DMX_LINE_NUM;              -- report line location of the package in field 2
        oPKG_CS_ERR     : out   tANC_DMX_INFO;                  -- report if there is CS error (cleared until the next package is detected)
        iERR_CNT_CLR    : in    tANC_DMX_INFO;                  -- to clear cs error counter
        oERR_CNT        : out   tANC_DMX_DID;                   -- cs error counter    
            
        -- ANC Package Info
        iDID            : in    tANC_DMX_DID;                   -- DID
        iSDID           : in    tANC_DMX_DID;                   -- SDID for type 2
        iSDID_IG        : in    tANC_DMX_INFO;                  -- '1' to ignore SDID
        
        -- ANC_OUT
        oANC_DATA_VALID : out   tANC_DMX_INFO;                  -- Must be combined with iVID_CLK_EN
        oANC_DATA       : out   std_logic_vector(7 downto 0)
        );
    end component;
    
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
    
    constant cST352_MAX_LENGTH  : integer:=6;
    signal anc_data_cnt         : integer range 0 to cST352_MAX_LENGTH:=0;
    type tST352_ARRAY is array (0 to cST352_MAX_LENGTH) of std_logic_vector(7 downto 0);
    signal anc_pkt_data         : tST352_ARRAY;
    
    signal st352_byte1          : std_logic_vector(7 downto 0);
    signal st352_byte2          : std_logic_vector(7 downto 0);
    signal st352_byte3          : std_logic_vector(7 downto 0);
    signal st352_byte4          : std_logic_vector(7 downto 0);
    
begin

    anc_dmx_y0c1            <= '0';
    anc_dmx_control(0)      <= "00";    -- bypass
    anc_dmx_ig_pkg_pres(0)  <= '0';
    anc_dmx_err_cnt_clr(0)  <= '0';
    anc_did(0)              <= x"41";
    anc_sdid(0)             <= x"01";
    anc_sdid_ignore(0)      <= '0';
    
    anc_pkt_rx: anc_extract_top
    port map(
        -- Video Interface
        iVID_CLK        => iVID_CLK,                      
        iVID_CLK_EN     => iVID_CLK_EN,     -- 148M/74M/27M    
        iVID_DIN        => iVID_DATA,       -- low 10 bits for SD
        iVID_STD        => iVID_STD,
        iVID_PRES       => iVID_PRES,
        oVID_DOUT       => oVID_DATA,       -- Output with ANC Data Bypassed/Removed/Deleted
        
        -- ANC Extraction Control & Feedback
        iDMX_Y0C1       => anc_dmx_y0c1,                    -- select to extract from Y stream or C stream for all ANC data (useless in SD)
        iCONTROL        => anc_dmx_control,                 -- "00": bypass; "01": remove (replaced by 0x40/0x200); "10": delete (DID is replaced by 0x180); "11": unused
        oPKG_PRES       => anc_dmx_pkg_pres,                -- report presence of package (update every frame)
        iIG_PKG_PRES    => anc_dmx_ig_pkg_pres,
        oPKG_LINE1      => anc_dmx_pkg_line1,               -- report line location of the package in field 1
        oPKG_LINE2      => anc_dmx_pkg_line2,               -- report line location of the package in field 2
        oPKG_CS_ERR     => anc_dmx_pkg_cs_err,              -- report if there is CS error (updated every frame)
        iERR_CNT_CLR    => anc_dmx_err_cnt_clr,             -- to clear cs error counter
        oERR_CNT        => anc_dmx_err_cnt,                 -- cs error counter
        
        -- ANC Package Info
        iDID            => anc_did,                         -- DID
        iSDID           => anc_sdid,                        -- SDID for type 2
        iSDID_IG        => anc_sdid_ignore,                 -- '1' to ignore SDID
        
        -- ANC_OUT
        oANC_DATA_VALID => anc_dmx_data_valid,              -- Must be combined with iVID_CLK_EN
        oANC_DATA       => anc_dmx_data
    );
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                if (anc_dmx_data_valid(0)='1') then
                    anc_data_cnt                <= anc_data_cnt + 1;
                    anc_pkt_data(anc_data_cnt)  <= anc_dmx_data;
                else
                    anc_data_cnt    <= 0;
                end if;
            end if;
        end if;
    end process;
    
    st352_byte1 <= anc_pkt_data(1);
    st352_byte2 <= anc_pkt_data(2);
    st352_byte3 <= anc_pkt_data(3);
    st352_byte4 <= anc_pkt_data(4);
    
    oDSCR_PRES  <= anc_dmx_pkg_pres(0);
    oDSCR_DATA  <= st352_byte4 & st352_byte3 & st352_byte2 & st352_byte1;
    
end rtl;

