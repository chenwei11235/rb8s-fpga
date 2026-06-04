-----------------------------------------------------------------------------------------
-- Description
--  
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.X  ZK      2018/06/26  Refer to the descriptions in voip_reg
-----------------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

library work;
use work.array_data_pkg.all;
use work.eth_packet_pkg.all;

package voip_cap_pkg is
    
    ---------------------------------------------------------
    -- Controls
    ---------------------------------------------------------
    type tVOIP_RX_CTRL is record
        -- eth header parameters        
        eth_filter_para     : tETH_PACKET;
--        vlan_tag            : std_logic_vector(15 downto 0);
--        src_ip_addr         : std_logic_vector(31 downto 0);
--        dst_ip_addr         : std_logic_vector(31 downto 0);
--        dscp                : std_logic_vector(5 downto 0);
--        src_port            : std_logic_vector(15 downto 0);
--        dst_port            : std_logic_vector(15 downto 0);
        
        filter_mask_en      : std_logic_vector(15 downto 0);
        vid_pkt_num_clr     : std_logic;
        st2110_av_align     : std_logic;
        
        rx_buff_en          : std_logic;
        rx_buff_frm         : std_logic_vector(7 downto 0);
    end record;
    
    type tVOIP_TX_CTRL is record
        tx_en               : std_logic;
        tx_src              : std_logic_vector(4 downto 0);     -- tx video source selected from proc out channel
        tx_dst_mac_sel      : std_logic;
        tx_st2110           : std_logic;
        
        eth_config_para     : tETH_PACKET;
--        vlan_flag           : std_logic_vector(15 downto 0);
--        vlan_tag            : std_logic_vector(15 downto 0);
--        src_ip_addr         : std_logic_vector(31 downto 0);
--        dst_ip_addr         : std_logic_vector(31 downto 0);
--        dscp                : std_logic_vector(5 downto 0);
--        src_port            : std_logic_vector(15 downto 0);
--        dst_port            : std_logic_vector(15 downto 0);
        
    end record;
    
    type tVOIP_RX_CTRL_x6   is array (0 to 5) of tVOIP_RX_CTRL;
    type tVOIP_TX_CTRL_x6   is array (0 to 5) of tVOIP_TX_CTRL;
    
    type tVOIP_CTRL is record
    
        local_mac_address   : std_logic_vector(47 downto 0);
        igmp_version        : std_logic_vector(1 downto 0);
        rx_pkt_num_reset    : std_logic;
        rx_scan_enable      : std_logic;
        rx_scan_trigger     : std_logic;
        rx_scan_ram_addr    : std_logic_vector(4 downto 0);
        
        rx_ctrl_x6          : tVOIP_RX_CTRL_x6;
        tx_ctrl_x6          : tVOIP_TX_CTRL_x6;
    end record;
    
    ---------------------------------------------------------
    -- Status
    ---------------------------------------------------------        
    type tVOIP_RX_STATUS is record
        vid_pres            : std_logic;
        vid_std             : std_logic_vector(8 downto 0);
        vid_pkt_num         : std_logic_vector(15 downto 0);
        
        rtp_seq_num         : std_logic_vector(15 downto 0);
        rtp_seq_num_err     : std_logic_vector(7 downto 0);
        rtp_timestamp       : std_logic_vector(31 downto 0);
        
        -- hbrmp header info
        vid_hbrmp_hd        : tHBRMP_HEADER;
        
        -- packet type
        pkt_st2110          : std_logic;
        aud_pres_st2110     : std_logic;
        
        -- st2110 a2v status
        a2v_status          : std_logic_vector(31 downto 0);
        
        -- PIT
        pit_max             : std_logic_vector(15 downto 0);
        pit_min             : std_logic_vector(15 downto 0);
        pit_max_us          : std_logic_vector(23 downto 0);
        pit_min_us          : std_logic_vector(7 downto 0);
    end record;
    
    type tVOIP_TX_STATUS is record
        reserved            : std_logic_vector(31 downto 0);
    end record;
    
    type tVOIP_RX_STATUS_x6 is array (0 to 5) of tVOIP_RX_STATUS;
    type tVOIP_TX_STATUS_x6 is array (0 to 5) of tVOIP_TX_STATUS;
    
    type tVOIP_STATUS is record
        rx_pkt_num          : std_logic_vector(31 downto 0);
        rx_bandwidth        : std_logic_vector(13 downto 0);
        rx_active           : std_logic;
        rx_scan_running     : std_logic;
        rx_scan_ram_data    : std_logic_vector(31 downto 0);
        tx_bandwidth        : std_logic_vector(13 downto 0);    
        tx_active           : std_logic;
        
        rx_status_x6        : tVOIP_RX_STATUS_x6;
        tx_status_x6        : tVOIP_TX_STATUS_x6;
        
    end record;
        
end package;