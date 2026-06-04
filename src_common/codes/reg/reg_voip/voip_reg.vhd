-----------------------------------------------------------------------------------------
-- Description
--  
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  ZK      2018/06/26  Initial Draft
-- 1.2  ZK      2018/06/29  Adjust address space
-- 1.3  ZK      2019/02/15  Use BRAM mechanism for reading control registers
-- 1.4  ZK      2019/02/22  Add registers for auto scan mechanism
--                          Add status for stream active
-- 1.5  ZK      2019/06/15  Support PIT detection
-- 1.6  ZK      2019/08/07  Add registers for ST2110
-- 1.7  ZK      2019/08/13  Support ST2110 video/audio alignment
-- 1.8  ligx    2019/11/06  Add register rx_buff_frm and rx_buff_en in reg_ctrl.rx_ctrl
-----------------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

library work;
use work.voip_cap_pkg.all;

entity voip_reg is
generic(
    -- Stream Channel
    gSTRM_RX_EN     : std_logic_vector(5 downto 0):="000000";
    gSTRM_TX_EN     : std_logic_vector(5 downto 0):="000000"
    );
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
    oREG_CTRL       : out   tVOIP_CTRL;
    iREG_STATUS     : in    tVOIP_STATUS
);
end voip_reg;

architecture RTL of voip_reg is
    
    signal reg_ctrl             : tVOIP_CTRL;
    signal reg_rdata            : std_logic_vector(31 downto 0);
--    signal reg_rdata_general    : std_logic_vector(31 downto 0);
--    type tD32_x6 is array (0 to 5) of std_logic_vector(31 downto 0);
--    signal reg_rdata_rx_status  : tD32_x6;
--    signal reg_rdata_tx_status  : tD32_x6;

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
            when x"014" => bram_addr :=x"01";
            when x"018" => bram_addr :=x"02";
            when x"030" => bram_addr :=x"03";
            when x"100" => bram_addr :=x"10";
            when x"104" => bram_addr :=x"11";
            when x"110" => bram_addr :=x"12";
            when x"114" => bram_addr :=x"13";
            when x"118" => bram_addr :=x"14";
            when x"11C" => bram_addr :=x"15";
            when x"158" => bram_addr :=x"16";
            when x"15C" => bram_addr :=x"17";
            when x"200" => bram_addr :=x"20";
            when x"204" => bram_addr :=x"21";
            when x"210" => bram_addr :=x"22";
            when x"214" => bram_addr :=x"23";
            when x"218" => bram_addr :=x"24";
            when x"21C" => bram_addr :=x"25";
            when x"258" => bram_addr :=x"26";
            when x"25C" => bram_addr :=x"27";
            when x"300" => bram_addr :=x"30";
            when x"304" => bram_addr :=x"31";
            when x"310" => bram_addr :=x"32";
            when x"314" => bram_addr :=x"33";
            when x"318" => bram_addr :=x"34";
            when x"31C" => bram_addr :=x"35";
            when x"358" => bram_addr :=x"36";
            when x"35C" => bram_addr :=x"37";
            when x"400" => bram_addr :=x"40";
            when x"404" => bram_addr :=x"41";
            when x"410" => bram_addr :=x"42";
            when x"414" => bram_addr :=x"43";
            when x"418" => bram_addr :=x"44";
            when x"41C" => bram_addr :=x"45";
            when x"458" => bram_addr :=x"46";
            when x"45C" => bram_addr :=x"47";
            when x"500" => bram_addr :=x"50";
            when x"504" => bram_addr :=x"51";
            when x"510" => bram_addr :=x"52";
            when x"514" => bram_addr :=x"53";
            when x"518" => bram_addr :=x"54";
            when x"51C" => bram_addr :=x"55";
            when x"558" => bram_addr :=x"56";
            when x"55C" => bram_addr :=x"57";
            when x"600" => bram_addr :=x"60";
            when x"604" => bram_addr :=x"61";
            when x"610" => bram_addr :=x"62";
            when x"614" => bram_addr :=x"63";
            when x"618" => bram_addr :=x"64";
            when x"61C" => bram_addr :=x"65";
            when x"658" => bram_addr :=x"66";
            when x"65C" => bram_addr :=x"67";
            when x"700" => bram_addr :=x"70";
            when x"704" => bram_addr :=x"71";
            when x"708" => bram_addr :=x"72";
            when x"70C" => bram_addr :=x"73";
            when x"710" => bram_addr :=x"74";
            when x"714" => bram_addr :=x"75";
            when x"718" => bram_addr :=x"76";
            when x"71C" => bram_addr :=x"77";
            when x"800" => bram_addr :=x"80";
            when x"804" => bram_addr :=x"81";
            when x"808" => bram_addr :=x"82";
            when x"80C" => bram_addr :=x"83";
            when x"810" => bram_addr :=x"84";
            when x"814" => bram_addr :=x"85";
            when x"818" => bram_addr :=x"86";
            when x"81C" => bram_addr :=x"87";
            when x"900" => bram_addr :=x"90";
            when x"904" => bram_addr :=x"91";
            when x"908" => bram_addr :=x"92";
            when x"90C" => bram_addr :=x"93";
            when x"910" => bram_addr :=x"94";
            when x"914" => bram_addr :=x"95";
            when x"918" => bram_addr :=x"96";
            when x"91C" => bram_addr :=x"97";
            when x"A00" => bram_addr :=x"A0";
            when x"A04" => bram_addr :=x"A1";
            when x"A08" => bram_addr :=x"A2";
            when x"A0C" => bram_addr :=x"A3";
            when x"A10" => bram_addr :=x"A4";
            when x"A14" => bram_addr :=x"A5";
            when x"A18" => bram_addr :=x"A6";
            when x"A1C" => bram_addr :=x"A7";
            when x"B00" => bram_addr :=x"B0";
            when x"B04" => bram_addr :=x"B1";
            when x"B08" => bram_addr :=x"B2";
            when x"B0C" => bram_addr :=x"B3";
            when x"B10" => bram_addr :=x"B4";
            when x"B14" => bram_addr :=x"B5";
            when x"B18" => bram_addr :=x"B6";
            when x"B1C" => bram_addr :=x"B7";
            when x"C00" => bram_addr :=x"C0";
            when x"C04" => bram_addr :=x"C1";
            when x"C08" => bram_addr :=x"C2";
            when x"C0C" => bram_addr :=x"C3";
            when x"C10" => bram_addr :=x"C4";
            when x"C14" => bram_addr :=x"C5";
            when x"C18" => bram_addr :=x"C6";
            when x"C1C" => bram_addr :=x"C7";
            when others  => bram_addr :=x"FF";
            end case;
            return bram_addr;
    end addr_mapping;
        
