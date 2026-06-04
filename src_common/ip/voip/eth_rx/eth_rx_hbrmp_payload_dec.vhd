
--*******************************************************************************************************************
--  Description:
--  
--      The inner buffer is 512 depth, suitable for max 512/(1376/8)= 2.976 video packets. 
--      In theory, the buffer's read speed is always faster than write speed therefore the buffer won't be overflowed
--      except for SD format. 
--      In SD format, it adopts ratio controls by which the read speed is around twice of normal bandwidth. Therefore,
--      as long as the burst is not too critical, the buffer won't be overflowed as well.
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/06/11  ZK          First draft
--  1.2     2019/06/14  ZK          Increase vid_fifo to 1024 depth
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.smpte_4k_pkg.all;
use work.st2022_6_pkg.all;

entity eth_rx_hbrmp_payload_dec is
port (
    -- Ethernet AXIS side
    iAXIS_CLK       : in    std_logic;
    iMD_PL_FSTART   : in    std_logic;                      -- flag for the first packet of video frame 
    iMD_PL_VALID    : in    std_logic;
    iMD_PL_DATA     : in    std_logic_vector(63 downto 0);  -- the data are reverted back to normal order (b[63:56] is the first byte)
    -- Video Side
    iVID_STD        : in    std_logic_vector(8 downto 0);
    iVID_CLK        : in    std_logic;
    oVID_CE         : out   std_logic;
    oVID_DATA       : out   std_logic_vector(19 downto 0);  -- Y/C 20b for all standards
    -- Status
    oVID_BUFF_FULL  : out   std_logic
);
end eth_rx_hbrmp_payload_dec;

architecture RTL of eth_rx_hbrmp_payload_dec is

    signal md_pl_valid_d0       : std_logic;
    signal md_pl_data_d0        : std_logic_vector(63 downto 0);
    signal md_pl_valid_d1       : std_logic;
    signal md_pl_data_d1        : std_logic_vector(63 downto 0);
    signal md_pl_valid_up       : std_logic;
        
    signal packet_counter       : std_logic_vector(12 downto 0);
    signal data_counter         : std_logic_vector(7 downto 0);
    signal packet_num_per_frame : std_logic_vector(12 downto 0);
    signal last_packet_data_num : std_logic_vector(7 downto 0);
    signal vid_data_first       : std_logic;
    signal vid_data_last        : std_logic;
    signal vid_data_mask        : std_logic;
    signal vid_data_mask_d1     : std_logic;
        
    signal vid_buff_rst         : std_logic;
    signal vid_buff_wen         : std_logic;     
    signal vid_buff_wdata       : std_logic_vector(65 downto 0);
    signal vid_buff_ren         : std_logic; 
    signal vid_buff_rdata       : std_logic_vector(65 downto 0);
    signal vid_buff_full        : std_logic;
    signal vid_buff_alfull      : std_logic;
    signal vid_buff_empty       : std_logic;
    signal vid_buff_alempty     : std_logic;
    signal vid_buff_full_q0     : std_logic;
    signal vid_buff_full_q1     : std_logic;
    signal vid_buff_full_q2     : std_logic;
    signal vid_buff_full_q3     : std_logic;
    
    signal ratio_cnt_top        : std_logic_vector(3 downto 0);
    signal ratio_cnt            : std_logic_vector(3 downto 0);
    signal ratio_ctrl           : std_logic;
    signal ratio_ce             : std_logic;
    signal vid_buff_ren_o       : std_logic;
    signal vid_buff_ren_d1      : std_logic;
    signal shift_mod_cnt        : std_logic_vector(3 downto 0);
    signal last_data_mask       : std_logic;
    signal vid_data_valid       : std_logic;
    signal vid_data_20b         : std_logic_vector(19 downto 0);
    signal vid_data_temp        : std_logic_vector(63 downto 0);
    signal fstart_vclk          : std_logic;
    
--    attribute mark_debug        : string;
--    attribute mark_debug of iVID_STD        : signal is "true";
--    attribute mark_debug of iMD_PL_FSTART   : signal is "true";
--    attribute mark_debug of md_pl_valid_up  : signal is "true";
--    attribute mark_debug of md_pl_valid_d1  : signal is "true";
--    attribute mark_debug of md_pl_data_d1   : signal is "true";
--    attribute mark_debug of packet_counter  : signal is "true";
--    attribute mark_debug of data_counter    : signal is "true";
--    attribute mark_debug of vid_data_first  : signal is "true";
--    attribute mark_debug of vid_data_last   : signal is "true";
--    attribute mark_debug of vid_data_mask   : signal is "true";
--    attribute mark_debug of vid_buff_wen    : signal is "true";
--    attribute mark_debug of vid_buff_full   : signal is "true";     
--    attribute mark_debug of vid_buff_empty  : signal is "true";  
    
