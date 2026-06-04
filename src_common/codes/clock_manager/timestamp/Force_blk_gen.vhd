
--*******************************************************************************************************************
--  Description:
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/12/11  ligx          First draft
--  1.2     2019/02/12  ligx        Comment debug signal
--*******************************************************************************************************************

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

Library UNISIM;
use UNISIM.vcomponents.all;


entity Force_blk_gen is
Port ( 
    iSYS_CLK        : in    std_logic;
    
    iFORCE_BLK_EN   : in    std_logic;
    iGLB_TS         : in    std_logic_vector(31 downto 0);      --low 32 bit of global time stamp
    iLTC_PRES       : in    std_logic;
    iLTC_VALID      : in    std_logic;
    iLTC_FRM_NUM    : in    std_logic_vector(5 downto 0); 
    
    oFORCE_BLK      : out   std_logic   
);
end Force_blk_gen;

architecture Behavioral of Force_blk_gen is

    signal  global_ts_l32bit_d1     :   std_logic_vector(31 downto 0);
    signal  global_ts_l32bit_d2     :   std_logic_vector(31 downto 0);
    signal  whole_second            :   std_logic;
    signal  tsg_force_black         :   std_logic;
    
    attribute mark_debug    : string;
--    attribute mark_debug of  whole_second            : signal is "true";
--    attribute mark_debug of  tsg_force_black           : signal is "true";
--    attribute mark_debug of  iFORCE_BLK_EN            : signal is "true";
--    attribute mark_debug of  iLTC_PRES            : signal is "true";
--    attribute mark_debug of  iLTC_FRM_NUM           : signal is "true";
    
begin

--     test ltc and global timestamp synchronize with video
    process(iSYS_CLK)
    begin
        if(iSYS_CLK'event and iSYS_CLK='1') then
            global_ts_l32bit_d1 <= iGLB_TS(31 downto 0);
            global_ts_l32bit_d2 <= global_ts_l32bit_d1;
            
            if(iLTC_PRES = '1') then
                if(iLTC_VALID='1' and iLTC_FRM_NUM="000000") then
                    whole_second <= '1';
                else
                    whole_second <= '0';
                end if;
            else
                if(global_ts_l32bit_d2 = x"00000000") then
                    whole_second <= '1';
                else
                    whole_second <= '0';
                end if;
            end if;   
            tsg_force_black <= whole_second and iFORCE_BLK_EN;
        end if;
    end process;
    oFORCE_BLK  <= tsg_force_black;
    
end Behavioral;