begin

    -- !!!! the register space starts from 0x10 because the 0x00~0x0F is occupied by the capability header

    -------------------------------------------------------------------------------------------------
    -- write access (Parallel, 32 bits)
    -------------------------------------------------------------------------------------------------
    -- general registers
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            if (iREG_WEN='1') then
                case iREG_WADDR is
                when x"010" => 
                                if (iREG_WEN_BE(0)='1') then
                                     reg_ctrl.local_mac_address(7 downto 0)     <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                     reg_ctrl.local_mac_address(15 downto 8)    <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                     reg_ctrl.local_mac_address(23 downto 16)   <= iREG_WDATA(23 downto 16);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                     reg_ctrl.local_mac_address(31 downto 24)   <= iREG_WDATA(31 downto 24);
                                end if;
                when x"014" => 
                                if (iREG_WEN_BE(0)='1') then
                                     reg_ctrl.local_mac_address(39 downto 32)   <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                     reg_ctrl.local_mac_address(47 downto 40)   <= iREG_WDATA(15 downto 8);
                                end if;
                when x"018" => 
                                if (iREG_WEN_BE(0)='1') then
                                     reg_ctrl.igmp_version                      <= iREG_WDATA(1 downto 0);
                                     reg_ctrl.rx_pkt_num_reset                  <= iREG_WDATA(4);
                                end if;
                when x"030" =>
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.rx_scan_trigger                    <= iREG_WDATA(0);
                                    reg_ctrl.rx_scan_enable                     <= iREG_WDATA(1);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.rx_scan_ram_addr                   <= iREG_WDATA(12 downto 8);
                                end if;
                -- Undefined
                when others => null;
                end case;
            end if;
        end if;
    end process;
    
    -- rx registers (total 16 addresses, range from 0x40 to 0x7C)
    rx_stream_ctrl: for i in 0 to 5 generate
    rx_stream_ctrl_ch: if gSTRM_RX_EN(i)='1' generate
        reg_ctrl.rx_ctrl_x6(i).eth_filter_para.eth_header.mac_dst   <= reg_ctrl.local_mac_address;      -- all streams share identical MAC address
        process(iREG_CLK)
        begin
            if (iREG_CLK'event and iREG_CLK='1') then
                if (iREG_WEN='1') then
                    case iREG_WADDR is
                    when (x"100" + conv_std_logic_vector(256*i,12)) => 
                                    if (iREG_WEN_BE(0)='1') then
                                         reg_ctrl.rx_ctrl_x6(i).filter_mask_en(7 downto 0)  <= iREG_WDATA(7 downto 0);
                                    end if;
                                    if (iREG_WEN_BE(1)='1') then
                                         reg_ctrl.rx_ctrl_x6(i).filter_mask_en(15 downto 8) <= iREG_WDATA(15 downto 8);
                                    end if;
                                    if (iREG_WEN_BE(2)='1') then
                                         reg_ctrl.rx_ctrl_x6(i).vid_pkt_num_clr             <= iREG_WDATA(16);
                                         reg_ctrl.rx_ctrl_x6(i).st2110_av_align             <= iREG_WDATA(20);
                                    end if;
                    when (x"104" + conv_std_logic_vector(256*i,12)) => 
                                    if (iREG_WEN_BE(0)='1') then
                                         reg_ctrl.rx_ctrl_x6(i).eth_filter_para.eth_header.vlan_tag(7 downto 0)         <= iREG_WDATA(7 downto 0);
                                    end if;
                                    if (iREG_WEN_BE(1)='1') then
                                         reg_ctrl.rx_ctrl_x6(i).eth_filter_para.eth_header.vlan_tag(15 downto 8)        <= iREG_WDATA(15 downto 8);
                                    end if;                
                    when (x"110" + conv_std_logic_vector(256*i,12)) =>  
                                    if (iREG_WEN_BE(0)='1') then
                                         reg_ctrl.rx_ctrl_x6(i).eth_filter_para.ip_header.src_ip_addr(7 downto 0)       <= iREG_WDATA(7 downto 0);
                                    end if;
                                    if (iREG_WEN_BE(1)='1') then
                                         reg_ctrl.rx_ctrl_x6(i).eth_filter_para.ip_header.src_ip_addr(15 downto 8)      <= iREG_WDATA(15 downto 8);
                                    end if;
                                    if (iREG_WEN_BE(2)='1') then
                                         reg_ctrl.rx_ctrl_x6(i).eth_filter_para.ip_header.src_ip_addr(23 downto 16)     <= iREG_WDATA(23 downto 16);
                                    end if;
                                    if (iREG_WEN_BE(3)='1') then
                                         reg_ctrl.rx_ctrl_x6(i).eth_filter_para.ip_header.src_ip_addr(31 downto 24)     <= iREG_WDATA(31 downto 24);
                                    end if;
                    when (x"114" + conv_std_logic_vector(256*i,12)) => 
                                    if (iREG_WEN_BE(0)='1') then
                                        reg_ctrl.rx_ctrl_x6(i).eth_filter_para.ip_header.dst_ip_addr(7 downto 0)        <= iREG_WDATA(7 downto 0);
                                    end if;
                                    if (iREG_WEN_BE(1)='1') then
                                         reg_ctrl.rx_ctrl_x6(i).eth_filter_para.ip_header.dst_ip_addr(15 downto 8)      <= iREG_WDATA(15 downto 8);
                                    end if;
                                    if (iREG_WEN_BE(2)='1') then
                                         reg_ctrl.rx_ctrl_x6(i).eth_filter_para.ip_header.dst_ip_addr(23 downto 16)     <= iREG_WDATA(23 downto 16);
                                    end if;
                                    if (iREG_WEN_BE(3)='1') then
                                         reg_ctrl.rx_ctrl_x6(i).eth_filter_para.ip_header.dst_ip_addr(31 downto 24)     <= iREG_WDATA(31 downto 24);
                                    end if;
                    when (x"118" + conv_std_logic_vector(256*i,12)) => 
                                    if (iREG_WEN_BE(0)='1') then
                                        reg_ctrl.rx_ctrl_x6(i).eth_filter_para.ip_header.dscp(5 downto 0)               <= iREG_WDATA(5 downto 0);
                                    end if;
                    when (x"11C" + conv_std_logic_vector(256*i,12)) => 
                                    if (iREG_WEN_BE(0)='1') then
                                        reg_ctrl.rx_ctrl_x6(i).eth_filter_para.udp_header.src_port(7 downto 0)          <= iREG_WDATA(7 downto 0);
                                    end if;
                                    if (iREG_WEN_BE(1)='1') then
                                         reg_ctrl.rx_ctrl_x6(i).eth_filter_para.udp_header.src_port(15 downto 8)        <= iREG_WDATA(15 downto 8);
                                    end if;
                                    if (iREG_WEN_BE(2)='1') then
                                         reg_ctrl.rx_ctrl_x6(i).eth_filter_para.udp_header.dst_port(7 downto 0)         <= iREG_WDATA(23 downto 16);
                                    end if;
                                    if (iREG_WEN_BE(3)='1') then
                                         reg_ctrl.rx_ctrl_x6(i).eth_filter_para.udp_header.dst_port(15 downto 8)        <= iREG_WDATA(31 downto 24);
                                    end if;
                                    
                    when (x"15C" + conv_std_logic_vector(256*i,12)) => 
                                    if (iREG_WEN_BE(0)='1') then
                                        reg_ctrl.rx_ctrl_x6(i).rx_buff_en                       <= iREG_WDATA(0);
                                    end if;                                    
                                    if (iREG_WEN_BE(3)='1') then
                                         reg_ctrl.rx_ctrl_x6(i).rx_buff_frm                      <= iREG_WDATA(31 downto 24);
                                    end if;
                    -- Undefined
                    when others => null;
                    end case;
                end if;
            end if;
        end process;
    end generate rx_stream_ctrl_ch;
    end generate rx_stream_ctrl;

    -- tx registers (total 16 addresses, range from 0x1C0 to 0x1FC)
    tx_stream_ctrl: for i in 0 to 5 generate
    tx_stream_ctrl_ch: if gSTRM_TX_EN(i)='1' generate
        reg_ctrl.tx_ctrl_x6(i).eth_config_para.eth_header.mac_src   <= reg_ctrl.local_mac_address;      -- all streams share identical MAC address
        process(iREG_CLK)
        begin
            if (iREG_CLK'event and iREG_CLK='1') then
                if (iREG_WEN='1') then
                    case iREG_WADDR is
                    when (x"700" + conv_std_logic_vector(256*i,12)) => 
                                    if (iREG_WEN_BE(0)='1') then
                                         reg_ctrl.tx_ctrl_x6(i).tx_src                      <= iREG_WDATA(4 downto 0);
                                    end if;
                                    if (iREG_WEN_BE(1)='1') then
                                         reg_ctrl.tx_ctrl_x6(i).tx_en                       <= iREG_WDATA(8);
                                         reg_ctrl.tx_ctrl_x6(i).tx_dst_mac_sel              <= iREG_WDATA(9);
                                         reg_ctrl.tx_ctrl_x6(i).tx_st2110                   <= iREG_WDATA(12);
                                    end if;
                    when (x"704" + conv_std_logic_vector(256*i,12)) => 
                                    if (iREG_WEN_BE(0)='1') then
                                         reg_ctrl.tx_ctrl_x6(i).eth_config_para.eth_header.vlan_tag(7 downto 0)         <= iREG_WDATA(7 downto 0);
                                    end if;
                                    if (iREG_WEN_BE(1)='1') then
                                         reg_ctrl.tx_ctrl_x6(i).eth_config_para.eth_header.vlan_tag(15 downto 8)        <= iREG_WDATA(15 downto 8);
                                    end if;
                                    if (iREG_WEN_BE(2)='1') then
                                         reg_ctrl.tx_ctrl_x6(i).eth_config_para.eth_header.vlan_flag(7 downto 0)        <= iREG_WDATA(23 downto 16);
                                    end if;
                                    if (iREG_WEN_BE(3)='1') then
                                         reg_ctrl.tx_ctrl_x6(i).eth_config_para.eth_header.vlan_flag(15 downto 8)       <= iREG_WDATA(31 downto 24);
                                    end if;
                    when (x"708" + conv_std_logic_vector(256*i,12)) =>  
                                    if (iREG_WEN_BE(0)='1') then
                                         reg_ctrl.tx_ctrl_x6(i).eth_config_para.eth_header.mac_dst(7 downto 0)          <= iREG_WDATA(7 downto 0);
                                    end if;
                                    if (iREG_WEN_BE(1)='1') then
                                         reg_ctrl.tx_ctrl_x6(i).eth_config_para.eth_header.mac_dst(15 downto 8)         <= iREG_WDATA(15 downto 8);
                                    end if;
                                    if (iREG_WEN_BE(2)='1') then
                                         reg_ctrl.tx_ctrl_x6(i).eth_config_para.eth_header.mac_dst(23 downto 16)        <= iREG_WDATA(23 downto 16);
                                    end if;
                                    if (iREG_WEN_BE(3)='1') then
                                         reg_ctrl.tx_ctrl_x6(i).eth_config_para.eth_header.mac_dst(31 downto 24)        <= iREG_WDATA(31 downto 24);
                                    end if;
                    when (x"70C" + conv_std_logic_vector(256*i,12)) =>  
                                    if (iREG_WEN_BE(0)='1') then
                                         reg_ctrl.tx_ctrl_x6(i).eth_config_para.eth_header.mac_dst(39 downto 32)        <= iREG_WDATA(7 downto 0);
                                    end if;
                                    if (iREG_WEN_BE(1)='1') then
                                         reg_ctrl.tx_ctrl_x6(i).eth_config_para.eth_header.mac_dst(47 downto 40)        <= iREG_WDATA(15 downto 8);
                                    end if;
                    when (x"710" + conv_std_logic_vector(256*i,12)) =>  
                                    if (iREG_WEN_BE(0)='1') then
                                         reg_ctrl.tx_ctrl_x6(i).eth_config_para.ip_header.src_ip_addr(7 downto 0)       <= iREG_WDATA(7 downto 0);
                                    end if;
                                    if (iREG_WEN_BE(1)='1') then
                                         reg_ctrl.tx_ctrl_x6(i).eth_config_para.ip_header.src_ip_addr(15 downto 8)      <= iREG_WDATA(15 downto 8);
                                    end if;
                                    if (iREG_WEN_BE(2)='1') then
                                         reg_ctrl.tx_ctrl_x6(i).eth_config_para.ip_header.src_ip_addr(23 downto 16)     <= iREG_WDATA(23 downto 16);
                                    end if;
                                    if (iREG_WEN_BE(3)='1') then
                                         reg_ctrl.tx_ctrl_x6(i).eth_config_para.ip_header.src_ip_addr(31 downto 24)     <= iREG_WDATA(31 downto 24);
                                    end if;
                    when (x"714" + conv_std_logic_vector(256*i,12)) => 
                                    if (iREG_WEN_BE(0)='1') then
                                        reg_ctrl.tx_ctrl_x6(i).eth_config_para.ip_header.dst_ip_addr(7 downto 0)        <= iREG_WDATA(7 downto 0);
                                    end if;
                                    if (iREG_WEN_BE(1)='1') then
                                         reg_ctrl.tx_ctrl_x6(i).eth_config_para.ip_header.dst_ip_addr(15 downto 8)      <= iREG_WDATA(15 downto 8);
                                    end if;
                                    if (iREG_WEN_BE(2)='1') then
                                         reg_ctrl.tx_ctrl_x6(i).eth_config_para.ip_header.dst_ip_addr(23 downto 16)     <= iREG_WDATA(23 downto 16);
                                    end if;
                                    if (iREG_WEN_BE(3)='1') then
                                         reg_ctrl.tx_ctrl_x6(i).eth_config_para.ip_header.dst_ip_addr(31 downto 24)     <= iREG_WDATA(31 downto 24);
                                    end if;
                    when (x"718" + conv_std_logic_vector(256*i,12)) => 
                                    if (iREG_WEN_BE(0)='1') then
                                        reg_ctrl.tx_ctrl_x6(i).eth_config_para.ip_header.dscp(5 downto 0)               <= iREG_WDATA(5 downto 0);
                                    end if;
                    when (x"71C" + conv_std_logic_vector(256*i,12)) => 
                                    if (iREG_WEN_BE(0)='1') then
                                        reg_ctrl.tx_ctrl_x6(i).eth_config_para.udp_header.src_port(7 downto 0)          <= iREG_WDATA(7 downto 0);
                                    end if;
                                    if (iREG_WEN_BE(1)='1') then
                                         reg_ctrl.tx_ctrl_x6(i).eth_config_para.udp_header.src_port(15 downto 8)        <= iREG_WDATA(15 downto 8);
                                    end if;
                                    if (iREG_WEN_BE(2)='1') then
                                         reg_ctrl.tx_ctrl_x6(i).eth_config_para.udp_header.dst_port(7 downto 0)         <= iREG_WDATA(23 downto 16);
                                    end if;
                                    if (iREG_WEN_BE(3)='1') then
                                         reg_ctrl.tx_ctrl_x6(i).eth_config_para.udp_header.dst_port(15 downto 8)        <= iREG_WDATA(31 downto 24);
                                    end if;
                    -- Undefined
                    when others => null;
                    end case;
                end if;
            end if;
        end process;
    end generate tx_stream_ctrl_ch;
    end generate tx_stream_ctrl;
        
    oREG_CTRL   <= reg_ctrl;
               
    ------------------------------------------------------------------------------------------------
    -- read access (Parallel, 32 bits)
    ------------------------------------------------------------------------------------------------
    bram_wen    <= iREG_WEN and (iREG_WEN_BE(0) or iREG_WEN_BE(1) or iREG_WEN_BE(2) or iREG_WEN_BE(3));
    bram_wdata  <= iREG_WDATA;
    bram_waddr  <= addr_mapping(iREG_WADDR);
    bram_raddr  <= addr_mapping(iREG_RADDR);
                                    
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            if (bram_wen='1') and (bram_waddr /= x"FF") then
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
            -- General
            when x"020" =>
                            reg_rdata               <= iREG_STATUS.rx_pkt_num;
            when x"024" =>
                            reg_rdata               <= (others=>'0');
                            reg_rdata(13 downto 0)  <= iREG_STATUS.rx_bandwidth;
                            reg_rdata(15)           <= iREG_STATUS.rx_active;
                            reg_rdata(29 downto 16) <= iREG_STATUS.tx_bandwidth;
                            reg_rdata(31)           <= iREG_STATUS.tx_active;
            when x"034" =>
                            reg_rdata               <= (others=>'0');
                            reg_rdata(0)            <= iREG_STATUS.rx_scan_running;
            when x"038" =>
                            reg_rdata               <= iREG_STATUS.rx_scan_ram_data;       
            -- Rx Stream 1
            when x"140" =>
                            reg_rdata               <= (others=>'0');
                            reg_rdata(8 downto 0)   <= iREG_STATUS.rx_status_x6(0).vid_std;
                            reg_rdata(12)           <= iREG_STATUS.rx_status_x6(0).vid_pres;
                            reg_rdata(31 downto 16) <= iREG_STATUS.rx_status_x6(0).vid_pkt_num;
            when x"144" =>
                            reg_rdata               <= (others=>'0');
                            reg_rdata(15 downto 0)  <= iREG_STATUS.rx_status_x6(0).rtp_seq_num;
                            reg_rdata(23 downto 16) <= iREG_STATUS.rx_status_x6(0).rtp_seq_num_err;
            when x"148" =>
                            reg_rdata               <= iREG_STATUS.rx_status_x6(0).rtp_timestamp;
            when x"14C" =>
                            reg_rdata(15 downto 0)  <= iREG_STATUS.rx_status_x6(0).pit_min;
                            reg_rdata(31 downto 16) <= iREG_STATUS.rx_status_x6(0).pit_max;
            when x"150" =>
                            reg_rdata               <= (others=>'0');
                            reg_rdata(0)            <= iREG_STATUS.rx_status_x6(0).pkt_st2110;
                            reg_rdata(4)            <= iREG_STATUS.rx_status_x6(0).aud_pres_st2110;
            when x"154" =>  
                            reg_rdata               <= iREG_STATUS.rx_status_x6(0).a2v_status;
            when x"158" =>  
                            reg_rdata(7 downto 0)  <= iREG_STATUS.rx_status_x6(0).pit_min_us;
                            reg_rdata(31 downto 8) <= iREG_STATUS.rx_status_x6(0).pit_max_us;                
            -- Rx Stream 2
            when x"240" =>
                            reg_rdata               <= (others=>'0');
                            reg_rdata(8 downto 0)   <= iREG_STATUS.rx_status_x6(1).vid_std;
                            reg_rdata(12)           <= iREG_STATUS.rx_status_x6(1).vid_pres;
                            reg_rdata(31 downto 16) <= iREG_STATUS.rx_status_x6(1).vid_pkt_num;
            when x"244" =>
                            reg_rdata               <= (others=>'0');
                            reg_rdata(15 downto 0)  <= iREG_STATUS.rx_status_x6(1).rtp_seq_num;
                            reg_rdata(23 downto 16) <= iREG_STATUS.rx_status_x6(1).rtp_seq_num_err;
            when x"248" =>
                            reg_rdata               <= iREG_STATUS.rx_status_x6(1).rtp_timestamp;                                           
            when x"24C" =>
                            reg_rdata(15 downto 0)  <= iREG_STATUS.rx_status_x6(1).pit_min;
                            reg_rdata(31 downto 16) <= iREG_STATUS.rx_status_x6(1).pit_max;
            when x"250" =>
                            reg_rdata               <= (others=>'0');
                            reg_rdata(0)            <= iREG_STATUS.rx_status_x6(1).pkt_st2110;
                            reg_rdata(4)            <= iREG_STATUS.rx_status_x6(1).aud_pres_st2110;
            when x"254" =>  
                            reg_rdata               <= iREG_STATUS.rx_status_x6(1).a2v_status;
            when x"258" =>  
                            reg_rdata(7 downto 0)  <= iREG_STATUS.rx_status_x6(1).pit_min_us;
                            reg_rdata(31 downto 8) <= iREG_STATUS.rx_status_x6(1).pit_max_us;
            -- Rx Stream 3
            when x"340" =>
                            reg_rdata               <= (others=>'0');
                            reg_rdata(8 downto 0)   <= iREG_STATUS.rx_status_x6(2).vid_std;
                            reg_rdata(12)           <= iREG_STATUS.rx_status_x6(2).vid_pres;
                            reg_rdata(31 downto 16) <= iREG_STATUS.rx_status_x6(2).vid_pkt_num;
            when x"344" =>
                            reg_rdata               <= (others=>'0');
                            reg_rdata(15 downto 0)  <= iREG_STATUS.rx_status_x6(2).rtp_seq_num;
                            reg_rdata(23 downto 16) <= iREG_STATUS.rx_status_x6(2).rtp_seq_num_err;
            when x"348" =>
                            reg_rdata               <= iREG_STATUS.rx_status_x6(2).rtp_timestamp; 
            when x"34C" =>
                            reg_rdata(15 downto 0)  <= iREG_STATUS.rx_status_x6(2).pit_min;
                            reg_rdata(31 downto 16) <= iREG_STATUS.rx_status_x6(2).pit_max;
            when x"350" =>
                            reg_rdata               <= (others=>'0');
                            reg_rdata(0)            <= iREG_STATUS.rx_status_x6(2).pkt_st2110;
                            reg_rdata(4)            <= iREG_STATUS.rx_status_x6(2).aud_pres_st2110;
            when x"354" =>  
                            reg_rdata               <= iREG_STATUS.rx_status_x6(2).a2v_status;
            when x"358" =>  
                            reg_rdata(7 downto 0)  <= iREG_STATUS.rx_status_x6(2).pit_min_us;
                            reg_rdata(31 downto 8) <= iREG_STATUS.rx_status_x6(2).pit_max_us;
            -- Rx Stream 4
            when x"440" =>
                            reg_rdata               <= (others=>'0');
                            reg_rdata(8 downto 0)   <= iREG_STATUS.rx_status_x6(3).vid_std;
                            reg_rdata(12)           <= iREG_STATUS.rx_status_x6(3).vid_pres;
                            reg_rdata(31 downto 16) <= iREG_STATUS.rx_status_x6(3).vid_pkt_num;
            when x"444" =>
                            reg_rdata               <= (others=>'0');
                            reg_rdata(15 downto 0)  <= iREG_STATUS.rx_status_x6(3).rtp_seq_num;
                            reg_rdata(23 downto 16) <= iREG_STATUS.rx_status_x6(3).rtp_seq_num_err;
            when x"448" =>
                            reg_rdata               <= iREG_STATUS.rx_status_x6(3).rtp_timestamp;
            when x"44C" =>
                            reg_rdata(15 downto 0)  <= iREG_STATUS.rx_status_x6(3).pit_min;
                            reg_rdata(31 downto 16) <= iREG_STATUS.rx_status_x6(3).pit_max;
            when x"450" =>
                            reg_rdata               <= (others=>'0');
                            reg_rdata(0)            <= iREG_STATUS.rx_status_x6(3).pkt_st2110;
                            reg_rdata(4)            <= iREG_STATUS.rx_status_x6(3).aud_pres_st2110;
            when x"454" =>  
                            reg_rdata               <= iREG_STATUS.rx_status_x6(3).a2v_status;
            when x"458" =>  
                            reg_rdata(7 downto 0)  <= iREG_STATUS.rx_status_x6(3).pit_min_us;
                            reg_rdata(31 downto 8) <= iREG_STATUS.rx_status_x6(3).pit_max_us;
            -- Rx Stream 5
            when x"540" =>
                            reg_rdata               <= (others=>'0');
                            reg_rdata(8 downto 0)   <= iREG_STATUS.rx_status_x6(4).vid_std;
                            reg_rdata(12)           <= iREG_STATUS.rx_status_x6(4).vid_pres;
                            reg_rdata(31 downto 16) <= iREG_STATUS.rx_status_x6(4).vid_pkt_num;
            when x"544" =>
                            reg_rdata               <= (others=>'0');
                            reg_rdata(15 downto 0)  <= iREG_STATUS.rx_status_x6(4).rtp_seq_num;
                            reg_rdata(23 downto 16) <= iREG_STATUS.rx_status_x6(4).rtp_seq_num_err;
            when x"548" =>
                            reg_rdata               <= iREG_STATUS.rx_status_x6(4).rtp_timestamp;                                           
            when x"54C" =>
                            reg_rdata(15 downto 0)  <= iREG_STATUS.rx_status_x6(4).pit_min;
                            reg_rdata(31 downto 16) <= iREG_STATUS.rx_status_x6(4).pit_max;
            when x"550" =>
                            reg_rdata               <= (others=>'0');
                            reg_rdata(0)            <= iREG_STATUS.rx_status_x6(4).pkt_st2110;
                            reg_rdata(4)            <= iREG_STATUS.rx_status_x6(4).aud_pres_st2110;
            when x"554" =>  
                            reg_rdata               <= iREG_STATUS.rx_status_x6(4).a2v_status;
            when x"558" =>  
                            reg_rdata(7 downto 0)  <= iREG_STATUS.rx_status_x6(4).pit_min_us;
                            reg_rdata(31 downto 8) <= iREG_STATUS.rx_status_x6(4).pit_max_us;
            -- Rx Stream 6
            when x"640" =>
                            reg_rdata               <= (others=>'0');
                            reg_rdata(8 downto 0)   <= iREG_STATUS.rx_status_x6(5).vid_std;
                            reg_rdata(12)           <= iREG_STATUS.rx_status_x6(5).vid_pres;
                            reg_rdata(31 downto 16) <= iREG_STATUS.rx_status_x6(5).vid_pkt_num;
            when x"644" =>
                            reg_rdata               <= (others=>'0');
                            reg_rdata(15 downto 0)  <= iREG_STATUS.rx_status_x6(5).rtp_seq_num;
                            reg_rdata(23 downto 16) <= iREG_STATUS.rx_status_x6(5).rtp_seq_num_err;
            when x"648" =>
                            reg_rdata               <= iREG_STATUS.rx_status_x6(5).rtp_timestamp; 
            when x"64C" =>
                            reg_rdata(15 downto 0)  <= iREG_STATUS.rx_status_x6(5).pit_min;
                            reg_rdata(31 downto 16) <= iREG_STATUS.rx_status_x6(5).pit_max;
            when x"650" =>
                            reg_rdata               <= (others=>'0');
                            reg_rdata(0)            <= iREG_STATUS.rx_status_x6(5).pkt_st2110;
                            reg_rdata(4)            <= iREG_STATUS.rx_status_x6(5).aud_pres_st2110;
            when x"654" =>  
                            reg_rdata               <= iREG_STATUS.rx_status_x6(5).a2v_status;
            when x"658" =>  
                            reg_rdata(7 downto 0)  <= iREG_STATUS.rx_status_x6(5).pit_min_us;
                            reg_rdata(31 downto 8) <= iREG_STATUS.rx_status_x6(5).pit_max_us;
            -- Others
            when others =>  reg_rdata               <= bram_rdata;   
            end case;
        end if;
    end process;
    oREG_RDATA  <= reg_rdata;
        
--    process(iREG_CLK)
--    begin
--        if (iREG_CLK'event and iREG_CLK='1') then
--            case iREG_RADDR is
--            when x"010" => 
--                            reg_rdata_general               <= reg_ctrl.local_mac_address(31 downto 0);
--            when x"014" => 
--                            reg_rdata_general               <= (others=>'0');
--                            reg_rdata_general(15 downto 0)  <= reg_ctrl.local_mac_address(47 downto 32);
--            when x"018" => 
--                            reg_rdata_general               <= (others=>'0');
--                            reg_rdata_general(1 downto 0)   <= reg_ctrl.igmp_version;
--                            reg_rdata_general(4)            <= reg_ctrl.rx_pkt_num_reset;
            
--            when x"020" =>
--                            reg_rdata_general               <= iREG_STATUS.rx_pkt_num;
--            when x"024" =>
--                            reg_rdata_general               <= (others=>'0');
--                            reg_rdata_general(13 downto 0)  <= iREG_STATUS.rx_bandwidth;
--                            reg_rdata_general(29 downto 16) <= iREG_STATUS.tx_bandwidth;
                            
--            -- Undefined
--            when others =>  reg_rdata_general               <= (others=>'0');   
--            end case;
--        end if;
--    end process;
    
--    -- rx registers (total 16 addresses, range from 0x40 to 0x7C)
--    rx_stream_status: for i in 0 to 5 generate
--    rx_stream_status_ch: if gSTRM_RX_EN(i)='1' generate
--        process(iREG_CLK)
--        begin
--            if (iREG_CLK'event and iREG_CLK='1') then
--                case iREG_RADDR is
--                when (x"100" + conv_std_logic_vector(256*i,12)) =>
--                                reg_rdata_rx_status(i)                  <= (others=>'0');
--                                reg_rdata_rx_status(i)(15 downto 0)     <= reg_ctrl.rx_ctrl_x6(i).filter_mask_en;
--                                reg_rdata_rx_status(i)(16)              <= reg_ctrl.rx_ctrl_x6(i).vid_pkt_num_clr;
--                when (x"104" + conv_std_logic_vector(256*i,12)) => 
--                                reg_rdata_rx_status(i)                  <= (others=>'0');
--                                reg_rdata_rx_status(i)(15 downto 0)     <= reg_ctrl.rx_ctrl_x6(i).eth_filter_para.eth_header.vlan_tag;        
--                when (x"110" + conv_std_logic_vector(256*i,12)) =>  
--                                reg_rdata_rx_status(i)                  <= reg_ctrl.rx_ctrl_x6(i).eth_filter_para.ip_header.src_ip_addr;
--                when (x"114" + conv_std_logic_vector(256*i,12)) => 
--                                reg_rdata_rx_status(i)                  <= reg_ctrl.rx_ctrl_x6(i).eth_filter_para.ip_header.dst_ip_addr;
--                when (x"118" + conv_std_logic_vector(256*i,12)) => 
--                                reg_rdata_rx_status(i)                  <= (others=>'0');
--                                reg_rdata_rx_status(i)(5 downto 0)      <= reg_ctrl.rx_ctrl_x6(i).eth_filter_para.ip_header.dscp;
--                when (x"11C" + conv_std_logic_vector(256*i,12)) => 
--                                reg_rdata_rx_status(i)(15 downto 0)     <= reg_ctrl.rx_ctrl_x6(i).eth_filter_para.udp_header.src_port;
--                                reg_rdata_rx_status(i)(31 downto 16)    <= reg_ctrl.rx_ctrl_x6(i).eth_filter_para.udp_header.dst_port;
                
--                when (x"140" + conv_std_logic_vector(256*i,12)) =>
--                                reg_rdata_rx_status(i)                  <= (others=>'0');
--                                reg_rdata_rx_status(i)(8 downto 0)      <= iREG_STATUS.rx_status_x6(i).vid_std;
--                                reg_rdata_rx_status(i)(12)              <= iREG_STATUS.rx_status_x6(i).vid_pres;
--                                reg_rdata_rx_status(i)(31 downto 16)    <= iREG_STATUS.rx_status_x6(i).vid_pkt_num;
--                when (x"144" + conv_std_logic_vector(256*i,12)) =>
--                                reg_rdata_rx_status(i)                  <= (others=>'0');
--                                reg_rdata_rx_status(i)(15 downto 0)     <= iREG_STATUS.rx_status_x6(i).rtp_seq_num;
--                                reg_rdata_rx_status(i)(23 downto 16)    <= iREG_STATUS.rx_status_x6(i).rtp_seq_num_err;
--                when (x"148" + conv_std_logic_vector(256*i,12)) =>
--                                reg_rdata_rx_status(i)                  <= iREG_STATUS.rx_status_x6(i).rtp_timestamp;
                                
--                -- Undefined
--                when others => null;
--                end case;
--            end if;
--        end process;
--    end generate rx_stream_status_ch;
--    end generate rx_stream_status;    

--    -- tx registers (total 16 addresses, range from 0x1C0 to 0x1FC)
--    tx_stream_status: for i in 0 to 5 generate
--    tx_stream_status_ch: if gSTRM_TX_EN(i)='1' generate
--        process(iREG_CLK)
--        begin
--            if (iREG_CLK'event and iREG_CLK='1') then
--                case iREG_RADDR is
--                when (x"700" + conv_std_logic_vector(256*i,12)) => 
--                                reg_rdata_tx_status(i)                  <= (others=>'0');
--                                reg_rdata_tx_status(i)(4 downto 0)      <= reg_ctrl.tx_ctrl_x6(i).tx_src;
--                                reg_rdata_tx_status(i)(8)               <= reg_ctrl.tx_ctrl_x6(i).tx_en;
--                                reg_rdata_tx_status(i)(9)               <= reg_ctrl.tx_ctrl_x6(i).tx_dst_mac_sel;
--                when (x"704" + conv_std_logic_vector(256*i,12)) => 
--                                reg_rdata_tx_status(i)(15 downto 0)     <= reg_ctrl.tx_ctrl_x6(i).eth_config_para.eth_header.vlan_tag;
--                                reg_rdata_tx_status(i)(31 downto 16)    <= reg_ctrl.tx_ctrl_x6(i).eth_config_para.eth_header.vlan_flag;
--                when (x"708" + conv_std_logic_vector(256*i,12)) =>  
--                                reg_rdata_tx_status(i)                  <= reg_ctrl.tx_ctrl_x6(i).eth_config_para.eth_header.mac_dst(31 downto 0);
--                when (x"70C" + conv_std_logic_vector(256*i,12)) => 
--                                reg_rdata_tx_status(i)                  <= (others=>'0'); 
--                                reg_rdata_tx_status(i)(15 downto 0)     <= reg_ctrl.tx_ctrl_x6(i).eth_config_para.eth_header.mac_dst(47 downto 32);
--                when (x"710" + conv_std_logic_vector(256*i,12)) =>  
--                                reg_rdata_tx_status(i)                  <= reg_ctrl.tx_ctrl_x6(i).eth_config_para.ip_header.src_ip_addr;
--                when (x"714" + conv_std_logic_vector(256*i,12)) => 
--                                reg_rdata_tx_status(i)                  <= reg_ctrl.tx_ctrl_x6(i).eth_config_para.ip_header.dst_ip_addr;
--                when (x"718" + conv_std_logic_vector(256*i,12)) => 
--                                reg_rdata_tx_status(i)                  <= (others=>'0');
--                                reg_rdata_tx_status(i)(5 downto 0)      <= reg_ctrl.tx_ctrl_x6(i).eth_config_para.ip_header.dscp;
--                when (x"71C" + conv_std_logic_vector(256*i,12)) => 
--                                reg_rdata_tx_status(i)(15 downto 0)     <= reg_ctrl.tx_ctrl_x6(i).eth_config_para.udp_header.src_port;
--                                reg_rdata_tx_status(i)(31 downto 16)    <= reg_ctrl.tx_ctrl_x6(i).eth_config_para.udp_header.dst_port;
--                -- Undefined
--                when others => null;
--                end case;
--            end if;
--        end process;
--    end generate tx_stream_status_ch;
--    end generate tx_stream_status;
    
--    -- multiplexing
--    process(iREG_CLK)
--    begin
--        if (iREG_CLK'event and iREG_CLK='1') then
--            case iREG_RADDR(11 downto 8) is
--            when "0000"     => reg_rdata    <= reg_rdata_general;
--            when "0001"     => reg_rdata    <= reg_rdata_rx_status(0);
--            when "0010"     => reg_rdata    <= reg_rdata_rx_status(1);
--            when "0011"     => reg_rdata    <= reg_rdata_rx_status(2);
--            when "0100"     => reg_rdata    <= reg_rdata_rx_status(3);
--            when "0101"     => reg_rdata    <= reg_rdata_rx_status(4);
--            when "0110"     => reg_rdata    <= reg_rdata_rx_status(5);
--            when "0111"     => reg_rdata    <= reg_rdata_tx_status(0);
--            when "1000"     => reg_rdata    <= reg_rdata_tx_status(1);
--            when "1001"     => reg_rdata    <= reg_rdata_tx_status(2);
--            when "1010"     => reg_rdata    <= reg_rdata_tx_status(3);
--            when "1011"     => reg_rdata    <= reg_rdata_tx_status(4);
--            when "1100"     => reg_rdata    <= reg_rdata_tx_status(5);
--            when others      => reg_rdata    <= (others=>'0');
--            end case;
--        end if;
--    end process;
--    oREG_RDATA  <= reg_rdata;

end RTL;