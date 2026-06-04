-----------------------------------------------------------------------------------------
--                     
-- Description:
--
--  SMPTE 291M-2006 Ancillary Data Packet Extraction top file
--  Totally 7 clocks (with enable) fixed delay  
--          $$ define the required number of ANC types with NUM_OF_ANC_TYPES in the anc_extract_pkg $$
--
--
--  *****************************************************************************************************************
--                                 __    __    __    __    __    __    __    __    __    __    __    __    __    __
--      iVID_CLK (Enable)   :   __/  \__/  \__/  \__/  \__/  \__/  \__/  \__/  \__/  \__/  \__/  \__/  \__/  \__/
--                                             _____________________________________________________
--      oANC_DATA_VALID     :   ______________/                                                     \________
--
--      oANC_DATA           :   --/-000-\-000-/- DC-\-UDW-/-----------------------------------/-UDW-\-000-/--
--                                 (DID)(SDID)                                                       (CS)
--
--  *****************************************************************************************************************
--
-- Limitations:
--
-- ---- -------------- ---------- ---------------------------------------------------
-- Rev  Author          Date            Changes
-- ---- -------------- ---------- ---------------------------------------------------
-- 1.1  KZ              2017/07/24      Initial Version
-- 1.2  XX              2019/XX/XX      Increase NUM_OF_ANC_TYPES to 2 for customer ANC data
--                                      Change oPKG_PRES updated every field instead of every frame
-- 1.3  ligx            2020/05/12      NUM_OF_ANC_TYPES extended to 3 to support ATC decode
-------------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

package anc_extract_pkg is

    constant NUM_OF_ANC_TYPES   : integer:=3;
    
    type tANC_DMX_DID is array (NUM_OF_ANC_TYPES-1 downto 0) of std_logic_vector(7 downto 0);
    type tANC_DMX_CONTROL is array (NUM_OF_ANC_TYPES-1 downto 0) of std_logic_vector(1 downto 0);
    type tANC_DMX_LINE_NUM is array (NUM_OF_ANC_TYPES-1 downto 0) of std_logic_vector(10 downto 0);
    type tANC_DMX_INFO is array (NUM_OF_ANC_TYPES-1 downto 0) of std_logic;
    
end anc_extract_pkg;

library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.std_logic_arith.all;
use IEEE.std_logic_unsigned.all;

library work;
use work.smpteHD3g_pkg.all;
use work.anc_extract_pkg.all;

entity anc_extract_top is 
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
end anc_extract_top;

architecture rtl of anc_extract_top is

    attribute keep  : string;
    
    --  -----------------------------------------
    --  -- Select Stream & pipeline
    --  -----------------------------------------
    signal vid_std_sd       : std_logic;
    signal vid_yc           : std_logic_vector(9 downto 0);
    type tD6x20 is array (5 downto 0) of std_logic_vector(19 downto 0);
    signal vid_din          : tD6x20;
            
    --  -----------------------------------------
    --  -- TRS Flag & ANC Flag
    --  -----------------------------------------
    component vid_timing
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
    end component;
    signal vid_vcnt         : std_logic_vector(10 downto 0);
    signal anc_flag         : std_logic;
    signal vid_f_bit        : std_logic;
    signal vid_frm_rst      : std_logic;
    signal vid_frm_rst_temp : std_logic;
    signal vid_v_bit        : std_logic;
    signal vid_v_bit_d1     : std_logic;    
    signal vid_v_bit_up     : std_logic;
    signal vid_v_bit_dn     : std_logic;

    --  -----------------------------------------
    --  -- Demux ANC data
    --  -----------------------------------------
    type tDMX_STATE is (IDLE,CK_SDID,GET_DC,GET_UDW,GET_CS);
    signal dmx_state        : tDMX_STATE;
    signal pkg_flag_0d      : std_logic;
    signal pkg_flag_1d      : std_logic;
    signal pkg_flag_2d      : std_logic;
    signal pkg_flag_3d      : std_logic;
    signal pkg_flag_4d      : std_logic;
    signal pkg_flag         : std_logic;
    signal dc_cnt           : std_logic_vector(7 downto 0);
    signal dc_cnt_top       : std_logic_vector(7 downto 0);
    signal anc_index        : integer range 0 to (NUM_OF_ANC_TYPES-1):=0;
    signal anc_data_val     : tANC_DMX_INFO;
    signal anc_data_val_d   : tANC_DMX_INFO;
    signal anc_data         : std_logic_vector(7 downto 0);
    signal control          : std_logic_vector(1 downto 0);
    
    --  -----------------------------------------
    --  -- Checksum Validation
    --  -----------------------------------------
    signal check_sum        : std_logic_vector(8 downto 0);
    
    --  -----------------------------------------
    --  -- Package Information Feedback
    --  -----------------------------------------
    signal pkg_pres         : tANC_DMX_INFO;
    signal pkg_fld1_pres    : tANC_DMX_INFO;
    signal pkg_fld2_pres    : tANC_DMX_INFO;
    signal pkg_line1        : tANC_DMX_LINE_NUM;
    signal pkg_line2        : tANC_DMX_LINE_NUM;
    signal cs_error         : tANC_DMX_INFO;
    signal cs_error_d       : tANC_DMX_INFO;
    signal err_cnt_clr      : tANC_DMX_INFO;
    signal err_cnt          : tANC_DMX_DID;
    
    --  -----------------------------------------
    --  -- Processing Control
    --  -----------------------------------------
    constant cANC_NULL_DID  : std_logic_vector(9 downto 0):="0110000000";   -- x"180"
    signal check_sum_new    : std_logic_vector(8 downto 0);
    signal check_sum_proc   : std_logic_vector(8 downto 0);
    signal y0c1             : std_logic;
    
    attribute keep of anc_flag          : signal is "true";
    attribute keep of vid_frm_rst       : signal is "true";
    attribute keep of vid_vcnt          : signal is "true";
    attribute keep of dmx_state         : signal is "true";
    attribute keep of pkg_flag_0d       : signal is "true";
    attribute keep of pkg_flag          : signal is "true";
    attribute keep of dc_cnt            : signal is "true";
    attribute keep of anc_data_val      : signal is "true";
    attribute keep of control           : signal is "true";
    attribute keep of check_sum         : signal is "true";
    attribute keep of check_sum_proc    : signal is "true";
    attribute keep of y0c1              : signal is "true";
    
