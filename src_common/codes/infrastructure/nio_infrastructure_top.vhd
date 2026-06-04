
--*******************************************************************************************************************
--  Description:
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/12/07  ZK          First draft
--  1.2     2017/12/19  ZK          Support four thresholds reporting for temperature status
--  1.3     2018/01/03  ZK          Add fan control module
--  1.4     2018/01/05  ZK          Update the fan's interface
--  1.5		2019/05/29	WYK			Modify the temp mapping,fan speed mapping
--  1.6		2019/09/30	WYK			Add the signal dna
--*******************************************************************************************************************

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

entity nio_infrastructure_top is
port (
    iSYS_RESET          : in    std_logic;
    iSYS_CLK50M         : in    std_logic;
    iSYS_TIMER_1US      : in    std_logic;
    iSYS_TIMER_1MS      : in    std_logic;
    iSYS_TIMER_1S       : in    std_logic;
    -- Temperature
    oTEMP_ADC_CODE      : out   std_logic_vector(9 downto 0);
    oTEMP_STATUS        : out   std_logic_vector(2 downto 0);	  --"000":cool;"001":level1;"010":level2;"011":level3;"100":level4;"101":over;
    -- Fan
    iFAN_RUN_MODE       : in    std_logic_vector(2 downto 0);   --"000":auto;  "001":1도;	"010":2도;	"011":3도;	"100":4도;	"101":disabled;
    oFAN_RPM_STATUS     : out   std_logic_vector(3 downto 0);   -- fan rpm status (rpm = 60*1000/reg/2)
    iFAN_PWM_STATUS     : in    std_logic;                       -- fan speed status from fan pin
    oFAN_PWM_CTRL       : out   std_logic;                       -- fan speed control to fan pin
    -- Authorization
    oDNA_DATA           : out   std_logic_vector(95 downto 0);
    oDNA_VALID          : out   std_logic;    
    -- Debugs
    iDEBUG_IN           : in    std_logic_vector(31 downto 0);
    oDEBUG_OUT          : out   std_logic_vector(31 downto 0)
);
end nio_infrastructure_top;

architecture RTL of nio_infrastructure_top is
 	
 	--"000":cool;"001":level1;"010":level2;"011":level3;"100":level4;"101":over;
    signal temperature_status   : std_logic_vector(2 downto 0);
    
begin
  
    device_temperature_inst: entity work.device_temperature
    port map(
        iSYS_RESET          => iSYS_RESET,
        iSYS_CLK50M         => iSYS_CLK50M,
        iSYS_TIMER_1MS      => iSYS_TIMER_1MS,
        iSYS_TIMER_1S       => iSYS_TIMER_1S,
        -- Temperature
        oTEMP_ADC_CODE      => oTEMP_ADC_CODE,
        oTEMP_STATUS        => temperature_status
    );
    oTEMP_STATUS    <= temperature_status;
    
    smart_fan_inst:entity work.smart_fan
    port map(
        iSYS_RESET      => iSYS_RESET,          -- system reset after power up, to start fan check
        iSYS_CLK50M     => iSYS_CLK50M,
        iSYS_TIMER_1US  => iSYS_TIMER_1US,
        iSYS_TIMER_1MS  => iSYS_TIMER_1MS,
        iSYS_TIMER_1S   => iSYS_TIMER_1S,
        iTEMP_STATUS    => temperature_status,  -- device temperature status, "000":cool;"001":level1;"010":level2;"011":level3;"100":level4;"101":over;
        iFAN_RUN_MODE   => iFAN_RUN_MODE,       --"000":auto;  "001":1도;	"010":2도;	"011":3도;	"100":4도;	"101":disabled;
        oFAN_RPM_STATUS => oFAN_RPM_STATUS,     -- fan rpm status (rpm = 60*1000/reg/2)
        iFAN_PWM_STATUS => iFAN_PWM_STATUS,     -- fan speed status from fan pin
        oFAN_PWM_CTRL   => oFAN_PWM_CTRL        -- fan speed control to fan pin
    );

    get_dna_inst: entity work.get_dna
    port map(
        reset_n             => not iSYS_RESET,
        clk                 => iSYS_CLK50M,
        
        dna_data            => oDNA_DATA,
        scrambled_dna       => open,
        scrambled_dna_vld   => oDNA_VALID
    );

end RTL;
