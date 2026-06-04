--Copyright 1986-2016 Xilinx, Inc. All Rights Reserved.
----------------------------------------------------------------------------------
--Tool Version: Vivado v.2016.4 (win64) Build 1756540 Mon Jan 23 19:11:23 MST 2017
--Date        : Thu Jul 05 16:22:41 2018
--Host        : lgx-PC running 64-bit Service Pack 1  (build 7601)
--Command     : generate_target Microblaze_ss_wrapper.bd
--Design      : Microblaze_ss_wrapper
--Purpose     : IP block netlist
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
library UNISIM;
use UNISIM.VCOMPONENTS.ALL;
entity Microblaze_ss_wrapper is
  port (
    BRAM_PORT_USER_addr : in STD_LOGIC_VECTOR ( 31 downto 0 );
    BRAM_PORT_USER_clk : in STD_LOGIC;
    BRAM_PORT_USER_din : in STD_LOGIC_VECTOR ( 31 downto 0 );
    BRAM_PORT_USER_dout : out STD_LOGIC_VECTOR ( 31 downto 0 );
    BRAM_PORT_USER_en : in STD_LOGIC;
    BRAM_PORT_USER_rst : in STD_LOGIC;
    BRAM_PORT_USER_we : in STD_LOGIC_VECTOR ( 3 downto 0 );
    UART_rxd : in STD_LOGIC;
    UART_txd : out STD_LOGIC;
    USER_AXI_araddr : out STD_LOGIC_VECTOR ( 31 downto 0 );
    USER_AXI_arprot : out STD_LOGIC_VECTOR ( 2 downto 0 );
    USER_AXI_arready : in STD_LOGIC_VECTOR ( 0 to 0 );
    USER_AXI_arvalid : out STD_LOGIC_VECTOR ( 0 to 0 );
    USER_AXI_awaddr : out STD_LOGIC_VECTOR ( 31 downto 0 );
    USER_AXI_awprot : out STD_LOGIC_VECTOR ( 2 downto 0 );
    USER_AXI_awready : in STD_LOGIC_VECTOR ( 0 to 0 );
    USER_AXI_awvalid : out STD_LOGIC_VECTOR ( 0 to 0 );
    USER_AXI_bready : out STD_LOGIC_VECTOR ( 0 to 0 );
    USER_AXI_bresp : in STD_LOGIC_VECTOR ( 1 downto 0 );
    USER_AXI_bvalid : in STD_LOGIC_VECTOR ( 0 to 0 );
    USER_AXI_rdata : in STD_LOGIC_VECTOR ( 31 downto 0 );
    USER_AXI_rready : out STD_LOGIC_VECTOR ( 0 to 0 );
    USER_AXI_rresp : in STD_LOGIC_VECTOR ( 1 downto 0 );
    USER_AXI_rvalid : in STD_LOGIC_VECTOR ( 0 to 0 );
    USER_AXI_wdata : out STD_LOGIC_VECTOR ( 31 downto 0 );
    USER_AXI_wready : in STD_LOGIC_VECTOR ( 0 to 0 );
    USER_AXI_wstrb : out STD_LOGIC_VECTOR ( 3 downto 0 );
    USER_AXI_wvalid : out STD_LOGIC_VECTOR ( 0 to 0 );
    iCLK_100M : in STD_LOGIC;
    iDCM_LOCKED : in STD_LOGIC;
    iIRQ : in STD_LOGIC_VECTOR ( 0 to 0 );
    iRESET_N : in STD_LOGIC
  );
end Microblaze_ss_wrapper;

