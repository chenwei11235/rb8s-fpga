--*******************************************************************************************************************
-- Description:
--
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/05/23  ligx        First Draft
--  1.2     2018/07/02  ligx        Add tLAN_PARA_IN and tLAN_PARA_OUT
--  1.3     2018/07/03  ligx        Add local_rx/tx_ip_addr and remote_rx/tx_ip_addr in tLAN_PARA_IN
--	1.4		2018/07/27	ligx		Add tx_stream_enable in tLAN_PARA_IN and remote_rx_mac_addr in tLAN_PARA_OUT

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.array_data_pkg.all;
package lan_proc_pkg is
    type tD48_x6     is array (5 downto 0) of std_logic_vector(47 downto 0);
    
    type tLAN_PARA_IN   is record
        tx_stream_enable    : std_logic_vector(5 downto 0);
        local_mac_addr      : std_logic_vector(47 downto 0);
        local_rx_ip_addr    : tD32_x6;
        local_tx_ip_addr    : tD32_x6;
        remote_rx_ip_addr   : tD32_x6;
        remote_tx_ip_addr   : tD32_x6;
        local_netmask       : tD32_x6;
        local_gw            : tD32_x6;
    end record;
    
    type tLAN_PARA_OUT is record
        remote_tx_mac_addr  : tD48_x6;
        remote_rx_mac_addr  : tD48_x6;
    end record;    
    
    type tLAN_PARA_IN_x2    is array(1 downto 0) of tLAN_PARA_IN;
    type tLAN_PARA_OUT_x2   is array(1 downto 0) of tLAN_PARA_OUT;

end package;
