
--*******************************************************************************************************************
--  Description:
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/12/06  ZK          First draft
--  1.2     2017/12/13  ZK          Add gLMH1983_MUXCLK_EN for multiplexing LMH1983's 148M5 and 148M35
--  1.3     2017/12/15  ZK          Add vid_ce_gen, genlock_rx and clock_freq_check
--                                  Add DDR clock bufds
--  1.4     2017/12/19  ZK          Temporarily generate oDDR1_REFCLK_300M from iSYS_CLK100M
--  1.5     2017/12/25  ZK          Modify the DDR reference clock to 150MHz and generate SI5338 reference clock out
--  1.6     2017/12/26  ZK          Swap the clock source of lmh1983_clk_mux_inst
--  1.7     2017/12/29  ZK          Correct IO standards for LMH1983 inputs
--  1.8     2018/01/06  ZK          Support lock source selection for LMH1983
--  1.9     2018/03/07  ZK          Add module vid_clk_gen and generate oHDMI13_TX_CLK
--  1.10    2018/03/14  ZK          Support generate PPS signal for video locking
--  1.11    2018/04/12  ZK          Invert FVH polarity for LMH1983 when they are sourced from SDI timing
--  1.12    2018/04/16  ZK          Make LMH1983 freerun when the selected reference is lost
--  1.13    2018/04/18  ZK          Update the generation for HDMI 1.3 Tx clock and add clock enable
--  1.14    2018/06/20  ZK          Modify oSYS_REF_STATUS to 11b (locked) when the reference source is internal freerun
--  1.15    2018/08/15  ZK          Add parameter gRB8S_BASE_BRD for RB8S
--  1.16    2018/11/23  ZK          Change iCLK_TH_DN of clock_freq_check to be 3 for better tolerance
--  1.17    2018/12/11  ligx        Add timestamp_gen
--  1.18    2018/12/15  ZK          Generate ref_interrupt based on frame instead of field for interleaced format
--  1.19    2018/12/25  ZK          Avoid sync glitch when genlock is sourced from LMH1981
--  1.20    2019/01/02  ligx        change ref_interrupt generated logic
--  1.21    2019/03/08  ZK          Correct oSYS_REF_STATUS when reference is present but unlocked
--  1.22    2019/07/24  ligx        Add system frame interrupt generator
--  1.23    2019/07/25  ligx        Port iSYS_INTR_EN and oSYS_INTR_OUT were extended to 8 bits
--  1.24    2019/11/06  ligx        Add port oDDR2_REFCLK_150M
--*******************************************************************************************************************

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

Library UNISIM;
use UNISIM.vcomponents.all;

library work;
use work.array_data_pkg.all;
use work.smpte_4k_pkg.all;
use work.ATC_Gen_pkg.all;

entity nio_clock_manager_top is
generic(
    gRB8S_BASE_BRD      : std_logic:='0';
    gLMH1983_MUXCLK_EN  : std_logic_vector(15 downto 0)
    );