architecture STRUCTURE of Microblaze_ss_wrapper is
  component Microblaze_ss is
  port (
    UART_rxd : in STD_LOGIC;
    UART_txd : out STD_LOGIC;
    iCLK_100M : in STD_LOGIC;
    iRESET_N : in STD_LOGIC;
    iIRQ : in STD_LOGIC_VECTOR ( 0 to 0 );
    iDCM_LOCKED : in STD_LOGIC;
    USER_AXI_awaddr : out STD_LOGIC_VECTOR ( 31 downto 0 );
    USER_AXI_awprot : out STD_LOGIC_VECTOR ( 2 downto 0 );
    USER_AXI_awvalid : out STD_LOGIC_VECTOR ( 0 to 0 );
    USER_AXI_awready : in STD_LOGIC_VECTOR ( 0 to 0 );
    USER_AXI_wdata : out STD_LOGIC_VECTOR ( 31 downto 0 );
    USER_AXI_wstrb : out STD_LOGIC_VECTOR ( 3 downto 0 );
    USER_AXI_wvalid : out STD_LOGIC_VECTOR ( 0 to 0 );
    USER_AXI_wready : in STD_LOGIC_VECTOR ( 0 to 0 );
    USER_AXI_bresp : in STD_LOGIC_VECTOR ( 1 downto 0 );
    USER_AXI_bvalid : in STD_LOGIC_VECTOR ( 0 to 0 );
    USER_AXI_bready : out STD_LOGIC_VECTOR ( 0 to 0 );
    USER_AXI_araddr : out STD_LOGIC_VECTOR ( 31 downto 0 );
    USER_AXI_arprot : out STD_LOGIC_VECTOR ( 2 downto 0 );
    USER_AXI_arvalid : out STD_LOGIC_VECTOR ( 0 to 0 );
    USER_AXI_arready : in STD_LOGIC_VECTOR ( 0 to 0 );
    USER_AXI_rdata : in STD_LOGIC_VECTOR ( 31 downto 0 );
    USER_AXI_rresp : in STD_LOGIC_VECTOR ( 1 downto 0 );
    USER_AXI_rvalid : in STD_LOGIC_VECTOR ( 0 to 0 );
    USER_AXI_rready : out STD_LOGIC_VECTOR ( 0 to 0 );
    BRAM_PORT_USER_addr : in STD_LOGIC_VECTOR ( 31 downto 0 );
    BRAM_PORT_USER_clk : in STD_LOGIC;
    BRAM_PORT_USER_din : in STD_LOGIC_VECTOR ( 31 downto 0 );
    BRAM_PORT_USER_dout : out STD_LOGIC_VECTOR ( 31 downto 0 );
    BRAM_PORT_USER_en : in STD_LOGIC;
    BRAM_PORT_USER_we : in STD_LOGIC_VECTOR ( 3 downto 0 );
    BRAM_PORT_USER_rst : in STD_LOGIC
  );
  end component Microblaze_ss;
begin
Microblaze_ss_i: component Microblaze_ss
     port map (
      BRAM_PORT_USER_addr(31 downto 0) => BRAM_PORT_USER_addr(31 downto 0),
      BRAM_PORT_USER_clk => BRAM_PORT_USER_clk,
      BRAM_PORT_USER_din(31 downto 0) => BRAM_PORT_USER_din(31 downto 0),
      BRAM_PORT_USER_dout(31 downto 0) => BRAM_PORT_USER_dout(31 downto 0),
      BRAM_PORT_USER_en => BRAM_PORT_USER_en,
      BRAM_PORT_USER_rst => BRAM_PORT_USER_rst,
      BRAM_PORT_USER_we(3 downto 0) => BRAM_PORT_USER_we(3 downto 0),
      UART_rxd => UART_rxd,
      UART_txd => UART_txd,
      USER_AXI_araddr(31 downto 0) => USER_AXI_araddr(31 downto 0),
      USER_AXI_arprot(2 downto 0) => USER_AXI_arprot(2 downto 0),
      USER_AXI_arready(0) => USER_AXI_arready(0),
      USER_AXI_arvalid(0) => USER_AXI_arvalid(0),
      USER_AXI_awaddr(31 downto 0) => USER_AXI_awaddr(31 downto 0),
      USER_AXI_awprot(2 downto 0) => USER_AXI_awprot(2 downto 0),
      USER_AXI_awready(0) => USER_AXI_awready(0),
      USER_AXI_awvalid(0) => USER_AXI_awvalid(0),
      USER_AXI_bready(0) => USER_AXI_bready(0),
      USER_AXI_bresp(1 downto 0) => USER_AXI_bresp(1 downto 0),
      USER_AXI_bvalid(0) => USER_AXI_bvalid(0),
      USER_AXI_rdata(31 downto 0) => USER_AXI_rdata(31 downto 0),
      USER_AXI_rready(0) => USER_AXI_rready(0),
      USER_AXI_rresp(1 downto 0) => USER_AXI_rresp(1 downto 0),
      USER_AXI_rvalid(0) => USER_AXI_rvalid(0),
      USER_AXI_wdata(31 downto 0) => USER_AXI_wdata(31 downto 0),
      USER_AXI_wready(0) => USER_AXI_wready(0),
      USER_AXI_wstrb(3 downto 0) => USER_AXI_wstrb(3 downto 0),
      USER_AXI_wvalid(0) => USER_AXI_wvalid(0),
      iCLK_100M => iCLK_100M,
      iDCM_LOCKED => iDCM_LOCKED,
      iIRQ(0) => iIRQ(0),
      iRESET_N => iRESET_N
    );
end STRUCTURE;
