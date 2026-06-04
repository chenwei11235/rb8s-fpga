
--*******************************************************************************************************************
--  Description:
--      Remove the HBRMP header as defined in ST2022-6, only video medium payload data will be push out.
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/06/11  ZK          First draft
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.eth_packet_pkg.all;

entity eth_rx_hbrmp_header_strippers is
port (
    iAXIS_CLK       : in    std_logic;
    -- Input
    iHBRMP_PKT_VALID: in    std_logic;
    iHBRMP_PKT_DATA : in    std_logic_vector(63 downto 0);
    iHBRMP_PKT_FLAG : in    std_logic_vector(1 downto 0);   -- b0: start (aligned to the first VALID); b1: end (aligned to the last VALID)
    iHBRMP_PKT_TKEEP: in    std_logic_vector(7 downto 0);
    iRTP_MARKER     : in    std_logic;                      -- marker flag of RTP, meaning the last packet of one video frame
    -- HBRMP Header Info
    oHBRMP_HEADER   : out   tHBRMP_HEADER;
    -- HBRMP Media Payload Out
    oMD_PL_VALID    : out   std_logic;
    oMD_PL_FSTART   : out   std_logic;                      -- flag for the first packet of video frame 
    oMD_PL_DATA     : out   std_logic_vector(63 downto 0)   -- the data are reverted back to normal order (b[63:56] is the first byte)
);
end eth_rx_hbrmp_header_strippers;

architecture RTL of eth_rx_hbrmp_header_strippers is

    signal pkt_data_cnt     : std_logic_vector(4 downto 0);
    signal pkt_data_0       : std_logic_vector(31 downto 0);
    signal pkt_data_1       : std_logic_vector(31 downto 0);
    signal hbrmp_header     : tHBRMP_HEADER;
    signal vid_ts_pres      : std_logic;
    
    signal ext_header_len   : std_logic_vector(6 downto 0);
    signal md_pl_st_dcnt    : std_logic_vector(4 downto 0);
    signal md_pl_64b_align  : std_logic;
    signal md_pl_flag       : std_logic;
    signal md_pl_flag_d1    : std_logic;
    signal pkt_data_1_d1    : std_logic_vector(31 downto 0);
    
    signal md_pl_data       : std_logic_vector(63 downto 0);
    signal md_pl_valid      : std_logic;
    signal pkt_valid_d1     : std_logic;
    signal pkt_valid_up     : std_logic;
    signal hbrmp_pkt_last   : std_logic;
    signal md_pl_fstart     : std_logic;
    
--    attribute mark_debug    : string;
--    attribute mark_debug of iHBRMP_PKT_VALID    : signal is "true";
--    attribute mark_debug of iHBRMP_PKT_DATA     : signal is "true";
--    attribute mark_debug of iRTP_MARKER         : signal is "true";
--    attribute mark_debug of oMD_PL_VALID        : signal is "true";
--    attribute mark_debug of oMD_PL_FSTART       : signal is "true";
--    attribute mark_debug of oMD_PL_DATA         : signal is "true";
    
--    attribute mark_debug of pkt_data_cnt        : signal is "true";
--    attribute mark_debug of vid_ts_pres         : signal is "true";
--    attribute mark_debug of md_pl_st_dcnt       : signal is "true";
--    attribute mark_debug of md_pl_64b_align     : signal is "true";
--    attribute mark_debug of md_pl_flag          : signal is "true";
--    attribute mark_debug of md_pl_flag_d1       : signal is "true";
--    attribute mark_debug of pkt_data_1_d1       : signal is "true";
--    attribute mark_debug of pkt_valid_up        : signal is "true";
--    attribute mark_debug of hbrmp_pkt_last      : signal is "true";
    
