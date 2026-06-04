-------------------------------------------------------------------------------------------------------
--   Description: Genlock reference design package for locking to reference analog bi- or tri-level sync. 
--                Designed to be used with Intersil EL4511 or National LMH1981 sync slicer ICs. 
--                Requires connectivity to iHSYNC,iVSYNC signals from the slicer. 
--   
--  Rev   Author          Date        Changes
--  ----  --------------  ----------  --------------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------------------------------------------


library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;
library work;
use work.smpteHD3g_pkg.all;

package HD3GsyncLock_pkg is 

--------------------------------------------------------------
-- Genlock control and status records
--------------------------------------------------------------

  --genlock control record
   type tGENLOCK_CONTROL_RECORD is record
      lock_mode      :  std_logic;  -- operating mode (0 = Freerun, 1 = Lock)
      output_vid_std :  std_logic_vector (7 downto 0); -- output video standard set
      frm_rst_en     :  std_logic;  -- enable frame reset
      dlby_vsync_line_advance :  std_logic_vector(10 downto 0);-- Video Sync line advance for Dolby Submodule
      frm_rst_v_adj  :  std_logic_vector(10 downto 0);-- Frame Reset V position adjust 
      frm_rst_h_adj  :  std_logic_vector(10 downto 0);-- Frame Reset H position adjust -- 27M clock domain
   end record;

  --genlock status feedback record
   type tGENLOCK_STATUS_RECORD is record
      sync_present   :  std_logic;  -- sync present signal 
      sync_locked    :  std_logic;  -- Sync Locked (1 = sync locked; 0 = not locked)
      ref_std_mismatch:  std_logic;   -- Mismatched Reference standard indicator
      sync_std       :  std_logic_vector (7 downto 0); -- detected sync standard 
   end record;
   
--------------------------------------------------------------
-- Genlock component declarations
--------------------------------------------------------------

-- Genlock top component
component sync_genlock 
   port (
      iCLK27M         : in  std_logic;  -- 27M clock
      iHSYNC          : in  std_logic;    -- horizontal sync from the slicer 
      iVSYNC          : in  std_logic;    -- vertical sync from the slicer
      iODD_EVEN       : in  std_logic;    -- odd/even flag from the slicer
      iGENLOCK_CONTROL: in  tGENLOCK_CONTROL_RECORD;  -- Contol record
      oGENLOCK_STATUS : out  tGENLOCK_STATUS_RECORD;  -- Status feedback record
      oDLBY_VSYNC     : out std_logic;  -- Video Sync for Dolby Submodule
      oFRM_RST_ADJ    : out std_logic;  -- Adjustable frame reset one 27M clock cycle
      oFRM_RST        : out std_logic;  -- fixed frame reset one 27M clock cycle. Generated at the digital frame start
      oPULL_UP        : out std_logic; -- pull-up for VCXO
      oPULL_DN        : out std_logic  -- pull_dn for VCXO
      );
end component;

-- Genlock standard detection component
component GLStdDetect3G 
   port(
      iCLK27M        : in std_logic;
      iHSYNC         : in std_logic;
      iVSYNC         : in std_logic;
      oSYNC_PRES     : out std_logic;   
      oGL_STD        : out std_logic_vector(7 downto 0)
      );
end component;

-- Genlock locking component
component HD3GsyncLock_Dolby
   port (
      iCLK27M         :  in  std_logic;  -- 27M clock
      iHSYNC          :  in  std_logic;    -- horizontal sync from the slicer 
      iVSYNC          :  in  std_logic;    -- vertical sync from the slicer
      iODD_EVEN       :  in  std_logic;    -- odd/even flag from the slicer
      iSYNC_PRESENT   :  in  std_logic;  -- sync present signal from GLStdDetect3G detector
      iLOCK_MODE      :  in  std_logic;  -- operating mode (0 = Freerun, 1 = Lock)
      iSYNC_STD       :  in  std_logic_vector (7 downto 0); -- detected sync standard 
      iOUTPUT_VID_STD :  in  std_logic_vector (7 downto 0); -- output video standard set
      iFRM_RST_EN     :  in std_logic;  -- enable frame reset
      iDLBY_VSYNC_LINE_ADVANCE : in  std_logic_vector(10 downto 0);-- Video Sync line advance for Dolby Submodule
      iFRM_RST_V_ADJ  :  in  std_logic_vector(10 downto 0);-- Frame Reset V position adjust 
      iFRM_RST_H_ADJ  :  in  std_logic_vector(10 downto 0);-- Frame Reset H position adjust -- 27M clock domain
      oSYNC_LOCKED    :  out std_logic;  -- Sync Locked (1 = sync locked; 0 = not locked)
      oREF_STD_MISMATCH: out std_logic;   -- Mismatched Reference standard indicator
      oDLBY_VSYNC     :  out std_logic;  -- Video Sync for Dolby Submodule
      oFRM_RST_ADJ    :  out std_logic;  -- Adjustable frame reset one 27M clock cycle
      oFRM_RST        :  out std_logic;  -- frame reset one 27M clock cycle. Generated at the digital frame start
      oPULL_UP        :  out std_logic; -- pull-up for VCXO
      oPULL_DN        :  out std_logic  -- pull_dn for VCXO
      );
end component;
--------------------------------------------------------------
-- Genlock Functions declarations
--------------------------------------------------------------

  --genlock standard detection input record
   type tGENLOCK_STD_DETECTION_INPUT_RECORD is record
      numOflines     : std_logic_vector(13 downto 0);
      numOfFields    : std_logic_vector(3 downto 0);
   end record;

   --genlock function that returns detected standard
   function get_genlock_standard (genlock_std_det_count: tGENLOCK_STD_DETECTION_INPUT_RECORD)
   return  std_logic_vector;

--------------------------------
-- Standards Detection Constants
--------------------------------

constant PALB           :  std_logic_vector(13 downto 0):= "00110010110010";-- x"0CB2";
constant NTSC_PALM      :  std_logic_vector(13 downto 0):= "00110011001001";-- x"0CC9";
constant HD_720_23      :  std_logic_vector(13 downto 0):= "00111010011101";-- x"0E9D";
constant HD_720_24      :  std_logic_vector(13 downto 0):= "00111010100000";-- x"0EA0";
constant HD_720_25      :  std_logic_vector(13 downto 0):= "00111100111100";-- x"0F3C";
constant HD_720_29      :  std_logic_vector(13 downto 0):= "01001001000100";-- x"1244";
constant HD_720_30      :  std_logic_vector(13 downto 0):= "01001001001000";-- x"1248";

