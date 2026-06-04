-----------------------------------------------------------------------------------------
-- Description
--  
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  ZK      2017/12/11  Initial Draft
-- 1.2  ZK      2017/12/13  Add HDMI 2.0 related registers
-- 1.3  ZK      2017/12/25  Add registers for video source selection and tsg_rx controls
-- 1.4  ZK      2018/01/10  Extend tsg_rx_type to 4 bits
-- 1.5  LGX     2018/01/17  Add registers sdi_rx_std
-- 1.6  ZK      2018/01/22  Add registers sdi_rx_pres
-- 1.7  ZK      2018/02/08  Change sdi_tx_src/hdmi20_tx_src etc to 5b width
-- 1.8  ligx    2018/03/12  Add AES/Analog routing register
-- 1.9  ligx	2018/03/30  Add HDMI 1.3 Status
-- 1.10 ligx    2018/04/04  Add Headphone out routing register;
-- 1.11 ZK      2018/04/19  Add registers for HDMI 1.3 Tx
--                          Extend tally registers to 12 bits
-- 1.12 ligx    2018/05/22  Add hdmi1.3 audio pres status
-- 1.13 ligx    2018/0719   Add mb_watchdog_disable
-- 1.14 ligx    2018/08/02  Add cmpst in/out status and control register
-- 1.15 ZK      2018/08/15  Add register sdi_tx_src(10) and sdi_tx_src(11)
-- 1.16 ligx    2018/08/21  Add register for aes/analog
-- 1.17	ligx	2018/08/31	Add ana_rx_conv_en and ana_tx_conv_en
-- 1.18 ligx    2018/09/17  Add register aes_rx_pres and aes_rx_Dolby type
-- 1.19 ZK      2018/09/19  Add sdi_tx_mode for UHD-SDI on RB8S
-- 1.20 ZK      2018/10/04  Add uhd2hd_1_src_sel and uhd2hd_2_src_sel
-- 1.21 ligx    2018/11/14  Add mic control
-- 1.22 ligx    2018/12/04  Add LTC RX status register
-- 1.23 ZK      2018/12/15  Use two bits for ltc_rx_frame_rate
-- 1.24 ZK      2019/01/23  Use BRAM mechanism for reading control registers
-- 1.25 ZK      2019/03/20  Add registers for IPG product
-- 1.26 ZK      2019/03/29  Change the address of IPG registers and add ip_rx_std and mon_tx_std
-- 1.27 ligx    2019/04/28  Add sdi_tx_key_fill_sel for key/fill out routing
-- 1.28 ligx    2019/05/31  Add register sdi_rx_3g_levelb_dl
-- 1.29 ligx    2019/10/29  Add register hdmiin_yuv for switch color mode in 4K 25/30p on HDMI2.0 rx interface
-- 1.30 WYK     2019/11/23  Add the signal relay_ctrl
-----------------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

library work;
use work.port_io_cap_pkg.all;

entity port_io_reg is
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
    oREG_CTRL       : out   tPORT_IO_CTRL;
    iREG_STATUS     : in    tPORT_IO_STATUS
);
end port_io_reg;

