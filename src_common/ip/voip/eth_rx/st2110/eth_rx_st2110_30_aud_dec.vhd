
--*******************************************************************************************************************
--  Description:
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2019/07/23  ZK          First draft
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity eth_rx_st2110_30_aud_dec is
generic(
    gAUD_LLLLRRRR   : std_logic:='1';    -- audio ouput sequency is L1,L2,L3,L4,R1,R2,R3,R4
    gAUD_CLK_TRANS  : std_logic:='1'    -- '1' use iVID_CLK for audio output bus, '0' use iAUD_CLK48M
    );
port (
    iAXIS_CLK       : in    std_logic;
    iTIMER_1MS      : in    std_logic;
    iVID_F_END      : in    std_logic;          -- one clock pulse to indicate video frame end
    iVID_STD        : in    std_logic_vector(8 downto 0);
    -- Input
    iAUD_PKT_VALID  : in    std_logic;
    iAUD_PKT_DATA   : in    std_logic_vector(63 downto 0);
    iAUD_PKT_FLAG   : in    std_logic_vector(1 downto 0);   -- b0: start (aligned to the first VALID); b1: end (aligned to the last VALID)
    iAUD_PKT_TKEEP  : in    std_logic_vector(7 downto 0);
    -- ST2110 Audio Output
    iVID_CLK        : in    std_logic;          -- for audio output bus when gAUD_CLK_TRAN='1'
    iAUD_CLK48M     : in    std_logic;
    oAUD_VALID      : out   std_logic;
    oAUD_CHAN       : out   std_logic_vector(3 downto 0);   -- only support 8 channels
    oAUD_DATA       : out   std_logic_vector(23 downto 0);
    oAUD_PRES       : out   std_logic
);
end eth_rx_st2110_30_aud_dec;

architecture RTL of eth_rx_st2110_30_aud_dec is

    signal timer_1ms_cnt    : std_logic_vector(2 downto 0);
    signal timer_8ms        : std_logic;
    signal aud_pres         : std_logic;
    signal aud_pres_q       : std_logic;
    
    signal aud_pkt_data_0   : std_logic_vector(31 downto 0);
    signal aud_pkt_data_1   : std_logic_vector(31 downto 0);     
    signal aud_pkt_valid_d0 : std_logic;
    signal aud_pkt_valid_d1 : std_logic;
    signal aud_smpl_id      : std_logic_vector(1 downto 0);  
    signal aud_pl_data      : std_logic_vector(63 downto 0);
        
    signal aud_buff_rst_a   : std_logic;
    signal buff_read_flag   : std_logic;
    signal data_rd_cnt      : std_logic_vector(8 downto 0);
    signal data_rd_req      : std_logic;
    signal aud_smpl_active  : std_logic;
    signal aud_smpl_index   : std_logic_vector(1 downto 0);  
    signal aud_pl_data_o    : std_logic_vector(63 downto 0);

    signal aud_valid        : std_logic;
    signal aud_chan         : std_logic_vector(3 downto 0);  
    signal aud_data         : std_logic_vector(23 downto 0);
    signal aud_data_t       : std_logic_vector(15 downto 0);
    signal aud_valid_rmp    : std_logic;
    signal aud_chan_rmp     : std_logic_vector(3 downto 0);
    signal aud_data_rmp     : std_logic_vector(23 downto 0);
    signal aud_valid_out    : std_logic;
    signal aud_chan_out     : std_logic_vector(3 downto 0);
    signal aud_data_out     : std_logic_vector(23 downto 0);
    signal aud_valid_xfer   : std_logic;
    signal aud_chan_data_xfer:std_logic_vector(27 downto 0);

    signal aud_buff_rst     : std_logic;
    signal aud_buff_wen     : std_logic;      
    signal aud_buff_wdata   : std_logic_vector(65 downto 0);
    signal aud_buff_ren     : std_logic;
    signal aud_buff_ren_d1  : std_logic;
    signal aud_buff_rdata   : std_logic_vector(65 downto 0);
    signal aud_buff_full    : std_logic;
    signal aud_buff_alfull  : std_logic;
    signal aud_buff_empty   : std_logic;
    signal aud_buff_alempty : std_logic;
   
    signal vid_f_end_d1     : std_logic;
    signal vid_f_end_d2     : std_logic;
    signal vid_f_end_up     : std_logic;
    signal aud_smpl_num     : std_logic_vector(10 downto 0);
    signal audio_samples    : std_logic_vector(10 downto 0);
    signal aud_smpl_num_err : std_logic;
    signal aud_data_ch0     : std_logic_vector(23 downto 0);
    signal aud_data_ch4     : std_logic_vector(23 downto 0);
    