begin
    
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (iHBRMP_PKT_VALID='0') then
                pkt_data_cnt    <= (others=>'0');
            elsif (pkt_data_cnt/="11111") then
                pkt_data_cnt    <= pkt_data_cnt + '1';
            end if;
        end if;
    end process;
    
    pkt_data_0  <= iHBRMP_PKT_DATA(7 downto 0) & iHBRMP_PKT_DATA(15 downto 8) & iHBRMP_PKT_DATA(23 downto 16) & iHBRMP_PKT_DATA(31 downto 24);
    pkt_data_1  <= iHBRMP_PKT_DATA(39 downto 32) & iHBRMP_PKT_DATA(47 downto 40) & iHBRMP_PKT_DATA(55 downto 48) & iHBRMP_PKT_DATA(63 downto 56);
   
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (iHBRMP_PKT_VALID='1') then
                if (pkt_data_cnt=conv_std_logic_vector(0,5)) then
                    hbrmp_header.extension      <= pkt_data_0(31 downto 28);
                    hbrmp_header.frmt_flag      <= pkt_data_0(27);
                    hbrmp_header.vsid           <= pkt_data_0(26 downto 24);
                    hbrmp_header.frame_count    <= pkt_data_0(23 downto 16);
                    hbrmp_header.ref_for_ts     <= pkt_data_0(15 downto 14);
                    hbrmp_header.vpld_scrmb     <= pkt_data_0(13 downto 12);
                    hbrmp_header.fec_usage      <= pkt_data_0(11 downto 9);
                    hbrmp_header.clock_freq     <= pkt_data_0(8 downto 5);
                    hbrmp_header.reserve        <= pkt_data_0(4 downto 0);
                    
                    hbrmp_header.frmt_map       <= pkt_data_1(31 downto 28);
                    hbrmp_header.frmt_frame     <= pkt_data_1(27 downto 20);
                    hbrmp_header.frmt_frate     <= pkt_data_1(19 downto 12);
                    hbrmp_header.frmt_sample    <= pkt_data_1(11 downto 8);
                    hbrmp_header.frmt_reserve   <= pkt_data_1(7 downto 0);
                end if;
                
                if (pkt_data_cnt=conv_std_logic_vector(1,5) and vid_ts_pres='1') then
                    hbrmp_header.vid_ts         <= pkt_data_0;
                end if;
            end if;
        end if;
    end process;
    oHBRMP_HEADER   <= hbrmp_header;
    vid_ts_pres     <= '1' when hbrmp_header.clock_freq/="0000" else '0';
    
    -- calculate the extended header length and determine the start point of the media payload
    -- ext_header_len is counted in bytes, max is 64 bytes
    ext_header_len  <= ("0000" & vid_ts_pres & "00") + ('0' & hbrmp_header.extension & "00");
    md_pl_st_dcnt   <= ('0' & ext_header_len(6 downto 3)) + ("0000" & ext_header_len(2));
    md_pl_64b_align <= not ext_header_len(2); -- whether the media payload is 64b aligned
    md_pl_flag      <= '1' when (pkt_data_cnt>=md_pl_st_dcnt and iHBRMP_PKT_VALID='1') else '0';
    
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            md_pl_flag_d1   <= md_pl_flag;
            pkt_data_1_d1   <= pkt_data_1;
            if (md_pl_flag='1') then
                if (md_pl_64b_align='0') then
                    md_pl_data  <= pkt_data_1_d1 & pkt_data_0;
                    md_pl_valid <= md_pl_flag_d1;
                else
                    md_pl_data  <= pkt_data_0 & pkt_data_1;
                    md_pl_valid <= '1';
                end if;
            else
                md_pl_valid <= '0';
            end if;
        end if;
    end process;
    oMD_PL_VALID    <= md_pl_valid;
    oMD_PL_DATA     <= md_pl_data;
    
    -- frame start based on marker flags
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            pkt_valid_d1  <= iHBRMP_PKT_VALID;
        end if;
    end process;
    pkt_valid_up  <= iHBRMP_PKT_VALID and (not pkt_valid_d1);
    
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (pkt_valid_up='1') then
                if (iRTP_MARKER='1') then
                    hbrmp_pkt_last  <= '1';
                else
                    hbrmp_pkt_last  <= '0';
                end if;
                
                if (hbrmp_pkt_last='1') then
                    md_pl_fstart    <= '1';
                else
                    md_pl_fstart    <= '0';
                end if;
            end if;
        end if;
    end process;
    oMD_PL_FSTART   <= md_pl_fstart;         
                    
end RTL;