architecture RTL of port_io_reg is
    
    signal reg_ctrl     : tPORT_IO_CTRL;
    signal reg_rdata    : std_logic_vector(31 downto 0);
    
    type tREG_BRAM is array (0 to 255) of std_logic_vector(31 downto 0);
    signal bram_readback    : tREG_BRAM;
    signal bram_wen         : std_logic;
    signal bram_waddr       : std_logic_vector(7 downto 0);
    signal bram_wdata       : std_logic_vector(31 downto 0);
    signal bram_raddr       : std_logic_vector(7 downto 0);
    signal bram_rdata       : std_logic_vector(31 downto 0);

    function addr_mapping(
            pcie_addr : std_logic_vector(11 downto 0)
        )
        return std_logic_vector is
            variable bram_addr  : std_logic_vector(7 downto 0);
        begin
            case pcie_addr is
            when x"010" => bram_addr :=x"00";
            when x"0B0" => bram_addr :=x"01";
            when x"0B4" => bram_addr :=x"02";
            when x"0B8" => bram_addr :=x"03";
            when x"0BC" => bram_addr :=x"04";
            when x"0C0" => bram_addr :=x"05";
            when x"0C4" => bram_addr :=x"06";
            when x"0C8" => bram_addr :=x"07";
            when x"0CC" => bram_addr :=x"08";
            when x"0D0" => bram_addr :=x"09";
            when x"0D4" => bram_addr :=x"0A";
            when x"0D8" => bram_addr :=x"0B";
            when x"0DC" => bram_addr :=x"0C";
            when x"208" => bram_addr :=x"10";
            when x"214" => bram_addr :=x"11";
            when x"218" => bram_addr :=x"12";
            when x"240" => bram_addr :=x"13";
            when x"244" => bram_addr :=x"14";
            when x"260" => bram_addr :=x"15";
            when x"264" => bram_addr :=x"16";
            when x"2A0" => bram_addr :=x"17";
            when x"2A4" => bram_addr :=x"18";
            when x"270" => bram_addr :=x"19";
            when x"274" => bram_addr :=x"1A";
            when x"304" => bram_addr :=x"20";
            when x"310" => bram_addr :=x"21";
            when x"318" => bram_addr :=x"22";
            when x"31C" => bram_addr :=x"23";
            when x"344" => bram_addr :=x"24";
            when x"350" => bram_addr :=x"25";
            when x"358" => bram_addr :=x"26";
            when x"35C" => bram_addr :=x"27";
            when x"360" => bram_addr :=x"28";
            when x"364" => bram_addr :=x"29";
            when x"380" => bram_addr :=x"2A";
            when x"390" => bram_addr :=x"2B";
            when others  => bram_addr :=x"FF";
            end case;
            return bram_addr;
    end addr_mapping;
                      
