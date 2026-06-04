-----------------------------------------------------------------------------------------
-- Description
--  
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  ZK      2017/08/22  Initial Draft
-- 1.2  ZK      2017/12/11  Add port_io_capability
-- 1.3  ZK      2017/12/16  Distinguish iREG_REN and iREG_REN_32b (iREG_REN is used for command monitoring only)
-- 1.4  ZK      2017/12/25  Add vam_proc_capability
-- 1.5  ZK      2018/04/04  Add adv_proc_capability
-- 1.6  ZK      2018/06/05  Extend Proc Channels to 14
-- 1.7  ZK      2018/06/27  Add voip_capability
--                          Add generic parameter gPROC_CH_EN
-- 1.8  ZK      2018/06/29  Revise the assignment for gSTRM_RX_EN and gSTRM_TX_EN of VOIP2
-- 1.9  ZK      2018/07/15  Add gADV_PROC_EN
-- 1.10 ZK      2018/12/11  Add gUART_MON_EN 
-----------------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

library work;
use work.board_config_cap_pkg.all;
use work.port_io_cap_pkg.all;
use work.adv_proc_pkg.all;
use work.vam_proc_pkg.all;
use work.alarm_debug_cap_pkg.all;
use work.voip_cap_pkg.all;

entity registers_top is
generic(
    gADV_PROC_EN        : std_logic_vector(1 downto 0):="00";
    gSFP_EN             : std_logic_vector(1 downto 0):="00";
    gPROC_CH_EN         : std_logic_vector(15 downto 0):=x"0000";
    gUART_MON_EN        : std_logic:='0'
    );
port (
    ------------------------------------------------------------
    -- Register Bus
    ------------------------------------------------------------
    iREG_CLK            : in    std_logic;
    iREG_WADDR          : in    std_logic_vector(31 downto 0);
    iREG_WEN            : in    std_logic;                       -- active high to indicate write operation      
    iREG_WEN_BE         : in    std_logic_vector(3 downto 0);   -- byte enable
    iREG_WDATA          : in    std_logic_vector(31 downto 0);
    iREG_REN            : in    std_logic;                       -- active high to indicate read operation
    iREG_REN_32b        : in    std_logic;
    iREG_RADDR          : in    std_logic_vector(31 downto 0);
    oREG_RDATA          : out   std_logic_vector(31 downto 0);
    ------------------------------------------------------------
    -- Board Configure Capability
    ------------------------------------------------------------
    oBOARD_CFG_CTRL     : out   tBOARD_CFG_CTRL;
    iBOARD_CFG_STATUS   : in    tBOARD_CFG_STATUS;
    ------------------------------------------------------------
    -- Port IO Capability
    ------------------------------------------------------------
    oPORT_IO_CTRL       : out   tPORT_IO_CTRL;
    iPORT_IO_STATUS     : in    tPORT_IO_STATUS;
    ------------------------------------------------------------
    -- Advance Proc
    ------------------------------------------------------------
    oADV_PROC_CTRL      : out   tADV_PROC_CTRL;
    iADV_PROC_STATUS    : in    tADV_PROC_STATUS;
    ------------------------------------------------------------
    -- VOIP
    ------------------------------------------------------------
    oVOIP_CTRL1         : out   tVOIP_CTRL;
    iVOIP_STATUS1       : in    tVOIP_STATUS;
    oVOIP_CTRL2         : out   tVOIP_CTRL;
    iVOIP_STATUS2       : in    tVOIP_STATUS;
    ------------------------------------------------------------
    -- Proc Chanels
    ------------------------------------------------------------
    oPROC_IN_CTRL_x16   : out   tPROC_IN_CTRL_x16;
    iPROC_IN_STATUS_x16 : in    tPROC_IN_STATUS_x16;
    oPROC_OUT_CTRL_x16  : out   tPROC_OUT_CTRL_x16;
    iPROC_OUT_STATUS_x16: in    tPROC_OUT_STATUS_x16;
    oPROC_BUFF_CTRL_x16 : out   tPROC_BUFF_CTRL_x16;
    iPROC_BUFF_STATUS_x16:in    tPROC_BUFF_STATUS_x16;
    ------------------------------------------------------------
    -- Alarm & Debug Capability
    ------------------------------------------------------------    
    oALARM_DEBUG_CTRL   : out   tALARM_DEBUG_CTRL;
    iALARM_DEBUG_STATUS : in    tALARM_DEBUG_STATUS;
            
    ------------------------------------------------------------
    -- Serial Debug
    ------------------------------------------------------------
    iTS_CLK             : in    std_logic;                      -- clock for generating the 1ms/1s timer
    iTS_1MS             : in    std_logic;
    iCLK50M             : in    std_logic;                      -- 50MHz clock for generating serial baud rate
    iSER_RX             : in    std_logic;
    oSER_TX             : out   std_logic    
);
end registers_top;