constant HD_1080P_23    :  std_logic_vector(13 downto 0):= "01010111101010";-- x"15EA"; 
constant HD_1080P_24    :  std_logic_vector(13 downto 0):= "01010111110000";-- x"15F0";
constant HD_1080I_50    :  std_logic_vector(13 downto 0):= "01011011011010";-- x"16DA";
constant HD_1080I_59    :  std_logic_vector(13 downto 0):= "01101101100101";-- x"1B65";
constant HD_1080I_60    :  std_logic_vector(13 downto 0):= "01101101101100";-- x"1B6C";
constant HD_720_50      :  std_logic_vector(13 downto 0):= "01111001111000";-- x"1E78";
constant HD_720_59      :  std_logic_vector(13 downto 0):= "10010010000111";-- x"2487";
constant HD_720_60      :  std_logic_vector(13 downto 0):= "10010010010000";-- x"2490";
constant HD_1080P_50    :  std_logic_vector(13 downto 0):= "10110110110100";-- x"2DB4";
constant HD_1080P_59    :  std_logic_vector(13 downto 0):= "11011011001010";-- x"36CA";
constant HD_1080P_60    :  std_logic_vector(13 downto 0):= "11011011011000";-- x"36D8";

constant PALB_lineRateCheck         :  std_logic_vector(4 downto 0):= "00000";
constant NTSC_PALM_lineRateCheck    :  std_logic_vector(4 downto 0) := "00001";
---------------------------------------------------------------------------------
-- not supported by EL4511. Standards are defined in the smpteHD3g_pkg 
constant HD_720_23_lineRateCheck    :  std_logic_vector(4 downto 0) := "00010";
constant HD_720_24_lineRateCheck    :  std_logic_vector(4 downto 0) := "00011";
constant HD_720_25_lineRateCheck    :  std_logic_vector(4 downto 0) := "00100";
constant HD_720_29_lineRateCheck    :  std_logic_vector(4 downto 0) := "00101";
constant HD_720_30_lineRateCheck    :  std_logic_vector(4 downto 0) := "00110";
constant HD_1080P_50_lineRateCheck  :  std_logic_vector(4 downto 0) := "01111";
constant HD_1080P_59_lineRateCheck  :  std_logic_vector(4 downto 0) := "10000";
constant HD_1080P_60_lineRateCheck  :  std_logic_vector(4 downto 0) := "10001";

----------------------------------------------------------------------------------
constant HD_1080P_23_lineRateCheck  :  std_logic_vector(4 downto 0) := "01010";
constant HD_1080P_24_lineRateCheck  :  std_logic_vector(4 downto 0) := "01011";
constant HD_1080I_50_lineRateCheck  :  std_logic_vector(4 downto 0) := "01100";
constant HD_1080I_59_lineRateCheck  :  std_logic_vector(4 downto 0) := "01101";
constant HD_1080I_60_lineRateCheck  :  std_logic_vector(4 downto 0) := "01110";
constant HD_720_50_lineRateCheck    :  std_logic_vector(4 downto 0) := "00111";
constant HD_720_59_lineRateCheck    :  std_logic_vector(4 downto 0) := "01000";
constant HD_720_60_lineRateCheck    :  std_logic_vector(4 downto 0) := "01001";

constant others_lineRateCheck       :  std_logic_vector(4 downto 0) := "11111";
constant lineRateCheck_range        :  std_logic_vector(3 downto 0) := x"2";

----------------------------------
--Genlock locking timing function
----------------------------------

  -- genlock function set values record
   type tGENLOCK_SETTINGS_RECORD is record
      h_cnt_rst      : std_logic_vector(10 downto 0);
      v_cnt_rst      : std_logic_vector(10 downto 0);
      unmatched_stdN    : std_logic;
      h_cnt_diglinestart  : std_logic_vector(10 downto 0);
      v_cnt_digfrmstart  : std_logic_vector(10 downto 0);
      one_of_two_count : boolean;
      one_of_five_count : boolean;
      two_of_five_count : boolean;
      three_of_five_count : boolean;
      four_of_five_count : boolean;
   end record;

  --genlock function input standards record
   type tGENLOCK_INPUT_STD_RECORD is record
    SYNC_STD      : std_logic_vector(7 downto 0);
    OUTPUT_VID_STD : std_logic_vector(7 downto 0);
   end record;

    --genlock function that returns all standard dependant settings 
   function get_genlock_settings (genlock_mode: tGENLOCK_INPUT_STD_RECORD)
   return tGENLOCK_SETTINGS_RECORD;

-----------------------------
--constants for H_cnt_Analog
-----------------------------
constant vidStd_525_H_cnt :       std_logic_vector(10 downto 0) := "11010110010" ; --"1714"

constant vidStd_625_H_cnt :       std_logic_vector(10 downto 0) := "11010111110" ; --"1726"

constant vidStd_720p_23_H_cnt  :  std_logic_vector(10 downto 0) := "10111011011" ; --"1499"
constant vidStd_720p_24_H_cnt  :  std_logic_vector(10 downto 0) := "10111011010" ; --"1498"
constant vidStd_720p_25_H_cnt  :  std_logic_vector(10 downto 0) := "10110011110" ; --"1438"
constant vidStd_720p_29_H_cnt  :  std_logic_vector(10 downto 0) := "10010101111" ; --"1199"
constant vidStd_720p_30_H_cnt  :  std_logic_vector(10 downto 0) := "10010101110" ; --"1198"
constant vidStd_720p_50_H_cnt  :  std_logic_vector(10 downto 0) := "01011001110" ; --"718"
constant vidStd_720p_59_H_cnt  :  std_logic_vector(10 downto 0) := "01001010110" ; --"598"
constant vidStd_720p_60_H_cnt  :  std_logic_vector(10 downto 0) := "01001010110" ; --"598"

