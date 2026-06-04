
--*******************************************************************************************************************
--  Description:
--      4-wire PWM smart fan control
--          Control: the PWM cycle should be 25kHz nominal, 21-28kHz is acceptable, duty cycle to control the fan speed
--          Status:  the freqency indicates the fan speed. RPM (rotation per minite) = frequency/2 * 60
--                   Currently, the fan supports 2500-5000 RPM which is mapped to 83-167Hz
--      Note: the fan will still run at the min RPM even the PWM is constant 0
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/01/02  ZK          First draft
--  1.2     2018/01/05  ZK          Modify the design according to the fan's spec
--  1.3		2019/05/29	WYK			Modify the temp mapping,fan speed mapping
--*******************************************************************************************************************

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

entity smart_fan is
port (
    iSYS_RESET      : in    std_logic;                      -- system reset after power up, to start fan check
    iSYS_CLK50M     : in    std_logic;
    iSYS_TIMER_1US  : in    std_logic;
    iSYS_TIMER_1MS  : in    std_logic;
    iSYS_TIMER_1S   : in    std_logic;
    iTEMP_STATUS    : in    std_logic_vector(2 downto 0);  -- device temperature status, "000":cool;"001":level1;"010":level2;"011":level3;"100":level4;"101":over;
    iFAN_RUN_MODE   : in    std_logic_vector(2 downto 0);  --"000":auto;  "001":1도;	"010":2도;	"011":3도;	"100":4도;	"101":disabled;
    oFAN_RPM_STATUS : out   std_logic_vector(3 downto 0);  -- fan rpm status (rpm = 60*1000/reg/2)
    iFAN_PWM_STATUS : in    std_logic;                      -- fan speed status from fan pin
    oFAN_PWM_CTRL   : out   std_logic                       -- fan speed control to fan pin
);
end smart_fan;

architecture RTL of smart_fan is

    signal timer_25khz_cnt  : std_logic_vector(5 downto 0);
    signal timer_25khz      : std_logic;
    
    signal fan_speed        : std_logic_vector(2 downto 0);
    signal pwm_high_duty    : std_logic_vector(10 downto 0);
    signal pwm_cnt          : std_logic_vector(10 downto 0);
    signal fan_pwm_ctrl     : std_logic;
    
    signal fan_pwm_status   : std_logic;
    signal fan_pwm_sts_d1   : std_logic;
    signal fan_pwm_sts_d2   : std_logic;
    signal fan_pwm_sts_up   : std_logic;
    signal rpm_sts_cnt      : std_logic_vector(4 downto 0);
    signal rpm_sts_cnt_q    : std_logic_vector(3 downto 0);
 
begin

    --------------------------------------------------
    -- fan speed control
    --------------------------------------------------    
    -- 25KHz Timer
    process(iSYS_CLK50M)
    begin
        if (iSYS_CLK50M'event and iSYS_CLK50M='1') then
            if (iSYS_TIMER_1US='1') then
                if (timer_25khz_cnt=conv_std_logic_vector(40-1,6)) then
                    timer_25khz_cnt <= (others=>'0');
                    timer_25khz     <= '1';
                else
                    timer_25khz_cnt <= timer_25khz_cnt + '1';
                    timer_25khz     <= '0';
                end if;
            else
                timer_25khz     <= '0';
            end if;
        end if;
    end process;
    
    -- fan speed control
    fan_speed   <= "000" when iFAN_RUN_MODE="101" else 	-- disabled
                   "001" when iFAN_RUN_MODE="001" else  	-- 1도
                   "010" when iFAN_RUN_MODE="010" else   	-- 2도
                   "011" when iFAN_RUN_MODE="011" else  	-- 3도
                   "100" when iFAN_RUN_MODE="100" else   	-- 4도                     
                   "000" when iTEMP_STATUS="000" else      -- disabled when cool
                   "001" when iTEMP_STATUS="001" else		-- 1도 when level1
                   "010" when iTEMP_STATUS="010" else		-- 2도 when level2
                   "011" when iTEMP_STATUS="011" else		-- 3도 when level3
                   "100"; 									-- 4도 

    pwm_high_duty   <= conv_std_logic_vector(0,11)    	when fan_speed="000" else  -- top value is 50M/25K=2000
                       conv_std_logic_vector(1000,11)  	when fan_speed="001" else  -- 50%  	-- 2500 RPM
                       conv_std_logic_vector(1400,11) 	when fan_speed="010" else  -- 65%  	-- 3500 RPM
                       conv_std_logic_vector(1700,11)  	when fan_speed="011" else  -- 85% 	-- 4250 RPM                     
                       conv_std_logic_vector(1900,11);                           		-- 100% -- 4750 RPM
                             
    -- pwm control
    process(iSYS_CLK50M)
    begin
        if (iSYS_CLK50M'event and iSYS_CLK50M='1') then
            if (timer_25khz='1') then
                pwm_cnt <= (others=>'0');
            else
                pwm_cnt <= pwm_cnt + '1';
            end if;
        end if;
    end process;
                
    process(iSYS_CLK50M)
    begin
        if (iSYS_CLK50M'event and iSYS_CLK50M='1') then
            if (timer_25khz='1') then
                if (fan_speed="00") then
                    fan_pwm_ctrl<= '0';
                else
                    fan_pwm_ctrl<= '1';
                end if;
            elsif (pwm_cnt=pwm_high_duty) then
                fan_pwm_ctrl<= '0';
            end if;
        end if;
    end process;
    oFAN_PWM_CTRL   <= fan_pwm_ctrl;
    
    --------------------------------------------------
    -- fan status detection
    --------------------------------------------------
    -- fan speed detection
    process(iSYS_CLK50M)
    begin
        if (iSYS_CLK50M'event and iSYS_CLK50M='1') then
            fan_pwm_status  <= iFAN_PWM_STATUS;    
            fan_pwm_sts_d1  <= fan_pwm_status;
            fan_pwm_sts_d2  <= fan_pwm_sts_d1;
            fan_pwm_sts_up  <= fan_pwm_sts_d1 and (not fan_pwm_sts_d2);
        end if;
    end process;

    process(iSYS_CLK50M)
    begin
        if (iSYS_CLK50M'event and iSYS_CLK50M='1') then
            if (iSYS_RESET='1') then
                rpm_sts_cnt     <= (others=>'1');
                rpm_sts_cnt_q   <= (others=>'1');
            elsif (fan_pwm_sts_up='1') then
                rpm_sts_cnt     <= (others=>'0');
                rpm_sts_cnt_q   <= rpm_sts_cnt(3 downto 0);
            elsif (iSYS_TIMER_1MS='1' and rpm_sts_cnt(4)='0') then  -- couter up-to 16, 62Hz
                rpm_sts_cnt     <= rpm_sts_cnt + '1';
            end if;
        end if;
    end process;
    oFAN_RPM_STATUS <= rpm_sts_cnt_q when rpm_sts_cnt(4)='0' else (others=>'1');
                   
end RTL;