port (
    ------------------------------------------
    -- System Clock, Reset and Timer
    ------------------------------------------
    iSYS_CLK100M        : in    std_logic;
    oSYS_CLK50M         : out   std_logic;
    oSI5338_REF100M_P   : out   std_logic;
    oSI5338_REF100M_N   : out   std_logic;
    oSYS_RESET          : out   std_logic;
    oSYS_TIMER_1US      : out   std_logic;
    oSYS_TIMER_1MS      : out   std_logic;
    oSYS_TIMER_1S       : out   std_logic;
    
    ------------------------------------------
    -- LMH1983
    ------------------------------------------
    -- Clock Ports
    iLMH1983_CLK27M_P   : in    std_logic;
    iLMH1983_CLK27M_N   : in    std_logic;
    iLMH1983_CLK49M152_P: in    std_logic;
    iLMH1983_CLK49M152_N: in    std_logic;
    iLMH1983_CLK148M5_P : in    std_logic;
    iLMH1983_CLK148M5_N : in    std_logic;
    iLMH1983_CLK148M35_P: in    std_logic;
    iLMH1983_CLK148M35_N: in    std_logic;
    -- Buffered Clocks
    oLMH1983_CLK27M     : out   std_logic;
    oLMH1983_CLK49M152  : out   std_logic;
    oLMH1983_CLK148M5   : out   std_logic;
    oLMH1983_CLK148M35  : out   std_logic;
    -- Multiplexed Clocks between 148M5 and 148M35
    iLMH1983_MUXCLK_SEL : in    std_logic_vector(15 downto 0);  -- '0': select 148M35; '1': select 148M5
    oLMH1983_MUXCLK148M : out   std_logic_vector(15 downto 0);
    -- Lock Driving
    oLMH1983_F          : out   std_logic;
    oLMH1983_V          : out   std_logic;
    oLMH1983_H          : out   std_logic;
    iLMH1983_LOCKED     : in    std_logic;

    ------------------------------------------
    -- System Locking (LMH1983 Locking)
    ------------------------------------------
    iSYS_REF_SRC        : in    std_logic_vector(4 downto 0);
    oSYS_REF_STATUS     : out   std_logic_vector(1 downto 0);   -- "00": not present; "01": present but not locked; "11": present and locked  
    iPROC_IN_FVH        : in    tD3_x16;                            -- fvh of proc input channel
    iPROC_IN_PRES       : in    tD1_x16;                            -- fvh of proc input channel
    iPROC_IN_STD        : in    tD9_x16;
    -- PPS Out
    oPPS_OUT            : out   std_logic_vector(1 downto 0);   -- b0 for integer rate; b1 for fractional rate
    oTS_PPS_OUT         : out   std_logic;                      -- global timestamp pps
    
    --SYSTEM FRAME INTERRUPT
    iSYS_INTR_EN        : in    std_logic_vector(7 downto 0);
    oSYS_INTR_OUT       : out   std_logic_vector(7 downto 0); 
    ------------------------------------------
    -- VCO27M
    ------------------------------------------
    iVCO_CLK27M         : in    std_logic;
    oVCO_CLK27M         : out   std_logic;
    oVCO_27M_PU         : out   std_logic;
    oVCO_27M_PD         : out   std_logic;

    ------------------------------------------
    -- DDR Clock
    ------------------------------------------
    iCLK_64_150M_P      : in    std_logic;
    iCLK_64_150M_N      : in    std_logic;
    oDDR1_REFCLK_OK     : out   std_logic;          -- indicate the 150MHz clock are ready
    oDDR1_REFCLK_150M   : out   std_logic;          -- 150MHz reference clock for DDR core
    iDDR1_INIT_DONE     : in    std_logic;
    iDDR1_CLK150M       : in    std_logic;
    iDDR1_APPCLK        : in    std_logic;          -- app clock (expected 300MHz)
    oVID_CE_CLK150M     : out   std_logic_vector(7 downto 0);   -- all the video clock enables are running under iDDR1_CLK150M

    ------------------------------------------
    -- DDR Clock (32b set)
    ------------------------------------------    
    iCLK_32_150M_P      : in    std_logic;
    iCLK_32_150M_N      : in    std_logic;
    oDDR2_REFCLK_150M   : out   std_logic;          -- 150MHz reference clock for DDR core
        
    ------------------------------------------
    -- PCIe AXI Clock
    ------------------------------------------
    iPCIe_AXI_CLK       : in    std_logic;

    ------------------------------------------
    -- HDMI 1.3 Tx Clock
    ------------------------------------------    
    iHDMI13_TX_STD      : in    std_logic_vector(8 downto 0);
    oHDMI13_TX_CLK      : out   std_logic;          -- 148.5MHz or 138.35MHz     
    oHDMI13_TX_CE       : out   std_logic;          -- 148M/74M/27M
            
    ------------------------------------------
    -- LMH1981
    ------------------------------------------
    iLMH1981_OE         : in    std_logic;
    iLMH1981_VS         : in    std_logic;
    iLMH1981_HS         : in    std_logic;
    oGL_PRES            : out   std_logic;
    oGL_STD             : out   std_logic_vector(8 downto 0);    
    
    ------------------------------------------
    -- LTC IN in 27m clock domain
    ------------------------------------------
    iLTC_VALID          : in    std_logic;
    iLTC_PRES           : in    std_logic;
    iLTC_DATA           : in    tTimeCode_Ext;
    
    ------------------------------------------
    -- Global Timestamp
    ------------------------------------------
    iGBL_TS_LOAD        : in    std_logic;
    iGLB_TS_SET_VALUE   : in    std_logic_vector(63 downto 0);
    oGLB_TIMESTAMP      : out   std_logic_vector(63 downto 0);
    oREF_INT_OUT        : out   std_logic;      --synchronize interrupt out
    
    ------------------------------------------
    -- Force Black for test synchroniztion
    ------------------------------------------
    iTSG_FORCE_BLK_EN   : in    std_logic;
    oTSG_FORCE_BLK      : out   std_logic;
    
    ------------------------------------------
    -- Flags
    ------------------------------------------
    oCLK_FREQ_OK        : out   std_logic_vector(15 downto 0);
    oCLK_FLAGS          : out   std_logic_vector(15 downto 0);
    oLED_SHIFT          : out   std_logic_vector(9 downto 0)  
);
end nio_clock_manager_top;

