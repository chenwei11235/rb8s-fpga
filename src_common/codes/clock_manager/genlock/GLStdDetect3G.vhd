--*******************************************************************************************************************
--  Description:
--      Genlock reference design package for locking to reference analog bi- or tri-level sync. 
--      Designed to be used with Intersil EL4511 or National LMH1981 sync slicer ICs. 
--      Requires connectivity to iHSYNC,iVSYNC signals from the slicer. 
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     201x/xx/xx  ZK          First draft
--  1.2     2019/01/24  ZK          Add fast loss of sync detection
--*******************************************************************************************************************

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;

library work;
use work.HD3GsyncLock_pkg.all;
use work.smpteHD3g_pkg.all;

entity GLStdDetect3G is port(
   iCLK27M        :  in std_logic;
   iHSYNC         :  in std_logic;
   iVSYNC         :  in std_logic;
   oSYNC_PRES     :  out std_logic;   
   oGL_STD        :  out std_logic_vector(7 downto 0)
   );
end GLStdDetect3G;

architecture RTL of GLStdDetect3G   is

   
   signal lineCount      :  std_logic_vector(13 downto 0):= (others=>'0');
   signal fieldCount     :  std_logic_vector(3 downto 0):= (others=>'0');
   signal numOfLines     :  std_logic_vector(13 downto 0):= (others=>'0');
   signal numOfFields    :  std_logic_vector(3 downto 0):= (others=>'0');
   signal CounterReset   :  std_logic:= '0';
   signal hSync          :  std_logic:= '0';
   signal hSync_1d       :  std_logic:= '0';
   signal hSync_fall     :  std_logic:= '0';
   signal vSync          :  std_logic:= '0';
   signal vSync_1d       :  std_logic:= '0';
   signal vSync_fall     :  std_logic:= '0';
   signal lineRateCheck  :  std_logic_vector(4 downto 0):= (others=>'0');
   signal timeOut_count  :  std_logic_vector(23 downto 0):= (others=>'0');
   signal timeOut        :  std_logic:= '0';
   signal std_detection  :  std_logic:= '0';
   signal StdDetect      :  std_logic_vector(7 downto 0):= (others=>'0');
   signal genlock_std_det_count: tGENLOCK_STD_DETECTION_INPUT_RECORD;
   
   signal hsync_cnt     : std_logic_vector(10 downto 0);
   signal hsync_cnt_q1  : std_logic_vector(10 downto 0);
   signal hsync_cnt_q2  : std_logic_vector(10 downto 0);
   signal hsync_loss    : std_logic;
   signal sync_loss_cnt : std_logic_vector(1 downto 0);
   signal sync_fast_loss: std_logic;
   
begin

-- Inputs
   latchInputs: process (iCLK27M)
      begin
        if rising_edge(iCLK27M) then
            hSync <= iHSYNC;
            vSync <= iVSYNC;
            hSync_1d <= hSync;
            vSync_1d <= vSync;
         end if;
      end process latchInputs;
   hSync_fall <= hSync_1d and not(hSync);   
   vSync_fall <= vSync_1d and not(vSync);   
      
-- generate timeOut signal every 208ms
    timeOut <= '1' when (timeOut_count = x"55B17F") else '0';
    
   counter: process (iCLK27M)
      begin
         if rising_edge(iCLK27M) then
            if (timeOut = '1') then
               timeOut_count <= (others => '0');
            else
               timeOut_count <= timeOut_count+1;
            end if;
         end if;
      end process counter;
            
   LineCounter: process (iCLK27M)
      begin
         if rising_edge(iCLK27M) then
            if (timeOut = '1')  then
               lineCount <= (others => '0');
            elsif (hSync_fall = '1') then
               lineCount <= lineCount+1;
            end if;
         end if;
      end process LineCounter;

   FieldCounter: process (iCLK27M)
      begin
         if rising_edge(iCLK27M) then
            if (timeOut = '1')  then
               fieldCount <= (others => '0');
            elsif (vSync_fall = '1') then
               fieldCount <= fieldCount+1;
            end if;
         end if;
      end process FieldCounter;
   
   captureCounts: process (iCLK27M)
      begin
         if rising_edge(iCLK27M) then
            if (timeOut = '1') then
               numOfLines <= lineCount;
               numOfFields <= fieldCount;
            end if;
         end if;
      end process captureCounts;

   genlock_std_det_count.numOfLines <= numOfLines;
   genlock_std_det_count.numOfFields <= numOfFields;

-- Return calculated standard
    StdDetection: process (iCLK27M)
      begin
         if rising_edge(iCLK27M) then
            std_detection <= timeOut;
            if (std_detection = '1') then
               stdDetect <= get_genlock_standard(genlock_std_det_count);
            end if;
         end if;
      end process StdDetection;
      
oGL_STD <= stdDetect; 

-- Fast loss of sync detection
    process(iCLK27M)
    begin
        if (iCLK27M'event and iCLK27M='1') then
            if (hSync_fall='1') then
                hsync_cnt   <= (others=>'0');
                hsync_cnt_q1<= hsync_cnt;
                hsync_cnt_q2<= hsync_cnt_q1;
            else
                hsync_cnt   <= hsync_cnt + '1';
            end if;
        end if;
    end process;
    
    process(iCLK27M)
    begin
        if (iCLK27M'event and iCLK27M='1') then
            if (hsync_cnt_q1=hsync_cnt_q2 or hsync_cnt_q1=(hsync_cnt_q2+'1') or hsync_cnt_q1=(hsync_cnt_q2-'1') or hsync_cnt_q1=(hsync_cnt_q2+"10") or hsync_cnt_q1=(hsync_cnt_q2-"10")) then
                hsync_loss  <= '0';
            else
                hsync_loss  <= '1';
            end if;
        end if;
    end process;
    
    process(iCLK27M)
    begin
        if (iCLK27M'event and iCLK27M='1') then
            if (hsync_loss='1') then
                sync_loss_cnt   <= "00";
            elsif (timeOut='1' and sync_loss_cnt/="11") then
                sync_loss_cnt   <= sync_loss_cnt + '1';
            end if;
        end if;
    end process;
    sync_fast_loss  <= '1' when sync_loss_cnt/="11" else '0';
        
-- Report oSYNC_PRES if the standard is not unknown
   Reference_Present: process (iCLK27M)
      begin
         if rising_edge(iCLK27M) then
            if sync_fast_loss='1' or stdDetect = vidStd_unknown then
               oSYNC_PRES <= '0'; 
            else      
               oSYNC_PRES <= '1'; 
            end if;
         end if;
    end process;  
end RTL;
