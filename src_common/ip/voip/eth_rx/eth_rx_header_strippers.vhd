
--*******************************************************************************************************************
--  Description:
--      Strip the ETH header from ETH IP core
--
--      The following info would be decoded to port,and should be latched at rising edge of oETH_PKT_VALID
--              "Dst_Addr, Src_Addr, Len_Type" or "Dst_Addr, Src_Addr, VLAN_Flag, VLAN_Tag,Len_Type" 
--      The other data would still be a stream and aligned to 64b.
--
--      Note: all the info, including ETH header info and Stream info are all following Ethernet order (eg.b[7:0] is the first byte while b[63:56] is the last byte)
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/06/11  ZK          First draft
--  1.2     2018/07/19  ZK          Modify oVLAN_TAG to normal order
--                                  Clear axis_last_push appropriately
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity eth_rx_header_strippers is
port (
    iSYS_RESET      : in    std_logic;
    -- AXIS Interface
    iAXIS_CLK       : in    std_logic;
    iAXIS_RX_TVALID : in    std_logic;
    iAXIS_RX_DATA   : in    std_logic_vector(63 downto 0);
    iAXIS_RX_TKEEP  : in    std_logic_vector(7 downto 0);
    iAXIS_RX_TLAST  : in    std_logic;
    -- ETH header info
    oMAC_DST_ADDR   : out   std_logic_vector(47 downto 0);
    oMAC_SRC_ADDR   : out   std_logic_vector(47 downto 0);
    oVLAN_FLAG      : out   std_logic;                      -- '1' indicate the VLAN flag is 0x8100
    oVLAN_TAG       : out   std_logic_vector(15 downto 0); -- normal order
    oLENGTH_TYPE    : out   std_logic_vector(15 downto 0);
    -- Stream info
    oETH_PKT_VALID  : out   std_logic;
    oETH_PKT_DATA   : out   std_logic_vector(63 downto 0);
    oETH_PKT_FLAG   : out   std_logic_vector(1 downto 0);   -- b0: start (aligned to the first VALID); b1: end (aligned to the last VALID)
    oETH_PKT_TKEEP  : out   std_logic_vector(7 downto 0);   -- bytes number for the last packet
    -- Packet Counter
    iETH_PKT_NUM_CLR: in    std_logic;
    oETH_PKT_NUM    : out   std_logic_vector(31 downto 0);
    -- Debugs
    oDEBUG_OUT      : out   std_logic_vector(7 downto 0)
);
end eth_rx_header_strippers;

architecture RTL of eth_rx_header_strippers is

    signal sys_reset            : std_logic;
    signal axis_rx_cnt          : std_logic_vector(7 downto 0);
    
    signal mac_dst_addr         : std_logic_vector(47 downto 0);
    signal mac_src_addr         : std_logic_vector(47 downto 0);
    signal vlan_flag            : std_logic;
    signal vlan_tag             : std_logic_vector(15 downto 0);
    signal length_type          : std_logic_vector(15 downto 0);

    signal axis_rx_cnt_d1       : std_logic_vector(7 downto 0);             
    signal axis_rx_tvalid_d1    : std_logic;
    signal axis_rx_data_d1      : std_logic_vector(63 downto 0);
    signal axis_rx_tkeep_d1     : std_logic_vector(7 downto 0);  
    signal axis_rx_tlast_d1     : std_logic;
    signal axis_rx_tvalid_d2    : std_logic;
    signal axis_rx_data_d2      : std_logic_vector(63 downto 0);
    signal axis_rx_tkeep_d2     : std_logic_vector(7 downto 0);  

    signal eth_pkt_start_i      : std_logic;
    signal eth_pkt_start        : std_logic;
    signal eth_pkt_last         : std_logic;
    signal eth_pkt_valid        : std_logic;
    signal eth_pkt_data         : std_logic_vector(63 downto 0);
    signal eth_pkt_tkeep        : std_logic_vector(7 downto 0); 
    signal axis_last_push       : std_logic;
    
    signal eth_pkt_cnt          : std_logic_vector(31 downto 0);
    
--    attribute mark_debug        : string;
    
--    attribute mark_debug of iAXIS_RX_TVALID     : signal is "true";
--    attribute mark_debug of iAXIS_RX_DATA       : signal is "true";
--    attribute mark_debug of iAXIS_RX_TKEEP      : signal is "true";
--    attribute mark_debug of iAXIS_RX_TLAST      : signal is "true";
--    attribute mark_debug of axis_rx_cnt         : signal is "true";
    
--    attribute mark_debug of mac_dst_addr        : signal is "true";
--    attribute mark_debug of mac_src_addr        : signal is "true";
--    attribute mark_debug of vlan_flag           : signal is "true";
--    attribute mark_debug of vlan_tag            : signal is "true";
--    attribute mark_debug of length_type         : signal is "true";
    
