
--*******************************************************************************************************************
--  Description:
--      Temperature(C)= ADC_code * 501.3743 / 1024 - 273.6777
--      Refer to UG580 Equation 2-7.
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/12/15  ZK          First draft
--  1.2     2018/04/24  ZK          Disable I2C_EN bit in SYSMONE1 for pins I2C_SDA and I2C_SCLK as general purpose IOs
--*******************************************************************************************************************
--
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

Library UNISIM;
use UNISIM.VCOMPONENTS.ALL;

entity SYS_MON_TOP is
port(
    -- System
    iRST            : in    std_logic;
    iCLK            : in    std_logic;

    -- Monitor data outputs
    oMON_TEMP       : out   std_logic_vector(9 downto 0);
    oMON_VCCINT     : out   std_logic_vector(9 downto 0);
    oMON_VCCAUX     : out   std_logic_vector(9 downto 0);
    oMON_VREF_P     : out   std_logic_vector(9 downto 0);
    oMON_MAX_TEMP   : out   std_logic_vector(9 downto 0)
  );
end SYS_MON_TOP;
--
architecture SYS_MON_TOP_arch of SYS_MON_TOP is

    signal sm_addr                : std_logic_vector(7 downto 0);
    signal sm_do_out              : std_logic_vector(15 downto 0);
    signal sm_den_in              : std_logic;
    signal sm_busy_out            : std_logic;
    signal sm_busy_out_1d         : std_logic;
    signal sm_channel_out         : std_logic_vector(5 downto 0);
    signal sm_drdy_out            : std_logic;
    signal sm_eoc_out             : std_logic;
    signal sm_eos_out             : std_logic;

    signal rd_max_temp            : std_logic;

    constant ADDR_STAT_TEMP       : std_logic_vector(7 downto 0) := "00000000";
    constant ADDR_STAT_VCCINT     : std_logic_vector(7 downto 0) := "00000001";
    constant ADDR_STAT_VCCAUX     : std_logic_vector(7 downto 0) := "00000010";
    constant ADDR_STAT_VREFP      : std_logic_vector(7 downto 0) := "00000100";
    constant ADDR_STAT_MAX_TEMP   : std_logic_vector(7 downto 0) := "00100000";

--    attribute mark_debug        : string;
--    attribute mark_debug of sm_addr         : signal is "true";
--    attribute mark_debug of sm_do_out       : signal is "true";
--    attribute mark_debug of sm_den_in       : signal is "true";
--    attribute mark_debug of sm_busy_out     : signal is "true";
--    attribute mark_debug of sm_channel_out  : signal is "true";
--    attribute mark_debug of sm_drdy_out     : signal is "true";
--    attribute mark_debug of sm_eoc_out      : signal is "true";
--    attribute mark_debug of sm_eos_out      : signal is "true";
--    attribute mark_debug of oMON_TEMP       : signal is "true";
    
