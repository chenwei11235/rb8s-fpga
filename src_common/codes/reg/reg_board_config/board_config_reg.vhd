-----------------------------------------------------------------------------------------
-- Description
--  
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  ZK      2017/08/22  Initial Draft
-- 1.2  ZK      2017/12/08  Add registers for temperature status
-- 1.3  ZK      2017/12/09  Add registers for i2c controls and io status
--                          Add registers for pcie link status
-- 1.4  ZK      2017/12/11  Move IO related registers to port_io_reg
-- 1.5  ZK      2017/12/15  Add registers for genlock,interrupt and DMA
-- 1.6  ZK      2017/12/16  Add register clock_freq_ok
-- 1.7  ZK      2017/12/19  Update the registers for temperature status
-- 1.8  ZK      2017/12/25  Extend clock_freq_ok to 16 bits and move pcie link status to 0x38
-- 1.9  ZK      2018/01/03  Add registers for fan control and status
--                          Move clock_freq_ok to address 0x34
-- 1.10 ZK      2018/01/09  Add registers for spi flash
-- 1.11 ZK      2018/01/22  Correct flash_rd_en to be generated based on iREG_RADDR
-- 1.12 ZK      2018/03/07  Update the registers for spi flash
-- 1.13 ZK      2018/04/19  Add register i2c_init_done
-- 1.14 ZK      2018/04/27  Add register flash_dummy_cycles
-- 1.15 WYK     2018/05/22  Add register flash_cmd_done_clr
-- 1.16 ligx    2018/11/28  Add register daughter_board_type
-- 1.17 ZK      2018/12/11  Add register ddr64b_actv_state and ddr64b_idle_state, and remove ddr64b_bandwidth
-- 1.18 ZK      2018/12/13  Add register ddr64b_scan_mode
-- 1.19 ligx    2018/12/05  Add register Global timestamp and LTC
-- 1.20 ZK      2018/12/15  Divide pcie_irq_req to two groups
-- 1.21 ZK      2018/12/16  Correct bit mapping for address 0xC0/0xC4
-- 1.22 ZK      2019/03/20  Add block state feedback for IPG product
-- 1.23 ZK      2019/05/18  Add feedback clock_freq_ok_all
-- 1.24 WYK		2019/05/30	Modify the signal bit width: temp_status 
-- 1.25	WYK		2019/09/30	Add the dna reg
-----------------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

library work;
use work.board_config_cap_pkg.all;

entity board_config_reg is
port (
    iSYS_RESET      : in    std_logic;                      -- active high
    iREG_CLK        : in    std_logic;
    iREG_WADDR      : in    std_logic_vector(11 downto 0);
    iREG_WEN        : in    std_logic;
    iREG_WEN_BE     : in    std_logic_vector(3 downto 0);
    iREG_WDATA      : in    std_logic_vector(31 downto 0);
    iREG_RADDR      : in    std_logic_vector(11 downto 0);
    iREG_REN        : in    std_logic;   
    oREG_RDATA      : out   std_logic_vector(31 downto 0);
        
    -- register in/out
    oREG_CTRL       : out   tBOARD_CFG_CTRL;
    iREG_STATUS     : in    tBOARD_CFG_STATUS
);
end board_config_reg;

architecture RTL of board_config_reg is
    
    signal reg_ctrl         : tBOARD_CFG_CTRL;
    signal reg_rdata        : std_logic_vector(31 downto 0);
    signal global_TS_load   : std_logic;
    signal global_TS_load_ext:std_logic_vector(4 downto 0);
    signal dma_rsp_ack      : std_logic;
    signal dma_rsp_ack_cnt  : std_logic_vector(5 downto 0);
    signal interrupt_in     : std_logic_vector(31 downto 0);
    signal interrupt_in_d1  : std_logic_vector(31 downto 0);
    signal interrupt_in_d2  : std_logic_vector(31 downto 0);
    signal interrupt_in_up  : std_logic_vector(31 downto 0);
    signal interrupt_enable : std_logic_vector(31 downto 0);
    signal interrupt_rd_clr : std_logic_vector(31 downto 0);
    signal interrupt_assert : std_logic_vector(31 downto 0);
    signal pcie_irq_req     : std_logic_vector(1 downto 0);
    
