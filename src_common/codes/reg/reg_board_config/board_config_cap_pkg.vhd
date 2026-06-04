-----------------------------------------------------------------------------------------
-- Description
--  
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  ZK      2017/08/22  Refer to the descriptions in board_config_reg
-- 1.2  WYK		2019/05/30	Modify the signal bit width: temp_status 
-- 1.3  WYK     2019/09/30  Add the register of dna    
-----------------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

package board_config_cap_pkg is

    type tBOARD_CFG_CTRL is record
        
        dbg_reg_ctrl1       : std_logic_vector(31 downto 0);
        dbg_reg_ctrl2       : std_logic_vector(31 downto 0);
        
        daughter_board_type : std_logic_vector(3 downto 0);
        
        fan_run_mode        : std_logic_vector(2 downto 0);
        
        ddr64b_scan_mode    : std_logic_vector(3 downto 0);
        
        i2c_init_req        : std_logic;
        i2c_cmd_trig        : std_logic;
        i2c_slv_addr        : std_logic_vector(7 downto 0);
        i2c_reg_addr        : std_logic_vector(7 downto 0);
        i2c_cmd_w0r1        : std_logic;
        i2c_wdata           : std_logic_vector(7 downto 0);
        i2c_ctrl_en         : std_logic_vector(7 downto 0);
                
        flash_cmd_done_clr  : std_logic;
        flash_quad_mode     : std_logic; 
        flash_cmd_trigger   : std_logic;    
        flash_cmd_mode      : std_logic_vector(1 downto 0);
        flash_cmd_type      : std_logic;
        flash_cmd_code      : std_logic_vector(7 downto 0);
        flash_cmd_dlegnth   : std_logic_vector(7 downto 0);
        flash_start_addr    : std_logic_vector(31 downto 0);
        flash_dummy_cycles  : std_logic_vector(3 downto 0);
        flash_buff_reset    : std_logic;
        flash_buff_wen      : std_logic;
        flash_buff_wdata    : std_logic_vector(7 downto 0);
        flash_buff_ren      : std_logic;
        
        flash_fifo_wdata    : std_logic_vector(31 downto 0);
        spi_write_type      : std_logic;        
        
        interrupt_enable    : std_logic_vector(31 downto 0);
        pcie_irq_req        : std_logic_vector(1 downto 0);
        
        dma_rsp_ack         : std_logic;
        dma_rsp_client      : std_logic;
        dma_rsp_proc_chan   : std_logic_vector(3 downto 0);
        dma_rsp_content     : std_logic_vector(2 downto 0);
        dma_rsp_page_num    : std_logic_vector(3 downto 0);
        dma_rsp_length      : std_logic_vector(4 downto 0);
        
        dma_h2c_brdg_rst    : std_logic;
        dma_c2h_brdg_rst    : std_logic;   
             
        sys_ref_source      : std_logic_vector(4 downto 0);
        
        global_TS_load      : std_logic;
        global_TS_value_set : std_logic_vector(63 downto 0);
        
        se_check_result     : std_logic;
        
        st352m_buf_en       : std_logic;
        
    end record;
    
    type tBOARD_CFG_STATUS is record
    
        dbg_reg_status1     : std_logic_vector(31 downto 0);
        dbg_reg_status2     : std_logic_vector(31 downto 0);
        
        update_file_type    : std_logic;
        product_type        : std_logic_vector(31 downto 0);
        fpga_version        : std_logic_vector(31 downto 0);
        mc_version          : std_logic_vector(31 downto 0);
        
        temp_adc_code       : std_logic_vector(9 downto 0);
        temp_status         : std_logic_vector(2 downto 0);
        
        fan_rpm_status      : std_logic_vector(3 downto 0);
        
        clock_freq_ok_all   : std_logic;        
        clock_freq_ok       : std_logic_vector(15 downto 0);
        
        pcie_nego_width     : std_logic_vector(3 downto 0);
        pcie_curr_speed     : std_logic_vector(2 downto 0);
        
        ddr64b_init_done    : std_logic;
        ddr64b_actv_state   : std_logic_vector(31 downto 0);
        ddr64b_idle_state   : std_logic_vector(31 downto 0);
        ddr32b_init_done    : std_logic;
        
        i2c_init_done       : std_logic;
        i2c_bus_busy        : std_logic;
        i2c_rdata           : std_logic_vector(7 downto 0);
        
        flash_cmd_done      : std_logic;
        flash_buff_empty    : std_logic;
        flash_buff_full     : std_logic;
        flash_buff_rdata    : std_logic_vector(7 downto 0);
        
        interrupt_assert    : std_logic_vector(31 downto 0);
        interrupt_field_id  : std_logic_vector(31 downto 0);
        
        sys_ref_status      : std_logic_vector(1 downto 0);
        gl_pres             : std_logic;
        gl_std              : std_logic_vector(8 downto 0);
        
        global_TS_value_fb  : std_logic_vector(63 downto 0);
        dna_port            : std_logic_vector(95 downto 0);
        
        state_rx_sdi        : std_logic_vector(19 downto 0);
        state_rx_sfp        : std_logic_vector(23 downto 0);
        state_rx_tsg        : std_logic_vector(1 downto 0);
        state_rx_ip         : std_logic_vector(1 downto 0);
        state_tx_sdi        : std_logic_vector(19 downto 0);
        state_tx_sfp        : std_logic_vector(23 downto 0);
        state_tx_mon        : std_logic_vector(7 downto 0);
        state_tx_ip         : std_logic_vector(1 downto 0);
        state_pi            : std_logic_vector(27 downto 0);
        state_po            : std_logic_vector(27 downto 0);
        state_pch           : std_logic_vector(27 downto 0);
        
    end record;
        
end package;