begin

    --  -----------------------------------------
    --  -- Select Stream & pipeline
    --  -----------------------------------------
    
    vid_std_sd  <= '1' when (iVID_STD=vidStd_SD_625 or iVID_STD=vidStd_SD_525) else '0';
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                if (vid_std_sd='1') then
                    vid_yc  <= iVID_DIN(9 downto 0);
                elsif (iDMX_Y0C1='0') then
                    vid_yc  <= iVID_DIN(19 downto 10);
                else
                    vid_yc  <= iVID_DIN(9 downto 0);
                end if;
            end if;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                vid_din <= vid_din(vid_din'high-1 downto 0) & iVID_DIN;
            end if;
        end if;
    end process;
            
    --  -----------------------------------------
    --  -- TRS Flag & ANC Flag
    --  -----------------------------------------
    video_timing: vid_timing
    port map(
        iVID_CLK    => iVID_CLK,
        iVID_CLK_EN => iVID_CLK_EN,         
        iVID_DIN    => vid_yc,
        iVID_STD    => iVID_STD,   
        oHCNT_OUT   => open,
        oVCNT_OUT   => vid_vcnt,
        oSAV        => open,
        oEAV        => open,
        oANC_FLAG   => anc_flag,
        oFIELD      => vid_f_bit,
        oVBLKG      => vid_v_bit,
        oACTHOR     => open,
        oFRM_RST    => vid_frm_rst_temp
    );
    vid_frm_rst <= vid_frm_rst_temp or (not iVID_PRES);
    
    --  -----------------------------------------
    --  -- Demux ANC data
    --  -----------------------------------------
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK = '1')then
            if (iVID_CLK_EN='1') then
                case dmx_state is
                when IDLE   =>
                            did_check_i:for i in 0 to NUM_OF_ANC_TYPES-1 loop
                                if (anc_flag='1' and vid_yc(7 downto 0)=iDID(i)) then  -- current data is DID
                                    dmx_state       <= CK_SDID;
                                    anc_index       <= i;
                                end if;
                            end loop;
                            pkg_flag_0d <= '0';
                            dc_cnt      <= (others=>'0');
                            anc_data_val<= (others=>'0');
                            anc_data    <= (others=>'0');
                when CK_SDID=>
                            if (iSDID_IG(anc_index)='1' or vid_yc(7 downto 0)=iSDID(anc_index)) then
                                dmx_state               <= GET_DC;
                                pkg_flag_0d             <= '1';
                                anc_data_val(anc_index) <= '1';
                                control                 <= iCONTROL(anc_index);
                            else
                                dmx_state   <= idle;
                            end if;
                when GET_DC =>
                            dmx_state   <= GET_UDW;
                            dc_cnt_top  <= vid_yc(7 downto 0);
                            anc_data    <= vid_yc(7 downto 0);
                when GET_UDW=>
                            if (dc_cnt/=dc_cnt_top-1) then
                                dc_cnt  <= dc_cnt + '1';
                            else
                                dmx_state<= GET_CS;
                                cs_error(anc_index) <= '0';
                            end if;
                            anc_data    <= vid_yc(7 downto 0);
                when GET_CS =>
                            dmx_state   <= IDLE;
                            anc_data_val<= (others=>'0');
                            anc_data    <= (others=>'0');
                            if (check_sum/=vid_yc(8 downto 0)) then
                                cs_error<= anc_data_val;
                            else
                                cs_error<= (others=>'0');
                            end if;
                when others =>
                            dmx_state   <= IDLE;
                end case;
                pkg_flag_1d <= pkg_flag_0d;
                pkg_flag_2d <= pkg_flag_1d;
                pkg_flag_3d <= pkg_flag_2d;
                pkg_flag_4d <= pkg_flag_3d;
            end if;
        end if;
    end process;
    -- pkg_flag is aligned with vid_din(5) and convering 0x000,0x3FF,0x3FF,... CS.
    pkg_flag    <= pkg_flag_0d or pkg_flag_1d or pkg_flag_2d or pkg_flag_3d or pkg_flag_4d;
    
    -- Latch out ANC_FLAG and ANC_DATA
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK = '1')then
            if (iVID_CLK_EN='1') then
                anc_data_val_d  <= anc_data_val;
                for i in 0 to NUM_OF_ANC_TYPES-1 loop
                    if (anc_data_val(i)='1' and anc_data_val_d(i)='1') then
                        oANC_DATA_VALID(i)  <= '1';
                    else
                        oANC_DATA_VALID(i)  <= '0';
                    end if;
                end loop;
                oANC_DATA   <= anc_data;
            end if;
        end if;
    end process;   
    
    --  -----------------------------------------
    --  -- Checksum Validation
    --  -----------------------------------------
    -- checksum includes from DID to end of UDW
    process(iVID_CLK)
    begin
        if(iVID_CLK'event and iVID_CLK = '1')then
            if (iVID_CLK_EN='1') then
                if (dmx_state=IDLE) then
                    if (anc_flag='1') then
                        check_sum   <= vid_yc(8 downto 0);
                    else
                        check_sum   <= "000000000";
                    end if;
                else
                    check_sum   <= check_sum + vid_yc(8 downto 0);
                end if;
            end if;
        end if;
    end process;
    
    --  -----------------------------------------
    --  -- Package Information Feedback
    --  -----------------------------------------
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK = '1')then
            if (iVID_CLK_EN='1') then
                vid_v_bit_d1    <= vid_v_bit;
                vid_v_bit_up    <= vid_v_bit and (not vid_v_bit_d1);
                vid_v_bit_dn    <= (not vid_v_bit) and vid_v_bit_d1;
                anc_info_i: for i in 0 to NUM_OF_ANC_TYPES-1 loop
