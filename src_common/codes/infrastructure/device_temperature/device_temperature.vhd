
--*******************************************************************************************************************
--  Description:
--      Temperature(C)= ADC_code * 501.3743 / 1024 - 273.6777
--      Refer to UG580 Equation 2-7.
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/12/07  ZK          First draft
--  1.2     2017/12/16  ZK          Create new SYS_MON_TOP module
--  1.3     2017/12/19  ZK          Support four thresholds reporting for temperature status
--  1.4 	2019/05/29	WYK			Modify the temp mapping,fan speed mapping
--*******************************************************************************************************************

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

entity device_temperature is
port (
    iSYS_RESET          : in    std_logic;
    iSYS_CLK50M         : in    std_logic;
    iSYS_TIMER_1MS      : in    std_logic;
    iSYS_TIMER_1S       : in    std_logic;
    -- Temperature
    oTEMP_ADC_CODE      : out   std_logic_vector(9 downto 0);
    oTEMP_STATUS        : out   std_logic_vector(2 downto 0)	--"000":cool;"001":level1;"010":level2;"011":level3;"100":level4;"101":over;
);
end device_temperature;

architecture RTL of device_temperature is
 
    signal temp_adc_code        : std_logic_vector(9 downto 0);
    signal temp_threshold_0     : std_logic_vector(9 downto 0);
    signal temp_threshold_1     : std_logic_vector(9 downto 0);
    signal temp_threshold_2     : std_logic_vector(9 downto 0);
    signal temp_threshold_3     : std_logic_vector(9 downto 0);
    signal temp_threshold_4     : std_logic_vector(9 downto 0);
    signal temp_flt_wnd_top     : std_logic_vector(3 downto 0);
    signal temp_flt_wnd_half    : std_logic_vector(3 downto 0);
    
    type tTEMP_STATE is (TEMP_COOL,TEMP_LEVEL1,TEMP_LEVEL2,TEMP_LEVEL3,TEMP_LEVEL4,TEMP_OVER);
    signal temp_state           : tTEMP_STATE;
    signal temp_state_cnt       : std_logic_vector(3 downto 0);
    signal temp_status          : std_logic_vector(2 downto 0);
    
--    attribute mark_debug        : string;
--    attribute mark_debug of temp_adc_code   : signal is "true";
--    attribute mark_debug of temp_state      : signal is "true";
--    attribute mark_debug of temp_state_cnt  : signal is "true";
--    attribute mark_debug of temp_status     : signal is "true"; 
      