begin
    
    -- ug580
    -- When not used for I2C, the dual-purpose package pins for I2C_SDA, I2C_SCLK, and
    -- SMBALERT (SYSMONE4 only) can be used as general purpose I/O. The I2C_EN bit (bit 7) of the
    -- control register 43h must be set Low.
    inst_sysmon: SYSMONE1 
    generic map (
        INIT_40=> x"9000",  -- averaging of 16 selected for external channels
        INIT_41=> x"2ef0",  -- Continuous Seq Mode, Disable unused ALMs, Enable calibration
        INIT_42=> x"0400",  -- Set DCLK divides
        INIT_43=> x"2e70",  -- CONFIG3
        INIT_46=> x"0001",  -- CHSEL0 - enable USER0
        INIT_47=> x"0000",  -- SEQAVG0 disabled
        INIT_48=> x"4701",  -- CHSEL1 - enable Temp VCCINT, VCCAUX, VCCBRAM, and calibration
        INIT_49=> x"000f",  -- CHSEL2 - enable aux analog channels 0 - 3
        INIT_4A=> x"0000",  -- SEQAVG1 disabled
        INIT_4B=> x"0000",  -- SEQAVG2 disabled
        INIT_4C=> x"0000",  -- SEQINMODE0
        INIT_4D=> x"0000",  -- SEQINMODE1
        INIT_4E=> x"0000",  -- SEQACQ0
        INIT_4F=> x"0000",  -- SEQACQ1
        INIT_50=> x"B723",  -- Temp upper alarm trigger 85¡ãC for on-chip ref
        INIT_51=> x"5999",  -- Vccint upper alarm limit 1.05V
        INIT_52=> x"A147",  -- Vccaux upper alarm limit 1.89V
        INIT_53=> x"CB93",  -- OT upper alarm limit 125¡ãC - see Thermal Management
        INIT_54=> x"AA5F",  -- Temp lower alarm reset 60¡ãC for on-chip ref
        INIT_55=> x"5111",  -- Vccint lower alarm limit 0.95V
        INIT_56=> x"91Eb",  -- Vccaux lower alarm limit 1.71V
        INIT_57=> x"AF7B",  -- OT lower alarm reset 70¡ãC - see Thermal Management
        INIT_58=> x"5999",  -- VCCBRAM upper alarm limit 1.05V
        INIT_5C=> x"5111",  -- VUSER0 upper alarm limit 1.05V
        INIT_60=> x"5999",  -- VUSER1 upper alarm limit 1.05V
        INIT_61=> x"5999",  -- VUSER2 upper alarm limit 1.05V
        INIT_62=> x"5999",  -- VUSER3 upper alarm limit 1.05V
        INIT_63=> x"5999",  -- VCCBRAM lower alarm limit 1.05V
        INIT_64=> x"5999",  -- VCCADC upper alarm limit 1.05V
        INIT_68=> x"5111",  -- VUSER0 lower alarm limit 0.95V
        INIT_69=> x"5111",  -- VUSER1 lower alarm limit 0.95V
        INIT_6A=> x"5111",  -- VUSER2 lower alarm limit 0.95V
        INIT_6B=> x"5111",  -- VUSER3 lower alarm limit 0.95V
        INIT_6C=> x"5111",  -- VCCBRAM lower alarm limit 0.95V
        INIT_78=> x"0000",  -- reserved
        INIT_79=> x"0000",  -- reserved
        SYSMON_VUSER0_BANK      => 66,
        SYSMON_VUSER0_MONITOR   => "VCCO",
        SIM_MONITOR_FILE        => "design.txt" -- Analog Stimulus file for simulation
    )
    port map (
        CONVST              => '0',
        CONVSTCLK           => '0',
        DADDR               => sm_addr,         --: in (7 downto 0)
        DCLK                => iCLK,            --: in
        DEN                 => sm_den_in,       --: in
        ALM                 => open,
        BUSY                => sm_busy_out,     --: out
        CHANNEL             => sm_channel_out,  --: out (5 downto 0)
        DO                  => sm_do_out,       --: out (15 downto 0)
        DRDY                => sm_drdy_out,     --: out
        EOC                 => sm_eoc_out,       --: out
        EOS                 => sm_eos_out,      --: out
        JTAGBUSY            => open,            --: out
        JTAGLOCKED          => open,            --: out
        JTAGMODIFIED        => open,            --: out
        OT                  => open,            --: out
        DI                  => (others=>'0'),   --: in (15 downto 0)
        DWE                 => '0',             --: in
        RESET               => iRST,            --: in
        VAUXN               => (others=>'0'),
        VAUXP               => (others=>'0'),
        MUXADDR             => open,
        I2C_SCLK            => '0',
        I2C_SDA             => '0',
        I2C_SCLK_TS         => open,
        I2C_SDA_TS          => open,
        VN                  => '0',
        VP                  => '0'
    );
                  
--
-- Read the 'Max Temp' status register during calibration (channel #8).
  process(iCLK)
  begin
    if rising_edge(iCLK) then
      sm_busy_out_1d <= sm_busy_out;
      if (sm_busy_out = '1' and sm_busy_out_1d = '0' and sm_addr = ADDR_STAT_MAX_TEMP) then
        rd_max_temp <= '1';
      else
        rd_max_temp <= '0';
      end if;
    end if;
  end process;

  sm_addr   <= "00" & sm_channel_out when sm_channel_out /= "001000" else ADDR_STAT_MAX_TEMP;
  sm_den_in <= sm_eoc_out or sm_eos_out or rd_max_temp;
--
-- Capture the channel readings as the conversion completes.
  process(iCLK)
  begin
    if rising_edge(iCLK) then
      if (iRST = '1') then
        oMON_TEMP     <= (others=>'0');
        oMON_VCCINT   <= (others=>'0');
        oMON_VCCAUX   <= (others=>'0');
        oMON_VREF_P   <= (others=>'0');
        oMON_MAX_TEMP <= (others=>'0');
      elsif (sm_drdy_out = '1') then
        case sm_addr is
          when ADDR_STAT_TEMP =>
            oMON_TEMP      <= sm_do_out(15 downto 6);
          when ADDR_STAT_VCCINT =>
            oMON_VCCINT    <= sm_do_out(15 downto 6);
          when ADDR_STAT_VCCAUX =>
            oMON_VCCAUX    <= sm_do_out(15 downto 6);
          when ADDR_STAT_VREFP =>
            oMON_VREF_P    <= sm_do_out(15 downto 6);
          when ADDR_STAT_MAX_TEMP =>
            oMON_MAX_TEMP  <= sm_do_out(15 downto 6);
          when others =>
            null;
        end case;
      end if;
    end if;
  end process;

end SYS_MON_TOP_arch;
