
--*******************************************************************************************************************
-- Description:
--
-- Limitation:
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/12/11  ZK          Initial version
--  1.2     2017/12/13  ZK          Assign ddr_clk_locked to ddr_calib_complete when gDDR_MIG_EN='0'
--  1.3     2017/12/14  ZK          Change the DDR ref clock to single end without buffer
--  1.4     2017/12/18  ZK          Revise the assignment of mig_arbiter_rst
--  1.5     2017/12/26  ZK          Modify port iDDR_REFCLK_300M to iDDR_REFCLK_150M
--  1.6     2018/01/16  ZK          Add some debug codes
--  1.7     2018/05/01  ZK          Change oAppRdData_128b and oAppRdData_MCnt_128b to array type
--  1.8     2018/12/11  ZK          Add ports oAppActvState and oAppIdleState
--  1.9     2018/12/13  ZK          Add port iScanMode   
--  1.10    2019/11/06  ligx        Update bram_app module             
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.ddr_intf_pkg.all;

entity ddr_mig_top is
generic(
    gDDR_MIG_EN             : std_logic:='1';                           -- enable MIG core
    gDDR_BRAM_EN            : std_logic:='0';                           -- use BRAM instead of DDR chipsets
    gRD_BUS_CONV128b        : std_logic_vector(15 downto 0):=x"FFFF"; -- whether convert 512b to 128b at read side
    gMAX_CONT_SLOT          : integer:=4                                -- max continuous slot for a single channel,1-16
    );
port (
    -- System Reset
    iReset                  : in    std_logic;                      -- System Reset
    iScanMode               : in    std_logic_vector(3 downto 0);
    
    -- App Clients Interface
    oAppClk                 : out   std_logic;                      -- DDR APP Clock, 300MHz
    -- Writing
    iAppWrREQ               : in    tARBITER_CMD;
    oAppWrACK               : out   tARBITER_CMD;
    iAppWrAddr              : in    tARBITER_ADDR;
    iAppWrData              : in    tARBITER_DATA;
    -- Reading
    iAppRdREQ               : in    tARBITER_CMD;
    oAppRdACK               : out   tARBITER_CMD;
    iAppRdAddr              : in    tARBITER_ADDR; 
    oAppRdDataVal           : out   tARBITER_CMD;
    oAppRdData              : out   tARBITER_DATA;
    -- 128b data bus (to reduce the utilization of BRAM in downstream)
    oAppRdDataVal_128b      : out   tARBITER_CMD;
    oAppRdData_128b         : out   tARBITER_DATA_128b;
    oAppRdData_MCnt_128b    : out   tARBITER_DATA_MCNT;
    -- Status
    oAppActvState           : out   std_logic_vector(31 downto 0);  -- active state within 1s
    oAppIdleState           : out   std_logic_vector(31 downto 0);  -- idle state within 1s
    
    -- DDR Clock
    iDDR_REFCLK_150M        : in    std_logic;
    oDDR_CLK50M             : out   std_logic;
    oDDR_CLK100M            : out   std_logic;
    oDDR_CLK150M            : out   std_logic;
    oDDR_CLK300M            : out   std_logic;
    
    -- DDR Chipset IOs
    ioDDR4_64_DQ            : inout std_logic_vector(63 downto 0);   
    ioDDR4_64_DQS_T         : inout std_logic_vector(7 downto 0);
    ioDDR4_64_DQS_C         : inout std_logic_vector(7 downto 0);
    ioDDR4_64_DM            : inout std_logic_vector(7 downto 0);
    oDDR4_64_ADDR           : out   std_logic_vector(16 downto 0);
    oDDR4_64_BA             : out   std_logic_vector(1 downto 0);
    oDDR4_64_BG             : out   std_logic_vector(0 downto 0);
    oDDR4_64_RESET_B        : out   std_logic;      
    oDDR4_64_CS_B           : out   std_logic_vector(0 downto 0);
    oDDR4_64_ODT            : out   std_logic_vector(0 downto 0);
    oDDR4_64_CKE            : out   std_logic_vector(0 downto 0);
    oDDR4_64_CK_T           : out   std_logic_vector(0 downto 0);
    oDDR4_64_CK_C           : out   std_logic_vector(0 downto 0);
    oDDR4_64_ACT_B          : out   std_logic;               
    iDDR4_64_ALERT_B        : in    std_logic;
    oDDR4_64_TEN            : out   std_logic;
    oDDR4_64_PAR            : out   std_logic;
    -- DDR Status
    oDDR4_INIT_DONE         : out   std_logic
);
end ddr_mig_top;