begin

    -- !!!! the register space starts from 0x10 because the 0x00~0x0F is occupied by the capability header

    -------------------------------------------------
    -- write access (Parallel, 32 bits)
    -------------------------------------------------
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            if (iREG_WEN='1') then
                case iREG_WADDR is
                
                -- IO direction of SDI sub
                when x"010" => 
                                if (iREG_WEN_BE(0)='1') then
                                     reg_ctrl.sdi_sub_eq0cd1(7 downto 0)    <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                     reg_ctrl.sdi_sub_eq0cd1(11 downto 8)   <= iREG_WDATA(11 downto 8);
                                end if;
                
                -- SDI Out Control
                -- SDI Out Control
                when x"0B0" => 
                                if (iREG_WEN_BE(0)='1') then
                                     reg_ctrl.sdi_tx_src(0)                 <= iREG_WDATA(4 downto 0);
                                     reg_ctrl.sdi_tx_mode(0)                <= iREG_WDATA(5);
                                     reg_ctrl.sdi_tx_key_fill_sel(0)        <= iREG_WDATA(6);
                                end if;
                when x"0B4" => 
                                if (iREG_WEN_BE(0)='1') then
                                     reg_ctrl.sdi_tx_src(1)                 <= iREG_WDATA(4 downto 0);
                                     reg_ctrl.sdi_tx_mode(1)                <= iREG_WDATA(5);
                                     reg_ctrl.sdi_tx_key_fill_sel(1)        <= iREG_WDATA(6);
                                end if;
                when x"0B8" => 
                                if (iREG_WEN_BE(0)='1') then
                                     reg_ctrl.sdi_tx_src(2)                 <= iREG_WDATA(4 downto 0);
                                     reg_ctrl.sdi_tx_key_fill_sel(2)        <= iREG_WDATA(6);
                                end if;
                when x"0BC" => 
                                if (iREG_WEN_BE(0)='1') then
                                     reg_ctrl.sdi_tx_src(3)                 <= iREG_WDATA(4 downto 0);
                                     reg_ctrl.sdi_tx_key_fill_sel(3)        <= iREG_WDATA(6);
                                end if;
                when x"0C0" => 
                                if (iREG_WEN_BE(0)='1') then
                                     reg_ctrl.sdi_tx_src(4)                 <= iREG_WDATA(4 downto 0);
                                     reg_ctrl.sdi_tx_key_fill_sel(4)        <= iREG_WDATA(6);
                                end if;
                when x"0C4" => 
                                if (iREG_WEN_BE(0)='1') then
                                     reg_ctrl.sdi_tx_src(5)                 <= iREG_WDATA(4 downto 0);
                                     reg_ctrl.sdi_tx_key_fill_sel(5)        <= iREG_WDATA(6);
                                end if;
                when x"0C8" => 
                                if (iREG_WEN_BE(0)='1') then
                                     reg_ctrl.sdi_tx_src(6)                 <= iREG_WDATA(4 downto 0);
                                     reg_ctrl.sdi_tx_key_fill_sel(6)        <= iREG_WDATA(6);
                                end if;
                when x"0CC" => 
                                if (iREG_WEN_BE(0)='1') then
                                     reg_ctrl.sdi_tx_src(7)                 <= iREG_WDATA(4 downto 0);
                                     reg_ctrl.sdi_tx_key_fill_sel(7)        <= iREG_WDATA(6);
                                end if;
                when x"0D0" => 
                                if (iREG_WEN_BE(0)='1') then
                                     reg_ctrl.sdi_tx_src(8)                 <= iREG_WDATA(4 downto 0);
                                     reg_ctrl.sdi_tx_key_fill_sel(8)        <= iREG_WDATA(6);
                                end if;
                when x"0D4" => 
                                if (iREG_WEN_BE(0)='1') then
                                     reg_ctrl.sdi_tx_src(9)                 <= iREG_WDATA(4 downto 0);
                                     reg_ctrl.sdi_tx_key_fill_sel(9)        <= iREG_WDATA(6);
                                end if;                
                when x"0D8" => 
                                if (iREG_WEN_BE(0)='1') then
                                     reg_ctrl.sdi_tx_src(10)                <= iREG_WDATA(4 downto 0);
                                     reg_ctrl.sdi_tx_mode(10)               <= iREG_WDATA(5);
                                     reg_ctrl.sdi_tx_key_fill_sel(10)       <= iREG_WDATA(6);
                                end if; 
                when x"0DC" => 
                                if (iREG_WEN_BE(0)='1') then
                                     reg_ctrl.sdi_tx_src(11)                <= iREG_WDATA(4 downto 0);
                                     reg_ctrl.sdi_tx_mode(11)               <= iREG_WDATA(5);
                                     reg_ctrl.sdi_tx_key_fill_sel(11)       <= iREG_WDATA(6);
                                end if;                                 
                -- HDMI 1.3 Status and Control
                when x"208" =>  if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.hdmi13_tx_src                  <= iREG_WDATA(4 downto 0);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.hdmi13_tx_mute                 <= iREG_WDATA(16);
                                end if;
                                                                                                                                                                 
                -- HDMI 2.0 Status and Control 
                when x"214" => if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.hdmi20_ctrl.hdmiin_yuv          <= iREG_WDATA(27);    
                                    reg_ctrl.hdmi20_ctrl.hdmiin_vid_reset    <= iREG_WDATA(28);    
                                    reg_ctrl.hdmi20_ctrl.hdmiin_aud_reset    <= iREG_WDATA(29);   
                                    reg_ctrl.hdmi20_ctrl.hdmiin_dbg_reset    <= iREG_WDATA(30);
                                    reg_ctrl.hdmi20_ctrl.mb_watchdog_disable <= iREG_WDATA(31);
                                end if;   
                when x"218" => if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.hdmi20_tx_src      <= iREG_WDATA(4 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.hdmi20_ctrl.hdmiout_aud_disable<= iREG_WDATA(12); 
                                    reg_ctrl.hdmi20_ctrl.hdmiout_aud_mute   <= iREG_WDATA(13); 
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.hdmi20_ctrl.hdmiout_vid_reset  <= iREG_WDATA(16); 
                                    reg_ctrl.hdmi20_ctrl.hdmiout_aud_reset  <= iREG_WDATA(17);
                                    reg_ctrl.hdmi20_ctrl.hdmiout_dbg_reset  <= iREG_WDATA(18);
                                end if;
                -- cmpst in Control
                when x"240" => if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.cmpst_rx_type                  <= iREG_WDATA(5 downto 4);
                                end if;                                
                -- cmpst out Control
                when x"244" => if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.cmpst_tx_src                   <= iREG_WDATA(4 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.cmpst_tx_type                  <= iREG_WDATA(9 downto 8);
                                end if; 
                                
                -- TSG Input Control                                 
                when x"260" => if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.tsg_rx_std(7 downto 0)     <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.tsg_rx_std(8)              <= iREG_WDATA(8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.tsg_rx_type                <= iREG_WDATA(19 downto 16);
                                    reg_ctrl.tsg_rx_force_blk_en        <= iREG_WDATA(20);
                                end if;                                
                -- UHD2HD Source Selection                                 
                when x"264" => if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.uhd2hd_1_src_sel           <= iREG_WDATA(1 downto 0);
                                    reg_ctrl.uhd2hd_2_src_sel           <= iREG_WDATA(5 downto 4);
                                end if;
                                
                -- IPG Registers                               
                when x"270" => if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.ip_rx_en                   <= iREG_WDATA(0);
                                    reg_ctrl.ip_rx_pres                 <= iREG_WDATA(1);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.ip_rx_std                  <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.ip_tx_en                   <= iREG_WDATA(16);
                                end if;      
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.ip_tx_src                  <= iREG_WDATA(26 downto 24);
                                end if;
                when x"274" => if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.mon_tx_src(0)              <= iREG_WDATA(4 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.mon_tx_src(1)              <= iREG_WDATA(12 downto 8);
                                end if;      
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.mon_tx_src(2)              <= iREG_WDATA(20 downto 16);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.mon_tx_src(3)              <= iREG_WDATA(28 downto 24);
                                end if;
                                             
                -- Tally
                when x"2A0" =>
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.port_tally_in1out0(7 downto 0) <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.port_tally_in1out0(11 downto 8)<= iREG_WDATA(11 downto 8);
                                end if;
                when x"2A4" =>
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.port_tally_output(7 downto 0)  <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.port_tally_output(11 downto 8) <= iREG_WDATA(11 downto 8);
                                end if;
                -- AES in ctrl
                when x"304" =>
                                if(iREG_WEN_BE(0)='1') then
                                    reg_ctrl.aes_in_type(7 downto 0)        <= iREG_WDATA(7 downto 0);
                                end if;
                                if(iREG_WEN_BE(1)='1') then
                                    reg_ctrl.aes_in_src_bypass(7 downto 0)  <= iREG_WDATA(15 downto 8);
                                end if;
                -- AES out ctrl
                when x"310" =>
                                if(iREG_WEN_BE(0)='1') then
                                    reg_ctrl.aes_out_type(7 downto 0)       <= iREG_WDATA(7 downto 0);
                                end if;
                                if(iREG_WEN_BE(1)='1') then
                                    reg_ctrl.aes_out_mute(7 downto 0)       <= iREG_WDATA(15 downto 8);
                                end if;   
                -- AES out Routing
                when x"318" =>
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.aes_out_source(0)              <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.aes_out_source(1)              <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.aes_out_source(2)              <= iREG_WDATA(23 downto 16);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.aes_out_source(3)              <= iREG_WDATA(31 downto 24);
                                end if;
                when x"31c" =>
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.aes_out_source(4)              <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.aes_out_source(5)              <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.aes_out_source(6)              <= iREG_WDATA(23 downto 16);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.aes_out_source(7)              <= iREG_WDATA(31 downto 24);
                                end if;
                -- Analog In crtl
                when x"344" =>
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.ana_in_type(7 downto 0)        <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.ana_in_src_bypass(7 downto 0)  <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.ana_rx_conv_en                 <= iREG_WDATA(16);
                                end if; 
                -- Analog Out crtl
                when x"350" =>
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.ana_out_type(7 downto 0)       <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.ana_out_mute(7 downto 0)       <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.ana_tx_conv_en                 <= iREG_WDATA(16);
                                end if; 
                -- I2S out Routing
                when x"358" =>
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.i2s_out_source(0)              <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.i2s_out_source(1)              <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.i2s_out_source(2)              <= iREG_WDATA(23 downto 16);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.i2s_out_source(3)              <= iREG_WDATA(31 downto 24);
                                end if;
                when x"35c" =>
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.i2s_out_source(4)              <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.i2s_out_source(5)              <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.i2s_out_source(6)              <= iREG_WDATA(23 downto 16);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.i2s_out_source(7)              <= iREG_WDATA(31 downto 24);
                                end if;
                -- VAOP port ctrl
                when x"360" =>
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.aes78_ltc_in_sel               <= iREG_WDATA(0);
                                    reg_ctrl.aes78_ltc_out_sel              <= iREG_WDATA(1);
                                    reg_ctrl.hp_lineout_sel                 <= iREG_WDATA(2);
                                end if;                
                -- Analog audio mic control
                when x"364" =>
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.mic_linein_sel                 <= iREG_WDATA(0);
                                    reg_ctrl.mic_48v_on_L                   <= iREG_WDATA(1);
                                    reg_ctrl.mic_48v_on_R                   <= iREG_WDATA(2);
                                    reg_ctrl.linein1_lvl_sel                <= iREG_WDATA(3);
                                    reg_ctrl.linein2_lvl_sel                <= iREG_WDATA(4);
                                    reg_ctrl.linein3_lvl_sel                <= iREG_WDATA(5);
                                end if;   
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.mic_gain_L                 <= iREG_WDATA(13 downto 8);
                                end if;  
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.mic_gain_R                 <= iREG_WDATA(21 downto 16);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.mic_para_trig              <= iREG_WDATA(31);
                                end if;
                                             
                -- headphone out routing                
                when x"380" =>
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.aud_hp_out_source              <= iREG_WDATA(7 downto 0);
                                end if;
                                
                -- bypass                
                when x"390" =>
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.relay_bypass                   <= iREG_WDATA(0);
                                end if;                                
                                
                -- Undefined
                when others => null;
                end case;
            end if;
        end if;
    end process;
    oREG_CTRL   <= reg_ctrl;
               
    ------------------------------------------------
    -- read access (Parallel, 32 bits)
    ------------------------------------------------
    bram_wen    <= iREG_WEN and (iREG_WEN_BE(0) or iREG_WEN_BE(1) or iREG_WEN_BE(2) or iREG_WEN_BE(3));
    bram_wdata  <= iREG_WDATA;
    bram_waddr  <= addr_mapping(iREG_WADDR);
    bram_raddr  <= addr_mapping(iREG_RADDR);
                                    
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            if (bram_wen='1') then
                bram_readback(conv_integer(bram_waddr)) <= bram_wdata;
            end if;
        end if;
    end process;
    
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            bram_rdata   <= bram_readback(conv_integer(bram_raddr));
        end if;
    end process;

    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            case iREG_RADDR is
                 
            -- SDI IN presence and standard of all channels
            when x"014" =>  reg_rdata              <= (others=>'0');
                            reg_rdata(11 downto 0)  <= iREG_STATUS.sdi_rx_pres;
            when x"020" =>  reg_rdata              <= (others=>'0');
                            reg_rdata(8 downto 0)   <= iREG_STATUS.sdi_rx_std(0);
                            reg_rdata(12)           <= iREG_STATUS.sdi_rx_3g_levelb_dl(0);
            when x"024" =>  reg_rdata              <= (others=>'0');
                            reg_rdata(8 downto 0)   <= iREG_STATUS.sdi_rx_std(1);
                            reg_rdata(12)           <= iREG_STATUS.sdi_rx_3g_levelb_dl(1);
            when x"028" =>  reg_rdata                <= (others=>'0');
                            reg_rdata(8 downto 0)   <= iREG_STATUS.sdi_rx_std(2);
                            reg_rdata(12)           <= iREG_STATUS.sdi_rx_3g_levelb_dl(2);
            when x"02C" =>  reg_rdata                <= (others=>'0');
                            reg_rdata(8 downto 0)   <= iREG_STATUS.sdi_rx_std(3);
                            reg_rdata(12)           <= iREG_STATUS.sdi_rx_3g_levelb_dl(3);
            when x"030" =>  reg_rdata                <= (others=>'0');
                            reg_rdata(8 downto 0)   <= iREG_STATUS.sdi_rx_std(4);
                            reg_rdata(12)           <= iREG_STATUS.sdi_rx_3g_levelb_dl(4);
            when x"034" =>  reg_rdata                <= (others=>'0');
                            reg_rdata(8 downto 0)   <= iREG_STATUS.sdi_rx_std(5);
                            reg_rdata(12)           <= iREG_STATUS.sdi_rx_3g_levelb_dl(5);
            when x"038" =>  reg_rdata                <= (others=>'0');
                            reg_rdata(8 downto 0)   <= iREG_STATUS.sdi_rx_std(6);
                            reg_rdata(12)           <= iREG_STATUS.sdi_rx_3g_levelb_dl(6);
            when x"03C" =>  reg_rdata                <= (others=>'0');
                            reg_rdata(8 downto 0)   <= iREG_STATUS.sdi_rx_std(7);
                            reg_rdata(12)           <= iREG_STATUS.sdi_rx_3g_levelb_dl(7);
            when x"040" =>  reg_rdata                <= (others=>'0');
                            reg_rdata(8 downto 0)   <= iREG_STATUS.sdi_rx_std(8);
                            reg_rdata(12)           <= iREG_STATUS.sdi_rx_3g_levelb_dl(8);
            when x"044" =>  reg_rdata                <= (others=>'0');
                            reg_rdata(8 downto 0)   <= iREG_STATUS.sdi_rx_std(9);
                            reg_rdata(12)           <= iREG_STATUS.sdi_rx_3g_levelb_dl(9);
            when x"048" =>  reg_rdata                <= (others=>'0');
                            reg_rdata(8 downto 0)   <= iREG_STATUS.sdi_rx_std(10);
                            reg_rdata(12)           <= iREG_STATUS.sdi_rx_3g_levelb_dl(10);
            when x"04c" =>  reg_rdata                <= (others=>'0');
                            reg_rdata(8 downto 0)   <= iREG_STATUS.sdi_rx_std(11);
                            reg_rdata(12)           <= iREG_STATUS.sdi_rx_3g_levelb_dl(11);

            -- HDMI 1.3 Status
            when x"200" =>  reg_rdata                <= (others=>'0');
                            reg_rdata(8 downto 0)   <= iREG_STATUS.hdmi13_rx_status.vid_std;
            when x"204" => reg_rdata                <= (others=>'0');
                            reg_rdata(0)            <= iREG_STATUS.hdmi13_rx_status.vid_pres;
                            reg_rdata(3)            <= iREG_STATUS.hdmi13_rx_status.connected;
                            reg_rdata(7 downto 4)   <= iREG_STATUS.hdmi13_rx_status.aud_pres;
            when x"208" =>  reg_rdata               <= (others=>'0');
                            reg_rdata(4 downto 0)   <= reg_ctrl.hdmi13_tx_src;
                            reg_rdata(16)           <= reg_ctrl.hdmi13_tx_mute;
                            reg_rdata(31)           <= iREG_STATUS.hdmi13_tx_hotplug;
                                                            
            -- HDMI 2.0 Status and Control 
            when x"210" => reg_rdata                <= (others=>'0');
                            reg_rdata(8 downto 0)   <= iREG_STATUS.hdmi20_rx_status.vid_standard;
            when x"214" => reg_rdata                <= (others=>'0');
                            reg_rdata(0)            <= iREG_STATUS.hdmi20_rx_status.vid_pres;
                            reg_rdata(1)            <= iREG_STATUS.hdmi20_rx_status.vid_is4K;
                            reg_rdata(2)            <= iREG_STATUS.hdmi20_rx_status.fmt_supported;
                            reg_rdata(3)            <= iREG_STATUS.hdmi20_rx_status.isHDMI;
                            reg_rdata(4)            <= iREG_STATUS.hdmi20_rx_status.is_connected;
                            reg_rdata(9 downto 8)   <= iREG_STATUS.hdmi20_rx_status.color_depth;
                            reg_rdata(11 downto 10) <= iREG_STATUS.hdmi20_rx_status.color_format;
                            reg_rdata(19 downto 16) <= iREG_STATUS.hdmi20_rx_status.aud_pres;
                            reg_rdata(28)           <= reg_ctrl.hdmi20_ctrl.hdmiin_vid_reset;      
                            reg_rdata(29)           <= reg_ctrl.hdmi20_ctrl.hdmiin_aud_reset;
                            reg_rdata(30)           <= reg_ctrl.hdmi20_ctrl.hdmiin_dbg_reset;
                            reg_rdata(31)           <= reg_ctrl.hdmi20_ctrl.mb_watchdog_disable;
            when x"218" => reg_rdata                <= (others=>'0');
                            reg_rdata(4 downto 0)   <= reg_ctrl.hdmi20_tx_src;
                            reg_rdata(12)           <= reg_ctrl.hdmi20_ctrl.hdmiout_aud_disable;
                            reg_rdata(13)           <= reg_ctrl.hdmi20_ctrl.hdmiout_aud_mute;
                            reg_rdata(16)           <= reg_ctrl.hdmi20_ctrl.hdmiout_vid_reset;
                            reg_rdata(17)           <= reg_ctrl.hdmi20_ctrl.hdmiout_aud_reset;
                            reg_rdata(18)           <= reg_ctrl.hdmi20_ctrl.hdmiout_dbg_reset;                   
                            reg_rdata(28)           <= iREG_STATUS.hdmi20_tx_status.sink_hpd;
                            reg_rdata(29)           <= iREG_STATUS.hdmi20_tx_status.stream_state;
                            reg_rdata(30)           <= iREG_STATUS.hdmi20_tx_status.is_hdmi;
                            reg_rdata(31)           <= iREG_STATUS.hdmi20_tx_status.is_hdmi20;
                            
            -- cmpst in/out status and control
            when x"278" =>  reg_rdata               <= (others=>'0');
                            reg_rdata(7 downto 0)   <= iREG_STATUS.mon_tx_std(0);
                            reg_rdata(15 downto 8)  <= iREG_STATUS.mon_tx_std(1);
                            reg_rdata(23 downto 16) <= iREG_STATUS.mon_tx_std(2);
                            reg_rdata(31 downto 24) <= iREG_STATUS.mon_tx_std(3);
                                           
            -- cmpst in/out status and control
            when x"240" =>  reg_rdata               <= (others=>'0');
                            reg_rdata(0)            <= iREG_STATUS.cmpst_rx_pres;
                            reg_rdata(1)            <= iREG_STATUS.cmpst_rx_fmt_n0p1;
                            reg_rdata(5 downto 4)   <= reg_ctrl.cmpst_rx_type;
                            
            when x"2A4" => reg_rdata               <= (others=>'0');
                            reg_rdata(11 downto 0)  <= reg_ctrl.port_tally_output;
                            reg_rdata(27 downto 16) <= iREG_STATUS.port_tally_input;
            -- LTC IN
            when x"2B0" => reg_rdata               <= (others=>'0');
                            reg_rdata(0)            <= iREG_STATUS.ltc_rx_pres;
                            reg_rdata(1)            <= iREG_STATUS.ltc_rx_data.flag(0);
                            reg_rdata(5 downto 4)   <= iREG_STATUS.ltc_rx_frame_rate;
                            reg_rdata(10 downto 8)  <= iREG_STATUS.ltc_rx_data.bgf;
            when x"2B4" => reg_rdata               <= (others=>'0');   
                            reg_rdata(3 downto 0)   <= iREG_STATUS.ltc_rx_data.tc.Units_of_frames;
                            reg_rdata(7 downto 4)   <= "00" & iREG_STATUS.ltc_rx_data.tc.Tenths_of_frames; 
                            reg_rdata(11 downto 8)  <= iREG_STATUS.ltc_rx_data.tc.Units_of_seconds;
                            reg_rdata(15 downto 12) <= '0' & iREG_STATUS.ltc_rx_data.tc.Tenths_of_seconds; 
                            reg_rdata(19 downto 16) <= iREG_STATUS.ltc_rx_data.tc.Units_of_minutes;
                            reg_rdata(23 downto 20) <= '0' & iREG_STATUS.ltc_rx_data.tc.Tenths_of_minutes;  
                            reg_rdata(27 downto 24) <= iREG_STATUS.ltc_rx_data.tc.Units_of_hours;
                            reg_rdata(31 downto 28) <= "00" & iREG_STATUS.ltc_rx_data.tc.Tenths_of_hours;  
            when x"2B8" => reg_rdata               <= (others=>'0');   
                            reg_rdata(3 downto 0)   <= iREG_STATUS.ltc_rx_data.tc.First_Binary_Group;
                            reg_rdata(7 downto 4)   <= iREG_STATUS.ltc_rx_data.tc.Second_Binary_Group; 
                            reg_rdata(11 downto 8)  <= iREG_STATUS.ltc_rx_data.tc.Third_Binary_Group;
                            reg_rdata(15 downto 12) <= iREG_STATUS.ltc_rx_data.tc.Fourth_Binary_Group; 
                            reg_rdata(19 downto 16) <= iREG_STATUS.ltc_rx_data.tc.Fifth_Binary_Group;
                            reg_rdata(23 downto 20) <= iREG_STATUS.ltc_rx_data.tc.Sixth_Binary_Group;  
                            reg_rdata(27 downto 24) <= iREG_STATUS.ltc_rx_data.tc.Seventh_Binary_Group;
                            reg_rdata(31 downto 28) <= iREG_STATUS.ltc_rx_data.tc.Eighth_Binary_Group;                                                 
            -- Virtual IO base board
            when x"2D0"  => reg_rdata               <= (others=>'0');
                            reg_rdata(15 downto 0)  <= iREG_STATUS.port_input_basebrd;
            -- Virtual IO HDMI 2.0 Sub Board
            when x"2D4"  => reg_rdata               <= (others=>'0');
                            reg_rdata(15 downto 0)  <= iREG_STATUS.port_input_hdmi20;    
            -- Virtual IO SDI Sub Board 
            when x"2D8"  => reg_rdata               <= (others=>'0');
                            reg_rdata(15 downto 0)  <= iREG_STATUS.port_input_sdi_sub;                        
            -- Virtual IO HDMI 1.3 Sub Board
            when x"2DC"  => reg_rdata               <= (others=>'0');
                            reg_rdata(15 downto 0)  <= iREG_STATUS.port_input_hdmi13;
            -- AES RX STATUS
            when x"300" =>  reg_rdata               <= (others=>'0');
                            reg_rdata(0)            <= iREG_STATUS.aes_rx_pres(0);
                            reg_rdata(2 downto 1)   <= iREG_STATUS.aes_rx_Dolby_type(0); 
                            reg_rdata(4)            <= iREG_STATUS.aes_rx_pres(1);
                            reg_rdata(6 downto 5)   <= iREG_STATUS.aes_rx_Dolby_type(1); 
                            reg_rdata(8)            <= iREG_STATUS.aes_rx_pres(2);
                            reg_rdata(10 downto 9)  <= iREG_STATUS.aes_rx_Dolby_type(2); 
                            reg_rdata(12)           <= iREG_STATUS.aes_rx_pres(3);
                            reg_rdata(14 downto 13) <= iREG_STATUS.aes_rx_Dolby_type(3);
                            
            -- control registers
            when others =>  reg_rdata               <= bram_rdata;   
            end case;
        end if;
    end process;
    oREG_RDATA  <= reg_rdata;
    

end RTL;