architecture RTL of registers_top is
    
    type tCAP_ADDR_PROC     is array(0 to 15) of std_logic_vector(15 downto 0);
    type tCAP_ID_PROC       is array(0 to 15) of std_logic_vector(7 downto 0);
    type tREG_RDATA_PROC    is array (0 to 15) of std_logic_vector(31 downto 0);
    constant cCAP_ADDR_PROC     : tCAP_ADDR_PROC:=(x"8000",x"8800",x"9000",x"9800",x"A000",x"A800",x"B000",x"B800",x"C000",x"C800",x"D000",x"D800",x"E000",x"E800",X"F000",X"F800");
    constant cNEXT_CAP_ADDR_PROC: tCAP_ADDR_PROC:=(x"8800",x"9000",x"9800",x"A000",x"A800",x"B000",x"B800",x"C000",x"C800",x"D000",x"D800",x"E000",x"E800",x"F000",x"F800",x"0000"); --FF00
    constant cCAP_ID_PROC       : tCAP_ID_PROC:=(x"10",x"11",x"12",x"13",x"14",x"15",x"16",x"17",x"18",x"19",x"1A",x"1B",x"1C",x"1D",X"1E",X"1F");
    
    signal reg_waddr                    : std_logic_vector(31 downto 0);
    signal reg_wen                      : std_logic;
    signal reg_wen_be                   : std_logic_vector(3 downto 0);
    signal reg_wdata                    : std_logic_vector(31 downto 0);
    signal reg_ren                      : std_logic;
    signal reg_ren_32b                  : std_logic;
    signal reg_raddr                    : std_logic_vector(31 downto 0);
    signal reg_rdata                    : std_logic_vector(31 downto 0);
    signal reg_rdata_brdcfg             : std_logic_vector(31 downto 0);
    signal reg_rdata_portio             : std_logic_vector(31 downto 0);
    signal reg_rdata_advproc            : std_logic_vector(31 downto 0);
    signal reg_rdata_voip1              : std_logic_vector(31 downto 0);
    signal reg_rdata_voip2              : std_logic_vector(31 downto 0);
    signal reg_rdata_almdbg             : std_logic_vector(31 downto 0);
    signal reg_rdata_memend             : std_logic_vector(31 downto 0);
    signal reg_rdata_proc               : tREG_RDATA_PROC;
    
    signal reg_ren_d1                   : std_logic;
    signal reg_ren_d2                   : std_logic;
    signal reg_ren_d3                   : std_logic;
    signal reg_ren_d4                   : std_logic;
    signal reg_wen_d1                   : std_logic;
    signal reg_addr_mux                 : std_logic_vector(31 downto 0);
    signal gl_ts_ms                     : std_logic_vector(15 downto 0);
    signal gl_ts_s                      : std_logic_vector(15 downto 0);
    signal ser_rx                       : std_logic;
    signal ser_tx                       : std_logic;  
    signal oPROC_IN_CTRL_x16_s          : tPROC_IN_CTRL_x16;
    signal oPROC_OUT_CTRL_x16_s         : tPROC_OUT_CTRL_x16;
    signal oPROC_BUFF_CTRL_x16_s        : tPROC_BUFF_CTRL_x16;
        