architecture RTL of ddr_mig_top is
    
    component ddr4_64
    port (
        c0_init_calib_complete      : OUT       STD_LOGIC;
        dbg_clk                     : OUT       STD_LOGIC;
        c0_sys_clk_i                : IN        STD_LOGIC;
        dbg_bus                     : OUT       STD_LOGIC_VECTOR(511 DOWNTO 0);
        c0_ddr4_adr                 : OUT       STD_LOGIC_VECTOR(16 DOWNTO 0);
        c0_ddr4_ba                  : OUT       STD_LOGIC_VECTOR(1 DOWNTO 0);
        c0_ddr4_cke                 : OUT       STD_LOGIC_VECTOR(0 DOWNTO 0);
        c0_ddr4_cs_n                : OUT       STD_LOGIC_VECTOR(0 DOWNTO 0);
        c0_ddr4_dm_dbi_n            : INOUT     STD_LOGIC_VECTOR(7 DOWNTO 0);
        c0_ddr4_dq                  : INOUT     STD_LOGIC_VECTOR(63 DOWNTO 0);
        c0_ddr4_dqs_c               : INOUT     STD_LOGIC_VECTOR(7 DOWNTO 0);
        c0_ddr4_dqs_t               : INOUT     STD_LOGIC_VECTOR(7 DOWNTO 0);
        c0_ddr4_odt                 : OUT       STD_LOGIC_VECTOR(0 DOWNTO 0);
        c0_ddr4_bg                  : OUT       STD_LOGIC_VECTOR(0 DOWNTO 0);
        c0_ddr4_reset_n             : OUT       STD_LOGIC;
        c0_ddr4_act_n               : OUT       STD_LOGIC;
        c0_ddr4_ck_c                : OUT       STD_LOGIC_VECTOR(0 DOWNTO 0);
        c0_ddr4_ck_t                : OUT       STD_LOGIC_VECTOR(0 DOWNTO 0);
        c0_ddr4_ui_clk              : OUT       STD_LOGIC;
        c0_ddr4_ui_clk_sync_rst     : OUT       STD_LOGIC;
        c0_ddr4_app_en              : IN        STD_LOGIC;
        c0_ddr4_app_hi_pri          : IN        STD_LOGIC;
        c0_ddr4_app_wdf_end         : IN        STD_LOGIC;
        c0_ddr4_app_wdf_wren        : IN        STD_LOGIC;
        c0_ddr4_app_rd_data_end     : OUT       STD_LOGIC;
        c0_ddr4_app_rd_data_valid   : OUT       STD_LOGIC;
        c0_ddr4_app_rdy             : OUT       STD_LOGIC;
        c0_ddr4_app_wdf_rdy         : OUT       STD_LOGIC;
        c0_ddr4_app_addr            : IN        STD_LOGIC_VECTOR(27 DOWNTO 0);
        c0_ddr4_app_cmd             : IN        STD_LOGIC_VECTOR(2 DOWNTO 0);
        c0_ddr4_app_wdf_data        : IN        STD_LOGIC_VECTOR(511 DOWNTO 0);
        c0_ddr4_app_wdf_mask        : IN        STD_LOGIC_VECTOR(63 DOWNTO 0);
        c0_ddr4_app_rd_data         : OUT       STD_LOGIC_VECTOR(511 DOWNTO 0);
        addn_ui_clkout1             : OUT       STD_LOGIC;
        addn_ui_clkout2             : OUT       STD_LOGIC;
        addn_ui_clkout3             : OUT       STD_LOGIC;
        addn_ui_clkout4             : OUT       STD_LOGIC;
        sys_rst                     : IN        STD_LOGIC
    );
    end component;
    
    component ddr_clock_mmcm 
    port (
        reset       : in    std_logic;
        clk_in1     : in    std_logic;
        clk_out1    : out   std_logic;
        clk_out2    : out   std_logic;
        clk_out3    : out   std_logic;
        clk_out4    : out   std_logic;
        locked      : out   std_logic
    );
    end component;
    
    signal sys_reset            : std_logic;
    
    signal ui_clk_sync_rst      : std_logic;
    signal app_clk              : std_logic;
    signal app_addr             : std_logic_vector(27 downto 0);
    signal app_cmd              : std_logic_vector(2 downto 0);
    signal app_cmd_w0r1         : std_logic;
    signal app_en               : std_logic;
    signal app_wdf_data         : std_logic_vector(511 downto 0);
    signal app_wdf_end          : std_logic;
    signal app_wdf_mask         : std_logic_vector(63 downto 0);
    signal app_wdf_wren         : std_logic;
    signal app_rd_data          : std_logic_vector(511 downto 0);
    signal app_rd_data_end      : std_logic;
    signal app_rd_data_valid    : std_logic;
    signal app_rdy              : std_logic;
    signal app_wdf_rdy          : std_logic;

    signal ddr_calib_complete   : std_logic;
    signal ddr_clk50m           : std_logic;
    signal ddr_clk100m          : std_logic;
    signal ddr_clk150m          : std_logic;
    signal ddr_clk300m          : std_logic;
    signal ddr_clk_locked       : std_logic;
    
    signal mig_arbiter_rst      : std_logic;
    