constant vidStd_1080p_23_H_cnt  :  std_logic_vector(10 downto 0) := "01111100111" ; --"999"
constant vidStd_1080p_24_H_cnt  :  std_logic_vector(10 downto 0) := "01111100110" ; --"998"
constant vidStd_1080pi_25_H_cnt :  std_logic_vector(10 downto 0) := "01110111110" ; --"958"
constant vidStd_1080pi_29_H_cnt :  std_logic_vector(10 downto 0) := "01100011110" ; --"798"
constant vidStd_1080pi_30_H_cnt :  std_logic_vector(10 downto 0) := "01100011110" ; --"798"
constant vidStd_1080p_50_H_cnt  :  std_logic_vector(10 downto 0) := "00111011110" ; --"478"
constant vidStd_1080p_59_H_cnt  :  std_logic_vector(10 downto 0) := "00110001110" ; --"398" 
constant vidStd_1080p_60_H_cnt  :  std_logic_vector(10 downto 0) := "00110001110" ; -- "398"

--------------------------------------------------------------------------------------------------
--constants for V_cnt_Analog

constant vidStd_525_v_cnt      :  std_logic_vector(10 downto 0) := "01000001101" ; --525
constant vidStd_625_v_cnt      :  std_logic_vector(10 downto 0) := "01001110001" ; --625
constant vidStd_720p_v_cnt     :  std_logic_vector(10 downto 0) := "01011101110" ; --750
constant vidStd_1080pi_v_cnt   :  std_logic_vector(10 downto 0) := "10001100101" ; --1125

-----------------------------------------------------------------------------------------
constant FrmReset1clk_cnt      :  std_logic_vector(10 downto 0) := "00000110110" ; --54
constant Window_end_H_cnt      :  std_logic_vector(10 downto 0) := "00000000011" ; --3
---------------------------------------------------------------------------------------
--constants for digital line start

constant vidStd_525_diglinestart      :  std_logic_vector(10 downto 0) := "11010100000" ; -- 1696
constant vidStd_625_diglinestart      :  std_logic_vector(10 downto 0) := "11010110000" ; -- 1712

constant vidStd_720p_23_diglinestart  :  std_logic_vector(10 downto 0) := "01000101110" ; -- 558
constant vidStd_720p_24_diglinestart  :  std_logic_vector(10 downto 0) := "01000101110" ; -- 558
constant vidStd_720p_25_diglinestart  :  std_logic_vector(10 downto 0) := "01000101110" ; -- 558
constant vidStd_720p_29_diglinestart  :  std_logic_vector(10 downto 0) := "01000101110" ; -- 558
constant vidStd_720p_30_diglinestart  :  std_logic_vector(10 downto 0) := "01000101110" ; -- 558
constant vidStd_720p_50_diglinestart  :  std_logic_vector(10 downto 0) := "01000101110" ; -- 558
constant vidStd_720p_59_diglinestart  :  std_logic_vector(10 downto 0) := "01000101110" ; -- 558
constant vidStd_720p_60_diglinestart  :  std_logic_vector(10 downto 0) := "01000101110" ; -- 558

constant vidStd_1080p_23_diglinestart :  std_logic_vector(10 downto 0) := "01011111110" ; -- 766
constant vidStd_1080p_24_diglinestart :  std_logic_vector(10 downto 0) := "01011111110" ; -- 766
constant vidStd_1080i_25_diglinestart :  std_logic_vector(10 downto 0) := "01011111110" ; -- 766
constant vidStd_1080i_29_diglinestart :  std_logic_vector(10 downto 0) := "01011111110" ; -- 766
constant vidStd_1080i_30_diglinestart :  std_logic_vector(10 downto 0) := "01011111110" ; -- 766
constant vidStd_1080p_25_diglinestart :  std_logic_vector(10 downto 0) := "01011111110" ; -- 766
constant vidStd_1080p_29_diglinestart :  std_logic_vector(10 downto 0) := "01011111110" ; -- 766
constant vidStd_1080p_30_diglinestart :  std_logic_vector(10 downto 0) := "01011111110" ; -- 766
constant vidStd_1080p_50_diglinestart :  std_logic_vector(10 downto 0) := "00101111100" ; --380 
constant vidStd_1080p_59_diglinestart :  std_logic_vector(10 downto 0) := "00101111100" ; --380
constant vidStd_1080p_60_diglinestart :  std_logic_vector(10 downto 0) := "00101111100" ; --380
constant vidStd_1080psf_23_diglinestart :  std_logic_vector(10 downto 0) := "01011111110" ; -- 766
constant vidStd_1080psf_24_diglinestart :  std_logic_vector(10 downto 0) := "01011111110" ; -- 766

----------------------------------------------------------------------------------------
--constants for digital frame start

constant vidStd_525_digframestart      :  std_logic_vector(10 downto 0) := "01000001100" ; --524
constant vidStd_625_digframestart      :  std_logic_vector(10 downto 0) := "01001110000" ; --624

constant vidStd_720p_23_digframestart  :  std_logic_vector(10 downto 0) := "01011101101" ; -- 749
constant vidStd_720p_24_digframestart  :  std_logic_vector(10 downto 0) := "01011101101" ; -- 749
constant vidStd_720p_25_digframestart  :  std_logic_vector(10 downto 0) := "01011101101" ; -- 749
constant vidStd_720p_29_digframestart  :  std_logic_vector(10 downto 0) := "01011101101" ; -- 749
constant vidStd_720p_30_digframestart  :  std_logic_vector(10 downto 0) := "01011101101" ; -- 749
constant vidStd_720p_50_digframestart  :  std_logic_vector(10 downto 0) := "01011101101" ; -- 749
constant vidStd_720p_59_digframestart  :  std_logic_vector(10 downto 0) := "01011101101" ; -- 749
constant vidStd_720p_60_digframestart  :  std_logic_vector(10 downto 0) := "01011101101" ; -- 749