--    attribute mark_debug of axis_rx_cnt_d1      : signal is "true";            
--    attribute mark_debug of axis_rx_tvalid_d1   : signal is "true";
--    attribute mark_debug of axis_rx_data_d1     : signal is "true";
--    attribute mark_debug of axis_rx_tkeep_d1    : signal is "true";
--    attribute mark_debug of axis_rx_tlast_d1    : signal is "true";
--    attribute mark_debug of axis_rx_tvalid_d2   : signal is "true";
--    attribute mark_debug of axis_rx_data_d2     : signal is "true";
--    attribute mark_debug of axis_rx_tkeep_d2    : signal is "true";
    
--    attribute mark_debug of axis_last_push      : signal is "true";
--    attribute mark_debug of eth_pkt_start_i     : signal is "true";
--    attribute mark_debug of eth_pkt_start       : signal is "true";
--    attribute mark_debug of eth_pkt_last        : signal is "true";
--    attribute mark_debug of eth_pkt_valid       : signal is "true";
--    attribute mark_debug of eth_pkt_data        : signal is "true";
--    attribute mark_debug of eth_pkt_tkeep       : signal is "true";
        
begin

    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            sys_reset   <= iSYS_RESET;
        end if;
    end process;
    
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (sys_reset='1' or (iAXIS_RX_TVALID='1' and iAXIS_RX_TLAST='1')) then
                axis_rx_cnt <= (others=>'0');
            elsif (iAXIS_RX_TVALID='1') then
                if (axis_rx_cnt/="11111111") then
                    axis_rx_cnt <= axis_rx_cnt + '1';
                end if;
            end if;
        end if;
    end process;

    --------------------------------------------------------------
    -- ETH Header
    --------------------------------------------------------------    
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (iAXIS_RX_TVALID='1') then
                if (axis_rx_cnt=conv_std_logic_vector(0,8)) then
                    mac_dst_addr    <= iAXIS_RX_DATA(47 downto 0);
                end if;
            end if;
        end if;
    end process;
    
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (iAXIS_RX_TVALID='1') then
                if (axis_rx_cnt=conv_std_logic_vector(0,8)) then
                    mac_src_addr    <= conv_std_logic_vector(0,48-16) & iAXIS_RX_DATA(63 downto 48);
                elsif (axis_rx_cnt=conv_std_logic_vector(1,8)) then
                    mac_src_addr    <= iAXIS_RX_DATA(31 downto 0) & mac_src_addr(15 downto 0);
                end if;
            end if;
        end if;
    end process;    

    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (iAXIS_RX_TVALID='1') then
                if (axis_rx_cnt=conv_std_logic_vector(1,8)) then
                    if (iAXIS_RX_DATA(47 downto 40)=x"00" and iAXIS_RX_DATA(39 downto 32)=x"81") then   -- VLAN
                        vlan_flag   <= '1';
                        vlan_tag    <= iAXIS_RX_DATA(55 downto 48) & iAXIS_RX_DATA(63 downto 56);
                    else
                        vlan_flag   <= '0';
                        vlan_tag    <= (others=>'0');
                        length_type <= iAXIS_RX_DATA(47 downto 32);
                    end if;
                elsif (axis_rx_cnt=conv_std_logic_vector(2,8)) then
                    if (vlan_flag='1') then
                        length_type <= iAXIS_RX_DATA(15 downto 0);
                    end if;
                end if;
            end if;
        end if;
    end process;
    
    oMAC_DST_ADDR   <= mac_dst_addr;
    oMAC_SRC_ADDR   <= mac_src_addr;
    oVLAN_FLAG      <= vlan_flag;
    oVLAN_TAG       <= vlan_tag;
    oLENGTH_TYPE    <= length_type;
    
    --------------------------------------------------------------
    -- Other info
    -------------------------------------------------------------- 
    -- one clock delayed for waiting "vlan_flag"
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            axis_rx_cnt_d1      <= axis_rx_cnt;                
            axis_rx_tvalid_d1   <= iAXIS_RX_TVALID;
            axis_rx_data_d1     <= iAXIS_RX_DATA;
            axis_rx_tkeep_d1    <= iAXIS_RX_TKEEP;
            axis_rx_tlast_d1    <= iAXIS_RX_TLAST;
            
            axis_rx_tvalid_d2   <= axis_rx_tvalid_d1;
            axis_rx_data_d2     <= axis_rx_data_d1;
            axis_rx_tkeep_d2    <= axis_rx_tkeep_d1;
        end if;
    end process;
 
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (vlan_flag='0') then
                if (axis_rx_tvalid_d1='1') then
                    if (axis_rx_cnt_d1=conv_std_logic_vector(0,8)) then -- no useful data
                        eth_pkt_start_i <= '0';
                        eth_pkt_start   <= '0';
                        eth_pkt_last    <= '0';
                        eth_pkt_valid   <= '0';
                        eth_pkt_data    <= (others=>'0');
                    elsif (axis_rx_cnt_d1=conv_std_logic_vector(1,8)) then
                        eth_pkt_start_i <= '1';
                        eth_pkt_valid   <= '0';
                        eth_pkt_data    <= (others=>'0');
                    elsif (axis_rx_tlast_d1='0') then
                        eth_pkt_start_i <= '0';
                        eth_pkt_start   <= eth_pkt_start_i;
                        eth_pkt_valid   <= '1';
                        eth_pkt_data    <= axis_rx_data_d1(47 downto 0) & axis_rx_data_d2(63 downto 48);
                        eth_pkt_tkeep   <= (others=>'1');
                    elsif (axis_rx_tlast_d1='1') then
                        eth_pkt_valid   <= '1';
                        eth_pkt_data    <= axis_rx_data_d1(47 downto 0) & axis_rx_data_d2(63 downto 48);
                        if (axis_rx_tkeep_d1(7 downto 6)="00") then
                            axis_last_push  <= '0';
                            eth_pkt_last    <= '1';
                            eth_pkt_tkeep   <= axis_rx_tkeep_d1(5 downto 0) & "11";
                        else
                            axis_last_push  <= '1';
                            eth_pkt_last    <= '0';
                            eth_pkt_tkeep   <= (others=>'1');
                        end if;
                    end if;
                elsif (axis_last_push='1') then     -- push out the last data
                    axis_last_push  <= '0';
                    eth_pkt_last    <= '1';
                    eth_pkt_valid   <= '1';
                    eth_pkt_data    <= conv_std_logic_vector(0,64-16) & axis_rx_data_d2(63 downto 48);
                    eth_pkt_tkeep   <= "000000" & axis_rx_tkeep_d2(7 downto 6);
                else
                    eth_pkt_last    <= '0';
                    eth_pkt_valid   <= '0';
                    eth_pkt_data    <= (others=>'0');
                    eth_pkt_tkeep   <= (others=>'0');
                end  if;
            else
                if (axis_rx_tvalid_d1='1') then
                    if (axis_rx_cnt_d1=conv_std_logic_vector(0,8) or axis_rx_cnt_d1=conv_std_logic_vector(1,8)) then -- no useful data
                        eth_pkt_start_i <= '0';
                        eth_pkt_start   <= '0';
                        eth_pkt_last    <= '0';
                        eth_pkt_valid   <= '0';
                        eth_pkt_data    <= (others=>'0');
                    elsif (axis_rx_cnt_d1=conv_std_logic_vector(2,8)) then
                        eth_pkt_start_i <= '1';
                        eth_pkt_valid   <= '0';
                        eth_pkt_data    <= (others=>'0');
                    elsif (axis_rx_tlast_d1='0') then
                        eth_pkt_start_i <= '0';
                        eth_pkt_start   <= eth_pkt_start_i;
                        eth_pkt_valid   <= '1';
                        eth_pkt_data    <= axis_rx_data_d1(15 downto 0) & axis_rx_data_d2(63 downto 16);
                        eth_pkt_tkeep   <= (others=>'1');
                    elsif (axis_rx_tlast_d1='1') then
                        eth_pkt_valid   <= '1';
                        eth_pkt_data    <= axis_rx_data_d1(15 downto 0) & axis_rx_data_d2(63 downto 16);
                        if (axis_rx_tkeep_d1(7 downto 2)="000000") then
                            axis_last_push  <= '0';
                            eth_pkt_last    <= '1';
                            eth_pkt_tkeep   <= axis_rx_tkeep_d1(1 downto 0) & "111111";
                        else
                            axis_last_push  <= '1';
                            eth_pkt_last    <= '0';
                            eth_pkt_tkeep   <= (others=>'1');
                        end if;
                    end if;
                elsif (axis_last_push='1') then     -- push out the last data
                    axis_last_push  <= '0';
                    eth_pkt_last    <= '1';
                    eth_pkt_valid   <= '1';
                    eth_pkt_data    <= conv_std_logic_vector(0,64-48) & axis_rx_data_d2(63 downto 16);
                    eth_pkt_tkeep   <= "00" & axis_rx_tkeep_d2(7 downto 2);
                else
                    eth_pkt_last    <= '0';
                    eth_pkt_valid   <= '0';
                    eth_pkt_data    <= (others=>'0');
                    eth_pkt_tkeep   <= (others=>'0');
                end  if;       
            end if;
        end if;
    end process;
    
    oETH_PKT_VALID  <= eth_pkt_valid;
    oETH_PKT_DATA   <= eth_pkt_data;
    oETH_PKT_FLAG   <= eth_pkt_last & eth_pkt_start;
    oETH_PKT_TKEEP  <= eth_pkt_tkeep;

    --------------------------------------------------------------
    -- Packets Number
    --------------------------------------------------------------
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (iETH_PKT_NUM_CLR='1') then
                eth_pkt_cnt <= (others=>'0');
            elsif (eth_pkt_valid='1' and eth_pkt_start='1') then
                eth_pkt_cnt <= eth_pkt_cnt + '1';
            end if;
        end if;
    end process;
    oETH_PKT_NUM    <= eth_pkt_cnt;
    
end RTL;