--    attribute mark_debug of vid_buff_ren    : signal is "true";
--    attribute mark_debug of vid_buff_rdata  : signal is "true";
--    attribute mark_debug of vid_buff_ren_d1 : signal is "true";
--    attribute mark_debug of shift_mod_cnt   : signal is "true";
--    attribute mark_debug of last_data_mask  : signal is "true";
--    attribute mark_debug of vid_data_valid  : signal is "true";
--    attribute mark_debug of vid_data_20b    : signal is "true";
--    attribute mark_debug of fstart_vclk     : signal is "true";
       
begin
    
    ------------------------------------------------------------
    -- Ethernet Side
    ------------------------------------------------------------
    -- Insert start/end bits into buffer
    -- Filter out unused data in the last pakcet of one video frame
    md_pl_valid_d0  <= iMD_PL_VALID;
    md_pl_data_d0   <= iMD_PL_DATA;
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            md_pl_valid_d1  <= md_pl_valid_d0;
            md_pl_data_d1   <= md_pl_data_d0;
        end if;
    end process;
    md_pl_valid_up  <= md_pl_valid_d0 and (not md_pl_valid_d1);
        
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (md_pl_valid_up='1') then
                if (iMD_PL_FSTART='1') then
                    packet_counter  <= conv_std_logic_vector(1,13);
                else
                    packet_counter  <= packet_counter + '1';
                end if;
            end if;
            
            if (md_pl_valid_up='1') then
                data_counter    <= conv_std_logic_vector(2,8);  -- when md_pl_valid_up is asserted, data_counter should be 1, therefore next is 2
            elsif (md_pl_valid_d0='1') then
                data_counter    <= data_counter + '1';
            end if;
        end if;
    end process;

    packet_num_per_frame    <= get_packet_num_per_frame(iVID_STD);
    last_packet_data_num    <= get_last_packet_data_num(iVID_STD);    
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (md_pl_valid_up='1') then
                vid_data_first  <= iMD_PL_FSTART;
            else
                vid_data_first  <= '0';
            end if;
            
            if (md_pl_valid_d0='1') then
                if (packet_counter=packet_num_per_frame and data_counter=last_packet_data_num) then
                    vid_data_last   <= '1';
                    vid_data_mask   <= '1';
                else
                    vid_data_last   <= '0';
                end if;
            else
                vid_data_mask   <= '0';
            end if;
            vid_data_mask_d1    <= vid_data_mask;
        end if;
    end process;
        
    vid_buff_wen    <= md_pl_valid_d1 and (not vid_data_mask_d1);
    vid_buff_wdata  <= vid_data_last & vid_data_first & md_pl_data_d1;

    ------------------------------------------------------------
    -- Video Buffer
    ------------------------------------------------------------
    -- for ST2022-6, the paylaod size is 1376 bytes, 172 64b-data.
    -- The deeper buffer benifits to handle heavier bursts (1024 depth for upto 5.95 packets)
    vid_fifo: entity work.async_fifo_top
    generic map(
        USE_GB_TABLE        => FALSE,       -- use table for gray-bin conversion instead of formula, only support FIFO_DEPTH_LOG2 is 3
        RAM_TYPE            => "block",
        FIFO_DEPTH_LOG2     => 10,         -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH          => 66,     
        ALMOST_FULL_OFFSET  => 4,         -- offset to full status
        ALMOST_EMPTY_OFFSET => 4           -- offset to empty status
    )
    port map(
        iRST            => vid_buff_rst,              -- reset, active high
        
        iWR_CLK         => iAXIS_CLK,          
        iWR_EN          => vid_buff_wen,      
        iWR_DIN         => vid_buff_wdata,
    
        iRD_CLK         => iVID_CLK,   
        iRD_EN          => vid_buff_ren_o,  --vid_buff_ren,   
        oRD_DOUT        => vid_buff_rdata,
        
        oFULL           => vid_buff_full,              -- when full flag is asserted, stop to write data into fifo
        oALMOST_FULL    => vid_buff_alfull,
        oEMPTY          => vid_buff_empty,             -- when empty flag is asserted, stop to read data from fifo
        oALMOST_EMPTY   => vid_buff_alempty,
        
        oOVERFLOW       => open
    );
    -- self reset if the buffer is full
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            vid_buff_full_q0<= vid_buff_full;
            vid_buff_full_q1<= vid_buff_full_q0;
            vid_buff_full_q2<= vid_buff_full_q1;
            vid_buff_full_q3<= vid_buff_full_q2;
            oVID_BUFF_FULL  <= vid_buff_full_q0 or vid_buff_full_q1 or vid_buff_full_q2 or vid_buff_full_q3;
        end if;
    end process;
    vid_buff_rst    <= vid_buff_full_q0;
    
    ------------------------------------------------------------
    -- Video Side
    ------------------------------------------------------------
    -- read ratio control, avoid burst of output clock enable for SD format
    -- normally, ratio_cnt_top should be 0xA for SD, but it is set to 6 in this scennario because it is 
    -- big enough for downstream module (like SD20TO10BIT) and it also benifits for handling ethernet bursts.
    ratio_cnt_top   <= "0110" when vidStd_is_rate_SD(iVID_STD)='1' else
                       "0000";
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (ratio_cnt=ratio_cnt_top) then
                ratio_cnt   <= "0000";
                ratio_ctrl  <= '1';
            else
                ratio_cnt   <= ratio_cnt + '1';
                ratio_ctrl  <= '0';
            end if;
            ratio_ce    <= ratio_ctrl;
        end if;
    end process;
    vid_buff_ren_o  <= ratio_ce and vid_buff_ren;
     
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (ratio_ce='1') then
                vid_buff_ren_d1 <= vid_buff_ren;
                if (vid_buff_ren_d1='1' and vid_buff_rdata(64)='1') then    -- the first data of one video frame
                    vid_data_20b    <= vid_buff_rdata(63 downto 44);
                    vid_data_valid  <= '1';
                    vid_data_temp   <= vid_buff_rdata(63 downto 0);
                    vid_buff_ren    <= '0';
                    shift_mod_cnt   <= "0011";
                else
                    case shift_mod_cnt is
                    when "0000" =>  
                                    vid_data_20b    <= vid_data_temp(39 downto 20);
                                    vid_data_valid  <= not vid_buff_empty;
                                    if (vid_buff_empty='0') then
                                        vid_buff_ren    <= '1';
                                        shift_mod_cnt   <= shift_mod_cnt + '1';
                                    end if;
                    when "0001" => 
                                    vid_data_20b    <= vid_data_temp(19 downto 0);
                                    vid_data_valid  <= '1';
                                    vid_buff_ren    <= '0';
                                    shift_mod_cnt   <= shift_mod_cnt + '1';
                    when "0010" => 
                                    vid_data_20b    <= vid_buff_rdata(63 downto 44);
                                    vid_data_valid  <= '1';
                                    vid_data_temp   <= vid_buff_rdata(63 downto 0);
                                    vid_buff_ren    <= '0';
                                    shift_mod_cnt   <= shift_mod_cnt + '1';
                    when "0011" =>
                                    vid_data_20b    <= vid_data_temp(43 downto 24);
                                    vid_data_valid  <= not vid_buff_empty;
                                    if (vid_buff_empty='0') then
                                        vid_buff_ren    <= '1';
                                        shift_mod_cnt   <= shift_mod_cnt + '1';
                                    end if;
                    when "0100" =>
                                    vid_data_20b    <= vid_data_temp(23 downto 4);
                                    vid_data_valid  <= not last_data_mask;
                                    vid_buff_ren    <= '0';
                                    shift_mod_cnt   <= shift_mod_cnt + '1';
                    when "0101" =>
                                    vid_data_20b    <= vid_data_temp(3 downto 0) & vid_buff_rdata(63 downto 48);
                                    vid_data_valid  <= '1';
                                    vid_data_temp   <= vid_buff_rdata(63 downto 0);
                                    vid_buff_ren    <= '0';
                                    shift_mod_cnt   <= shift_mod_cnt + '1';
                    when "0110" =>
                                    vid_data_20b    <= vid_data_temp(47 downto 28);
                                    vid_data_valid  <= not vid_buff_empty;
                                    if (vid_buff_empty='0') then
                                        vid_buff_ren    <= '1';
                                        shift_mod_cnt   <= shift_mod_cnt + '1';
                                    end if;
                    when "0111" =>
                                    vid_data_20b    <= vid_data_temp(27 downto 8);
                                    vid_data_valid  <= '1';
                                    vid_buff_ren    <= '0';
                                    shift_mod_cnt   <= shift_mod_cnt + '1';
                    when "1000" =>
                                    vid_data_20b    <= vid_data_temp(7 downto 0) & vid_buff_rdata(63 downto 52);
                                    vid_data_valid  <= '1';
                                    vid_data_temp   <= vid_buff_rdata(63 downto 0);
                                    vid_buff_ren    <= '0';
                                    shift_mod_cnt   <= shift_mod_cnt + '1';
                    when "1001" =>
                                    vid_data_20b    <= vid_data_temp(51 downto 32);
                                    vid_data_valid  <= not vid_buff_empty;
                                    if (vid_buff_empty='0') then
                                        vid_buff_ren    <= '1';
                                        shift_mod_cnt   <= shift_mod_cnt + '1';
                                    end if;
                    when "1010" =>
                                    vid_data_20b    <= vid_data_temp(31 downto 12);
                                    vid_data_valid  <= not last_data_mask;
                                    vid_buff_ren    <= '0';
                                    shift_mod_cnt   <= shift_mod_cnt + '1';
                    when "1011" =>
                                    vid_data_20b    <= vid_data_temp(11 downto 0) & vid_buff_rdata(63 downto 56);
                                    vid_data_valid  <= '1';
                                    vid_data_temp   <= vid_buff_rdata(63 downto 0);
                                    vid_buff_ren    <= '0';
                                    shift_mod_cnt   <= shift_mod_cnt + '1';
                    when "1100" =>
                                    vid_data_20b    <= vid_data_temp(55 downto 36);
                                    vid_data_valid  <= not vid_buff_empty;
                                    if (vid_buff_empty='0') then
                                        vid_buff_ren    <= '1';
                                        shift_mod_cnt   <= shift_mod_cnt + '1';
                                    end if;
                    when "1101" =>
                                    vid_data_20b    <= vid_data_temp(35 downto 16);
                                    vid_data_valid  <= '1';
                                    vid_buff_ren    <= '0';
                                    shift_mod_cnt   <= shift_mod_cnt + '1';
                    when "1110" =>
                                    vid_data_20b    <= vid_data_temp(15 downto 0) & vid_buff_rdata(63 downto 60);
                                    vid_data_valid  <= '1';
                                    vid_data_temp   <= vid_buff_rdata(63 downto 0);
                                    vid_buff_ren    <= '0';
                                    shift_mod_cnt   <= shift_mod_cnt + '1';
                    when "1111" =>
                                    vid_data_20b    <= vid_data_temp(59 downto 40);
                                    vid_data_valid  <= '1';
                                    vid_buff_ren    <= '0';
                                    shift_mod_cnt   <= shift_mod_cnt + '1';
                    when others =>
                    end case;
                end if;
            else
                vid_data_valid  <= '0';
            end if;
        end if;
    end process;
    
    -- for different formats, the last data of a video frame may contain different bits:
    -- if it contains 64b (625i,720p/25,1080i/50,1080p/25,1080p/50), no need for extra processing.
    -- if it contains 48b (720p/59, 720p/60), the extra data occurs when shift_mod_cnt=0xE and will be covered by 
    --                    "reset point" because vid_buff_ren is asserted at 0xC, therefore no need for extra processing.
    -- if it contains 56b (720p/23,720p/24,1080psf/23,1080psf/24,1080p/23,1080p/24), the extra data occurs when shift_mod_cnt=0x8 and will be covered by 
    --                    "reset point" because vid_buff_ren is asserted at 0x6, therefore no need for extra processing.
    -- if it contains 40b (525i), the extra data occurs when shift_mod_cnt=0x4 and 0x5, while vid_buff_ren is asserted at 0x3. 
    --                    Only the state 0x5 could be covered by "reset point", therefore it is necessary to mask state 0x4. 
    -- if it contains 32b (720p/29,720p/30,720p/50,1080i/59,1080i/60,1080p/29,1080p/30,1080p/59,1080p/60), the extra data occurs
    --                    when shift_mod_cnt=0xA and vid_buff_ren is asserted at 0x9,therefore it is necessary to mask state 0xA.
    --      Note: "reset point" is defined by the moment when (vid_buff_ren_d1='1' and vid_buff_rdata(64)='1')
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (ratio_ce='1') then
                if (vid_buff_ren_d1='1') then
                    last_data_mask  <= vid_buff_rdata(65);
                end if;
            end if;
        end if;
    end process;             
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            oVID_CE     <= vid_data_valid;
            oVID_DATA   <= vid_data_20b(9 downto 0) & vid_data_20b(19 downto 10);   -- swap YC
        end if;
    end process;
    
    -- for debug only
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            fstart_vclk <= iMD_PL_FSTART;
        end if;
    end process;
    
              
end RTL;





