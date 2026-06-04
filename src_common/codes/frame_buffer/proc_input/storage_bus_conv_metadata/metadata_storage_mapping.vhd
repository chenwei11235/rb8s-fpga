--*******************************************************************************************************************
-- Description:
--
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/12/05  ligx        Initial version
--  1.2     2019/01/31  ZK          Add iCOLOR_INFO
--  1.3     2019/11/12  ligx        Support customer ANC metadata   
--  1.4     2020/04/07  ligx        Support ATC
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.ATC_Gen_pkg.all;

entity metadata_storage_mapping is
port (
    -- Clock
    iVID_CLK        : in    std_logic;
    iVID_FVH        : in    std_logic_vector(2 downto 0);    
    -- Customer ANC
    iCUS_ANC_PRES   : in    std_logic;
    iCUS_ANC_CS_ERR : in    std_logic;
    iCUS_ANC_DVALID : in    std_logic;
    iCUS_ANC_DC_FLAG: in    std_logic;      -- '1' indicating current is for DC (data count), not UDW
    iCUS_ANC_DATA   : in    std_logic_vector(7 downto 0);
    -- Global time stamp
    iTIMESTAMP      : in    std_logic_vector(63 downto 0);
    -- LTC Inputs
    iLTC_VALID      : in    std_logic;
    iLTC_PRES       : in    std_logic;
    iLTC_DATA       : in    tTimeCode_Ext;
    -- LTC Inputs
    iATC_VALID      : in    std_logic;
    iATC_PRES       : in    std_logic;
    iATC_DATA       : in    tTimeCode_Ext;
    
    -- Color Info
    iCOLOR_INFO     : in    std_logic_vector(3 downto 0);
    
    -- Outputs
    oSTRG_DVALID    : out   std_logic;                      -- storage data valid
    oSTRG_DATA      : out   std_logic_vector(511 downto 0);
    oSTRG_DATA_INDEX: out   std_logic_vector(4 downto 0)    -- indicate data index (512b), 5 bits for max 2048 bytes
);
end metadata_storage_mapping;

architecture rtl of metadata_storage_mapping is   
     
    signal vid_fvh_d1       : std_logic_vector(2 downto 0);
    signal vid_v_dn         : std_logic;
    signal vid_v_up         : std_logic;
        
    signal ltc_valid        : std_logic;
    signal ltc_data         : tTimeCode_Ext; 
    
    signal atc_valid        : std_logic;
    signal atc_data         : tTimeCode_Ext; 
       
    signal metadata_512b    : std_logic_vector(511 downto 0);
    signal meta_first_512b  : std_logic_vector(511 downto 0);
    signal meta_cus_512b    : std_logic_vector(511 downto 0);
    
    signal cus_byte_cnt     : std_logic_vector(7 downto 0);
    signal cus_mod64_cnt    : std_logic_vector(5 downto 0);
    signal cus_append_flag  : std_logic;
    signal cus_data_index   : std_logic_vector(4 downto 0);
    signal meta_cus_dvalid  : std_logic;
    
    attribute mark_debug    : string;    
--    attribute mark_debug of cus_byte_cnt    : signal is "true";
--    attribute mark_debug of cus_mod64_cnt   : signal is "true";
--    attribute mark_debug of cus_append_flag : signal is "true";
--    attribute mark_debug of cus_data_index  : signal is "true";
--    attribute mark_debug of meta_cus_dvalid : signal is "true";
    
