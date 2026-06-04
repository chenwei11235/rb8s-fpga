--*******************************************************************************************************************
-- Description:
--      辅助数据接收模块，可接收多种类型的辅助数据。辅助数据的数量在anc_extract_pkg文件中定义。
--      目前该模块支持解析一下辅助数据（ANC Data)
--      1. SMPTE 352M 
--      2. Custom Specified Metadata
--      3. ATC SMPTE12M-2
--      注：如果需要分别解析Y通道和C通道的辅助数据，是需要两个独立的anc_extract_top模块的。
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2019/XX/XX  ligx        Initial version
--  1.2     2020/04/14  ligx        Support ATC,SMPTE12M-2
--  1.3     2020/05/20  ligx        Add generic control atc \ cus_anc enable
--*******************************************************************************************************************

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

library work;
use work.anc_extract_pkg.all;
use work.ATC_Gen_pkg.all;

entity proc_in_meta is
generic(
    gSUPPORT_ATC        : std_logic := '0';
    gSUPPORT_CUS_ANC    : std_logic := '0'
);
port 
( 
    iVID_CLK    : in    std_logic;                      -- video clock
    iVID_CLK_EN : in    std_logic;                      -- 27M/74M/148M
    iVID_PRES   : in    std_logic;                      -- video presence
    iVID_STD    : in    std_logic_vector(7 downto 0);   -- 8 bit video standard inputs (use smpte_pkg_conv.vhd -> std_conv_4k_to_3g to convert from 9 bit video standard)
    iVID_DATA   : in    std_logic_vector(19 downto 0);  -- 10b for SD; 20b for HD/3G;
    oVID_DATA   : out   std_logic_vector(19 downto 0);  -- delayed video output after decoding metadata
    -- SMPTE 352M video payload
    oDSCR_PRES  : out   std_logic;                      -- presence
    oDSCR_DATA  : out   std_logic_vector(31 downto 0);  -- msb:lsb <-> byte 4:1
    -- ATC  SMPTE12-2
    oATC_VALID  : out   std_logic;
    oATC_PRES   : out   std_logic;
    oATC_DATA   : out   tTimeCode_Ext;
    -- Customer Metadata (ANC data)
    iCUS_DID    : in    std_logic_vector(7 downto 0);   -- specify the DID value for the ANC data to demux
    iCUS_SDID   : in    std_logic_vector(7 downto 0);   -- specify the SDID value for the ANC data to demux (0xFF = ignore SDID)
    oCUS_PRES   : out   std_logic;                      -- packet presence (updated every frame/field at the V falling point)
    oCUS_CS_ERR : out   std_logic;                      -- packet checksum error (updated every frame/field after the packet is received)
    oCUS_DVAILD : out   std_logic;                      -- ANC data valid (covering DC + UDW, while CS is not)
    oCUS_DC_FLAG: out   std_logic;                      -- indicate current oCUS_DATA is the DC value (the first data of the data stream)
    oCUS_DATA   : out   std_logic_vector(7 downto 0)    -- the decoded ANC data
    );
end proc_in_meta;

architecture rtl of proc_in_meta is
    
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
    
    signal cus_anc_dvalid       : std_logic;
    signal cus_anc_dvalid_d1    : std_logic;
    
    signal atc_dvalid           : std_logic;
    signal atc_dvalid_d1        : std_logic;
    signal atc_data             : tTimeCode_Ext;
    signal atc_dbb              : std_logic_vector(15 downto 0);
    signal atc_data_cnt         : std_logic_vector(3 downto 0);
    signal atc_data_cnt_d1      : std_logic_vector(3 downto 0);
    