--    attribute mark_debug        : string;
--    attribute mark_debug of app_en      : signal is "true";
--    attribute mark_debug of app_cmd_w0r1: signal is "true";
--    attribute mark_debug of app_rdy     : signal is "true";
--    attribute mark_debug of oAppWrACK   : signal is "true";
--    attribute mark_debug of oAppRdACK   : signal is "true";
            
begin
    
    sys_reset       <= iReset;
    app_cmd_w0r1    <= app_cmd(0);
    oDDR_CLK50M     <= ddr_clk50m;
    oDDR_CLK100M    <= ddr_clk100m;
    oDDR_CLK150M    <= ddr_clk150m;
    oDDR_CLK300M    <= ddr_clk300m;
    oAppClk         <= app_clk;
    oDDR4_INIT_DONE <= ddr_calib_complete;
    
    ----------------------------------------------------------------------------------
    -- Controller for DDR chipsets
    ----------------------------------------------------------------------------------
    ddr_mig_gen: if gDDR_MIG_EN='1' generate
        
        app_wdf_mask    <= (others=>'0');
        ddr4_64_inst: ddr4_64 
        port map (
            c0_init_calib_complete      => ddr_calib_complete,  
            dbg_clk                     => open,        --Debug Clock. Do not connect any signals to dbg_clk
                                                        --and keep the port open during instantiation.
            c0_sys_clk_i                => iDDR_REFCLK_150M,
            dbg_bus                     => open,        --Reserved. Do not connect any signals to dbg_bus
                                                        --and keep the port open during instantiation.
            c0_ddr4_adr                 => oDDR4_64_ADDR,
            c0_ddr4_ba                  => oDDR4_64_BA,
            c0_ddr4_cke                 => oDDR4_64_CKE,
            c0_ddr4_cs_n                => oDDR4_64_CS_B,
            c0_ddr4_dm_dbi_n            => ioDDR4_64_DM,
            c0_ddr4_dq                  => ioDDR4_64_DQ,
            c0_ddr4_dqs_c               => ioDDR4_64_DQS_C,
            c0_ddr4_dqs_t               => ioDDR4_64_DQS_T,
            c0_ddr4_odt                 => oDDR4_64_ODT,
            c0_ddr4_bg                  => oDDR4_64_BG,
            c0_ddr4_reset_n             => oDDR4_64_RESET_B,
            c0_ddr4_act_n               => oDDR4_64_ACT_B,
            c0_ddr4_ck_c                => oDDR4_64_CK_C,
            c0_ddr4_ck_t                => oDDR4_64_CK_T,
            
            c0_ddr4_ui_clk              => app_clk,              --300mhz   This user interface clock must be one quarter of the DRAM clock.
            c0_ddr4_ui_clk_sync_rst     => ui_clk_sync_rst,     --This is the active-High user interface reset.   
            c0_ddr4_app_en              => app_en,
            c0_ddr4_app_hi_pri          => '0',                 --This input is reserved and should be tied to 0.
            c0_ddr4_app_rdy             => app_rdy,
            c0_ddr4_app_addr            => app_addr,
            c0_ddr4_app_cmd             => app_cmd,
            c0_ddr4_app_wdf_rdy         => app_wdf_rdy,
            c0_ddr4_app_wdf_wren        => app_wdf_wren,
            c0_ddr4_app_wdf_end         => app_wdf_end,
            c0_ddr4_app_wdf_mask        => app_wdf_mask,
            c0_ddr4_app_wdf_data        => app_wdf_data,
            c0_ddr4_app_rd_data_valid   => app_rd_data_valid,
            c0_ddr4_app_rd_data_end     => app_rd_data_end,
            c0_ddr4_app_rd_data         => app_rd_data,    
        
            addn_ui_clkout1             => ddr_clk50m,
            addn_ui_clkout2             => ddr_clk100m,
            addn_ui_clkout3             => ddr_clk150m,
            addn_ui_clkout4             => ddr_clk300m,
            
            sys_rst                     => sys_reset
        );
        oDDR4_64_TEN    <= '0';
        oDDR4_64_PAR    <= '0';
    end generate ddr_mig_gen;
    
    ddr_clock_gen: if gDDR_MIG_EN='0' generate
        
        -- unused IOs
        ddr_io_buf_inst: entity work.ddr_io_buf
        port map(
            -- DDR Chipset IOs
            ioDDR4_64_DQ            => ioDDR4_64_DQ,
            ioDDR4_64_DQS_T         => ioDDR4_64_DQS_T,
            ioDDR4_64_DQS_C         => ioDDR4_64_DQS_C,
            ioDDR4_64_DM            => ioDDR4_64_DM,
            oDDR4_64_ADDR           => oDDR4_64_ADDR,
            oDDR4_64_BA             => oDDR4_64_BA,
            oDDR4_64_BG             => oDDR4_64_BG,
            oDDR4_64_RESET_B        => oDDR4_64_RESET_B,      
            oDDR4_64_CS_B           => oDDR4_64_CS_B,
            oDDR4_64_ODT            => oDDR4_64_ODT,
            oDDR4_64_CKE            => oDDR4_64_CKE,
            oDDR4_64_CK_T           => oDDR4_64_CK_T,
            oDDR4_64_CK_C           => oDDR4_64_CK_C,
            oDDR4_64_ACT_B          => oDDR4_64_ACT_B,               
            iDDR4_64_ALERT_B        => iDDR4_64_ALERT_B,
            oDDR4_64_TEN            => oDDR4_64_TEN,
            oDDR4_64_PAR            => oDDR4_64_PAR
        );
        
        -- clock generation
        ddr_clock_mmcm_inst: ddr_clock_mmcm 
        port map(
            reset       => sys_reset,
            clk_in1     => iDDR_REFCLK_150M,
            clk_out1    => ddr_clk50m,
            clk_out2    => ddr_clk100m,
            clk_out3    => ddr_clk150m,
            clk_out4    => ddr_clk300m,
            locked      => ddr_clk_locked
        );
        app_clk             <= ddr_clk300m;
        ddr_calib_complete  <= ddr_clk_locked;
        
    end generate ddr_clock_gen;
    
    ----------------------------------------------------------------------------------
    -- BRAM as DDR chipsets
    ----------------------------------------------------------------------------------
    ddr_bram_gen: if (gDDR_MIG_EN='0' and gDDR_BRAM_EN='1') generate
       
        mig_7series_bram_inst: entity work.bram_app
        generic map(
            gBRAM_DEPTH         => 13,
            gAPP_ADDR_WIDTH     => 28,
            gAPP_DATA_WIDTH     => 512
            )
        port map(
            -- Clock
            iApp_Clk            => app_clk,         -- APP Clock of DDR Controller
    
            -- APP Ports
            oApp_rdy            => open,    --app_rdy,
            iApp_en             => app_en,
            iApp_addr           => app_addr,
            iApp_cmd            => app_cmd,
            oApp_wdf_rdy        => app_wdf_rdy,
            iApp_wdf_wren       => app_wdf_wren,
            iApp_wdf_data       => app_wdf_data,
            iApp_wdf_end        => app_wdf_end,
            oApp_rd_data_valid  => app_rd_data_valid,
            oApp_rd_data        => app_rd_data
        );
        process(app_clk)
        begin
            if (app_clk'event and app_clk='1') then
                if (ddr_calib_complete='0') then
                    app_rdy <= '0';
                else
                    app_rdy <= '1';
                end if;
            end if;
        end process;
    end generate ddr_bram_gen;
    
    mig_arbiter_gen: if (gDDR_MIG_EN='1' or gDDR_BRAM_EN='1') generate
        
        mig_arbiter_rst <= (not ddr_calib_complete); 
        
        mig_arbiter_inst: entity work.mig_arbiter
        generic map(
            gRD_BUS_CONV128b    => gRD_BUS_CONV128b,    -- whether convert 512b to 128b at read side
            gMAX_CONT_SLOT      => gMAX_CONT_SLOT       -- max continuous slot for a single channel,1-16
            )
        port map (
            -- System Reset
            iReset              => mig_arbiter_rst,     -- System Reset
            iScanMode           => iScanMode,
            
            -- Clock
            iApp_Clk            => app_clk,          -- APP Clock of DDR Controller

            -- Writing
            iAppWrREQ           => iAppWrREQ,
            oAppWrACK           => oAppWrACK,
            iAppWrAddr          => iAppWrAddr,
            iAppWrData          => iAppWrData,
            
            -- Reading
            iAppRdREQ           => iAppRdREQ,
            oAppRdACK           => oAppRdACK,
            iAppRdAddr          => iAppRdAddr,
            oAppRdDataVal       => oAppRdDataVal,
            oAppRdData          => oAppRdData,
            -- 128b data bus (to reduce the utilization of BRAM in downstream)
            oAppRdDataVal_128b  => oAppRdDataVal_128b,
            oAppRdData_128b     => oAppRdData_128b,
            oAppRdData_MCnt_128b=> oAppRdData_MCnt_128b,
            
            -- APP Ports
            iApp_rdy            => app_rdy,
            oApp_en             => app_en,
            oApp_addr           => app_addr,
            oApp_cmd            => app_cmd,
            iApp_wdf_rdy        => app_wdf_rdy,
            oApp_wdf_wren       => app_wdf_wren,
            oApp_wdf_data       => app_wdf_data,
            oApp_wdf_end        => app_wdf_end,
            iApp_rd_data_valid  => app_rd_data_valid,
            iApp_rd_data        => app_rd_data,
            
            -- Status
            oAppActvState       => oAppActvState,   -- active state within 1s
            oAppIdleState       => oAppIdleState    -- idle state within 1s
        );
        
    end generate mig_arbiter_gen;
    
end RTL;