constant vidStd_1080p_23_digframestart :  std_logic_vector(10 downto 0) := "10001100100" ; -- 1124
constant vidStd_1080p_24_digframestart :  std_logic_vector(10 downto 0) := "10001100100" ; -- 1124
constant vidStd_1080i_25_digframestart :  std_logic_vector(10 downto 0) := "10001100100" ; -- 1124
constant vidStd_1080i_29_digframestart :  std_logic_vector(10 downto 0) := "10001100100" ; -- 1124
constant vidStd_1080i_30_digframestart :  std_logic_vector(10 downto 0) := "10001100100" ; -- 1124
constant vidStd_1080p_25_digframestart :  std_logic_vector(10 downto 0) := "10001100100" ; -- 1124
constant vidStd_1080p_29_digframestart :  std_logic_vector(10 downto 0) := "10001100100" ; -- 1124
constant vidStd_1080p_30_digframestart :  std_logic_vector(10 downto 0) := "10001100100" ; -- 1124
constant vidStd_1080p_50_digframestart :  std_logic_vector(10 downto 0) := "10001100100" ; -- 1124
constant vidStd_1080p_59_digframestart :  std_logic_vector(10 downto 0) := "10001100100" ; -- 1124
constant vidStd_1080p_60_digframestart :  std_logic_vector(10 downto 0) := "10001100100" ; -- 1124
constant vidStd_1080psf_23_digframestart :  std_logic_vector(10 downto 0) := "10001100100" ; -- 1124
constant vidStd_1080psf_24_digframestart :  std_logic_vector(10 downto 0) := "10001100100" ; -- 1124 


end HD3GsyncLock_pkg;

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;
library work;
use work.smpteHD3g_pkg.all;