--    attribute mark_debug    : string;
    
--    -- AXIS Clock
--    attribute mark_debug of aud_pkt_valid_d0    : signal is "true";
--    attribute mark_debug of aud_pkt_valid_d1    : signal is "true";
--    attribute mark_debug of timer_8ms           : signal is "true";
--    attribute mark_debug of aud_pres_q          : signal is "true";
--    attribute mark_debug of aud_smpl_id         : signal is "true";
--    attribute mark_debug of aud_buff_rst        : signal is "true";
--    attribute mark_debug of aud_buff_full       : signal is "true";
    
--    -- iAUD_CLK48M
--    attribute mark_debug of aud_buff_rst_a      : signal is "true";
--    attribute mark_debug of buff_read_flag      : signal is "true";
--    attribute mark_debug of data_rd_cnt         : signal is "true";
--    attribute mark_debug of data_rd_req         : signal is "true";
--    attribute mark_debug of aud_smpl_active     : signal is "true";
--    attribute mark_debug of aud_smpl_index      : signal is "true";

--    attribute mark_debug of aud_valid           : signal is "true";
--    attribute mark_debug of aud_chan            : signal is "true";
--    attribute mark_debug of aud_data            : signal is "true";
--    attribute mark_debug of aud_valid_rmp       : signal is "true";
--    attribute mark_debug of aud_chan_rmp        : signal is "true";
--    attribute mark_debug of aud_data_rmp        : signal is "true";
--    attribute mark_debug of aud_buff_ren        : signal is "true";
--    attribute mark_debug of aud_buff_ren_d1     : signal is "true";
--    attribute mark_debug of aud_buff_empty      : signal is "true";
--    attribute mark_debug of aud_buff_alempty    : signal is "true";
       
--    attribute mark_debug of vid_f_end_up        : signal is "true";
--    attribute mark_debug of aud_smpl_num        : signal is "true";
--    attribute mark_debug of aud_smpl_num_err    : signal is "true";
--    attribute mark_debug of aud_data_ch0        : signal is "true";
--    attribute mark_debug of aud_data_ch4        : signal is "true";
       