--    attribute mark_debug    : string;
--    attribute mark_debug of interrupt_in_up     : signal is "true";
--    attribute mark_debug of interrupt_enable    : signal is "true";
--    attribute mark_debug of interrupt_rd_clr    : signal is "true";
--    attribute mark_debug of interrupt_assert    : signal is "true";
--    attribute mark_debug of pcie_irq_req        : signal is "true";
                     
begin

    -- !!!! the register space starts from 0x10 because the 0x00~0x0F is occupied by the capability header

    -------------------------------------------------
    -- write access (Parallel, 32 bits)
    -------------------------------------------------
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            interrupt_rd_clr    <= (others=>'0');
            dma_rsp_ack         <= '0';
            if (iREG_WEN='1') then
                case iREG_WADDR is
                
                -- Debug Registers
                when x"010" => if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.dbg_reg_ctrl1(7 downto 0)      <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.dbg_reg_ctrl1(15 downto 8)     <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.dbg_reg_ctrl1(23 downto 16)    <= iREG_WDATA(23 downto 16);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.dbg_reg_ctrl1(31 downto 24)    <= iREG_WDATA(31 downto 24);
                                end if;                                
                when x"014" => if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.dbg_reg_ctrl2(7 downto 0)      <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.dbg_reg_ctrl2(15 downto 8)     <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.dbg_reg_ctrl2(23 downto 16)    <= iREG_WDATA(23 downto 16);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.dbg_reg_ctrl2(31 downto 24)    <= iREG_WDATA(31 downto 24);
                                end if; 
                                
                -- Versions
                when x"020"  => if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.daughter_board_type            <= iREG_WDATA(23 downto 20);
                                end if; 
                when x"024"  =>

                -- Misc Config
                when x"02C" =>  if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.fan_run_mode                   <= iREG_WDATA(2 downto 0);
                                end if;
                            
                -- DDR scan mode   
                when x"034" =>  if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.ddr64b_scan_mode               <= "0011"; --iREG_WDATA(3 downto 0);
                                 end if;  
                            
                -- I2C Manual Control
                when x"040"  => if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.i2c_cmd_trig                   <= iREG_WDATA(0);
                                    reg_ctrl.i2c_cmd_w0r1                   <= iREG_WDATA(1);
                                    reg_ctrl.i2c_init_req                   <= iREG_WDATA(2);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.i2c_ctrl_en                    <= iREG_WDATA(15 downto 8);
                                end if;
                when x"044" =>  if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.i2c_wdata                      <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.i2c_reg_addr                   <= iREG_WDATA(23 downto 16);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.i2c_slv_addr                   <= iREG_WDATA(31 downto 24);
                                end if; 

                -- SPI Flash Control
                when x"050"  => if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.flash_cmd_mode                 <= iREG_WDATA(1 downto 0);
                                    reg_ctrl.flash_cmd_type                 <= iREG_WDATA(2);
                                    reg_ctrl.flash_cmd_trigger              <= iREG_WDATA(3);
                                    reg_ctrl.flash_quad_mode                <= iREG_WDATA(4);    
                                    reg_ctrl.flash_cmd_done_clr             <= iREG_WDATA(5);                        
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.flash_cmd_dlegnth              <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.flash_cmd_code                 <= iREG_WDATA(23 downto 16);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.flash_buff_reset               <= iREG_WDATA(28);
                                end if;
                when x"054" =>  if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.flash_start_addr(7 downto 0)   <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.flash_start_addr(15 downto 8)  <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.flash_start_addr(23 downto 16) <= iREG_WDATA(23 downto 16);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.flash_start_addr(31 downto 24) <= iREG_WDATA(31 downto 24);
                                end if; 
                when x"058" =>  if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.flash_buff_wdata               <= iREG_WDATA(7 downto 0);
                                end if;
                when x"05C" =>  if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.flash_dummy_cycles             <= iREG_WDATA(3 downto 0);
                                end if;

                when x"130" =>  if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.flash_fifo_wdata(7 downto 0)   <= iREG_WDATA(7 downto 0);
                                end if;                                
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.flash_fifo_wdata(15 downto 8)  <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.flash_fifo_wdata(23 downto 16) <= iREG_WDATA(23 downto 16);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.flash_fifo_wdata(31 downto 24) <= iREG_WDATA(31 downto 24);
                                end if;
                when x"138" =>  if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.spi_write_type                 <= iREG_WDATA(0);
                                end if;     
                                                                                                             
                -- Interrupt Group 1
                when x"060" => if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.interrupt_enable(7 downto 0)   <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.interrupt_enable(15 downto 8)  <= iREG_WDATA(15 downto 8);
                                end if;
                when x"064" => if (iREG_WEN_BE(0)='1') then
                                    interrupt_rd_clr(7 downto 0)            <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    interrupt_rd_clr(15 downto 8)           <= iREG_WDATA(15 downto 8);
                                end if;                                                          
                -- DMA
                when x"078" => if (iREG_WEN_BE(0)='1') then
                                    dma_rsp_ack                             <= iREG_WDATA(0);
                                    reg_ctrl.dma_rsp_client                 <= iREG_WDATA(1);
                                    reg_ctrl.dma_rsp_proc_chan              <= iREG_WDATA(7 downto 4);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.dma_rsp_page_num               <= iREG_WDATA(11 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.dma_rsp_content                <= iREG_WDATA(18 downto 16);
                                    reg_ctrl.dma_rsp_length                 <= iREG_WDATA(23 downto 19);
                                end if;
                when x"07C"  => if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.dma_h2c_brdg_rst               <= iREG_WDATA(0);
                                    reg_ctrl.dma_c2h_brdg_rst               <= iREG_WDATA(1);
                                end if;
                                                
                -- System Reference Source & Genlock
                when x"080"  => if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.sys_ref_source                 <= iREG_WDATA(4 downto 0);
                                end if;            
                
                -- global timestamp ctrl
                when x"090" => if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.global_TS_value_set(7 downto 0)    <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.global_TS_value_set(15 downto 8)   <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.global_TS_value_set(23 downto 16)  <= iREG_WDATA(23 downto 16);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.global_TS_value_set(31 downto 24)  <= iREG_WDATA(31 downto 24);
                                end if;
                when x"094" => if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.global_TS_value_set(39 downto 32)  <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.global_TS_value_set(47 downto 40)  <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.global_TS_value_set(55 downto 48)  <= iREG_WDATA(23 downto 16);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.global_TS_value_set(63 downto 56)  <= iREG_WDATA(31 downto 24);
                                end if;
                when x"098" => if (iREG_WEN_BE(0)='1') then
                                    global_TS_load  <= iREG_WDATA(0);
                                end if;
                 when x"0A8" => if (iREG_WEN_BE(0)='1') then
                                   reg_ctrl.st352m_buf_en  <= iREG_WDATA(0);
                               end if;
                when x"0BC" => if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.se_check_result  <= iREG_WDATA(0);
                                end if;  
                
                -- Interrupt Group 2
                when x"0C0" => if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.interrupt_enable(23 downto 16) <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.interrupt_enable(31 downto 24) <= iREG_WDATA(15 downto 8);
                                end if;
                when x"0C4" => if (iREG_WEN_BE(0)='1') then
                                    interrupt_rd_clr(23 downto 16)          <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    interrupt_rd_clr(31 downto 24)          <= iREG_WDATA(15 downto 8);
                                end if;  
                                
                -- Undefined
                when others => null;
                end case;
            else
                global_TS_load <= '0';
            end if;
        end if;
    end process;
    oREG_CTRL   <= reg_ctrl;
         
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then 
            if(global_TS_load = '1') then
                global_TS_load_ext <= (others=>'1');
            elsif(global_TS_load_ext(global_TS_load_ext'high) = '1') then
                global_TS_load_ext <= global_TS_load_ext - '1';    
            end if;
        end if;
    end process;  
    reg_ctrl.global_TS_load <= global_TS_load_ext(global_TS_load_ext'high);     
    ------------------------------------------------
    -- read access (Parallel, 32 bits)
    ------------------------------------------------
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            case iREG_RADDR is
            
            -- Debug Registers
            when x"010" =>  reg_rdata               <= reg_ctrl.dbg_reg_ctrl1;
            when x"014" =>  reg_rdata               <= reg_ctrl.dbg_reg_ctrl2;
            when x"018" =>  reg_rdata               <= iREG_STATUS.dbg_reg_status1;
            when x"01C" =>  reg_rdata               <= iREG_STATUS.dbg_reg_status2; 
                           
            -- Versions
            when x"020" =>  reg_rdata               <= iREG_STATUS.product_type;
            when x"024" =>  reg_rdata               <= iREG_STATUS.fpga_version;
            when x"028" =>  reg_rdata               <= iREG_STATUS.mc_version;
            
            -- Misc Config
            when x"02C" =>  reg_rdata               <= (others=>'0');
                            reg_rdata(2 downto 0)   <= reg_ctrl.fan_run_mode;
            -- Board Status
            when x"030" =>  reg_rdata               <= (others=>'0');  
                            reg_rdata(9 downto 0)   <= iREG_STATUS.temp_adc_code;
                            reg_rdata(12 downto 10) <= iREG_STATUS.temp_status;
                            reg_rdata(19 downto 16) <= iREG_STATUS.fan_rpm_status;
            -- External Device Status / DDR bandwidth
            when x"034" =>  reg_rdata               <= (others=>'0');  
                            reg_rdata(3 downto 0)   <= reg_ctrl.ddr64b_scan_mode;
                            reg_rdata(10)           <= iREG_STATUS.ddr64b_init_done;
                            reg_rdata(11)           <= iREG_STATUS.ddr32b_init_done;
                            reg_rdata(12)           <= iREG_STATUS.clock_freq_ok_all;
                            reg_rdata(31 downto 16) <= iREG_STATUS.clock_freq_ok;
            -- PCIe Link Status
            when x"038" =>  reg_rdata               <= (others=>'0');  
                            reg_rdata(3 downto 0)   <= iREG_STATUS.pcie_nego_width;
                            reg_rdata(6 downto 4)   <= iREG_STATUS.pcie_curr_speed;
            
            -- I2C Manual Control
            when x"040"  => reg_rdata               <= (others=>'0');
                            reg_rdata(0)            <= reg_ctrl.i2c_cmd_trig;
                            reg_rdata(1)            <= reg_ctrl.i2c_cmd_w0r1;
                            reg_rdata(2)            <= reg_ctrl.i2c_init_req;
                            reg_rdata(4)            <= iREG_STATUS.i2c_bus_busy;
                            reg_rdata(5)            <= iREG_STATUS.i2c_init_done;
                            reg_rdata(15 downto 8)  <= reg_ctrl.i2c_ctrl_en;
            when x"044" =>  reg_rdata               <= (others=>'0');  
                            reg_rdata(7 downto 0)   <= iREG_STATUS.i2c_rdata;
                            reg_rdata(15 downto 8)  <= reg_ctrl.i2c_wdata;
                            reg_rdata(23 downto 16) <= reg_ctrl.i2c_reg_addr;
                            reg_rdata(31 downto 24) <= reg_ctrl.i2c_slv_addr;
                            
            -- SPI Flash Control
            when x"050"  => reg_rdata               <= (others=>'0'); 
                            reg_rdata(1 downto 0)   <= reg_ctrl.flash_cmd_mode;
                            reg_rdata(2)            <= reg_ctrl.flash_cmd_type;
                            reg_rdata(3)            <= reg_ctrl.flash_cmd_trigger;
                            reg_rdata(4)            <= reg_ctrl.flash_quad_mode;
                            reg_rdata(5)            <= reg_ctrl.flash_cmd_done_clr;                           
                            reg_rdata(7)            <= iREG_STATUS.flash_cmd_done;
                            reg_rdata(15 downto 8)  <= reg_ctrl.flash_cmd_dlegnth;
                            reg_rdata(23 downto 16) <= reg_ctrl.flash_cmd_code;
                            reg_rdata(28)           <= reg_ctrl.flash_buff_reset;
                            reg_rdata(30)           <= iREG_STATUS.flash_buff_empty;
                            reg_rdata(31)           <= iREG_STATUS.flash_buff_full;
            when x"054" =>  reg_rdata               <= reg_ctrl.flash_start_addr;
            when x"058" =>  reg_rdata               <= (others=>'0'); 
                            reg_rdata(7 downto 0)   <= reg_ctrl.flash_buff_wdata;
                            reg_rdata(23 downto 16) <= iREG_STATUS.flash_buff_rdata;
            when x"05C" =>  reg_rdata               <= (others=>'0'); 
                            reg_rdata(3 downto 0)   <= reg_ctrl.flash_dummy_cycles;

            when x"130" =>  reg_rdata               <= (others=>'0'); 
                            reg_rdata               <= reg_ctrl.flash_fifo_wdata;                            
            when x"138" =>  reg_rdata               <= (others=>'0'); 
                            reg_rdata(0)            <= reg_ctrl.spi_write_type;   
                                                         
            -- Interrupt Group 1
            when x"060" =>  reg_rdata               <= x"0000" & reg_ctrl.interrupt_enable(15 downto 0);
            when x"064" =>  reg_rdata               <= x"0000" & interrupt_rd_clr(15 downto 0);
            when x"068" =>  reg_rdata               <= x"0000" & interrupt_assert(15 downto 0);
            when x"06C" =>  reg_rdata               <= x"0000" & iREG_STATUS.interrupt_field_id(15 downto 0);
                             
            -- DMA
            when x"078" =>  reg_rdata               <= (others=>'0');
                            reg_rdata(0)            <= dma_rsp_ack;
                            reg_rdata(1)            <= reg_ctrl.dma_rsp_client;
                            reg_rdata(7 downto 4)   <= reg_ctrl.dma_rsp_proc_chan;
                            reg_rdata(11 downto 8)  <= reg_ctrl.dma_rsp_page_num;
                            reg_rdata(18 downto 16) <= reg_ctrl.dma_rsp_content;
                            reg_rdata(23 downto 19) <= reg_ctrl.dma_rsp_length;
            when x"07C"  => reg_rdata               <= (others=>'0');
                            reg_rdata(0)            <= reg_ctrl.dma_h2c_brdg_rst;
                            reg_rdata(1)            <= reg_ctrl.dma_c2h_brdg_rst;
                                                            
            -- System Reference Source & Genlock
            when x"080" =>  reg_rdata               <= (others=>'0');  
                            reg_rdata(4 downto 0)   <= reg_ctrl.sys_ref_source;
                            reg_rdata(9 downto 8)   <= iREG_STATUS.sys_ref_status;
            when x"084" =>  reg_rdata               <= (others=>'0');  
                            reg_rdata(8 downto 0)   <= iREG_STATUS.gl_std;
                            reg_rdata(12)           <= iREG_STATUS.gl_pres;
            
            -- DDR Bandwidth State
            when x"088" => reg_rdata                <= iREG_STATUS.ddr64b_actv_state;
            when x"08C" => reg_rdata                <= iREG_STATUS.ddr64b_idle_state;
            
            -- global timestamp ctrl
            when x"090" => reg_rdata                <= reg_ctrl.global_TS_value_set(31 downto 0);
            when x"094" => reg_rdata                <= reg_ctrl.global_TS_value_set(63 downto 32);
                            
            -- Global timestamp
            when x"0A0" => reg_rdata               <= (others=>'0');  
                           reg_rdata                <= iREG_STATUS.global_TS_value_fb(31 downto 0);
            when x"0A4" => reg_rdata               <= (others=>'0');  
                           reg_rdata                <= iREG_STATUS.global_TS_value_fb(63 downto 32); 

            --Device DNA Port
            when x"0B0" => reg_rdata               <= iREG_STATUS.dna_port(31 downto 0); 
            when x"0B4" => reg_rdata               <= iREG_STATUS.dna_port(63 downto 32);
            when x"0B8" => reg_rdata               <= iREG_STATUS.dna_port(95 downto 64);
            when x"0BC" => reg_rdata               <= (others=>'0'); 
                            reg_rdata(0)            <= reg_ctrl.se_check_result;      
                           
            -- Interrupt Group 2
            when x"0C0" =>  reg_rdata               <= x"0000" & reg_ctrl.interrupt_enable(31 downto 16);
            when x"0C4" =>  reg_rdata               <= x"0000" & interrupt_rd_clr(31 downto 16);
            when x"0C8" =>  reg_rdata               <= x"0000" & interrupt_assert(31 downto 16);
            
            -- For IPG product
            when x"100" => reg_rdata               <= (others=>'0');  
                            reg_rdata(19 downto 0)  <= iREG_STATUS.state_rx_sdi;
            when x"104" => reg_rdata               <= (others=>'0');  
                            reg_rdata(23 downto 0)  <= iREG_STATUS.state_rx_sfp;                   
            when x"108" => reg_rdata               <= (others=>'0');  
                            reg_rdata(1 downto 0)   <= iREG_STATUS.state_rx_tsg;  
                            reg_rdata(17 downto 16) <= iREG_STATUS.state_rx_ip;                  
            when x"110" => reg_rdata               <= (others=>'0');  
                            reg_rdata(19 downto 0)  <= iREG_STATUS.state_tx_sdi;
            when x"114" => reg_rdata               <= (others=>'0');  
                            reg_rdata(23 downto 0)  <= iREG_STATUS.state_tx_sfp; 
            when x"118" => reg_rdata               <= (others=>'0');  
                            reg_rdata(7 downto 0)   <= iREG_STATUS.state_tx_mon;  
                            reg_rdata(17 downto 16) <= iREG_STATUS.state_tx_ip;                           
            when x"120" => reg_rdata               <= (others=>'0');  
                            reg_rdata(27 downto 0)  <= iREG_STATUS.state_pi;
            when x"124" => reg_rdata               <= (others=>'0');  
                            reg_rdata(27 downto 0)  <= iREG_STATUS.state_po;                   
            when x"128" => reg_rdata               <= (others=>'0');  
                            reg_rdata(27 downto 0)  <= iREG_STATUS.state_pch;
            when x"150" => reg_rdata               <= (others=>'0');  
                            reg_rdata(0)            <= iREG_STATUS.update_file_type;            
            -- Undefined
            when others =>  reg_rdata               <= (others=>'0');   
            end case;
        end if;
    end process;
    oREG_RDATA  <= reg_rdata;

    ------------------------------------------------
    -- DMA debug with host
    ------------------------------------------------
    -- dma_rsp_ack pulse extension
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            if (dma_rsp_ack='1') then
                dma_rsp_ack_cnt <= (others=>'1');
            elsif (dma_rsp_ack_cnt(dma_rsp_ack_cnt'high)='1') then
                dma_rsp_ack_cnt <= dma_rsp_ack_cnt - '1';
            end if;
        end if;
    end process;
    reg_ctrl.dma_rsp_ack    <= dma_rsp_ack_cnt(dma_rsp_ack_cnt'high);
    
    ------------------------------------------------
    -- Interrupt
    ------------------------------------------------    
    -- interrupt assert latch
    interrupt_enable    <= reg_ctrl.interrupt_enable;
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            interrupt_latch: for i in 0 to 31 loop
                interrupt_in(i)     <= iREG_STATUS.interrupt_assert(i);
                interrupt_in_d1(i)  <= interrupt_in(i);
                interrupt_in_d2(i)  <= interrupt_in_d1(i);
                interrupt_in_up(i)  <= interrupt_in_d1(i) and (not interrupt_in_d2(i));
                if (interrupt_enable(i)='0' or interrupt_rd_clr(i)='1') then
                    interrupt_assert(i) <= '0';
                elsif (interrupt_in_up(i)='1') then
                    interrupt_assert(i) <= '1';
                end if;
            end loop;
        end if;
    end process;
    
    -- interrupt flag to PCIe link
    pcie_irq_req(0)         <= '1' when interrupt_assert(15 downto 0)/=x"0000" else '0';
    pcie_irq_req(1)         <= '1' when interrupt_assert(31 downto 16)/=x"0000" else '0';
    reg_ctrl.pcie_irq_req   <= pcie_irq_req;

    ------------------------------------------------
    -- SPI flash 
    ------------------------------------------------   
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            if ((iREG_WEN='1' and iREG_WADDR=x"058" and iREG_WEN_BE(0)='1') or (iREG_WEN='1' and iREG_WADDR=x"130" and iREG_WEN_BE=x"F")) then
                reg_ctrl.flash_buff_wen <= '1';
            else
                reg_ctrl.flash_buff_wen <= '0';
            end if;
        end if;
    end process;
    reg_ctrl.flash_buff_ren <= '1' when (iREG_REN='1' and iREG_RADDR=x"058") else '0';
                         
end RTL;
