-----------------------------------------------------------------------------------------
-- Description
--  
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.X  ZK      2017/12/25  Refer to the descriptions in port_io_reg
-- 1.1  WYK     2019/11/23  Add the signal relay_ctrl
-----------------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

library work;
use work.array_data_pkg.all;
use work.hdmi20_pkg.all;
use work.hdmi13_pkg.all;
use work.ATC_Gen_pkg.all;

package port_io_cap_pkg is

    type tPORT_IO_CTRL is record
    
        sdi_sub_eq0cd1      : std_logic_vector(11 downto 0);   
           
        port_tally_in1out0  : std_logic_vector(11 downto 0);
        port_tally_output   : std_logic_vector(11 downto 0);

        sdi_tx_src          : tD5_x12;
        sdi_tx_mode         : std_logic_vector(11 downto 0);
        sdi_tx_key_fill_sel : tD1_x12;
        
        hdmi13_tx_src       : std_logic_vector(4 downto 0);
        hdmi13_tx_mute      : std_logic;
        
        hdmi20_ctrl         : tHDMI20_ctrl;
        hdmi20_ctrl_irq     : std_logic;
        hdmi20_tx_src       : std_logic_vector(4 downto 0);
        
        cmpst_rx_type       : std_logic_vector(1 downto 0);
        cmpst_tx_type       : std_logic_vector(1 downto 0);
        cmpst_tx_src        : std_logic_vector(4 downto 0);        
        
        tsg_rx_std          : std_logic_vector(8 downto 0);
        tsg_rx_type         : std_logic_vector(3 downto 0);
        tsg_rx_force_blk_en : std_logic;
        
        uhd2hd_1_src_sel    : std_logic_vector(1 downto 0);
        uhd2hd_2_src_sel    : std_logic_vector(1 downto 0);
        
        ip_rx_en            : std_logic;
        ip_rx_pres          : std_logic;
        ip_rx_std           : std_logic_vector(7 downto 0);
        ip_tx_en            : std_logic;
        ip_tx_src           : std_logic_vector(2 downto 0);
        mon_tx_src          : tD5_x4;
        
        aes_out_source      : tD8_x8;
        aes_out_type        : std_logic_vector(7 downto 0);
        aes_out_mute        : std_logic_vector(7 downto 0);
        
        aes_in_type         : std_logic_vector(7 downto 0);     
        aes_in_src_bypass   : std_logic_vector(7 downto 0);
        
        ana_in_type         : std_logic_vector(7 downto 0);
        ana_in_src_bypass   : std_logic_vector(7 downto 0);
        
        ana_out_type        : std_logic_vector(7 downto 0);
        ana_out_mute        : std_logic_vector(7 downto 0);
        i2s_out_source      : tD8_x8;        
        
        ana_rx_conv_en      : std_logic;
        ana_tx_conv_en      : std_logic;        
        
        aes78_ltc_in_sel    : std_logic;
        aes78_ltc_out_sel   : std_logic;
        hp_lineout_sel      : std_logic;        
        
        aud_hp_out_source   : std_logic_vector(7 downto 0);
        
        mic_para_trig       : std_logic;
        mic_48v_on_L        : std_logic;
        mic_48v_on_R        : std_logic;
        mic_linein_sel      : std_logic;
        mic_gain_L          : std_logic_vector(5 downto 0);
        mic_gain_R          : std_logic_vector(5 downto 0);
        
        linein1_lvl_sel     : std_logic;
        linein2_lvl_sel     : std_logic;
        linein3_lvl_sel     : std_logic;
        
        -- bypass
        relay_bypass        : std_logic;
                
    end record;
    
    type tPORT_IO_STATUS is record
    
        port_tally_input    : std_logic_vector(11 downto 0);
        
        port_input_basebrd  : std_logic_vector(15 downto 0);
        port_input_sdi_sub  : std_logic_vector(15 downto 0);
        port_input_hdmi20   : std_logic_vector(15 downto 0);
        port_input_hdmi13   : std_logic_vector(15 downto 0);
        
        sdi_rx_pres         : std_logic_vector(11 downto 0);
        sdi_rx_std          : tD9_x16; 
        sdi_rx_3g_levelb_dl : tD1_x16;   
        
        hdmi13_rx_status    : tHDMI13_IN_state;
        hdmi13_tx_hotplug   : std_logic;
        
        hdmi20_rx_status    : tHDMI20_IN_state;
        hdmi20_tx_status    : tHDMI20_OUT_state;
        hdmi20_status_irq   : std_logic;
        
        mon_tx_std          : tD8_x4;
        
        cmpst_rx_pres       : std_logic;
        cmpst_rx_fmt_n0p1   : std_logic;
        
        aes_rx_pres         : std_logic_vector(7 downto 0);
        aes_rx_Dolby_type   : tD2_x8;
        
        ltc_rx_pres         : std_logic;
        ltc_rx_valid        : std_logic;
        ltc_rx_frame_rate   : std_logic_vector(1 downto 0);
        ltc_rx_data         : tTimeCode_Ext;
                
        
    end record;
        
end package;