architecture RTL of nio_clock_manager_top is
    
    signal sys_clk100m          : std_logic;
    signal sys_clk50m           : std_logic;
    signal sys_timer_1us        : std_logic;
    signal sys_timer_1ms        : std_logic;
    signal sys_timer_1s         : std_logic;
    signal sys_rst_cnt          : std_logic_vector(3 downto 0);
    signal sys_rst              : std_logic;
   
    signal lmh1983_clk27m_in    : std_logic;
    signal lmh1983_clk27m       : std_logic;
    signal lmh1983_clk49m152_in : std_logic;
    signal lmh1983_clk49m152    : std_logic;
    signal lmh1983_clk148m5_in  : std_logic;
    signal lmh1983_clk148m5     : std_logic;
    signal lmh1983_clk148m35_in : std_logic;
    signal lmh1983_clk148m35    : std_logic;
    signal lmh1983_muxclk       : std_logic_vector(15 downto 0);
    signal si5338_clk0_150m     : std_logic;
    signal si5338_clk1_150m     : std_logic;
    signal si5338_clk2_125m     : std_logic;
    signal si5338_clk3_156m25   : std_logic;
    signal vco_clk27m           : std_logic;
    
    signal ddr1_refclk_150m_in  : std_logic;
    signal ddr1_refclk_150m     : std_logic;
    signal ddr2_refclk_150m_in  : std_logic;
    signal ddr2_refclk_150m     : std_logic;
    signal ddr_refclk_150m      : std_logic;
    signal vid_ce_clk_150m      : std_logic_vector(7 downto 0);
    
    signal global_timestamp     : std_logic_vector(63 downto 0);
    signal ts_pps_dbg           : std_logic;
    signal ref_interrupt        : std_logic;
    signal ext_f_d0             : std_logic;
    signal ext_v_d0             : std_logic;
    signal ext_v_d1             : std_logic;
    signal ext_frs              : std_logic;
    
    signal hdmi13_txclk_sel     : std_logic;
    signal hdmi13_tx_mode       : std_logic_vector(1 downto 0);
    signal hdmi13_tx_clk        : std_logic;
    signal hdmi13_tx_ce         : std_logic;
        
    signal gl_frm_st            : std_logic;
    signal gl_pres              : std_logic;
    signal gl_std               : std_logic_vector(8 downto 0);

    signal ref_source_fvh       : tD3_x32;
    signal ref_source_pres      : tD1_x32;
    signal ref_source_std       : tD9_x32;
    signal ref_fvh_mux          : std_logic_vector(2 downto 0);
    signal ref_pres_mux         : std_logic;
    signal ref_std_mux          : std_logic_vector(8 downto 0);
    signal pps_freerun_en       : std_logic_vector(1 downto 0);
    signal vid_pps_out          : std_logic_vector(1 downto 0);
               
    signal clkd_in              : tD1_x16;
    signal clkd_div             : tD10_x16;
    signal clkd_freq_ok         : tD1_x16;
    signal clkd_timer_1us       : tD1_x16;
    signal clkd_timer_1ms       : tD1_x16;
    signal clkd_timer_1s        : tD1_x16;
    signal clkd_1s_flashing     : tD1_x16;
    
    signal led_shift            : std_logic_vector(9 downto 0);
    
    component clk100m_pll 
    port(
        clk_out1    : out   std_logic;
        clk_out2    : out   std_logic;
        clk_out3    : out   std_logic;
        clk_out4    : out   std_logic;
        reset       : in    std_logic;
        locked      : out   std_logic;
        clk_in1     : in    std_logic
     );
    end component;
    