begin
    
    -- device_temp is accurated based on 0.03125C£¨b[11:5] for integer; b[4:0] for fractions£©
    system_management_inst: entity work.SYS_MON_TOP
    port map(
    -- System
        iRST            => iSYS_RESET,
        iCLK            => iSYS_CLK50M,

        -- Monitor data outputs
        oMON_TEMP       => temp_adc_code,
        oMON_VCCINT     => open,
        oMON_VCCAUX     => open,
        oMON_VREF_P     => open,
        oMON_MAX_TEMP   => open
    );
    oTEMP_ADC_CODE      <= temp_adc_code;

    -- 40C below, cool condition, could shut down fan
    -- 40C ~ 50C, temp_level1£¬
    -- 50C ~ 60C, temp_level2
    -- 60C ~ 65C, temp_level3
    -- 65C ~ 90C, temp_level4
    -- 90C above, alert and shut down FPGA
    -- Temperature(C)= ADC_code * 501.3743 / 1024 - 273.6777    
	temp_threshold_0    <= conv_std_logic_vector(641,10);		--40C 
	temp_threshold_1    <= conv_std_logic_vector(661,10);		--50C 
	temp_threshold_2    <= conv_std_logic_vector(681,10);		--60C 
	temp_threshold_3    <= conv_std_logic_vector(692,10);		--65C 
	temp_threshold_4    <= conv_std_logic_vector(743,10);		--90C 
    temp_flt_wnd_top    <= conv_std_logic_vector(10,4);
    temp_flt_wnd_half   <= '0' & temp_flt_wnd_top(3 downto 1);
    
    process(iSYS_CLK50M)
    begin
        if (iSYS_CLK50M'event and iSYS_CLK50M='1') then
            if (iSYS_RESET='1') then
                temp_state      <= TEMP_COOL;
                temp_state_cnt  <= temp_flt_wnd_half;
            elsif (iSYS_TIMER_1S='1') then
                case temp_state is
                when TEMP_COOL  =>  
                                    if (temp_adc_code>=temp_threshold_0) then
                                        if (temp_state_cnt=temp_flt_wnd_top) then
                                            temp_state_cnt  <= temp_flt_wnd_half;
                                            temp_state      <= TEMP_LEVEL1;
                                        else
                                            temp_state_cnt  <= temp_state_cnt + '1';
                                        end if;
                                    else
                                        if (temp_state_cnt/="0000") then
                                            temp_state_cnt  <= temp_state_cnt - '1';
                                        end if;
                                    end if;
                when TEMP_LEVEL1  =>  
                                    if (temp_adc_code>=temp_threshold_1) then
                                        if (temp_state_cnt=temp_flt_wnd_top) then
                                            temp_state_cnt  <= temp_flt_wnd_half;
                                            temp_state      <= TEMP_LEVEL2;
                                        else
                                            temp_state_cnt  <= temp_state_cnt + '1';
                                        end if;
                                    elsif (temp_adc_code<=temp_threshold_0) then
                                        if (temp_state_cnt="0000") then
                                            temp_state_cnt  <= temp_flt_wnd_half;
                                            temp_state      <= TEMP_COOL;
                                        else
                                            temp_state_cnt  <= temp_state_cnt - '1';
                                        end if;
                                    else
                                        temp_state_cnt  <= temp_flt_wnd_half;
                                    end if;
                when TEMP_LEVEL2  =>  
									if (temp_adc_code>=temp_threshold_2) then
										if (temp_state_cnt=temp_flt_wnd_top) then
											temp_state_cnt  <= temp_flt_wnd_half;
											temp_state      <= TEMP_LEVEL3;
										else
											temp_state_cnt  <= temp_state_cnt + '1';
										end if;
									elsif (temp_adc_code<=temp_threshold_1) then
										if (temp_state_cnt="0000") then
											temp_state_cnt  <= temp_flt_wnd_half;
											temp_state      <= TEMP_LEVEL1;
										else
											temp_state_cnt  <= temp_state_cnt - '1';
										end if;
									else
										temp_state_cnt  <= temp_flt_wnd_half;
									end if;
                when TEMP_LEVEL3  =>  
									if (temp_adc_code>=temp_threshold_3) then
										if (temp_state_cnt=temp_flt_wnd_top) then
											temp_state_cnt  <= temp_flt_wnd_half;
											temp_state      <= TEMP_LEVEL4;
										else
											temp_state_cnt  <= temp_state_cnt + '1';
										end if;
									elsif (temp_adc_code<=temp_threshold_2) then
										if (temp_state_cnt="0000") then
											temp_state_cnt  <= temp_flt_wnd_half;
											temp_state      <= TEMP_LEVEL2;
										else
											temp_state_cnt  <= temp_state_cnt - '1';
										end if;
									else
										temp_state_cnt  <= temp_flt_wnd_half;
									end if;
                when TEMP_LEVEL4  =>  
									if (temp_adc_code>=temp_threshold_4) then
										if (temp_state_cnt=temp_flt_wnd_top) then
											temp_state_cnt  <= temp_flt_wnd_half;
											temp_state      <= TEMP_OVER;
										else
											temp_state_cnt  <= temp_state_cnt + '1';
										end if;
									elsif (temp_adc_code<=temp_threshold_3) then
										if (temp_state_cnt="0000") then
											temp_state_cnt  <= temp_flt_wnd_half;
											temp_state      <= TEMP_LEVEL3;
										else
											temp_state_cnt  <= temp_state_cnt - '1';
										end if;
									else
										temp_state_cnt  <= temp_flt_wnd_half;
									end if;           
                when TEMP_OVER  =>  -- stay here until the system reset
                                    temp_state  <= TEMP_OVER;
                when others     =>
                end case;
            end if;
        end if;
    end process;
            
    temp_status     <= 	"000"	when temp_state=TEMP_COOL 	else
    					"001"	when temp_state=TEMP_LEVEL1 else
    					"010"	when temp_state=TEMP_LEVEL2 else
    					"011"	when temp_state=TEMP_LEVEL3 else
    					"100"	when temp_state=TEMP_LEVEL4 else
    					"101";
    oTEMP_STATUS    <= temp_status;
    
end RTL;