begin

    reg_waddr   <= iREG_WADDR;
    reg_wen     <= iREG_WEN;
    reg_wen_be  <= iREG_WEN_BE;
    reg_wdata   <= iREG_WDATA;
    reg_ren     <= iREG_REN;
    reg_ren_32b <= iREG_REN_32b;
    reg_raddr   <= iREG_RADDR;
    reg_rdata   <= reg_rdata_brdcfg or reg_rdata_portio or reg_rdata_advproc or 
                   reg_rdata_voip1 or reg_rdata_voip2 or reg_rdata_almdbg or reg_rdata_memend or
                   reg_rdata_proc(0) or reg_rdata_proc(1) or reg_rdata_proc(2) or reg_rdata_proc(3) or
                   reg_rdata_proc(4) or reg_rdata_proc(5) or reg_rdata_proc(6) or reg_rdata_proc(7) or
                   reg_rdata_proc(8) or reg_rdata_proc(9) or reg_rdata_proc(10) or reg_rdata_proc(11) or
                   reg_rdata_proc(12) or reg_rdata_proc(13) or reg_rdata_proc(14) or reg_rdata_proc(15);
    oREG_RDATA  <= reg_rdata;
    
    ----------------------------------------------------------------------------------
    -- Capabilities
    ----------------------------------------------------------------------------------    
    board_config_cap_inst: entity work.board_config_capability
    generic map(
        -- info in the capability header
        gCAP_ADDR           => x"0000",     -- start address for capability header
        gCAP_ID             => x"01",       -- the capability ID
        gCAP_VERSION        => x"01",       -- the capability version
        gCAP_SIZE           => x"0400",     -- the size of the capability, counted in 32b (4 bytes)
        gNEXT_CAP_ADDR      => x"1000"      -- start address for the next capability header 
    )
    port map(
        iREG_CLK            => iREG_CLK,
        iREG_WADDR          => reg_waddr(15 downto 0),
        iREG_WEN            => reg_wen,                 -- one reg clock pulse
        iREG_WEN_BE         => reg_wen_be,              -- byte enable
        iREG_WDATA          => reg_wdata,
        iREG_RADDR          => reg_raddr(15 downto 0),
        iREG_REN            => reg_ren_32b,             -- one reg clock pulse
        oREG_RDATA          => reg_rdata_brdcfg,
        
        oBOARD_CFG_CTRL     => oBOARD_CFG_CTRL,
        iBOARD_CFG_STATUS   => iBOARD_CFG_STATUS
    );
    
    port_io_cap_inst: entity work.port_io_capability
    generic map(
        -- info in the capability header
        gCAP_ADDR           => x"1000",     -- start address for capability header
        gCAP_ID             => x"02",       -- the capability ID
        gCAP_VERSION        => x"01",       -- the capability version
        gCAP_SIZE           => x"0400",     -- the size of the capability, counted in 32b (4 bytes)
        gNEXT_CAP_ADDR      => x"2000"      -- start address for the next capability header 
    )
    port map(
        iREG_CLK            => iREG_CLK,
        iREG_WADDR          => reg_waddr(15 downto 0),
        iREG_WEN            => reg_wen,                 -- one reg clock pulse
        iREG_WEN_BE         => reg_wen_be,              -- byte enable
        iREG_WDATA          => reg_wdata,
        iREG_RADDR          => reg_raddr(15 downto 0),
        iREG_REN            => reg_ren_32b,             -- one reg clock pulse
        oREG_RDATA          => reg_rdata_portio,
        
        oPORT_IO_CTRL       => oPORT_IO_CTRL,
        iPORT_IO_STATUS     => iPORT_IO_STATUS
    );
    
    adv_proc_capability_inst: entity work.adv_proc_capability
    generic map(
        -- block enable
        gADV_PROC_EN        => gADV_PROC_EN,
        -- info in the capability header
        gCAP_ADDR           => x"2000",     -- start address for capability header
        gCAP_ID             => x"03",       -- the capability ID
        gCAP_VERSION        => x"01",       -- the capability version
        gCAP_SIZE           => x"0400",     -- the size of the capability, counted in 32b (4 bytes)
        gNEXT_CAP_ADDR      => x"3000"      -- start address for the next capability header 
    )
    port map(
        iREG_CLK            => iREG_CLK,
        iREG_WADDR          => reg_waddr(15 downto 0),
        iREG_WEN            => reg_wen,             -- one reg clock pulse
        iREG_WEN_BE         => reg_wen_be,          -- byte enable
        iREG_WDATA          => reg_wdata,
        iREG_RADDR          => reg_raddr(15 downto 0),
        iREG_REN            => reg_ren_32b,         -- one reg clock pulse
        oREG_RDATA          => reg_rdata_advproc,
        
        oADV_PROC_CTRL      => oADV_PROC_CTRL,
        iADV_PROC_STATUS    => iADV_PROC_STATUS
    );
    
    voip_capability_inst1:entity work.voip_capability
    generic map(
        -- Stream Channel
        gSTRM_RX_EN         => (others=>gSFP_EN(0)),
        gSTRM_TX_EN         => (others=>gSFP_EN(0)),
        -- info in the capability header
        gCAP_ADDR           => x"3000",    -- start address for capability header
        gCAP_ID             => x"04",       -- the capability ID
        gCAP_VERSION        => x"01",       -- the capability version
        gCAP_SIZE           => x"0400",     -- the size of the capability, counted in 32b (4 bytes)
        gNEXT_CAP_ADDR      => x"4000"    -- start address for the next capability header 
    )
    port  map(
        iREG_CLK            => iREG_CLK,
        iREG_WADDR          => reg_waddr(15 downto 0),
        iREG_WEN            => reg_wen,                           -- one reg clock pulse
        iREG_WEN_BE         => reg_wen_be,       -- byte enable
        iREG_WDATA          => reg_wdata,
        iREG_RADDR          => reg_raddr(15 downto 0),
        iREG_REN            => reg_ren_32b,                           -- one reg clock pulse
        oREG_RDATA          => reg_rdata_voip1,
        
        oVOIP_CTRL          => oVOIP_CTRL1,
        iVOIP_STATUS        => iVOIP_STATUS1
    );

    voip_capability_inst2:entity work.voip_capability
    generic map(
        -- Stream Channel
        gSTRM_RX_EN         => (others=>gSFP_EN(1)),
        gSTRM_TX_EN         => (others=>gSFP_EN(1)),
        -- info in the capability header
        gCAP_ADDR           => x"4000",    -- start address for capability header
        gCAP_ID             => x"05",       -- the capability ID
        gCAP_VERSION        => x"01",       -- the capability version
        gCAP_SIZE           => x"0400",     -- the size of the capability, counted in 32b (4 bytes)
        gNEXT_CAP_ADDR      => x"7000"    -- start address for the next capability header 
    )
    port  map(
        iREG_CLK            => iREG_CLK,
        iREG_WADDR          => reg_waddr(15 downto 0),
        iREG_WEN            => reg_wen,                           -- one reg clock pulse
        iREG_WEN_BE         => reg_wen_be,       -- byte enable
        iREG_WDATA          => reg_wdata,
        iREG_RADDR          => reg_raddr(15 downto 0),
        iREG_REN            => reg_ren_32b,                           -- one reg clock pulse
        oREG_RDATA          => reg_rdata_voip2,
        
        oVOIP_CTRL          => oVOIP_CTRL2,
        iVOIP_STATUS        => iVOIP_STATUS2
    );
        
    alarm_debug_capability_inst:entity work.alarm_debug_capability
    generic map(
        -- info in the capability header
        gCAP_ADDR           => x"7000",         -- start address for capability header
        gCAP_ID             => x"0F",           -- the capability ID
        gCAP_VERSION        => x"01",           -- the capability version
        gCAP_SIZE           => x"0400",         -- the size of the capability, counted in 32b (4 bytes)
        gNEXT_CAP_ADDR      => cCAP_ADDR_PROC(0) -- start address for the next capability header 
    )
    port map(
        iREG_CLK            => iREG_CLK,
        iREG_WADDR          => reg_waddr(15 downto 0),
        iREG_WEN            => reg_wen,                 -- one reg clock pulse
        iREG_WEN_BE         => reg_wen_be,              -- byte enable
        iREG_WDATA          => reg_wdata,
        iREG_RADDR          => reg_raddr(15 downto 0),
        iREG_REN            => reg_ren_32b,             -- one reg clock pulse
        oREG_RDATA          => reg_rdata_almdbg,
        
        oALARM_DEBUG_CTRL   => oALARM_DEBUG_CTRL,
        iALARM_DEBUG_STATUS => iALARM_DEBUG_STATUS
    );
    
    proc_reg_grp: for i in 0 to 15 generate
        vam_proc_reg_inst: entity work.vam_proc_capability
        generic map(
            -- proc channel enable
            gPROC_CH_EN     => gPROC_CH_EN(i),
            -- info in the capability header
            gCAP_ADDR       => cCAP_ADDR_PROC(i),   -- start address for capability header
            gCAP_ID         => cCAP_ID_PROC(i),     -- the capability ID
            gCAP_VERSION    => x"01",               -- the capability version
            gCAP_SIZE       => x"0200",             -- the size of the capability, counted in 32b (4 bytes)
            gNEXT_CAP_ADDR  => cNEXT_CAP_ADDR_PROC(i)-- start address for the next capability header 
        )
        port map(
            iREG_CLK        => iREG_CLK,
            iREG_WADDR      => reg_waddr(15 downto 0),
            iREG_WEN        => reg_wen,                 -- one reg clock pulse
            iREG_WEN_BE     => reg_wen_be,              -- byte enable
            iREG_WDATA      => reg_wdata,
            iREG_RADDR      => reg_raddr(15 downto 0),
            iREG_REN        => reg_ren_32b,                          -- one reg clock pulse
            oREG_RDATA      => reg_rdata_proc(i),
            
            oPROC_IN_CTRL   => oPROC_IN_CTRL_x16(i),
            iPROC_IN_STATUS => iPROC_IN_STATUS_x16(i),
            oPROC_OUT_CTRL  => oPROC_OUT_CTRL_x16(i),
            iPROC_OUT_STATUS=> iPROC_OUT_STATUS_x16(i),
            oPROC_BUFF_CTRL => oPROC_BUFF_CTRL_x16(i),
            iPROC_BUFF_STATUS=>iPROC_BUFF_STATUS_x16(i)
        );
    end generate proc_reg_grp;
    