begin
  
    ------------------------------------------
    -- System Clock, Reset and Timer
    ------------------------------------------
    sys_clk100m_bufg : BUFG
    port map (
       O    => sys_clk100m,     -- 1-bit output: Buffer
       I    => iSYS_CLK100M     -- 1-bit input: Buffer
    );

    OBUFDS_SI5338_REFCLK: OBUFDS
    port map (
        O   => oSI5338_REF100M_P,
        OB  => oSI5338_REF100M_N,
        I   => sys_clk100m
    );
            
    sys_clk100m_bufgdiv : BUFGCE_DIV
    generic map (
       BUFGCE_DIVIDE => 2,     -- 1-8
       -- Programmable Inversion Attributes: Specifies built-in programmable inversion on specific pins
       IS_CE_INVERTED => '0',  -- Optional inversion for CE
       IS_CLR_INVERTED => '0', -- Optional inversion for CLR
       IS_I_INVERTED => '0'    -- Optional inversion for I
    )
    port map (
       O    => sys_clk50m,      -- 1-bit output: Buffer
       CE   => '1',             -- 1-bit input: Buffer enable
       CLR  => '0',             -- 1-bit input: Asynchronous clear
       I    => sys_clk100m      -- 1-bit input: Buffer
    );
    oSYS_CLK50M <= sys_clk50m;
    
    sys_timer: entity work.clock_timer
    port map(
        iRESET          => '0',
        iREFCLK         => sys_clk50m,
        iREFCLK_1M_DIV  => conv_std_logic_vector(50-1,10),
        oTIMER_1US      => sys_timer_1us,
        oTIMER_1MS      => sys_timer_1ms,
        oTIMER_1S       => sys_timer_1s
    );
    oSYS_TIMER_1US  <= sys_timer_1us;
    oSYS_TIMER_1MS  <= sys_timer_1ms;
    oSYS_TIMER_1S   <= sys_timer_1s;
    
    -- assert 10us system reset during power up
    process(sys_clk50m)
    begin
        if (sys_clk50m'event and sys_clk50m='1') then
            if (sys_rst='1') then
                if (sys_timer_1us='1') then
                    sys_rst_cnt <= sys_rst_cnt + '1';
                end if;
            end if;
        end if;
    end process;
    sys_rst     <= '1' when sys_rst_cnt/="1010" else '0';
    oSYS_RESET  <= sys_rst;

    ------------------------------------------
    -- LMH1983
    ------------------------------------------
    -- Clocks
    lmh1983_clk27m_bufds:IBUFDS
    generic map(
        DIFF_TERM   => TRUE,
        IOSTANDARD  => "LVDS"
    )
    port map(
        I   => iLMH1983_CLK27M_P,
        IB  => iLMH1983_CLK27M_N,
        O   => lmh1983_clk27m_in
    );
    lmh1983_clk27m_bufg : BUFG
    port map (
       O    => lmh1983_clk27m,      -- 1-bit output: Buffer
       I    => lmh1983_clk27m_in    -- 1-bit input: Buffer
    );
    oLMH1983_CLK27M <= lmh1983_clk27m;
    
    lmh1983_clk49m152_bufds:IBUFDS
    generic map(
        DIFF_TERM   => TRUE,
        IOSTANDARD  => "LVDS"
    )
    port map(
        I   => iLMH1983_CLK49M152_P,
        IB  => iLMH1983_CLK49M152_N,
        O   => lmh1983_clk49m152_in
    );
    lmh1983_clk49m152_bufg : BUFG
    port map (
       O    => lmh1983_clk49m152,      -- 1-bit output: Buffer
       I    => lmh1983_clk49m152_in    -- 1-bit input: Buffer
    );
    oLMH1983_CLK49M152  <= lmh1983_clk49m152;

    lmh1983_clk148m5_bufds:IBUFDS
    generic map(
        DIFF_TERM   => TRUE,
        IOSTANDARD  => "LVDS"
    )
    port map(
        I   => iLMH1983_CLK148M5_P,
        IB  => iLMH1983_CLK148M5_N,
        O   => lmh1983_clk148m5_in
    );
    lmh1983_clk148m5_bufg : BUFG
    port map (
       O    => lmh1983_clk148m5,      -- 1-bit output: Buffer
       I    => lmh1983_clk148m5_in    -- 1-bit input: Buffer
    );
    oLMH1983_CLK148M5   <= lmh1983_clk148m5;

    lmh1983_clk148m35_bufds:IBUFDS
    generic map(
        DIFF_TERM   => TRUE,
        IOSTANDARD  => "LVDS"
    )
    port map(
        I   => iLMH1983_CLK148M35_P,
        IB  => iLMH1983_CLK148M35_N,
        O   => lmh1983_clk148m35_in
    );
    lmh1983_clk148m35_bufg : BUFG
    port map (
       O    => lmh1983_clk148m35,      -- 1-bit output: Buffer
       I    => lmh1983_clk148m35_in    -- 1-bit input: Buffer
    );
    oLMH1983_CLK148M35  <= lmh1983_clk148m35;
    
    lmh1983_clock_multiplex: for i in 0 to 15 generate
    lmh1983_clock_mux_en: if (gLMH1983_MUXCLK_EN(i)='1') generate
            
        lmh1983_clk_mux_inst : BUFGMUX
        port map (
            O   => lmh1983_muxclk(i),       -- 1-bit output: Buffer
            I0  => lmh1983_clk148m35,       -- 1-bit input: Buffer
            I1  => lmh1983_clk148m5,        -- 1-bit input: Buffer
            S   => iLMH1983_MUXCLK_SEL(i)
        );
        oLMH1983_MUXCLK148M(i)  <= lmh1983_muxclk(i);

    end generate lmh1983_clock_mux_en;
    end generate lmh1983_clock_multiplex;
    
    -- FVH Locking
    ref_source_fvh(0)   <= "000";   -- freerun
    ref_source_pres(0)  <= '1';
    ref_source_std(0)   <= (others=>'0');
    ref_source_fvh(1)   <= iLMH1981_OE & iLMH1981_VS & iLMH1981_HS;
    ref_source_pres(1)  <= gl_pres;
    ref_source_std(1)   <= gl_std;
    ref_source_proc_in: for i in 0 to 15 generate
        ref_source_fvh(16+i)    <= iPROC_IN_FVH(i);
        ref_source_pres(16+i)   <= iPROC_IN_PRES(i);
        ref_source_std(16+i)    <= iPROC_IN_STD(i);
    end generate;
    ref_fvh_mux     <= ref_source_fvh(conv_integer(iSYS_REF_SRC));
    ref_pres_mux    <= ref_source_pres(conv_integer(iSYS_REF_SRC));
    ref_std_mux     <= ref_source_std(conv_integer(iSYS_REF_SRC));
    
    -- Invert FVH polarity for LMH1983 when they are sourced from SDI timing
    oLMH1983_F      <= '0' when ref_pres_mux='0' else ref_fvh_mux(2) when iSYS_REF_SRC(4)='0' else (not ref_fvh_mux(2));
    oLMH1983_V      <= '0' when ref_pres_mux='0' else ref_fvh_mux(1) when iSYS_REF_SRC(4)='0' else (not ref_fvh_mux(1));
    oLMH1983_H      <= '0' when ref_pres_mux='0' else ref_fvh_mux(0) when iSYS_REF_SRC(4)='0' else (not ref_fvh_mux(0));
    oSYS_REF_STATUS <= "11" when iSYS_REF_SRC="00000" else  -- internal freerun
                       "11" when ref_pres_mux='1' and iLMH1983_LOCKED='1' else
                       "01" when ref_pres_mux='1' and iLMH1983_LOCKED='0' else
                       "00";
                 
    ------------------------------------------
    -- VCO27M
    ------------------------------------------
    vco_clk27m_bufg : BUFG
    port map (
       O    => vco_clk27m,      -- 1-bit output: Buffer
       I    => iVCO_CLK27M      -- 1-bit input: Buffer
    );
    oVCO_CLK27M <= vco_clk27m;
    
    -- VCO Locking
    oVCO_27M_PU     <= '0';
    oVCO_27M_PD     <= '1';

    ------------------------------------------
    -- DDR Clock
    ------------------------------------------
    ddr1_refclk_ibufds : IBUFDS
    generic map (
        DQS_BIAS => "FALSE"  -- (FALSE, TRUE)
    )
    port map (
        O   => ddr1_refclk_150m_in,     -- 1-bit output: Buffer output
        I   => iCLK_64_150M_P,          -- 1-bit input: Diff_p buffer input (connect directly to top-level port)
        IB  => iCLK_64_150M_N           -- 1-bit input: Diff_n buffer input (connect directly to top-level port)
    );
    ddr1_refclk_150m_bufg : BUFG
    port map (
       O    => ddr1_refclk_150m,      -- 1-bit output: Buffer
       I    => ddr1_refclk_150m_in    -- 1-bit input: Buffer
    );
    oDDR1_REFCLK_OK     <= clkd_freq_ok(8);
    oDDR1_REFCLK_150M   <= ddr1_refclk_150m;
    si5338_clk0_150m    <= ddr1_refclk_150m;
    
    ddr_32b_refclk: if (gRB8S_BASE_BRD='0') generate
        ddr2_refclk_ibufds : IBUFDS
        generic map (
            DQS_BIAS => "FALSE"  -- (FALSE, TRUE)
        )
        port map (
            O   => ddr2_refclk_150m_in,     -- 1-bit output: Buffer output
            I   => iCLK_32_150M_P,          -- 1-bit input: Diff_p buffer input (connect directly to top-level port)
            IB  => iCLK_32_150M_N           -- 1-bit input: Diff_n buffer input (connect directly to top-level port)
        );
        ddr2_refclk_150m_bufg : BUFG
        port map (
           O    => ddr2_refclk_150m,      -- 1-bit output: Buffer
           I    => ddr2_refclk_150m_in    -- 1-bit input: Buffer
        );
    end generate ddr_32b_refclk;
    --ddr_refclk_150m     <= ddr2_refclk_150m when gRB8S_BASE_BRD='0' else ddr1_refclk_150m;
    --si5338_clk1_150m    <= ddr2_refclk_150m when gRB8S_BASE_BRD='0' else ddr1_refclk_150m;
    si5338_clk1_150m    <= ddr1_refclk_150m;
    ddr_refclk_150m     <= ddr1_refclk_150m;
    oDDR2_REFCLK_150M   <= ddr2_refclk_150m;
    ------------------------------------------
    -- Tx Video Clock Enable 
    ------------------------------------------
    -- video clock enable are generated based on LMH1983 clocks
    -- and transferred to iDDR1_CLK150M domain
    vid_ce_gen_inst: entity work.vid_ce_gen
    port map (
        iRESET              => (not iDDR1_INIT_DONE),
        iCLK_150M           => iDDR1_CLK150M,
        iVID_CLK148M5       => lmh1983_clk148m5,
        iVID_CLK148M35      => lmh1983_clk148m35,
        oVID_CE_CLK150M     => vid_ce_clk_150m
    );
    oVID_CE_CLK150M <=  vid_ce_clk_150m;
    ------------------------------------------
    -- HDMI 1.3 Tx Video Clock
    ------------------------------------------
    hdmi13_txclk_sel    <= vidStd_is_rate_SD(iHDMI13_TX_STD) or vidStd_is_framerate_whole(iHDMI13_TX_STD);
    hdmi13_tx_mode      <= vidStd_is_rate_3Gb(iHDMI13_TX_STD) & vidStd_is_rate_SD(iHDMI13_TX_STD);
    hdmi13_txclk_mux : BUFGMUX
    port map (
        I0  => lmh1983_clk148m35,
        I1  => lmh1983_clk148m5,
        S   => hdmi13_txclk_sel,
        O   => hdmi13_tx_clk
    );
    hdmi13_tx_ce_gen: entity work.tx_en_gen
    generic map(
        gHD_CLK148M => '1'    -- iVID_CLK=148MHz for HD
        )
    port map
    (
        iVID_CLK    => hdmi13_tx_clk,
        iVID_MODE   => hdmi13_tx_mode,   -- "00":HD; "01":SD; "10":3G
        oVID_CLK_EN => hdmi13_tx_ce
    );
    oHDMI13_TX_CLK  <= hdmi13_tx_clk;
    oHDMI13_TX_CE   <= hdmi13_tx_ce;
      
    ------------------------------------------
    -- External Genlock Detection
    ------------------------------------------
    genlock_rx_inst: entity work.genlock_rx
    port map(
        iCLK_27M    => lmh1983_clk27m,
        iGL_OE      => iLMH1981_OE,
        iGL_VS      => iLMH1981_VS,
        iGL_HS      => iLMH1981_HS,
        oGL_FRM_ST  => gl_frm_st,   -- genlock frame start pulse (one-clock high)
        oGL_PRES    => gl_pres,     -- genlock presence
        oGL_STD     => gl_std
    );
    oGL_PRES    <= gl_pres;
    oGL_STD     <= gl_std;
    
    ------------------------------------------
    -- System Video Reference Generation 
    ------------------------------------------
    -- generate PPS signal for integer frame rate and fractional frame rate
    pps_freerun_en(0)   <= '1' when iSYS_REF_SRC="00000" else   -- system is freerun
                           '1' when iLMH1983_LOCKED='0' else    -- system clock can't lock to the reference
                           '1' when ref_std_mux(0)='0' else     -- reference format is fractional rate
                           '0'; 
    pps_integer:entity work.vid_pps_gen
    port map(
        iCLK_148M       => lmh1983_clk148m5,    -- 148.5MHz or 148.35MHz
        iFREE_RUN       => pps_freerun_en(0),   -- '1' to set PPS freerun
        iREF_FVH        => ref_fvh_mux,
        iREF_STD        => ref_std_mux,
        oPPS_OUT        => vid_pps_out(0)
    );
    
    pps_freerun_en(1)   <= '1' when iSYS_REF_SRC="00000" else   -- system is freerun
                           '1' when iLMH1983_LOCKED='0' else    -- system clock can't lock to the reference
                           '1' when ref_std_mux(0)='1' else     -- reference format is integer rate
                           '0'; 
    pps_fractional:entity work.vid_pps_gen
    port map(
        iCLK_148M       => lmh1983_clk148m35,   -- 148.5MHz or 148.35MHz
        iFREE_RUN       => pps_freerun_en(1),   -- '1' to set PPS freerun
        iREF_FVH        => ref_fvh_mux,
        iREF_STD        => ref_std_mux,
        oPPS_OUT        => vid_pps_out(1)
    );
    oPPS_OUT    <= vid_pps_out;
    
    sys_intr_gen_inst : entity work.sys_intr_gen
    Port map (
        iCLK150M        => ddr_refclk_150m,     
        iVID_CE         => vid_ce_clk_150m,
        iVID_PPS_IN     => vid_pps_out,
        iVID_INTR_EN    => iSYS_INTR_EN,
        oSYS_INTR_OUT   => oSYS_INTR_OUT   
    );
    
    ------------------------------------------
    -- Global Timestamp Generation 
    ------------------------------------------
    timestamp_gen_inst : entity work.timestamp_gen
    port map( 
    iCLK27M         => lmh1983_clk27m,
    iSYS_RST        => sys_rst,
    
    iLOAD_INT       => ref_interrupt,
    iPRESET_LOAD    => iGBL_TS_LOAD,        -- active rising edge
    iPRESET_VAL1    => iGLB_TS_SET_VALUE(31 downto 0),  -- timestamp low 32bit preset value
    iPRESET_VAL2    => iGLB_TS_SET_VALUE(63 downto 32),  -- timestamp high 32bit preset value
    
    oTIMESTAMP      => global_timestamp,     -- high 32 bit: second timer;low 32 bit: the counter base on 27M clock 
    oPPS_OUT        => ts_pps_dbg             -- 
    );
    
    oTS_PPS_OUT     <= ts_pps_dbg;
    oGLB_TIMESTAMP  <= global_timestamp;
    oREF_INT_OUT    <= ref_interrupt;
    
    -- note: all other modules only detect rising edge of ref_interrupt
    --       when genlock sourced from LMH1981, the OE alters at falling edge of VS.Therefore, it is safe to capture OE at rising edge of VS.
    process(lmh1983_clk27m)
    begin
        if (lmh1983_clk27m'event and lmh1983_clk27m='1') then
            ext_f_d0    <= ref_fvh_mux(2);
            ext_v_d0    <= ref_fvh_mux(1);
            ext_v_d1    <= ext_v_d0;
            if (ext_v_d0='1' and ext_v_d1='0') then
                ext_frs <= not ext_f_d0;
            else
                ext_frs <= '0';
            end if;
        end if;
    end process;
    
    ref_interrupt   <= ext_frs when ref_pres_mux='1' and iSYS_REF_SRC/="00000"  else vid_pps_out(0);                       
    
    Force_blk_gen_inst: entity work.Force_blk_gen
    Port map( 
        iSYS_CLK        => lmh1983_clk27m,
        
        iFORCE_BLK_EN   => iTSG_FORCE_BLK_EN,
        iGLB_TS         => global_timestamp(31 downto 0),      --low 32 bit of global time stamp
        iLTC_PRES       => iLTC_PRES,
        iLTC_VALID      => iLTC_VALID,
        iLTC_FRM_NUM    => iLTC_DATA.tc.Tenths_of_frames & iLTC_DATA.tc.Units_of_frames, 
        
        oFORCE_BLK      => oTSG_FORCE_BLK
    );
                          
    ------------------------------------------
    -- Clock Flags
    ------------------------------------------    
    -- 1s led flashing
    clkd_in(0)      <= sys_clk50m;
    clkd_div(0)     <= conv_std_logic_vector(50-1,10);
    clkd_in(1)      <= iPCIe_AXI_CLK;
    clkd_div(1)     <= conv_std_logic_vector(250-1,10);
    clkd_in(2)      <= vco_clk27m when gRB8S_BASE_BRD='0' else lmh1983_clk27m;
    clkd_div(2)     <= conv_std_logic_vector(27-1,10);    
    clkd_in(3)      <= '0';                 -- unused now
    clkd_div(3)     <= conv_std_logic_vector(0,10);      
    clkd_in(4)      <= lmh1983_clk27m;
    clkd_div(4)     <= conv_std_logic_vector(27-1,10);
    clkd_in(5)      <= lmh1983_clk49m152;
    clkd_div(5)     <= conv_std_logic_vector(49-1,10);
    clkd_in(6)      <= lmh1983_clk148m5;
    clkd_div(6)     <= conv_std_logic_vector(148-1,10);
    clkd_in(7)      <= lmh1983_clk148m35;
    clkd_div(7)     <= conv_std_logic_vector(148-1,10);    
    clkd_in(8)      <= si5338_clk0_150m;
    clkd_div(8)     <= conv_std_logic_vector(150-1,10);
    clkd_in(9)      <= si5338_clk1_150m;
    clkd_div(9)     <= conv_std_logic_vector(150-1,10);
    clkd_in(10)     <= si5338_clk2_125m;    -- not supported now 
    clkd_div(10)    <= conv_std_logic_vector(125-1,10);
    clkd_in(11)     <= si5338_clk3_156m25;  -- not supported now 
    clkd_div(11)    <= conv_std_logic_vector(156-1,10);
    clkd_in(12)     <= iDDR1_CLK150M;
    clkd_div(12)    <= conv_std_logic_vector(150-1,10);
    clkd_in(13)     <= iDDR1_APPCLK;
    clkd_div(13)    <= conv_std_logic_vector(300-1,10);
    
    clk_det_groups: for i in 0 to 15 generate
        -- frequency check
        clkd_freq_check: entity work.clock_freq_check
        generic map(
            gREFCLK_FREQ=> 50
            )
        port map(
            iREFCLK     => sys_clk50m,          -- reference clock, 10MHz - 100MHz
            iREFCLK_1MS => sys_timer_1ms,       -- 1ms timer flag (one clock high)
            iCLK        => clkd_in(i),  
            iCLK_FREQ   => clkd_div(i),                     -- clock freqency in MHz (should minus 1)
            iCLK_TH_UP  => conv_std_logic_vector(3,10),  -- clock freqency up threshould
            iCLK_TH_DN  => conv_std_logic_vector(3,10),  -- clock freqency low threshould
            oFREQ_OK    => clkd_freq_ok(i)
        );
        oCLK_FREQ_OK(i) <= clkd_freq_ok(i);
    
        -- 1s flashing
        clkd_timer: entity work.clock_timer
        port map(
            iRESET          => sys_rst,
            iREFCLK         => clkd_in(i),
            iREFCLK_1M_DIV  => clkd_div(i),
            oTIMER_1US      => clkd_timer_1us(i),
            oTIMER_1MS      => clkd_timer_1ms(i),
            oTIMER_1S       => clkd_timer_1s(i)
        );
        
        process(sys_rst,clkd_in(i))
        begin
            if (sys_rst='1') then
                clkd_1s_flashing(i) <= '0';
            elsif (clkd_in(i)'event and clkd_in(i)='1') then
                if (clkd_timer_1s(i)='1') then
                    clkd_1s_flashing(i) <= not clkd_1s_flashing(i);
                end if;
            end if;
        end process;  
        oCLK_FLAGS(i)   <= clkd_1s_flashing(i);
        
    end generate clk_det_groups;
    
    process(sys_clk50m)
    begin
        if (sys_clk50m'event and sys_clk50m='1') then
            if (sys_rst='1') then
                led_shift   <= "0000000001";
            elsif (sys_timer_1s='1') then
                led_shift   <= led_shift(8 downto 0) & led_shift(9);
            end if;
        end if;
    end process;
    oLED_SHIFT  <= led_shift;
    
end RTL;