begin

    --------------------------------------------------------------------
    -- Input Side
    --------------------------------------------------------------------
    -- audio packet presence detection (scan period is 8 ms)
    -- in theory, the audio packet interval is 1 ms
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (iTIMER_1MS='1') then
                timer_1ms_cnt   <= timer_1ms_cnt + '1';
                timer_8ms       <= timer_1ms_cnt(2) and timer_1ms_cnt(1) and timer_1ms_cnt(0);
            else
                timer_8ms       <= '0';
            end if;
        end if;
    end process;
    
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (timer_8ms='1') then
                aud_pres    <= '0';
                aud_pres_q  <= aud_pres;
            elsif (iAUD_PKT_VALID='1') then
                aud_pres    <= '1';
            end if;
        end if;
    end process;
    oAUD_PRES   <= aud_pres_q;
    
    -- input latch, bytes re-order and packet index append
    -- !!! for 8 channel audio packets, 64b x 3 = 192b is for one sample cycle
    aud_pkt_valid_d0    <= iAUD_PKT_VALID;
    aud_pkt_data_0      <= iAUD_PKT_DATA(7 downto 0) & iAUD_PKT_DATA(15 downto 8) & iAUD_PKT_DATA(23 downto 16) & iAUD_PKT_DATA(31 downto 24);
    aud_pkt_data_1      <= iAUD_PKT_DATA(39 downto 32) & iAUD_PKT_DATA(47 downto 40) & iAUD_PKT_DATA(55 downto 48) & iAUD_PKT_DATA(63 downto 56);
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            aud_pkt_valid_d1    <= aud_pkt_valid_d0;
            if (aud_pkt_valid_d0='1' and aud_pkt_valid_d1='0') then
                aud_smpl_id     <= "00";
            elsif (aud_pkt_valid_d0='1') then
                if (aud_smpl_id="10") then
                    aud_smpl_id <= "00";
                else
                    aud_smpl_id <= aud_smpl_id + '1';
                end if;
            end if;
            
            if (aud_pkt_valid_d0='1') then
                aud_pl_data <= aud_pkt_data_0 & aud_pkt_data_1;
            end if;
        end if;
    end process;
    
    aud_buff_wen    <= aud_pkt_valid_d1;
    aud_buff_wdata  <= aud_smpl_id & aud_pl_data;
    
    -- buffer reset control
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (aud_pres_q='0') then
                aud_buff_rst    <= '1';
            elsif (aud_pkt_valid_d1='0') then   -- clear reset in the idle interval
                aud_buff_rst    <= '0';
            end if;
        end if;
    end process;
    
    --------------------------------------------------------------------
    -- Output Side
    --------------------------------------------------------------------
    -- output state control
    -- scan 16 channels, only channel 0-8 is used
    process(iAUD_CLK48M)
    begin
        if (iAUD_CLK48M'event and iAUD_CLK48M='1') then
            aud_buff_rst_a  <= aud_buff_rst;
            if (aud_buff_rst_a='1') then
                buff_read_flag  <= '0';
            elsif (aud_buff_alempty='0') then
                buff_read_flag  <= '1';
            end if;
        end if;
    end process;
    
    -- within 1023 clocks (slightly faster than normalized period 1024), it is expected to read out 3 packet data, each with 341 clocks
    process(iAUD_CLK48M)
    begin
        if (iAUD_CLK48M'event and iAUD_CLK48M='1') then
            if (buff_read_flag='0' or data_rd_cnt=conv_std_logic_vector(341-1,9)) then
                data_rd_cnt <= (others=>'0');
            else
                data_rd_cnt <= data_rd_cnt + '1';
            end if;
            
            if (buff_read_flag='0') then
                data_rd_req     <= '0';
                aud_smpl_active <= '0';
            elsif (data_rd_cnt=conv_std_logic_vector(2,9)) then
                data_rd_req     <= '1';
                aud_smpl_active <= (not aud_buff_empty);
            else
                data_rd_req     <= '0';
            end if;
            aud_buff_ren        <= data_rd_req and aud_smpl_active;
        end if;
    end process;
    
    process(iAUD_CLK48M)
    begin
        if (iAUD_CLK48M'event and iAUD_CLK48M='1') then
            aud_buff_ren_d1 <= aud_buff_ren;
            if (aud_buff_ren_d1='1') then
                aud_smpl_index  <= aud_buff_rdata(65 downto 64);
                aud_pl_data_o   <= aud_buff_rdata(63 downto 0);
            end if;
        end if;
    end process;
    
    process(iAUD_CLK48M)
    begin
        if (iAUD_CLK48M'event and iAUD_CLK48M='1') then
            if (aud_smpl_active='1') then
                if (aud_smpl_index="00") then
                    if (data_rd_cnt=conv_std_logic_vector(64,9)) then
                        aud_valid   <= '1';
                        aud_chan    <= "0000";
                        aud_data    <= aud_pl_data_o(63 downto 40);
                    elsif (data_rd_cnt=conv_std_logic_vector(128,9)) then
                        aud_valid   <= '1';
                        aud_chan    <= "0001";
                        aud_data    <= aud_pl_data_o(39 downto 16);
                        aud_data_t  <= aud_pl_data_o(15 downto 0);
                    else
                        aud_valid   <= '0';
                    end if;
                elsif (aud_smpl_index="01") then
                    if (data_rd_cnt=conv_std_logic_vector(64,9)) then
                        aud_valid   <= '1';
                        aud_chan    <= "0010";
                        aud_data    <= aud_data_t & aud_pl_data_o(63 downto 56);
                    elsif (data_rd_cnt=conv_std_logic_vector(128,9)) then
                        aud_valid   <= '1';
                        aud_chan    <= "0011";
                        aud_data    <= aud_pl_data_o(55 downto 32);
                    elsif (data_rd_cnt=conv_std_logic_vector(256,9)) then
                        aud_valid   <= '1';
                        aud_chan    <= "0100";
                        aud_data    <= aud_pl_data_o(31 downto 8);
                        aud_data_t  <= "00000000" & aud_pl_data_o(7 downto 0);
                    else
                        aud_valid   <= '0';
                    end if;
                elsif (aud_smpl_index="10") then
                    if (data_rd_cnt=conv_std_logic_vector(16,9)) then
                        aud_valid   <= '1';
                        aud_chan    <= "0101";
                        aud_data    <= aud_data_t(7 downto 0) & aud_pl_data_o(63 downto 48);
                    elsif (data_rd_cnt=conv_std_logic_vector(32,9)) then
                        aud_valid   <= '1';
                        aud_chan    <= "0110";
                        aud_data    <= aud_pl_data_o(47 downto 24);
                    elsif (data_rd_cnt=conv_std_logic_vector(48,9)) then
                        aud_valid   <= '1';
                        aud_chan    <= "0111";
                        aud_data    <= aud_pl_data_o(23 downto 0);
                    elsif (data_rd_cnt(8 downto 7)="01" and data_rd_cnt(3 downto 0)="0000") then    -- append null channels
                        aud_valid   <= '1';
                        aud_chan    <= aud_chan + '1';
                        aud_data    <= (others=>'0');
                    else
                        aud_valid   <= '0';
                    end if;
                end if;
            else
                aud_valid   <= '0';
            end if;
        end if;
    end process;
    
    aud_chan_LR_inst: entity work.aud_chan_LR
    generic map(
        gMODE           => '1'
        )
    port map(
        -- Clock
        iAUD_CLK        => iAUD_CLK48M,
        -- Inputs
        iAUD_VALID      => aud_valid,
        iAUD_CHAN       => aud_chan,
        iAUD_DATA       => aud_data,
        iAUD_CUVZ       => "0000",
        -- Outputs
        oAUD_VALID      => aud_valid_rmp,
        oAUD_CHAN       => aud_chan_rmp,
        oAUD_DATA       => aud_data_rmp,
        oAUD_CUVZ       => open
    );
    
    process(iAUD_CLK48M)
    begin
        if (iAUD_CLK48M'event and iAUD_CLK48M='1') then
            if (gAUD_LLLLRRRR='1') then
                aud_valid_out   <= aud_valid_rmp;
                aud_chan_out    <= aud_chan_rmp;
                aud_data_out    <= aud_data_rmp;
            else
                aud_valid_out   <= aud_valid;
                aud_chan_out    <= aud_chan;
                aud_data_out    <= aud_data;
            end if;
        end if;
    end process;
    
    -- transmit to iVID_CLK domain
    aud_clk_xfer: entity work.vid_clk_xfer
    generic map(
        gBUS_WIDTH  => 28
        )
    port map(
        iRX_CLK     => iAUD_CLK48M,
        iRX_CLK_EN  => aud_valid_out,
        iRX_DATA    => (aud_chan_out & aud_data_out),
        iRX_PRES    => '1',
        
        iCLK150M    => iVID_CLK,
        oXFER_CLK_EN=> aud_valid_xfer,
        oXFER_DATA  => aud_chan_data_xfer
    );
    
    oAUD_VALID  <= aud_valid_out when gAUD_CLK_TRANS='0' else aud_valid_xfer;
    oAUD_CHAN   <= aud_chan_out  when gAUD_CLK_TRANS='0' else aud_chan_data_xfer(27 downto 24);
    oAUD_DATA   <= aud_data_out  when gAUD_CLK_TRANS='0' else aud_chan_data_xfer(23 downto 0);
    
    --------------------------------------------------------------------
    -- Audio Buffer
    --------------------------------------------------------------------
    -- one ST2110-30 packet is expected to contain 1152 bytes (8 mono channels), equal to 144 64b-data
    -- buffering 300 data (3 audio packet, 3ms delay) and then start reading, it benifits to handle network jitter
    aud_fifo: entity work.async_fifo_top
    generic map(
        USE_GB_TABLE        => FALSE,       -- use table for gray-bin conversion instead of formula, only support FIFO_DEPTH_LOG2 is 3
        RAM_TYPE            => "block",
        FIFO_DEPTH_LOG2     => 10,          -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH          => 66,     
        ALMOST_FULL_OFFSET  => 4,           -- offset to full status
        ALMOST_EMPTY_OFFSET => 300          -- offset to empty status
    )
    port map(
        iRST            => aud_buff_rst,              -- reset, active high
        
        iWR_CLK         => iAXIS_CLK,          
        iWR_EN          => aud_buff_wen,      
        iWR_DIN         => aud_buff_wdata,
    
        iRD_CLK         => iAUD_CLK48M,   
        iRD_EN          => aud_buff_ren,   
        oRD_DOUT        => aud_buff_rdata,
        
        oFULL           => aud_buff_full,              -- when full flag is asserted, stop to write data into fifo
        oALMOST_FULL    => aud_buff_alfull,
        oEMPTY          => aud_buff_empty,             -- when empty flag is asserted, stop to read data from fifo
        oALMOST_EMPTY   => aud_buff_alempty,
        
        oOVERFLOW       => open
    );
    
    --------------------------------------------------------------------
    -- Error Detection
    --------------------------------------------------------------------
    -- audio sample number error
    process(iAUD_CLK48M)
    begin
        if (iAUD_CLK48M'event and iAUD_CLK48M='1') then
            vid_f_end_d1    <= iVID_F_END;
            vid_f_end_d2    <= vid_f_end_d1;
            vid_f_end_up    <= vid_f_end_d1 and (not vid_f_end_d2);
            if (vid_f_end_up='1') then
                aud_smpl_num    <= (others=>'0');
                if (aud_smpl_num<=(audio_samples + "100") and aud_smpl_num>=(audio_samples - "100")) then
                    aud_smpl_num_err<= '0';
                else
                    aud_smpl_num_err<= '1';
                end if;
            elsif (aud_valid_out='1' and aud_chan_out="000") then
                aud_smpl_num    <= aud_smpl_num + '1';
            end if;
        end if;
    end process;
    
    -- b4: interlace format
    -- b[3:0]: frame rate -- 0x2 = 23fps
                          -- 0x3 = 24fps
                          -- 0x5 = 25fps
                          -- 0x6 = 29fps
                          -- 0x7 = 30fps
                          -- 0x9 = 50fps
                          -- 0xA = 59fps
                          -- 0xB = 60fps   
    audio_samples   <= conv_std_logic_vector(48000/25,11) when (iVID_STD(4)='0' and iVID_STD(3 downto 0)=x"5") else
                       conv_std_logic_vector(48000/30,11) when (iVID_STD(4)='0' and iVID_STD(3 downto 0)=x"6") else
                       conv_std_logic_vector(48000/30,11) when (iVID_STD(4)='0' and iVID_STD(3 downto 0)=x"7") else
                       conv_std_logic_vector(48000/50,11) when (iVID_STD(4)='0' and iVID_STD(3 downto 0)=x"9") else
                       conv_std_logic_vector(48000/60,11) when (iVID_STD(4)='0' and iVID_STD(3 downto 0)=x"A") else
                       conv_std_logic_vector(48000/60,11) when (iVID_STD(4)='0' and iVID_STD(3 downto 0)=x"B") else
                       conv_std_logic_vector(48000/50,11) when (iVID_STD(4)='1' and iVID_STD(3 downto 0)=x"5") else
                       conv_std_logic_vector(48000/60,11) when (iVID_STD(4)='1' and iVID_STD(3 downto 0)=x"6") else
                       conv_std_logic_vector(48000/60,11) when (iVID_STD(4)='1' and iVID_STD(3 downto 0)=x"7") else
                       (others=>'0');
    
    -- audio waveform
    process(iAUD_CLK48M)
    begin
        if (iAUD_CLK48M'event and iAUD_CLK48M='1') then
            if (aud_valid_out='1' and aud_chan_out="0000") then
                aud_data_ch0    <= aud_data_out;
            end if;
            if (aud_valid_out='1' and aud_chan_out="1000") then
                aud_data_ch4    <= aud_data_out;
            end if;
        end if;
    end process;
   
    
end RTL;