--    attribute mark_debug        : string;
--    attribute mark_debug of oCUS_PRES       : signal is "true";
--    attribute mark_debug of oCUS_CS_ERR     : signal is "true";
--    attribute mark_debug of oCUS_DVAILD     : signal is "true";
--    attribute mark_debug of oCUS_DC_FLAG    : signal is "true";
--    attribute mark_debug of oCUS_DATA       : signal is "true";    
begin

    -----------------------------------------------------------
    -- Metdata Demux Paramters
    -----------------------------------------------------------
    -- 1. SMPTE 352M Video Payload
    anc_dmx_y0c1            <= '0';
    anc_dmx_control(0)      <= "00";    -- bypass
    anc_dmx_ig_pkg_pres(0)  <= '0';
    anc_dmx_err_cnt_clr(0)  <= '0';
    anc_did(0)              <= x"41";
    anc_sdid(0)             <= x"01";
    anc_sdid_ignore(0)      <= '0';
    
    -- 2. Customer ANC
    anc_dmx_control(1)      <= "00";    -- bypass
    anc_dmx_ig_pkg_pres(1)  <= '0';
    anc_dmx_err_cnt_clr(1)  <= '0';
    anc_did(1)              <= iCUS_DID;
    anc_sdid(1)             <= iCUS_SDID;
    anc_sdid_ignore(1)      <= '1' when iCUS_SDID=x"FF" else '0';
    
    -- 3. ATC
    anc_dmx_control(2)      <= "00";    -- bypass
    anc_dmx_ig_pkg_pres(2)  <= '0';
    anc_dmx_err_cnt_clr(2)  <= '0';
    anc_did(2)              <= x"60";
    anc_sdid(2)             <= x"60";
    anc_sdid_ignore(2)      <= '0';
    -----------------------------------------------------------
    -- Metdata Demux Core
    -----------------------------------------------------------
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
    
    -----------------------------------------------------------
    -- Metdata Info 
    -----------------------------------------------------------
    -- 1. SMPTE 352M Video Payload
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
    
    -- 2. Customer ANC
    support_cus_anc_dec: if (gSUPPORT_CUS_ANC = '1') generate
    oCUS_PRES       <= anc_dmx_pkg_pres(1);
    oCUS_CS_ERR     <= anc_dmx_pkg_cs_err(1);
    cus_anc_dvalid  <= anc_dmx_data_valid(1);
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                cus_anc_dvalid_d1   <= cus_anc_dvalid;
                if (cus_anc_dvalid='1') then
                    oCUS_DVAILD <= '1';
                    oCUS_DC_FLAG<= not cus_anc_dvalid_d1;   -- the first valid data is DC (rising edge of cus_anc_dvalid)
                    oCUS_DATA   <= anc_dmx_data;
                else
                    oCUS_DVAILD <= '0';
                    oCUS_DC_FLAG<= '0';
                end if;
            else
                oCUS_DVAILD <= '0'; -- remove the dependency of iVID_CLK_EN
                oCUS_DC_FLAG<= '0';
            end if;
        end if;
    end process;
    end generate support_cus_anc_dec;
    
    
    -- 3. ATC
    support_atc_dec: if (gSUPPORT_ATC = '1') generate
    atc_dvalid      <= anc_dmx_data_valid(2); 
    oATC_PRES       <= anc_dmx_pkg_pres(2);     
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then     
                atc_dvalid_d1   <= atc_dvalid;       
                if (atc_dvalid='1') then
                  atc_data_cnt  <= atc_data_cnt + '1';
                else
                  atc_data_cnt  <= (others=>'0');
                end if;
                
                if(atc_dvalid_d1 = '1') then
                    atc_dbb <= anc_dmx_data(3) & atc_dbb(15 downto 1);
                    atc_data.dbb1   <= atc_dbb(7 downto 0);
                    atc_data.dbb2   <= atc_dbb(15 downto 8);
                end if;
                
                atc_data_cnt_d1 <= atc_data_cnt;
                if(atc_dvalid = '1') then
                    case atc_data_cnt is
                    when "0001" => atc_data.tc.Units_of_frames      <= anc_dmx_data(7 downto 4);                    
                    when "0010" => atc_data.tc.First_Binary_Group   <= anc_dmx_data(7 downto 4);       
                    when "0011" => 
                        atc_data.tc.Tenths_of_frames    <= anc_dmx_data(5 downto 4); 
                        atc_data.flag(1 downto 0)       <= anc_dmx_data(7 downto 6);    --color frame, drop frame  
                    when "0100" => atc_data.tc.Second_Binary_Group  <= anc_dmx_data(7 downto 4);     
                    when "0101" => atc_data.tc.Units_of_seconds     <= anc_dmx_data(7 downto 4);     
                    when "0110" => atc_data.tc.Third_Binary_Group   <= anc_dmx_data(7 downto 4);     
                    when "0111" => 
                        atc_data.tc.Tenths_of_seconds   <= anc_dmx_data(6 downto 4);
                        atc_data.flag(2)                <= anc_dmx_data(7);             -- Polarity correction                    
                    when "1000" => atc_data.tc.Fourth_Binary_Group  <= anc_dmx_data(7 downto 4);     
                    when "1001" => atc_data.tc.Units_of_minutes     <= anc_dmx_data(7 downto 4);  
                    when "1010" => atc_data.tc.Fifth_Binary_Group   <= anc_dmx_data(7 downto 4);  
                    when "1011" => 
                        atc_data.tc.Tenths_of_minutes    <= anc_dmx_data(6 downto 4);
                        atc_data.bgf(0)                  <= anc_dmx_data(7);   
                    when "1100" => atc_data.tc.Sixth_Binary_Group   <= anc_dmx_data(7 downto 4); 
                    when "1101" => atc_data.tc.Units_of_hours       <= anc_dmx_data(7 downto 4);  
                    when "1110" => atc_data.tc.Seventh_Binary_Group <= anc_dmx_data(7 downto 4);  
                    when "1111" => 
                        atc_data.tc.Tenths_of_hours      <= anc_dmx_data(5 downto 4); 
                        atc_data.bgf(2 downto 1)         <= anc_dmx_data(7 downto 6);  
                    when "0000" => atc_data.tc.Eighth_Binary_Group  <= anc_dmx_data(7 downto 4);    
                    end case;
                end if;
            end if;
        end if;
    end process;    
    
    process(iVID_CLK)
    begin
       if (iVID_CLK'event and iVID_CLK='1') then
           if (iVID_CLK_EN='1') then               
               if (atc_data_cnt_d1="1111" and atc_dvalid = '1') then
                   oATC_VALID <= '1';
                   oATC_DATA   <= atc_data;
               else
                   oATC_VALID <= '0';
               end if;
           else
               oATC_VALID <= '0'; -- remove the dependency of iVID_CLK_EN
           end if;
       end if;
    end process;
    
    end generate support_atc_dec;
end rtl;

