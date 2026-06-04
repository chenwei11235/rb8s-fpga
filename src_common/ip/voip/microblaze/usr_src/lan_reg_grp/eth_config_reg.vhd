-----------------------------------------------------------------------------------------
-- Description
--  eth0/1 register group:
--  offset      name        description
--  0x000        con_reg     control register
--                          bit0:   recv_fifo reset 
--                          bit1:   send_fifo reset
--                          bit2:   receive ack
--                          bit3:   transmit request
--                          bit31-4:   rsvd
--  0x004        status      FPGA fifo status
--                          bit3-0: receive error status
--                          bit7-4: transmit error status
--  0x008        stream_en  bit5-0: stream 0 - stream 5 enable; 1:enable; 0:disable
--  0x010        recv_length received data number,count in bytes
--  0x014        recv_data   address of receive fifo read data 
--  0x018        send_length transmitted data nmuber,count in bytes
--  0x01c        send_data   address of transmit fifo write data

--  0x100        r0mac_addrh  remote mac high address 
--  0x104        r0mac_addrl  remote mac low address
--  0x110        Loc0ipaddr   1st tx stream local ip address
--  ...
--  0x124        Loc5ipaddr   6th tx stream local ip address
--  0x130        1st rx stream local ip address
--  ...
--  0x144        6th rx stream local ip address
--  0x150        1st tx stream remote ip address
--  ...
--  0x164        6th tx stream remote ip address
--  0x170        1st rx stream remote ip address
--  ...
--  0x184        6th rx stream remote ip address
--  0x190        tx_r1mac_addrh  remote tx mac high address 
--  0x194        tx_r1mac_addrl  remote tx mac low address
--  ...
--  0x1b8        tx_r5mac_addrh  remote tx mac high address 
--  0x1bc        tx_r5mac_addrl  remote tx mac low address
--  0x1c0        rx_r1mac_addrh  remote rx mac high address 
--  0x1c4        rx_r1mac_addrl  remote rx mac low address
--  ...
--  0x1e8        rx_r5mac_addrh  remote rx mac high address 
--  0x1ec        rx_r5mac_addrl  remote rx mac low address
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  ligx      2018/05/23  Initial Draft
-- 1.2  ligx      2018/07/03  update register address space
-- 1.3  ligx      2018/07/11  Add iLAN_PARA_IN.remote_rx_ip_addr and iLAN_PARA_IN.local_rx_ip_addr
-- 1.4  ligx      2018/07/24  Add remote_rx_mac_addr in oLAN_PARA_OUT and tx_stream_enable in iLAN_PARA_IN
-----------------------------------------------------------------------------------------

--^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;
--^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

library work;
use work.lan_proc_pkg.all;

entity eth_config_reg is
generic(
    gBASE_ADDR          : std_logic_vector(15 downto 0)   := x"0000"
    );
port (
    iSYS_RESET          : in    std_logic;                      -- active high
    iREG_CLK            : in    std_logic;
    -----------  from microblaze axi reg_grp -------------
    iREG_WADDR          : in    std_logic_vector(31 downto 0);
    iREG_WEN            : in    std_logic;
    iREG_WEN_BE         : in    std_logic_vector(3 downto 0);
    iREG_WDATA          : in    std_logic_vector(31 downto 0);
    iREG_RADDR          : in    std_logic_vector(31 downto 0);
    iREG_REN            : in    std_logic;   
    oREG_RDATA          : out   std_logic_vector(31 downto 0);
    
    iFIFO_RD_LENGTH     : in    std_logic_vector(10 downto 0);  --indicate length received package(32bit) 
    iFIFO_RD_ERR_STAT   : in    std_logic_vector(3 downto 0);
    oFIFO_RD_RST        : out   std_logic;
    oFIFO_RD_ACK        : out   std_logic;      --active one clock
    oFIFO_RD_EN         : out   std_logic;
    iFIFO_RD_DATA       : in    std_logic_vector(31 downto 0);
    
    oFIFO_WR_LENGTH     : out   std_logic_vector(10 downto 0);
    iFIFO_WR_ERR_STAT   : in    std_logic_vector(3 downto 0);
    oFIFO_WR_RST        : out   std_logic;
    oFIFO_WR_REQ        : out   std_logic; 
    oFIFO_WR_EN         : out   std_logic;
    oFIFO_WR_DATA       : out   std_logic_vector(31 downto 0);
    iLAN_PARA_IN        : in    tLAN_PARA_IN;
    oLAN_PARA_OUT       : out   tLAN_PARA_OUT
);
end eth_config_reg;