begin      

    -----------------------------------------------------------------
    --  The first 512b metadata
    -----------------------------------------------------------------
    -- the first 512b data would be latched out at the start of active video    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            vid_fvh_d1      <= iVID_FVH;            
            vid_v_dn        <= (not iVID_FVH(1)) and vid_fvh_d1(1);          
            vid_v_up        <= iVID_FVH(1) and (not vid_fvh_d1(1));  
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            
            if(iLTC_VALID = '1') then
                ltc_valid   <= '1';
                ltc_data    <= iLTC_DATA;
            else
                ltc_valid   <= '0';
            end if;
            
            if(iATC_VALID = '1') then
                atc_valid   <= '1';
                atc_data    <= iATC_DATA;
            else
                atc_valid   <= '0';
            end if;
            
            meta_first_512b(63 downto 0)    <= iTIMESTAMP;             
            meta_first_512b(195 downto 192) <= iCOLOR_INFO;
            meta_first_512b(231 downto 224) <= "00" & iCUS_ANC_CS_ERR & iCUS_ANC_PRES & "0000";
            
            meta_first_512b(263 downto 256) <= "00" & ltc_data.tc.Tenths_of_frames & ltc_data.tc.Units_of_frames;
            meta_first_512b(271 downto 264) <= '0' & ltc_data.tc.Tenths_of_seconds & ltc_data.tc.Units_of_seconds;
            meta_first_512b(279 downto 272) <= '0' & ltc_data.tc.Tenths_of_minutes & ltc_data.tc.Units_of_minutes;
            meta_first_512b(287 downto 280) <= "00" & ltc_data.tc.Tenths_of_hours & ltc_data.tc.Units_of_hours;
            meta_first_512b(291 downto 288) <= ltc_data.tc.First_Binary_Group;
            meta_first_512b(295 downto 292) <= ltc_data.tc.Second_Binary_Group;
            meta_first_512b(299 downto 296) <= ltc_data.tc.Third_Binary_Group;
            meta_first_512b(303 downto 300) <= ltc_data.tc.Fourth_Binary_Group;
            meta_first_512b(307 downto 304) <= ltc_data.tc.Fifth_Binary_Group;
            meta_first_512b(311 downto 308) <= ltc_data.tc.Sixth_Binary_Group;
            meta_first_512b(315 downto 312) <= ltc_data.tc.Seventh_Binary_Group;
            meta_first_512b(319 downto 316) <= ltc_data.tc.Eighth_Binary_Group;
            meta_first_512b(320)            <= iLTC_PRES;
            meta_first_512b(323 downto 321) <= ltc_data.flag;
            meta_first_512b(326 downto 324) <= ltc_data.bgf;
            
            meta_first_512b(263+128 downto 256+128) <= "00" & atc_data.tc.Tenths_of_frames & atc_data.tc.Units_of_frames;
            meta_first_512b(271+128 downto 264+128) <= '0' & atc_data.tc.Tenths_of_seconds & atc_data.tc.Units_of_seconds;
            meta_first_512b(279+128 downto 272+128) <= '0' & atc_data.tc.Tenths_of_minutes & atc_data.tc.Units_of_minutes;
            meta_first_512b(287+128 downto 280+128) <= "00" & atc_data.tc.Tenths_of_hours & atc_data.tc.Units_of_hours;
            
            meta_first_512b(291+128 downto 288+128) <= atc_data.tc.First_Binary_Group;
            meta_first_512b(295+128 downto 292+128) <= atc_data.tc.Second_Binary_Group;
            meta_first_512b(299+128 downto 296+128) <= atc_data.tc.Third_Binary_Group;
            meta_first_512b(303+128 downto 300+128) <= atc_data.tc.Fourth_Binary_Group;
            meta_first_512b(307+128 downto 304+128) <= atc_data.tc.Fifth_Binary_Group;
            meta_first_512b(311+128 downto 308+128) <= atc_data.tc.Sixth_Binary_Group;
            meta_first_512b(315+128 downto 312+128) <= atc_data.tc.Seventh_Binary_Group;
            meta_first_512b(319+128 downto 316+128) <= atc_data.tc.Eighth_Binary_Group;
            meta_first_512b(320+128)                <= iATC_PRES;
            meta_first_512b(323+128 downto 321+128) <= atc_data.flag;
            meta_first_512b(326+128 downto 324+128) <= atc_data.bgf;
            
        end if;
    end process;

    -----------------------------------------------------------------
    --  Customer ANC Metadata
    -----------------------------------------------------------------
    -- the ANC data is located in VANC area
    -- at the last byte, it will check whether it is aligned to 512b (one DDR burst)
    --      if not, append enough bytes and push out the last burst
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (vid_v_up='1') then  -- as a reset
                cus_byte_cnt    <= (others=>'0');   -- used to count ANC bytes
                cus_mod64_cnt   <= (others=>'0');   -- used to calculate the bytes to append for an integrated 512b data
                cus_append_flag <= '0';
            elsif (iCUS_ANC_DVALID='1') then
                meta_cus_512b   <= iCUS_ANC_DATA & meta_cus_512b(511 downto 8);
                cus_mod64_cnt   <= cus_mod64_cnt + '1';
                if (iCUS_ANC_DC_FLAG='1') then
                    cus_byte_cnt    <= iCUS_ANC_DATA;
                elsif (cus_byte_cnt=x"01") then -- the last ANC matadata
                    cus_byte_cnt    <= cus_byte_cnt - '1';
                    if (cus_mod64_cnt/="111111") then   
                        cus_append_flag <= '1';
                    end if;
                else
                    cus_byte_cnt    <= cus_byte_cnt - '1';
                end if;
            elsif (cus_append_flag='1') then
                cus_mod64_cnt   <= cus_mod64_cnt + '1';
                meta_cus_512b   <= x"00" & meta_cus_512b(511 downto 8);
                if (cus_mod64_cnt="111111") then
                    cus_append_flag <= '0';
                end if;
            end if;
        end if;
    end process;
    
    -- cus_data_index starts from 1 for customer metadata
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (vid_v_up='1') then  -- as a reset
                cus_data_index  <= (others=>'0');   -- used to count the number of 512b data
                meta_cus_dvalid <= '0';
            elsif (iCUS_ANC_DVALID='1' or cus_append_flag='1') then
                if (cus_mod64_cnt="111111") then
                    cus_data_index  <= cus_data_index + '1';
                    meta_cus_dvalid <= '1';
                else
                    meta_cus_dvalid <= '0';
                end if;
            else
                meta_cus_dvalid <= '0';
            end if;    
        end if;
    end process;
                  
    -----------------------------------------------------------------
    --  Metadata Multiplexed Output
    -----------------------------------------------------------------
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (meta_cus_dvalid='1') then
                oSTRG_DVALID    <= '1';
                oSTRG_DATA      <= meta_cus_512b;
                oSTRG_DATA_INDEX<= cus_data_index;
            elsif (vid_v_dn='1') then     -- V falling edge (start of active video area)
                oSTRG_DVALID    <= '1';
                oSTRG_DATA      <= meta_first_512b;
                oSTRG_DATA_INDEX<= "00000";
            else
                oSTRG_DVALID    <= '0';
            end if;
        end if;
    end process;
            
end rtl;