--                    -- presence (detect every frame)
--                    if (vid_frm_rst='1') then
--                        pkg_pres(i) <= '0';
--                        oPKG_PRES(i)<= pkg_pres(i);
--                    elsif (anc_data_val(i)='1') then
--                        pkg_pres(i) <= '1';
--                    end if;
                    -- update presence every field
                    -- scan the packet during VANC and latch out the presence at the start of video active area
                    if (vid_v_bit_up='1') then
                        pkg_pres(i) <= '0';
                    elsif (anc_data_val(i)='1') then
                        pkg_pres(i) <= '1';
                    end if;
                    if (vid_v_bit_dn='1') then
                        oPKG_PRES(i)<= pkg_pres(i);
                    end if;
                    
                    -- cs error counter
                    cs_error_d(i)   <= cs_error(i);
                    err_cnt_clr(i)  <= iERR_CNT_CLR(i);
                    if (err_cnt_clr(i)='1') then
                        err_cnt(i)  <= (others=>'0');
                    elsif (cs_error(i)='1' and cs_error_d(i)='0') then
                        if (err_cnt(i)/=x"FF") then
                            err_cnt(i)  <= err_cnt(i) + '1';
                        end if;
                    end if;
                    
                    -- line location of anc package
                    if (vid_frm_rst='1') then
                        pkg_fld1_pres(i)<= '0';
                    elsif (anc_data_val(i)='1' and vid_f_bit='0') then
                        pkg_fld1_pres(i)<= '1';
                        pkg_line1(i)    <= vid_vcnt;
                    end if;
                    
                    if (vid_frm_rst='1') then
                        pkg_fld2_pres(i)<= '0';
                    elsif (anc_data_val(i)='1' and vid_f_bit='1') then
                        pkg_fld2_pres(i)<= '1';
                        pkg_line2(i)    <= vid_vcnt;
                    end if;
                    
                    if (vid_frm_rst='1') then
                        if (pkg_fld1_pres(i)='1' and pkg_fld2_pres(i)='1') then
                            oPKG_LINE1(i)   <= pkg_line1(i);
                            oPKG_LINE2(i)   <= pkg_line2(i);
                        elsif (pkg_fld1_pres(i)='1') then
                            oPKG_LINE1(i)   <= pkg_line1(i);
                            oPKG_LINE2(i)   <= (others=>'0');
                        elsif (pkg_fld2_pres(i)='1') then
                            oPKG_LINE1(i)   <= (others=>'0');
                            oPKG_LINE2(i)   <= pkg_line2(i);
                        elsif (iIG_PKG_PRES(i)='0') then
                            oPKG_LINE1(i)   <= (others=>'0');
                            oPKG_LINE2(i)   <= (others=>'0');
                        end if;
                    end if;
                end loop;
            end if;
        end if;
    end process;
    oERR_CNT    <= err_cnt;
    oPKG_CS_ERR <= cs_error;
    --  -----------------------------------------
    --  -- Processing Control
    --  -----------------------------------------
    -- calculate new checksum for package deleting
    process(iVID_CLK)
    begin
        if(iVID_CLK'event and iVID_CLK = '1')then
            if (iVID_CLK_EN='1') then
                if (dmx_state=IDLE) then
                    if (anc_flag='1') then
                        check_sum_new   <= cANC_NULL_DID(8 downto 0);
                    else
                        check_sum_new   <= "000000000";
                    end if;
                else
                    check_sum_new   <= check_sum_new + vid_yc(8 downto 0);
                end if;
                
                if (dmx_state=GET_CS) then
                    check_sum_proc  <= check_sum_new;   -- latch the checksum value
                end if;
            end if;
        end if;
    end process;
    
    -- processing
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK = '1')then
            if (iVID_CLK_EN='1') then
                if (pkg_flag='0') then
                    oVID_DOUT   <= vid_din(5);
                else
                    if (control="00") then      -- bypass
                        oVID_DOUT   <= vid_din(5);
                    elsif (control="10") then   -- remove (replace by black)
                        if (vid_std_sd='1') then
                            if (y0c1='0') then
                                oVID_DOUT   <= "0001000000" & "0001000000";
                            else
                                oVID_DOUT   <= "1000000000" & "1000000000";
                            end if;
                        else
                            if (iDMX_Y0C1='0') then
                                oVID_DOUT   <= "0001000000" & vid_din(5)(9 downto 0);
                            else
                                oVID_DOUT   <= vid_din(5)(19 downto 10) & "1000000000";
                            end if;
                        end if;
                    elsif (control="11") then  -- delete (replace DID by x180, update CS)
                        if (pkg_flag_3d='1' and pkg_flag_4d='0') then       -- New DID
                            if (vid_std_sd='1') then
                                oVID_DOUT   <= cANC_NULL_DID & cANC_NULL_DID;
                            else
                                if (iDMX_Y0C1='0') then
                                    oVID_DOUT   <= cANC_NULL_DID & vid_din(5)(9 downto 0);
                                else
                                    oVID_DOUT   <= vid_din(5)(19 downto 10) & cANC_NULL_DID;
                                end if;
                            end if;
                        elsif (pkg_flag_3d='0' and pkg_flag_4d='1') then    -- New Checksum
                            if (vid_std_sd='1') then
                                oVID_DOUT   <= (not check_sum_proc(8)) & check_sum_proc & (not check_sum_proc(8)) & check_sum_proc;
                            else
                                if (iDMX_Y0C1='0') then
                                    oVID_DOUT   <= (not check_sum_proc(8)) & check_sum_proc & vid_din(5)(9 downto 0);
                                else
                                    oVID_DOUT   <= vid_din(5)(19 downto 10) & (not check_sum_proc(8)) & check_sum_proc;
                                end if;
                            end if;
                        else
                            oVID_DOUT   <= vid_din(5);
                        end if;
                    else                    -- bypass (preserved)
                        oVID_DOUT   <= vid_din(5);
                    end if;
                end if;
                
                if (vid_frm_rst='1') then   -- vid_frm_rst is alligned with vid_din(0)
                    y0c1    <= not '0';     -- y0c1 should be aligned with vid_din(5)
                else
                    y0c1    <= not y0c1;
                end if;
            end if;
        end if;
    end process;                   

    
end rtl;