--  mem_end_capability_inst: entity work.mem_end_capability
--  generic map(
--      -- info in the capability header
--      gCAP_ADDR           => x"FF00",   -- start address for capability header
--      gCAP_ID             => x"1F",     -- the capability ID
--      gCAP_VERSION        => x"01",     -- the capability version
--      gCAP_SIZE           => x"0040",   -- the size of the capability, counted in 32b (4 bytes)
--      gNEXT_CAP_ADDR      => x"0000"    -- start address for the next capability header 
--  )
--  port map(
--      iREG_CLK            => iREG_CLK,
--      iREG_WADDR          => reg_waddr(15 downto 0),
--      iREG_WEN            => reg_wen,                            -- one reg clock pulse
--      iREG_WEN_BE         => reg_wen_be,      -- byte enable
--      iREG_WDATA          => reg_wdata,
--      iREG_RADDR          => reg_raddr(15 downto 0),
--      iREG_REN            => reg_ren_32b,                         -- one reg clock pulse
--      oREG_RDATA          => reg_rdata_memend
--  );
    
    ---------------------------------------------------
    -- host command monitor
    ---------------------------------------------------
    uart_monitor: if gUART_MON_EN='1' generate
    
    -- generate the proper pulse signal
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            reg_ren_d1  <= reg_ren;
            reg_ren_d2  <= reg_ren_d1;
            reg_ren_d3  <= reg_ren_d2;
            reg_ren_d4  <= reg_ren_d3;
            reg_wen_d1  <= reg_wen;
            if (reg_wen='1') then
                reg_addr_mux    <= reg_waddr;
            elsif (reg_ren='1') then
                reg_addr_mux    <= reg_raddr;
            end if;
        end if;
    end process;
    
    -- generate the timestamp
    register_timestamp_inst: entity work.register_timestamp
    port map (
        iTS_CLK         => iTS_CLK,
        iTS_1MS         => iTS_1MS,
        iREG_CLK        => iREG_CLK,
        oREG_TS_MS      => gl_ts_ms,
        oREG_TS_S       => gl_ts_s
    );
    
    -- serial port module
    host_cmd_monitor: entity work.uart_ctrl_mon
    generic map
    (
        gCTRL_ENABLE    => '1',
        gMON_ENABLE     => '1',
        gMON_BUFF_DEPTH => 10
        )
    port map
    (    
        iRST            => '0',                     -- System reset
        iCLK50M         => iCLK50M,                 -- reference clock for serial baud rate, like 50M
        iHOST_CLK       => iREG_CLK,                -- host clock for register or fabric
    
        -- Serial port input 
        iSER_RX         => ser_rx,                  -- serial data input
        oSER_TX         => ser_tx,                  -- serial data output
        
        -- UART Monitor
        iHOST_ADDR      => reg_addr_mux(15 downto 0),
        iHOST_WEN       => reg_wen_d1,  -- use reg_wen_d1 for waiting reg_addr_mux
        iHOST_WDATA     => reg_wdata,
        iHOST_REN       => reg_ren_d4,  -- use reg_ren_d4 for waiting reg_rdata is ready
        iHOST_RDATA     => reg_rdata,
    
        iGL_TS_MS       => gl_ts_ms,                -- timestamp in ms, should be counted by iHOST_CLK
        iGL_TS_S        => gl_ts_s,                 -- timestamp in s, should be counted by iHOST_CLK
    
        oBUFF_OVER      => open,                    -- high to indicate the monitor's buffer overflow
        oMON_STOP       => open,                    -- high to indicate the monitor stops send out data on UART
        
        -- UART Control
        oUART_CTRL_FLAG => open,                    -- high to indicate the serial control command
        oUART_CTRL_ADDR => open,
        oUART_CTRL_WEN  => open,
        oUART_CTRL_WDATA=> open,
        
        -- oDEBUG
        oDEBUG_OUT      => open
    );
    
    end generate uart_monitor;
    
    ser_rx  <= iSER_RX;
    oSER_TX <= ser_tx;
--    oSER_VCC<= '1';
--    oSER_GND<= '0';

end RTL;