package body HD3GsyncLock_pkg  is 

      --genlock function that returns detected standard
   function get_genlock_standard (genlock_std_det_count: tGENLOCK_STD_DETECTION_INPUT_RECORD)
   return std_logic_vector is
   
   variable stdDetect: std_logic_vector(7 downto 0) := (others => '0');
   variable lineRateCheck:  std_logic_vector(4 downto 0):= (others=>'0');
   
   begin

      -- Line rate detection
         if (genlock_std_det_count.numOflines >= PALB - lineRateCheck_range) and  (genlock_std_det_count.numOflines <= PALB + lineRateCheck_range) then
            lineRateCheck := PALB_lineRateCheck;
         elsif (genlock_std_det_count.numOflines >= NTSC_PALM - lineRateCheck_range) and (genlock_std_det_count.numOflines <= NTSC_PALM + lineRateCheck_range) then
            lineRateCheck := NTSC_PALM_lineRateCheck;
         elsif (genlock_std_det_count.numOflines >= HD_720_23 - lineRateCheck_range) and (genlock_std_det_count.numOflines <= HD_720_23 + lineRateCheck_range) then
      -- not supported by EL4511
            lineRateCheck := HD_720_23_lineRateCheck;
         elsif (genlock_std_det_count.numOflines >= HD_720_24 - lineRateCheck_range) and (genlock_std_det_count.numOflines <= HD_720_24 + lineRateCheck_range) then
            lineRateCheck := HD_720_24_lineRateCheck;
         elsif (genlock_std_det_count.numOflines >= HD_720_25 - lineRateCheck_range) and (genlock_std_det_count.numOflines <= HD_720_25 + lineRateCheck_range) then
            lineRateCheck := HD_720_25_lineRateCheck;
         elsif  (genlock_std_det_count.numOflines >= HD_720_29 - lineRateCheck_range) and (genlock_std_det_count.numOflines <= HD_720_29 + lineRateCheck_range) then
            lineRateCheck := HD_720_29_lineRateCheck;
         elsif (genlock_std_det_count.numOflines >= HD_720_30 - lineRateCheck_range) and (genlock_std_det_count.numOflines <= HD_720_30 + lineRateCheck_range) then
            lineRateCheck := HD_720_30_lineRateCheck; 
      -- end not supported
         elsif (genlock_std_det_count.numOflines >= HD_1080P_23 - lineRateCheck_range) and (genlock_std_det_count.numOflines <= HD_1080P_23 + lineRateCheck_range) then
            lineRateCheck := HD_1080P_23_lineRateCheck; 
         elsif (genlock_std_det_count.numOflines >= HD_1080P_24 - lineRateCheck_range) and (genlock_std_det_count.numOflines <= HD_1080P_24 + lineRateCheck_range) then
            lineRateCheck := HD_1080P_24_lineRateCheck; 
         elsif (genlock_std_det_count.numOflines >= HD_1080I_50 - lineRateCheck_range) and (genlock_std_det_count.numOflines <= HD_1080I_50 + lineRateCheck_range) then
            lineRateCheck := HD_1080I_50_lineRateCheck; 
         elsif (genlock_std_det_count.numOflines >= HD_1080I_59 - lineRateCheck_range) and (genlock_std_det_count.numOflines <= HD_1080I_59 + lineRateCheck_range) then
            lineRateCheck := HD_1080I_59_lineRateCheck; 
         elsif (genlock_std_det_count.numOflines >= HD_1080I_60 - lineRateCheck_range) and (genlock_std_det_count.numOflines <= HD_1080I_60 + lineRateCheck_range) then
            lineRateCheck := HD_1080I_60_lineRateCheck; 
         elsif (genlock_std_det_count.numOflines >= HD_720_50 - lineRateCheck_range) and (genlock_std_det_count.numOflines <= HD_720_50 + lineRateCheck_range) then
            lineRateCheck := HD_720_50_lineRateCheck; 
         elsif (genlock_std_det_count.numOflines >= HD_720_59 - lineRateCheck_range) and (genlock_std_det_count.numOflines <= HD_720_59 + lineRateCheck_range) then
            lineRateCheck := HD_720_59_lineRateCheck; 
         elsif (genlock_std_det_count.numOflines >= HD_720_60 - lineRateCheck_range) and (genlock_std_det_count.numOflines <= HD_720_60 + lineRateCheck_range) then
            lineRateCheck := HD_720_60_lineRateCheck; 
      -- not supported by EL4511
         elsif (genlock_std_det_count.numOflines >= HD_1080P_50 - lineRateCheck_range) and (genlock_std_det_count.numOflines <= HD_1080P_50 + lineRateCheck_range) then
            lineRateCheck := HD_1080P_50_lineRateCheck;
         elsif (genlock_std_det_count.numOflines >= HD_1080P_59 - lineRateCheck_range) and (genlock_std_det_count.numOflines <= HD_1080P_59 + lineRateCheck_range) then
            lineRateCheck := HD_1080P_59_lineRateCheck;
         elsif (genlock_std_det_count.numOflines >= HD_1080P_60 - lineRateCheck_range) and (genlock_std_det_count.numOflines <= HD_1080P_60 + lineRateCheck_range) then
            lineRateCheck := HD_1080P_60_lineRateCheck;   
      -- end not supported 
         else
            lineRateCheck :=others_lineRateCheck;
         end if;

         case lineRateCheck is
                   when PALB_lineRateCheck   => 
               case genlock_std_det_count.numOfFields is
                  when "1001"|"1010"|"1011"   =>   stdDetect := vidStd_SD_625;
                  when others   =>   stdDetect := vidStd_unknown;
               end case;

            when NTSC_PALM_lineRateCheck   => 
               case genlock_std_det_count.numOfFields is
                  when "1011"|"1100"|"1101"   =>   stdDetect := vidStd_SD_525;
                  when others   =>   stdDetect := vidStd_unknown;
               end case;
            --------------------------------------------------------------------
            -- not supported by EL4511 but should be by all newer slicers
            when HD_720_23_lineRateCheck   => 
               case genlock_std_det_count.numOfFields is
                  when "0100"|"0101"|"0110" =>stdDetect := vidStd_720p_23; 
                  when others   =>   stdDetect := vidStd_unknown;
               end case;
            
            when HD_720_24_lineRateCheck   => 
               case genlock_std_det_count.numOfFields is
                  when "0100"|"0101"|"0110" =>stdDetect := vidStd_720p_24;
                  when others   =>   stdDetect := vidStd_unknown;
               end case;
            
            when HD_720_25_lineRateCheck   => 
               case genlock_std_det_count.numOfFields is
                  when "0101"|"0110"|"0111" =>stdDetect := vidStd_720p_25;
                  when others   =>   stdDetect := vidStd_unknown;
               end case;
            
            when HD_720_29_lineRateCheck   => 
               case genlock_std_det_count.numOfFields is
                  when "0110"|"0111"|"1000" =>stdDetect := vidStd_720p_29;
                  when others   =>   stdDetect := vidStd_unknown;
               end case;
            
            when HD_720_30_lineRateCheck   => 
               case genlock_std_det_count.numOfFields is
                  when "0110"|"0111"|"1000" =>stdDetect := vidStd_720p_30;
                  when others   =>   stdDetect := vidStd_unknown;
               end case;
            --------------------------------------------------------------------
            when HD_1080P_23_lineRateCheck   => 
               case genlock_std_det_count.numOfFields is
                  when "0011"|"0100"|"0101"   =>   stdDetect := vidStd_1080p_23;
                  when "1000"|"1001"|"1010"   =>   stdDetect := vidStd_1080psf_23;            
                  when others   =>   stdDetect := vidStd_unknown;
               end case;
                   
            when HD_1080P_24_lineRateCheck   => 
               case genlock_std_det_count.numOfFields is
                  when "0011"|"0100"|"0101"   =>   stdDetect := vidStd_1080p_24;                  
                  when "1000"|"1001"|"1010"   =>   stdDetect := vidStd_1080psf_24;                  
                  when others   =>   stdDetect := vidStd_unknown;
               end case;
            
            when HD_1080I_50_lineRateCheck   => 
               case genlock_std_det_count.numOfFields is
                  when "0100"|"0101"|"0110"   =>   stdDetect := vidStd_1080p_25;                     
                  when "1001"|"1010"|"1011"   =>   stdDetect := vidStd_1080i_25;                     
                  when others   =>   stdDetect := vidStd_unknown;
               end case;
            
            when HD_1080I_59_lineRateCheck   => 
               case genlock_std_det_count.numOfFields is
                  when "0101"|"0110"|"0111"   =>   stdDetect := vidStd_1080p_29;                     
                  when "1011"|"1100"|"1101"   =>   stdDetect := vidStd_1080i_29;
                  when others   =>   stdDetect := vidStd_unknown;
               end case;
               
               when HD_1080I_60_lineRateCheck   => 
               case genlock_std_det_count.numOfFields is
                  when "0101"|"0110"|"0111"   =>   stdDetect := vidStd_1080p_30;                  
                  when "1011"|"1100"|"1101"   =>   stdDetect := vidStd_1080i_30;
                  when others   =>   stdDetect := vidStd_unknown;
               end case;
            
            when HD_720_50_lineRateCheck   => 
               case genlock_std_det_count.numOfFields is
                  when "1001"|"1010"|"1011"   =>   stdDetect := vidStd_720p_50;
                  when others   =>   stdDetect := vidStd_unknown;
               end case;
            
            when HD_720_59_lineRateCheck   => 
               case genlock_std_det_count.numOfFields is
                  when "1011"|"1100"|"1101"   =>   stdDetect := vidStd_720p_59;
                  when others   =>   stdDetect := vidStd_unknown;
               end case;
            
            when HD_720_60_lineRateCheck   => 
               case genlock_std_det_count.numOfFields is
                  when "1011"|"1100"|"1101"   =>   stdDetect := vidStd_720p_60;
                  when others   =>   stdDetect := vidStd_unknown;
               end case;
   -----------------------------------------------------------------------------------------
            -- 1080p 50,59,60. -- not supported by EL4511 but should be by all newer slicers          
            when HD_1080P_50_lineRateCheck   => 
               case genlock_std_det_count.numOfFields is
                  when "1001"|"1010"|"1011" => stdDetect := vidStd_1080p_50;
                  when others   =>   stdDetect := vidStd_unknown;
               end case;
            
            when HD_1080P_59_lineRateCheck   => 
               case genlock_std_det_count.numOfFields is
                  when "1011"|"1100"|"1101" => stdDetect := vidStd_1080p_59;
                  when others   =>   stdDetect := vidStd_unknown;
               end case;
            
            when HD_1080P_60_lineRateCheck   => 
               case genlock_std_det_count.numOfFields is
                  when "1011"|"1100"|"1101" => stdDetect := vidStd_1080p_60;
                  when others   =>   stdDetect :=vidStd_unknown;
               end case;
   ----------------------------------------------------------------------------------------------               
            when others      => stdDetect := vidStd_unknown;
         end case;
      return stdDetect;
   end;
    
    --genlock function that returns all standard dependant settings 
   function get_genlock_settings (genlock_mode: tGENLOCK_INPUT_STD_RECORD)
   return tGENLOCK_SETTINGS_RECORD is

   variable return_genlock_settings: tGENLOCK_SETTINGS_RECORD;

   begin
   case genlock_mode.SYNC_STD is
      when vidStd_SD_525 =>
         return_genlock_settings.h_cnt_rst :=vidStd_525_H_cnt ;
         return_genlock_settings.v_cnt_rst :=vidStd_525_V_cnt ;
         case genlock_mode.OUTPUT_VID_STD is
            when vidStd_1080i_29|vidStd_1080p_29|vidStd_720p_59|vidStd_SD_525|vidStd_1080p_59|vidStd_1080p_DL_59|vidStd_1035i_29  =>
               return_genlock_settings.unmatched_stdN        :=  '1';
            when others =>      
               return_genlock_settings.unmatched_stdN        :=  '0';
         end case;
         
      when vidStd_SD_625 =>
         return_genlock_settings.h_cnt_rst :=vidStd_625_H_cnt ;
         return_genlock_settings.v_cnt_rst :=vidStd_625_V_cnt ;
         case genlock_mode.OUTPUT_VID_STD is
            when vidStd_1080i_25|vidStd_1080i_25_295M|vidStd_1080p_25|vidStd_720p_50|vidStd_SD_625|vidStd_1080p_50|vidStd_1080p_DL_50 =>
               return_genlock_settings.unmatched_stdN        :=  '1';
            when others =>      
               return_genlock_settings.unmatched_stdN        :=  '0';
         end case;
         
      when vidStd_720p_60 =>
         return_genlock_settings.h_cnt_rst :=vidStd_720p_60_H_cnt ;
         return_genlock_settings.v_cnt_rst :=vidStd_720p_v_cnt ;
         case genlock_mode.OUTPUT_VID_STD is
            when vidStd_720p_60|vidStd_1080p_60 =>
               return_genlock_settings.unmatched_stdN        :=  '1';
            when others =>      
               return_genlock_settings.unmatched_stdN        :=  '0';
         end case;
         
      when vidStd_720p_59 =>
         return_genlock_settings.h_cnt_rst :=vidStd_720p_59_H_cnt;
         return_genlock_settings.v_cnt_rst :=vidStd_720p_v_cnt ;
          case genlock_mode.OUTPUT_VID_STD is
            when vidStd_720p_59|vidStd_1080p_59|vidStd_1080p_DL_59 =>
               return_genlock_settings.unmatched_stdN        :=  '1';
            when others =>      
               return_genlock_settings.unmatched_stdN        :=  '0';
         end case;
         
      when vidStd_720p_50 =>
         return_genlock_settings.h_cnt_rst :=vidStd_720p_50_H_cnt ;
         return_genlock_settings.v_cnt_rst :=vidStd_720p_v_cnt ;
         case genlock_mode.OUTPUT_VID_STD is
            when vidStd_720p_50|vidStd_1080p_50|vidStd_1080p_DL_50 =>
               return_genlock_settings.unmatched_stdN        :=  '1';
            when others =>      
               return_genlock_settings.unmatched_stdN        :=  '0';
         end case;
         
      when vidStd_720p_30 =>
         return_genlock_settings.h_cnt_rst :=vidStd_720p_30_H_cnt ;
         return_genlock_settings.v_cnt_rst :=vidStd_720p_v_cnt ;
         case genlock_mode.OUTPUT_VID_STD is
            when vidStd_1080i_30|vidStd_1080p_30|vidStd_720p_30|vidStd_720p_60|vidStd_1080p_60|vidStd_1080p_DL_60|vidStd_1035i_30 =>
               return_genlock_settings.unmatched_stdN        :=  '1';
            when others =>      
               return_genlock_settings.unmatched_stdN        :=  '0';
         end case;
         
      when vidStd_720p_29 =>
         return_genlock_settings.v_cnt_rst :=vidStd_720p_v_cnt ;
         return_genlock_settings.h_cnt_rst :=vidStd_720p_29_H_cnt ;
         case genlock_mode.OUTPUT_VID_STD is
            when vidStd_1080i_29|vidStd_1080p_29|vidStd_720p_29|vidStd_720p_59|vidStd_SD_525|vidStd_1080p_59|vidStd_1080p_DL_59|vidStd_1035i_29 =>
               return_genlock_settings.unmatched_stdN        :=  '1';
            when others =>      
               return_genlock_settings.unmatched_stdN        :=  '0';
         end case;

      when vidStd_720p_25 =>
         return_genlock_settings.v_cnt_rst :=vidStd_720p_v_cnt ;
         return_genlock_settings.h_cnt_rst :=vidStd_720p_25_H_cnt ;
         case genlock_mode.OUTPUT_VID_STD is
            when vidStd_1080i_25|vidStd_1080i_25_295M|vidStd_1080p_25|vidStd_720p_25|vidStd_720p_50|vidStd_SD_625|vidStd_1080p_50|vidStd_1080p_DL_50 =>
               return_genlock_settings.unmatched_stdN        :=  '1';
            when others =>      
               return_genlock_settings.unmatched_stdN        :=  '0';
         end case;      
         
      when vidStd_720p_24 =>
         return_genlock_settings.h_cnt_rst :=vidStd_720p_24_H_cnt ;
         return_genlock_settings.v_cnt_rst :=vidStd_720p_v_cnt ;
         case genlock_mode.OUTPUT_VID_STD is
            when vidStd_1080p_24|vidStd_1080psf_24|vidStd_720p_24 =>
               return_genlock_settings.unmatched_stdN        :=  '1';
            when others =>      
               return_genlock_settings.unmatched_stdN        :=  '0';
         end case;  
         
      when vidStd_720p_23 =>
         return_genlock_settings.h_cnt_rst :=vidStd_720p_23_H_cnt ;
         return_genlock_settings.v_cnt_rst :=vidStd_720p_v_cnt ;
         case genlock_mode.OUTPUT_VID_STD is
            when vidStd_1080p_23|vidStd_1080psf_23|vidStd_720p_23 =>
               return_genlock_settings.unmatched_stdN        :=  '1';
            when others =>      
               return_genlock_settings.unmatched_stdN        :=  '0';
         end case;   
         
      when vidStd_1080p_60 =>
         return_genlock_settings.h_cnt_rst :=vidStd_1080p_60_H_cnt ;
         return_genlock_settings.v_cnt_rst :=vidStd_1080pi_v_cnt ;
         case genlock_mode.OUTPUT_VID_STD is
            when vidStd_720p_60|vidStd_1080p_60|vidStd_1080p_DL_60 =>
               return_genlock_settings.unmatched_stdN        :=  '1';
            when others =>      
               return_genlock_settings.unmatched_stdN        :=  '0';
         end case;
         
      when vidStd_1080p_59 =>
         return_genlock_settings.v_cnt_rst :=vidStd_1080pi_v_cnt ;
         return_genlock_settings.h_cnt_rst :=vidStd_1080p_59_H_cnt;
         case genlock_mode.OUTPUT_VID_STD is
            when vidStd_720p_59|vidStd_1080p_59|vidStd_1080p_DL_59 =>
               return_genlock_settings.unmatched_stdN        :=  '1';
            when others =>      
               return_genlock_settings.unmatched_stdN        :=  '0';
         end case;
         
      when vidStd_1080p_50 =>
         return_genlock_settings.h_cnt_rst :=vidStd_1080p_50_H_cnt ;
         return_genlock_settings.v_cnt_rst :=vidStd_1080pi_v_cnt ;
         case genlock_mode.OUTPUT_VID_STD is
            when vidStd_720p_50|vidStd_1080p_50|vidStd_1080p_DL_50 =>
               return_genlock_settings.unmatched_stdN        :=  '1';
            when others =>      
               return_genlock_settings.unmatched_stdN        :=  '0';
         end case;   
                       
      when vidStd_1080i_30|vidStd_1080p_30 =>
         return_genlock_settings.h_cnt_rst :=vidStd_1080pi_30_H_cnt ;
         return_genlock_settings.v_cnt_rst :=vidStd_1080pi_v_cnt ;
         case genlock_mode.OUTPUT_VID_STD is
            when vidStd_1080i_30|vidStd_1080p_30|vidStd_720p_30|vidStd_720p_60|vidStd_1080p_60|vidStd_1080p_DL_60|vidStd_1035i_30 =>
               return_genlock_settings.unmatched_stdN        :=  '1';
            when others =>      
               return_genlock_settings.unmatched_stdN        :=  '0';
         end case;
         
      when vidStd_1080i_29|vidStd_1080p_29 =>
         return_genlock_settings.v_cnt_rst :=vidStd_1080pi_v_cnt ;
         return_genlock_settings.h_cnt_rst :=vidStd_1080pi_29_H_cnt ;
         case genlock_mode.OUTPUT_VID_STD is
            when vidStd_1080i_29|vidStd_1080p_29|vidStd_720p_29|vidStd_720p_59|vidStd_SD_525|vidStd_1080p_59|vidStd_1035i_29 =>
               return_genlock_settings.unmatched_stdN        :=  '1';
            when others =>      
               return_genlock_settings.unmatched_stdN        :=  '0';
         end case;
         
      when vidStd_1080i_25|vidStd_1080p_25 =>
         return_genlock_settings.h_cnt_rst :=vidStd_1080pi_25_H_cnt ;
         return_genlock_settings.v_cnt_rst :=vidStd_1080pi_v_cnt ;
         case genlock_mode.OUTPUT_VID_STD is
            when vidStd_1080i_25|vidStd_1080i_25_295M|vidStd_1080p_25|vidStd_720p_25|vidStd_720p_50|vidStd_SD_625|vidStd_1080p_50|vidStd_1080p_DL_50 =>
               return_genlock_settings.unmatched_stdN        :=  '1';
            when others =>      
               return_genlock_settings.unmatched_stdN        :=  '0';
         end case;
         
      when vidStd_1080p_24|vidStd_1080psf_24 =>
         return_genlock_settings.h_cnt_rst :=vidStd_1080p_24_H_cnt ;
         return_genlock_settings.v_cnt_rst :=vidStd_1080pi_v_cnt ;
         case genlock_mode.OUTPUT_VID_STD is
            when vidStd_1080p_24|vidStd_1080psf_24|vidStd_720p_24 =>
               return_genlock_settings.unmatched_stdN        :=  '1';
            when others =>      
               return_genlock_settings.unmatched_stdN        :=  '0';
         end case;
         
      when vidStd_1080p_23|vidStd_1080psf_23 =>
         return_genlock_settings.h_cnt_rst :=vidStd_1080p_23_H_cnt ;
         return_genlock_settings.v_cnt_rst :=vidStd_1080pi_v_cnt ;
         case genlock_mode.OUTPUT_VID_STD is
            when vidStd_1080p_23|vidStd_1080psf_23|vidStd_720p_23 =>
               return_genlock_settings.unmatched_stdN        :=  '1';
            when others =>      
               return_genlock_settings.unmatched_stdN        :=  '0';
         end case;
         
      when others =>
         return_genlock_settings.h_cnt_rst             := (others=> '0');
         return_genlock_settings.v_cnt_rst             := (others=> '0');
         return_genlock_settings.unmatched_stdN        :=  '0';
      end case;

      case genlock_mode.SYNC_STD is
        when vidStd_720p_23 =>
            return_genlock_settings.one_of_two_count := TRUE;
        when others =>
            return_genlock_settings.one_of_two_count := FALSE;
      end case;

      case genlock_mode.SYNC_STD is
        when vidStd_720p_29 =>
            return_genlock_settings.one_of_five_count := TRUE;
        when others =>
            return_genlock_settings.one_of_five_count := FALSE;
      end case;

      case genlock_mode.SYNC_STD is
        when vidStd_1080p_59 =>
            return_genlock_settings.two_of_five_count := TRUE;
        when others =>
            return_genlock_settings.two_of_five_count := FALSE;
      end case;

      case genlock_mode.SYNC_STD is
        when vidStd_720p_59 =>
            return_genlock_settings.three_of_five_count := TRUE;
        when others =>
            return_genlock_settings.three_of_five_count := FALSE;
      end case;

      case genlock_mode.SYNC_STD is
         when vidStd_1080i_29|vidStd_1080p_29 =>
            return_genlock_settings.four_of_five_count := TRUE;
         when others =>
            return_genlock_settings.four_of_five_count := FALSE;
      end case;

      case genlock_mode.SYNC_STD is
         when vidStd_SD_525 =>
            return_genlock_settings.h_cnt_diglinestart := vidStd_525_diglinestart;
            return_genlock_settings.v_cnt_digfrmstart := vidStd_525_digframestart;
            
         when vidStd_SD_625 =>
            return_genlock_settings.h_cnt_diglinestart := vidStd_625_diglinestart;
            return_genlock_settings.v_cnt_digfrmstart := vidStd_625_digframestart;
            
         when vidStd_720p_60 =>
            return_genlock_settings.h_cnt_diglinestart := vidStd_720p_60_diglinestart;
            return_genlock_settings.v_cnt_digfrmstart := vidStd_720p_60_digframestart;
            
         when vidStd_720p_59 =>
            return_genlock_settings.h_cnt_diglinestart := vidStd_720p_59_diglinestart;
            return_genlock_settings.v_cnt_digfrmstart := vidStd_720p_59_digframestart;
             
         when vidStd_720p_50 =>
            return_genlock_settings.h_cnt_diglinestart := vidStd_720p_50_diglinestart;
            return_genlock_settings.v_cnt_digfrmstart := vidStd_720p_50_digframestart;
            
         when vidStd_720p_30 =>
            return_genlock_settings.h_cnt_diglinestart := vidStd_720p_30_diglinestart;
            return_genlock_settings.v_cnt_digfrmstart := vidStd_720p_30_digframestart;
            
         when vidStd_720p_29 =>
            return_genlock_settings.h_cnt_diglinestart:= vidStd_720p_29_diglinestart;
            return_genlock_settings.v_cnt_digfrmstart := vidStd_720p_29_digframestart;
            
         when vidStd_720p_25 =>
            return_genlock_settings.h_cnt_diglinestart := vidStd_720p_25_diglinestart;
            return_genlock_settings.v_cnt_digfrmstart := vidStd_720p_25_digframestart;   
            
         when vidStd_720p_24 =>
            return_genlock_settings.h_cnt_diglinestart := vidStd_720p_24_diglinestart;
            return_genlock_settings.v_cnt_digfrmstart := vidStd_720p_24_digframestart;
            
         when vidStd_720p_23 =>
            return_genlock_settings.h_cnt_diglinestart := vidStd_720p_23_diglinestart;
            return_genlock_settings.v_cnt_digfrmstart := vidStd_720p_23_digframestart;
             
         when vidStd_1080p_60 =>
            return_genlock_settings.h_cnt_diglinestart := vidStd_1080p_60_diglinestart;
            return_genlock_settings.v_cnt_digfrmstart := vidStd_1080p_60_digframestart;
            
         when vidStd_1080p_59 =>
            return_genlock_settings.h_cnt_diglinestart := vidStd_1080p_59_diglinestart;
            return_genlock_settings.v_cnt_digfrmstart := vidStd_1080p_59_digframestart;
            
         when vidStd_1080p_50 =>
            return_genlock_settings.h_cnt_diglinestart := vidStd_1080p_50_diglinestart;
            return_genlock_settings.v_cnt_digfrmstart := vidStd_1080p_50_digframestart;  
            
         when vidStd_1080i_30 =>
            return_genlock_settings.h_cnt_diglinestart := vidStd_1080i_30_diglinestart;
            return_genlock_settings.v_cnt_digfrmstart := vidStd_1080i_30_digframestart;
            
         when vidStd_1080p_30 =>
            return_genlock_settings.h_cnt_diglinestart := vidStd_1080p_30_diglinestart;
            return_genlock_settings.v_cnt_digfrmstart := vidStd_1080p_30_digframestart;
            
         when vidStd_1080i_29 =>
            return_genlock_settings.h_cnt_diglinestart := vidStd_1080i_29_diglinestart;
            return_genlock_settings.v_cnt_digfrmstart := vidStd_1080i_29_digframestart;
            
         when vidStd_1080p_29 =>
            return_genlock_settings.h_cnt_diglinestart := vidStd_1080p_29_diglinestart;
            return_genlock_settings.v_cnt_digfrmstart := vidStd_1080p_29_digframestart;
            
         when vidStd_1080i_25 =>
            return_genlock_settings.h_cnt_diglinestart := vidStd_1080i_25_diglinestart;
            return_genlock_settings.v_cnt_digfrmstart := vidStd_1080i_25_digframestart;
            
         when vidStd_1080p_25 =>
            return_genlock_settings.h_cnt_diglinestart := vidStd_1080p_25_diglinestart;
            return_genlock_settings.v_cnt_digfrmstart := vidStd_1080p_25_digframestart;
            
         when vidStd_1080psf_24 =>
            return_genlock_settings.h_cnt_diglinestart := vidStd_1080psf_24_diglinestart;
            return_genlock_settings.v_cnt_digfrmstart := vidStd_1080psf_24_digframestart;
            
         when vidStd_1080p_24 =>
            return_genlock_settings.h_cnt_diglinestart := vidStd_1080p_24_diglinestart;
            return_genlock_settings.v_cnt_digfrmstart := vidStd_1080p_24_digframestart;
            
         when vidStd_1080psf_23 =>
            return_genlock_settings.h_cnt_diglinestart := vidStd_1080psf_23_diglinestart;
            return_genlock_settings.v_cnt_digfrmstart := vidStd_1080psf_23_digframestart;
            
         when vidStd_1080p_23 =>
            return_genlock_settings.h_cnt_diglinestart := vidStd_1080p_23_diglinestart;
            return_genlock_settings.v_cnt_digfrmstart := vidStd_1080p_23_digframestart;
            
         when others =>
         return_genlock_settings.h_cnt_diglinestart :=  (others => '0');
         return_genlock_settings.v_cnt_digfrmstart  :=  (others => '0');
         end case;

      return return_genlock_settings;
   end;
end HD3GsyncLock_pkg;