architecture RTL of eth_config_reg is
    
    signal reg_rdata        : std_logic_vector(31 downto 0);
    signal debug_reg        : std_logic_vector(31 downto 0);  
    signal  reg_rd_sel      : std_logic;
    signal  reg_wr_sel      : std_logic;
    signal  reg_rd_en       : std_logic;
    signal  reg_wr_en       : std_logic; 
    signal  rd_ack          : std_logic;
    signal  rd_ack_d1       : std_logic;
  
begin    
    reg_rd_sel      <= '1' when iREG_RADDR(15 downto 12) = gBASE_ADDR(15 downto 12) else '0';
    --reg_rd_en       <= reg_rd_sel;
    reg_rd_en       <= reg_rd_sel and iREG_REN;
    
    reg_wr_sel      <= '1' when iREG_WADDR(15 downto 12) = gBASE_ADDR(15 downto 12) else '0';
    reg_wr_en       <= reg_wr_sel and iREG_WEN;  
     
    -------------------------------------------------
    -- microblaze write register  (Parallel, 32 bits)
    -------------------------------------------------
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            rd_ack_d1   <= rd_ack;
            if (reg_wr_en='1') then
                case iREG_WADDR(11 downto 0) is 
                when x"000" =>
                    if(iREG_WEN_BE(0) = '1') then
                        oFIFO_RD_RST    <= iREG_WDATA(0);
                        oFIFO_WR_RST    <= iREG_WDATA(1);
                        rd_ack          <= iREG_WDATA(2); 
                        oFIFO_WR_REQ    <= iREG_WDATA(3);   
                    end if;                                   
                --tx length
                when x"018"  =>
                    if(iREG_WEN_BE(1) = '1') then
                        oFIFO_WR_LENGTH(10 downto 8) <= iREG_WDATA(10 downto 8); 
                    end if;
                    if(iREG_WEN_BE(0) = '1') then
                        oFIFO_WR_LENGTH(7 downto 0)  <= iREG_WDATA(7 downto 0); 
                    end if;
                --tx fifo write data
                when x"01c"  =>
                    if(iREG_WEN_BE(3) = '1') then
                        oFIFO_WR_DATA(31 downto 24) <= iREG_WDATA(31 downto 24) ; 
                    end if;
                    if(iREG_WEN_BE(2) = '1') then
                        oFIFO_WR_DATA(23 downto 16) <= iREG_WDATA(23 downto 16); 
                    end if;
                    if(iREG_WEN_BE(1) = '1') then
                        oFIFO_WR_DATA(15 downto 8)  <= iREG_WDATA(15 downto 8); 
                    end if;
                    if(iREG_WEN_BE(0) = '1') then
                        oFIFO_WR_DATA(7 downto 0)   <= iREG_WDATA(7 downto 0); 
                    end if;                     
                    oFIFO_WR_EN <= '1';  
                
                --tx remote mac address
                when x"190"  =>          --1st remote mac address high bytes
                    if(iREG_WEN_BE(1) = '1') then
                        oLAN_PARA_OUT.remote_tx_mac_addr(0)(47 downto 40)  <= iREG_WDATA(15 downto 8) ; 
                    end if;
                    if(iREG_WEN_BE(0) = '1') then
                        oLAN_PARA_OUT.remote_tx_mac_addr(0)(39 downto 32)   <= iREG_WDATA(7 downto 0); 
                    end if;
                when x"194"  =>
                    if(iREG_WEN_BE(3) = '1') then
                       oLAN_PARA_OUT.remote_tx_mac_addr(0)(31 downto 24)   <= iREG_WDATA(31 downto 24) ; 
                    end if;
                    if(iREG_WEN_BE(2) = '1') then
                       oLAN_PARA_OUT.remote_tx_mac_addr(0)(23 downto 16)   <= iREG_WDATA(23 downto 16); 
                    end if; 
                    if(iREG_WEN_BE(1) = '1') then
                      oLAN_PARA_OUT.remote_tx_mac_addr(0)(15 downto 8)     <= iREG_WDATA(15 downto 8) ; 
                    end if;
                    if(iREG_WEN_BE(0) = '1') then
                      oLAN_PARA_OUT.remote_tx_mac_addr(0)(7 downto 0)      <= iREG_WDATA(7 downto 0); 
                    end if; 
                                                      
                when x"198"  =>          
                    if(iREG_WEN_BE(1) = '1') then
                      oLAN_PARA_OUT.remote_tx_mac_addr(1)(47 downto 40)  <= iREG_WDATA(15 downto 8) ; 
                    end if;
                    if(iREG_WEN_BE(0) = '1') then
                      oLAN_PARA_OUT.remote_tx_mac_addr(1)(39 downto 32)   <= iREG_WDATA(7 downto 0); 
                    end if;
                when x"19c"  =>
                    if(iREG_WEN_BE(3) = '1') then
                        oLAN_PARA_OUT.remote_tx_mac_addr(1)(31 downto 24)   <= iREG_WDATA(31 downto 24) ; 
                    end if;
                    if(iREG_WEN_BE(2) = '1') then
                        oLAN_PARA_OUT.remote_tx_mac_addr(1)(23 downto 16)   <= iREG_WDATA(23 downto 16); 
                    end if; 
                    if(iREG_WEN_BE(1) = '1') then
                        oLAN_PARA_OUT.remote_tx_mac_addr(1)(15 downto 8)     <= iREG_WDATA(15 downto 8) ; 
                    end if;
                    if(iREG_WEN_BE(0) = '1') then
                        oLAN_PARA_OUT.remote_tx_mac_addr(1)(7 downto 0)      <= iREG_WDATA(7 downto 0); 
                    end if;
                    
                when x"1a0"  =>          
                    if(iREG_WEN_BE(1) = '1') then
                        oLAN_PARA_OUT.remote_tx_mac_addr(2)(47 downto 40)  <= iREG_WDATA(15 downto 8) ; 
                    end if;
                    if(iREG_WEN_BE(0) = '1') then
                        oLAN_PARA_OUT.remote_tx_mac_addr(2)(39 downto 32)   <= iREG_WDATA(7 downto 0); 
                    end if;
                when x"1a4"  =>
                    if(iREG_WEN_BE(3) = '1') then
                       oLAN_PARA_OUT.remote_tx_mac_addr(2)(31 downto 24)   <= iREG_WDATA(31 downto 24) ; 
                    end if;
                    if(iREG_WEN_BE(2) = '1') then
                       oLAN_PARA_OUT.remote_tx_mac_addr(2)(23 downto 16)   <= iREG_WDATA(23 downto 16); 
                    end if; 
                    if(iREG_WEN_BE(1) = '1') then
                      oLAN_PARA_OUT.remote_tx_mac_addr(2)(15 downto 8)     <= iREG_WDATA(15 downto 8) ; 
                    end if;
                    if(iREG_WEN_BE(0) = '1') then
                      oLAN_PARA_OUT.remote_tx_mac_addr(2)(7 downto 0)      <= iREG_WDATA(7 downto 0); 
                    end if; 
                                                      
                when x"1a8"  =>          
                    if(iREG_WEN_BE(1) = '1') then
                      oLAN_PARA_OUT.remote_tx_mac_addr(3)(47 downto 40)  <= iREG_WDATA(15 downto 8) ; 
                    end if;
                    if(iREG_WEN_BE(0) = '1') then
                      oLAN_PARA_OUT.remote_tx_mac_addr(3)(39 downto 32)   <= iREG_WDATA(7 downto 0); 
                    end if;
                when x"1ac"  =>
                    if(iREG_WEN_BE(3) = '1') then
                        oLAN_PARA_OUT.remote_tx_mac_addr(3)(31 downto 24)   <= iREG_WDATA(31 downto 24) ; 
                    end if;
                    if(iREG_WEN_BE(2) = '1') then
                        oLAN_PARA_OUT.remote_tx_mac_addr(3)(23 downto 16)   <= iREG_WDATA(23 downto 16); 
                    end if; 
                    if(iREG_WEN_BE(1) = '1') then
                        oLAN_PARA_OUT.remote_tx_mac_addr(3)(15 downto 8)     <= iREG_WDATA(15 downto 8) ; 
                    end if;
                    if(iREG_WEN_BE(0) = '1') then
                        oLAN_PARA_OUT.remote_tx_mac_addr(3)(7 downto 0)      <= iREG_WDATA(7 downto 0); 
                    end if; 
                
                when x"1b0"  =>          
                    if(iREG_WEN_BE(1) = '1') then
                        oLAN_PARA_OUT.remote_tx_mac_addr(4)(47 downto 40)  <= iREG_WDATA(15 downto 8) ; 
                    end if;
                    if(iREG_WEN_BE(0) = '1') then
                        oLAN_PARA_OUT.remote_tx_mac_addr(4)(39 downto 32)   <= iREG_WDATA(7 downto 0); 
                    end if;
                when x"1b4"  =>
                    if(iREG_WEN_BE(3) = '1') then
                       oLAN_PARA_OUT.remote_tx_mac_addr(4)(31 downto 24)   <= iREG_WDATA(31 downto 24) ; 
                    end if;
                    if(iREG_WEN_BE(2) = '1') then
                       oLAN_PARA_OUT.remote_tx_mac_addr(4)(23 downto 16)   <= iREG_WDATA(23 downto 16); 
                    end if; 
                    if(iREG_WEN_BE(1) = '1') then
                      oLAN_PARA_OUT.remote_tx_mac_addr(4)(15 downto 8)     <= iREG_WDATA(15 downto 8) ; 
                    end if;
                    if(iREG_WEN_BE(0) = '1') then
                      oLAN_PARA_OUT.remote_tx_mac_addr(4)(7 downto 0)      <= iREG_WDATA(7 downto 0); 
                    end if; 
                                                      
                when x"1b8"  =>          
                    if(iREG_WEN_BE(1) = '1') then
                      oLAN_PARA_OUT.remote_tx_mac_addr(5)(47 downto 40)  <= iREG_WDATA(15 downto 8) ; 
                    end if;
                    if(iREG_WEN_BE(0) = '1') then
                      oLAN_PARA_OUT.remote_tx_mac_addr(5)(39 downto 32)   <= iREG_WDATA(7 downto 0); 
                    end if;
                when x"1bc"  =>
                    if(iREG_WEN_BE(3) = '1') then
                        oLAN_PARA_OUT.remote_tx_mac_addr(5)(31 downto 24)   <= iREG_WDATA(31 downto 24) ; 
                    end if;
                    if(iREG_WEN_BE(2) = '1') then
                        oLAN_PARA_OUT.remote_tx_mac_addr(5)(23 downto 16)   <= iREG_WDATA(23 downto 16); 
                    end if; 
                    if(iREG_WEN_BE(1) = '1') then
                        oLAN_PARA_OUT.remote_tx_mac_addr(5)(15 downto 8)     <= iREG_WDATA(15 downto 8) ; 
                    end if;
                    if(iREG_WEN_BE(0) = '1') then
                        oLAN_PARA_OUT.remote_tx_mac_addr(5)(7 downto 0)      <= iREG_WDATA(7 downto 0); 
                    end if;  
                                    
                --rx remote mac address
                when x"1c0"  =>          --1st remote mac address high bytes
                    if(iREG_WEN_BE(1) = '1') then
                        oLAN_PARA_OUT.remote_rx_mac_addr(0)(47 downto 40)  <= iREG_WDATA(15 downto 8) ; 
                    end if;
                    if(iREG_WEN_BE(0) = '1') then
                        oLAN_PARA_OUT.remote_rx_mac_addr(0)(39 downto 32)   <= iREG_WDATA(7 downto 0); 
                    end if;
                when x"1c4"  =>
                    if(iREG_WEN_BE(3) = '1') then
                       oLAN_PARA_OUT.remote_rx_mac_addr(0)(31 downto 24)   <= iREG_WDATA(31 downto 24) ; 
                    end if;
                    if(iREG_WEN_BE(2) = '1') then
                       oLAN_PARA_OUT.remote_rx_mac_addr(0)(23 downto 16)   <= iREG_WDATA(23 downto 16); 
                    end if; 
                    if(iREG_WEN_BE(1) = '1') then
                      oLAN_PARA_OUT.remote_rx_mac_addr(0)(15 downto 8)     <= iREG_WDATA(15 downto 8) ; 
                    end if;
                    if(iREG_WEN_BE(0) = '1') then
                      oLAN_PARA_OUT.remote_rx_mac_addr(0)(7 downto 0)      <= iREG_WDATA(7 downto 0); 
                    end if; 
                                                      
                when x"1c8"  =>          
                    if(iREG_WEN_BE(1) = '1') then
                      oLAN_PARA_OUT.remote_rx_mac_addr(1)(47 downto 40)  <= iREG_WDATA(15 downto 8) ; 
                    end if;
                    if(iREG_WEN_BE(0) = '1') then
                      oLAN_PARA_OUT.remote_rx_mac_addr(1)(39 downto 32)   <= iREG_WDATA(7 downto 0); 
                    end if;
                when x"1cc"  =>
                    if(iREG_WEN_BE(3) = '1') then
                        oLAN_PARA_OUT.remote_rx_mac_addr(1)(31 downto 24)   <= iREG_WDATA(31 downto 24) ; 
                    end if;
                    if(iREG_WEN_BE(2) = '1') then
                        oLAN_PARA_OUT.remote_rx_mac_addr(1)(23 downto 16)   <= iREG_WDATA(23 downto 16); 
                    end if; 
                    if(iREG_WEN_BE(1) = '1') then
                        oLAN_PARA_OUT.remote_rx_mac_addr(1)(15 downto 8)     <= iREG_WDATA(15 downto 8) ; 
                    end if;
                    if(iREG_WEN_BE(0) = '1') then
                        oLAN_PARA_OUT.remote_rx_mac_addr(1)(7 downto 0)      <= iREG_WDATA(7 downto 0); 
                    end if;
                    
                when x"1d0"  =>          
                    if(iREG_WEN_BE(1) = '1') then
                        oLAN_PARA_OUT.remote_rx_mac_addr(2)(47 downto 40)  <= iREG_WDATA(15 downto 8) ; 
                    end if;
                    if(iREG_WEN_BE(0) = '1') then
                        oLAN_PARA_OUT.remote_rx_mac_addr(2)(39 downto 32)   <= iREG_WDATA(7 downto 0); 
                    end if;
                when x"1d4"  =>
                    if(iREG_WEN_BE(3) = '1') then
                       oLAN_PARA_OUT.remote_rx_mac_addr(2)(31 downto 24)   <= iREG_WDATA(31 downto 24) ; 
                    end if;
                    if(iREG_WEN_BE(2) = '1') then
                       oLAN_PARA_OUT.remote_rx_mac_addr(2)(23 downto 16)   <= iREG_WDATA(23 downto 16); 
                    end if; 
                    if(iREG_WEN_BE(1) = '1') then
                      oLAN_PARA_OUT.remote_rx_mac_addr(2)(15 downto 8)     <= iREG_WDATA(15 downto 8) ; 
                    end if;
                    if(iREG_WEN_BE(0) = '1') then
                      oLAN_PARA_OUT.remote_rx_mac_addr(2)(7 downto 0)      <= iREG_WDATA(7 downto 0); 
                    end if; 
                                                      
                when x"1d8"  =>          
                    if(iREG_WEN_BE(1) = '1') then
                      oLAN_PARA_OUT.remote_rx_mac_addr(3)(47 downto 40)  <= iREG_WDATA(15 downto 8) ; 
                    end if;
                    if(iREG_WEN_BE(0) = '1') then
                      oLAN_PARA_OUT.remote_rx_mac_addr(3)(39 downto 32)   <= iREG_WDATA(7 downto 0); 
                    end if;
                when x"1dc"  =>
                    if(iREG_WEN_BE(3) = '1') then
                        oLAN_PARA_OUT.remote_rx_mac_addr(3)(31 downto 24)   <= iREG_WDATA(31 downto 24) ; 
                    end if;
                    if(iREG_WEN_BE(2) = '1') then
                        oLAN_PARA_OUT.remote_rx_mac_addr(3)(23 downto 16)   <= iREG_WDATA(23 downto 16); 
                    end if; 
                    if(iREG_WEN_BE(1) = '1') then
                        oLAN_PARA_OUT.remote_rx_mac_addr(3)(15 downto 8)     <= iREG_WDATA(15 downto 8) ; 
                    end if;
                    if(iREG_WEN_BE(0) = '1') then
                        oLAN_PARA_OUT.remote_rx_mac_addr(3)(7 downto 0)      <= iREG_WDATA(7 downto 0); 
                    end if; 
                
                when x"1e0"  =>          
                    if(iREG_WEN_BE(1) = '1') then
                        oLAN_PARA_OUT.remote_rx_mac_addr(4)(47 downto 40)  <= iREG_WDATA(15 downto 8) ; 
                    end if;
                    if(iREG_WEN_BE(0) = '1') then
                        oLAN_PARA_OUT.remote_rx_mac_addr(4)(39 downto 32)   <= iREG_WDATA(7 downto 0); 
                    end if;
                when x"1e4"  =>
                    if(iREG_WEN_BE(3) = '1') then
                       oLAN_PARA_OUT.remote_rx_mac_addr(4)(31 downto 24)   <= iREG_WDATA(31 downto 24) ; 
                    end if;
                    if(iREG_WEN_BE(2) = '1') then
                       oLAN_PARA_OUT.remote_rx_mac_addr(4)(23 downto 16)   <= iREG_WDATA(23 downto 16); 
                    end if; 
                    if(iREG_WEN_BE(1) = '1') then
                      oLAN_PARA_OUT.remote_rx_mac_addr(4)(15 downto 8)     <= iREG_WDATA(15 downto 8) ; 
                    end if;
                    if(iREG_WEN_BE(0) = '1') then
                      oLAN_PARA_OUT.remote_rx_mac_addr(4)(7 downto 0)      <= iREG_WDATA(7 downto 0); 
                    end if; 
                                                      
                when x"1e8"  =>          
                    if(iREG_WEN_BE(1) = '1') then
                      oLAN_PARA_OUT.remote_rx_mac_addr(5)(47 downto 40)  <= iREG_WDATA(15 downto 8) ; 
                    end if;
                    if(iREG_WEN_BE(0) = '1') then
                      oLAN_PARA_OUT.remote_rx_mac_addr(5)(39 downto 32)   <= iREG_WDATA(7 downto 0); 
                    end if;
                when x"1ec"  =>
                    if(iREG_WEN_BE(3) = '1') then
                        oLAN_PARA_OUT.remote_rx_mac_addr(5)(31 downto 24)   <= iREG_WDATA(31 downto 24) ; 
                    end if;
                    if(iREG_WEN_BE(2) = '1') then
                        oLAN_PARA_OUT.remote_rx_mac_addr(5)(23 downto 16)   <= iREG_WDATA(23 downto 16); 
                    end if; 
                    if(iREG_WEN_BE(1) = '1') then
                        oLAN_PARA_OUT.remote_rx_mac_addr(5)(15 downto 8)     <= iREG_WDATA(15 downto 8) ; 
                    end if;
                    if(iREG_WEN_BE(0) = '1') then
                        oLAN_PARA_OUT.remote_rx_mac_addr(5)(7 downto 0)      <= iREG_WDATA(7 downto 0); 
                    end if;                
                -- Undefined
                when others => null;
                end case;
            else
                oFIFO_WR_EN <= '0'; 
            end if;
        end if;
    end process;
    oFIFO_RD_ACK    <= not rd_ack_d1 and rd_ack;
    ------------------------------------------------
    --microblaze read register from external(Parallel, 32 bits)
    ------------------------------------------------
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            if(reg_rd_sel = '1') then
                case iREG_RADDR(11 downto 0) is  
                when x"004"  =>
                    reg_rdata   <= (others=>'0');
                    reg_rdata(7 downto 0)   <= iFIFO_WR_ERR_STAT & iFIFO_RD_ERR_STAT;   
                when x"008"  =>
                    reg_rdata   <= (others=>'0');
                    reg_rdata(5 downto 0)   <= iLAN_PARA_IN.tx_stream_enable;                
                when x"010"  => 
                    reg_rdata   <= (others=>'0');
                    reg_rdata(10 downto 0)   <= iFIFO_RD_LENGTH;    
                when x"014"  =>
                    reg_rdata   <= iFIFO_RD_DATA;  
                    
                when x"100"  => --local mac address high bytes
                    reg_rdata   <= (others=>'0');
                    reg_rdata(15 downto 0)  <= iLAN_PARA_IN.local_mac_addr(47 downto 32);
                when x"104"  =>  --local mac address low bytes
                    reg_rdata               <= iLAN_PARA_IN.local_mac_addr(31 downto 0);
                --tx local ip address     
                when x"110"  =>  --1st 
                    reg_rdata   <= iLAN_PARA_IN.local_tx_ip_addr(0);
                when x"114"  => 
                    reg_rdata   <= iLAN_PARA_IN.local_tx_ip_addr(1);
                when x"118"  => 
                    reg_rdata   <= iLAN_PARA_IN.local_tx_ip_addr(2);
                when x"11c"  => 
                    reg_rdata   <= iLAN_PARA_IN.local_tx_ip_addr(3);
                when x"120"  => 
                    reg_rdata   <= iLAN_PARA_IN.local_tx_ip_addr(4);
                when x"124"  =>  --6th 
                    reg_rdata   <= iLAN_PARA_IN.local_tx_ip_addr(5);
                    
                --rx local ip address
                when x"130"  =>  --1st 
                    reg_rdata   <= iLAN_PARA_IN.local_rx_ip_addr(0);
                when x"134"  => 
                    reg_rdata   <= iLAN_PARA_IN.local_rx_ip_addr(1);
                when x"138"  => 
                    reg_rdata   <= iLAN_PARA_IN.local_rx_ip_addr(2);
                when x"13c"  => 
                    reg_rdata   <= iLAN_PARA_IN.local_rx_ip_addr(3);
                when x"140"  => 
                    reg_rdata   <= iLAN_PARA_IN.local_rx_ip_addr(4);
                when x"144"  =>  --6th 
                    reg_rdata   <= iLAN_PARA_IN.local_rx_ip_addr(5);
                                                        
                --tx remote ip address    
                when x"150" => 
                    reg_rdata   <= iLAN_PARA_IN.remote_tx_ip_addr(0); 
                when x"154" =>  --tx remote ip address
                    reg_rdata   <= iLAN_PARA_IN.remote_tx_ip_addr(1);
                when x"158" =>  --tx remote ip address
                    reg_rdata   <= iLAN_PARA_IN.remote_tx_ip_addr(2);
                when x"15c" =>  --tx remote ip address
                    reg_rdata   <= iLAN_PARA_IN.remote_tx_ip_addr(3);
                when x"160" =>  --tx remote ip address
                    reg_rdata   <= iLAN_PARA_IN.remote_tx_ip_addr(4);
                when x"164" =>  --tx remote ip address
                    reg_rdata   <= iLAN_PARA_IN.remote_tx_ip_addr(5);
                    
                --rx remote ip address    
                when x"170" => 
                   reg_rdata   <= iLAN_PARA_IN.remote_rx_ip_addr(0); 
                when x"174" =>  --tx remote ip address
                   reg_rdata   <= iLAN_PARA_IN.remote_rx_ip_addr(1);
                when x"178" =>  --tx remote ip address
                   reg_rdata   <= iLAN_PARA_IN.remote_rx_ip_addr(2);
                when x"17c" =>  --tx remote ip address
                   reg_rdata   <= iLAN_PARA_IN.remote_rx_ip_addr(3);
                when x"180" =>  --tx remote ip address
                   reg_rdata   <= iLAN_PARA_IN.remote_rx_ip_addr(4);
                when x"184" =>  --tx remote ip address
                   reg_rdata   <= iLAN_PARA_IN.remote_rx_ip_addr(5);
                                        
                -- Undefined
                when others =>  reg_rdata               <= (others=>'0');   
                end case;
            else
                reg_rdata       <= (others=>'0');               
            end if;
        end if;
    end process;
    
    oFIFO_RD_EN <= '1' when reg_rd_en = '1' and iREG_RADDR(7 downto 0) = x"14" else '0';
    oREG_RDATA  <= reg_rdata;   

end RTL;