-----------------------------------------------------------------------------------------
--Description:
-- input£º iAUD_CHAN_IN   0, 1, 2, 3, 4, 5, 6, 7,...
--         iAUD_DATA_IN   L1,R1,L2,R2,L3,R3,L4,R4,...
-- output£ºoAUD_CHAN_OUT  0, 1, 2, 3,... ,8, 9, 10,11
--         oAUD_DATA_OUT  L1,L2,L3,L4,...,R1,R2,R3,R4,...
--
-- Rev  Author          Date            Changes
-- ---- -------------- ---------- ---------------------------------------------------
-- 1.1  Kelvin.Z        2011/11/23      initial version
--1.2   ligx            2017/10/10      reorder output audio channel
--1.3	ligx			2018/04/11		remap memory read address
--1.4   ligx            2018/04/28      Add generic gDIR
--1.5   ZK              2018/10/31      Always generate channel ID in sequential order for TX mode
--1.6   ZK              2018/10/31      Correct phase corrupted issue in TX mode
--1.7   ligx            2020/12/08      Always generate all channel ID for RX mode
--1.8   wjx             2021/01/05      debug sample audio
-----------------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

entity aud_ch_reorder is
generic(
    gCH_NUM     : integer:=4;
    gDIR        : std_logic := '1'  --RX:0; TX:1
    );
port (
        
    iCLK_IN             : in    std_logic;  -- Audio Clock
    iRST                : in    std_logic;  -- must be held until HDMI core reset is released if gDIR='1'; no function if gDIR='0'           
    
    iAUD_VALID_IN       : in    std_logic;
    iAUD_CHAN_IN        : in    std_logic_vector(gCH_NUM-1 downto 0);
    iAUD_DATA_IN        : in    std_logic_vector(23 downto 0);
    iAUD_CUVZ_IN        : in    std_logic_vector(3 downto 0);
    
    oAUD_VALID_OUT      : out   std_logic;
    oAUD_CHAN_OUT       : out   std_logic_vector(gCH_NUM-1 downto 0);
    oAUD_DATA_OUT       : out   std_logic_vector(23 downto 0);
    oAUD_CUVZ_OUT       : out   std_logic_vector(3 downto 0)
    
    );
end aud_ch_reorder;


architecture RTL of aud_ch_reorder is

------------------------------------------------------------------------------
-- signals
------------------------------------------------------------------------------
    signal cVECTOR0         : std_logic_vector(9 downto 0);
    signal cVECTOR1         : std_logic_vector(9 downto 0);
    signal lrclk            : std_logic;
    signal aud_val_in       : std_logic;
    signal aud_val_in_d1    : std_logic;
    signal aud_chan_in      : std_logic_vector(gCH_NUM-1 downto 0);
    signal aud_chan_in_d1   : std_logic_vector(gCH_NUM-1 downto 0);
    signal aud_data_in      : std_logic_vector(23 downto 0);
    signal aud_cuvz_in      : std_logic_vector(3 downto 0);
    signal aud_in_page      : std_logic_vector(1 downto 0);
    
    signal aud_in_ch_num    : std_logic_vector(3 downto 0);
    signal aud_ch_hold      : std_logic_vector(3 downto 0);
    
    signal aud_out_page_rst : std_logic;
    signal aud_out_page     : std_logic_vector(1 downto 0);
    signal aud_out_ch       : std_logic_vector(gCH_NUM-1 downto 0);
    signal aud_out_cnt      : std_logic_vector(9 downto 0);
    
    signal aud_val_out      : std_logic;
    signal aud_chan_out     : std_logic_vector(gCH_NUM-1 downto 0);
    signal aud_data_out     : std_logic_vector(23 downto 0);
    signal aud_cuvz_out     : std_logic_vector(3 downto 0);
    signal aud_out_rd_addr  : std_logic_vector(3 downto 0);
    signal aud_out_chan_re  : std_logic_vector(3 downto 0);

    signal mem_wen          : std_logic;
    signal mem_waddr        : std_logic_vector(gCH_NUM+1 downto 0);
    signal mem_din          : std_logic_vector(27 downto 0);
    signal mem_ren          : std_logic;
    signal mem_ren_d        : std_logic;
    signal mem_raddr        : std_logic_vector(gCH_NUM+1 downto 0);
    signal mem_raddr_d      : std_logic_vector(gCH_NUM+1 downto 0);
    signal mem_dout         : std_logic_vector(27 downto 0);
    
    signal reset_out        : std_logic;
    signal aud_clk_cnt      : std_logic_vector(9 downto 0);
    signal aud_channel_out  : std_logic_vector(3 downto 0);
    signal aud_valid_out    : std_logic;
    
    signal aud_val_in_dly   : std_logic;
    signal aud_chan_in_dly  : std_logic_vector(3 downto 0);
    signal aud_data_in_dly  : std_logic_vector(23 downto 0);
    signal aud_cuvz_in_dly  : std_logic_vector(3 downto 0);
    
    signal audio_fifo_ren     : std_logic;
    signal audio_fifo_rvalid  : std_logic;
    signal audio_fifo_rdata   : std_logic_vector(31 downto 0);
    
    signal audio_fifo_full    : std_logic;
    signal audio_fifo_alfull  : std_logic;     
    signal audio_fifo_empty   : std_logic; 
    signal audio_fifo_alempty : std_logic;
    signal audio_frame_start  : std_logic;
    signal state_rst_n        : std_logic;
    signal audio_frame_cnt    : std_logic_vector(15 downto 0);
--  signal audio_frame_cnt_vio: std_logic_vector(15 downto 0);
    signal audio_chan_cnt     : std_logic_vector(3 downto 0);
    signal reset_cnt          : std_logic_vector(11 downto 0);
    signal delay_cnt          : std_logic_vector(3 downto 0);
    
    signal audio_align_valid  : std_logic;
    signal audio_align_chan   : std_logic_vector(3 downto 0);
    signal audio_align_data   : std_logic_vector(23 downto 0);
    signal audio_align_cuvz   : std_logic_vector(3 downto 0);
    signal audio_channel_num  : std_logic_vector(3 downto 0);
    signal audio_channel_cnt  : std_logic_vector(3 downto 0);
    
    signal rd_fifo_state    : std_logic_vector(3 downto 0):=x"1";
    
    type tMEMORY is array (0 to 2**(gCH_NUM+2)-1) of std_logic_vector(27 downto 0);
    signal memory           : tMEMORY;
    attribute ram_style     : string;
    attribute ram_style of memory   : signal is "distributed";   
    
--  attribute mark_debug    : string;
--  attribute mark_debug of aud_val_in          : signal is "true";
--  attribute mark_debug of aud_chan_in         : signal is "true";
--  attribute mark_debug of aud_data_in         : signal is "true";
--  attribute mark_debug of aud_cuvz_in         : signal is "true";
--  
--  attribute mark_debug of aud_val_out         : signal is "true";
--  attribute mark_debug of aud_chan_out        : signal is "true";
--  attribute mark_debug of aud_data_out        : signal is "true";
--  attribute mark_debug of aud_cuvz_out        : signal is "true";
--  
--  attribute mark_debug of mem_raddr           : signal is "true"; 
--  attribute mark_debug of aud_valid_out       : signal is "true";
--  attribute mark_debug of aud_channel_out     : signal is "true";
--  attribute mark_debug of aud_in_ch_num       : signal is "true";
--  attribute mark_debug of aud_ch_hold         : signal is "true";
--  attribute mark_debug of aud_out_chan_re     : signal is "true";
--  attribute mark_debug of aud_clk_cnt         : signal is "true";
--  
--  attribute mark_debug of aud_in_page         : signal is "true";
--  attribute mark_debug of mem_wen             : signal is "true";
--  attribute mark_debug of mem_waddr           : signal is "true";
--  attribute mark_debug of mem_din             : signal is "true";
--  attribute mark_debug of aud_val_in_d1       : signal is "true";
--  attribute mark_debug of aud_chan_in_d1      : signal is "true";
--  attribute mark_debug of aud_out_page        : signal is "true";
--  attribute mark_debug of aud_out_ch          : signal is "true";
--  attribute mark_debug of mem_ren             : signal is "true";
--  attribute mark_debug of aud_out_rd_addr     : signal is "true";
--  attribute mark_debug of mem_ren_d           : signal is "true";
--  attribute mark_debug of mem_dout            : signal is "true";
--  
--  attribute mark_debug of audio_fifo_full     : signal is "true";
--  attribute mark_debug of audio_fifo_alfull   : signal is "true";
--  attribute mark_debug of audio_fifo_empty    : signal is "true";
--  attribute mark_debug of audio_fifo_alempty  : signal is "true";
--  attribute mark_debug of audio_frame_start   : signal is "true";
--  
--  attribute mark_debug of audio_align_valid   : signal is "true";
--  attribute mark_debug of audio_align_chan    : signal is "true";
--  attribute mark_debug of audio_align_data    : signal is "true";
--  attribute mark_debug of audio_align_cuvz    : signal is "true";
--  
--  attribute mark_debug of audio_frame_cnt     : signal is "true";
--  attribute mark_debug of aud_in_ch_num       : signal is "true";
--  attribute mark_debug of rd_fifo_state       : signal is "true";
--  attribute mark_debug of audio_fifo_ren      : signal is "true";
--  attribute mark_debug of audio_chan_cnt      : signal is "true";
--  attribute mark_debug of delay_cnt           : signal is "true";
--  attribute mark_debug of audio_channel_cnt   : signal is "true";
--  attribute mark_debug of audio_channel_num   : signal is "true";

begin
    
    reorder_mode_rx: if(gDIR = '0') generate
    
    audio_frame_start <= '1' when (iAUD_VALID_IN='1' and iAUD_CHAN_IN=x"0") else '0';
    
    -- detect audio channels every audio frame
    process(iCLK_IN)
    begin
        if (iCLK_IN'event and iCLK_IN='1') then
            if(audio_frame_start='1') then
                audio_channel_cnt <= x"0";
                audio_channel_num <= audio_channel_cnt;
            elsif(iAUD_VALID_IN='1') then
                audio_channel_cnt <= audio_channel_cnt + x"1";
            end if;
        end if;
    end process;
    
    audio_awbuf_inst: entity work.sync_fifo_top
    generic map(
        RAM_TYPE            => "distributed",
        FIFO_DEPTH_LOG2     => 12,       -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH          => 32,      
        ALMOST_FULL_OFFSET  => 128,       -- offset to full status
        ALMOST_EMPTY_OFFSET => 128        -- offset to empty status
    )
    port map(
        iRST            => '0',   -- reset, active high
        iCLK            => iCLK_IN,
               
        iWR_EN          => iAUD_VALID_IN,    
        iWR_DIN         => (iAUD_CHAN_IN & iAUD_DATA_IN & iAUD_CUVZ_IN),
 
        iRD_EN          => audio_fifo_ren,   
        oRD_DOUT        => audio_fifo_rdata,
        
        oFULL           => audio_fifo_full,
        oALMOST_FULL    => audio_fifo_alfull,
        oEMPTY          => audio_fifo_empty,
        oALMOST_EMPTY   => audio_fifo_alempty
    );
    
    process(iCLK_IN)
    begin
        if (iCLK_IN'event and iCLK_IN='1') then
            audio_fifo_rvalid <= audio_fifo_ren;
        end if;
    end process;
    
    process(iCLK_IN)
    begin
        if (iCLK_IN'event and iCLK_IN='1') then
            if(reset_cnt=x"FFF") then
                reset_cnt <= reset_cnt;
            else
                reset_cnt <= reset_cnt + x"001";
            end if;
        end if;
    end process;
    
    state_rst_n <= '1' when reset_cnt=x"FFF" else '0';
    
    process(iCLK_IN)
    begin
        if (iCLK_IN'event and iCLK_IN='1') then
            if (state_rst_n='0') then
                rd_fifo_state    <= x"1";
                audio_fifo_ren   <= '0';
                audio_chan_cnt   <= x"0";
                delay_cnt        <= x"0";
            else
                case rd_fifo_state is
                when x"1"        => if (audio_fifo_alfull='1') then
                                        rd_fifo_state    <= x"2";
                                        audio_fifo_ren   <= '1';
                                        audio_chan_cnt   <= x"0";
                                        delay_cnt        <= x"0";
                                    else
                                        audio_fifo_ren   <= '0';
                                        rd_fifo_state    <= x"1";
                                        audio_chan_cnt   <= x"0";
                                        delay_cnt        <= x"0";
                                    end if;
                when x"2"        => if (delay_cnt=x"1") then
                                        rd_fifo_state    <= x"3";
                                        audio_fifo_ren   <= '0';
                                        delay_cnt        <= x"0";
                                    else
                                        audio_fifo_ren   <= '0';
                                        rd_fifo_state    <= x"2";
                                        delay_cnt        <= delay_cnt + x"1";
                                    end if;
                when x"3"        => if (audio_align_valid='1' and audio_align_chan=x"0") then
                                        rd_fifo_state    <= x"4";
                                        audio_fifo_ren   <= '0';
                                    else
                                        audio_fifo_ren   <= '0';
                                        rd_fifo_state    <= x"0";
                                    end if;
                when x"4"        => if (audio_frame_cnt(1 downto 0)="11" and (audio_chan_cnt<=audio_channel_num-'1')) then
                                        rd_fifo_state    <= x"4";
                                        audio_fifo_ren   <= '1';
                                        audio_chan_cnt   <= audio_chan_cnt + x"1";
                                    elsif(audio_chan_cnt=audio_channel_num) then
                                        audio_fifo_ren   <= '0';
                                        rd_fifo_state    <= x"8";
                                    else
                                        rd_fifo_state    <= x"4";
                                        audio_fifo_ren   <= '0';
                                    end if;
                when x"8"        => if(audio_frame_cnt=x"0400") then
                                        audio_fifo_ren   <= '0';
                                        rd_fifo_state    <= x"1";
                                    else
                                        audio_fifo_ren   <= '0';
                                        rd_fifo_state    <= x"8";
                                    end if;
                when others      =>
                                    rd_fifo_state    <= x"1";
                end case;
            end if;
        end if;
    end process;

    process(iCLK_IN)
    begin
        if (iCLK_IN'event and iCLK_IN='1') then
            if(rd_fifo_state=x"8" or rd_fifo_state=x"4") then
                audio_frame_cnt <= audio_frame_cnt + x"0001";
            else
                audio_frame_cnt <= x"0000";
            end if;
        end if;
    end process;
    
    process(iCLK_IN)
    begin
        if (iCLK_IN'event and iCLK_IN='1') then
            audio_align_valid <= audio_fifo_rvalid;
            audio_align_chan  <= audio_fifo_rdata(31 downto 28);
            audio_align_data  <= audio_fifo_rdata(27 downto 4);
            audio_align_cuvz  <= audio_fifo_rdata(3 downto 0);
        end if;
    end process;
    
    ------------------------------------------------------------------------------
    --
    ------------------------------------------------------------------------------
    cVECTOR0    <= (others=>'0');
    cVECTOR1    <= (others=>'1');
    lrclk       <= iAUD_CHAN_IN(iAUD_CHAN_IN'high);
    -- latch in data
    process(iCLK_IN)
    begin
        if (iCLK_IN'event and iCLK_IN='1') then
        
            aud_val_in      <= audio_align_valid;
            aud_chan_in     <= audio_align_chan;
            aud_data_in     <= audio_align_data;
            aud_cuvz_in     <= audio_align_cuvz;
            
            if (audio_align_valid='1' and audio_align_chan=cVECTOR0(gCH_NUM-1 downto 0)) then
                aud_in_page     <= aud_in_page + '1';
                aud_in_ch_num   <= (others=>'0');
                aud_ch_hold     <= aud_in_ch_num;
            end if; 
            
            mem_wen <= aud_val_in;
            if (aud_val_in = '1') then
                aud_in_ch_num   <= aud_in_ch_num + '1';
                mem_waddr       <= aud_in_page & aud_chan_in;
                mem_din         <= aud_cuvz_in & aud_data_in;            
            end if;
            
            aud_val_in_d1   <= aud_val_in;
            aud_chan_in_d1  <= aud_chan_in; 
        end if;
    end process; 

    -- re-generate audio channel sync with axi audio in timing
    process(iCLK_IN)  --150M clock
    begin
        if (iCLK_IN'event and iCLK_IN='1') then   
            if (aud_val_in='1' and aud_chan_in = "0000") then   -- the first channel audio data in one sample valid
                aud_clk_cnt <= (others=>'0');                    -- reset 48K generated clock counter
            elsif(aud_clk_cnt /= "1111111111") then            -- count up to 1024
                aud_clk_cnt <= aud_clk_cnt + '1';
            end if;
        end if;
    end process;
    
    aud_channel_out <= aud_clk_cnt(9 downto 6);
    aud_valid_out   <= '1' when (aud_channel_out(2)='0' and aud_clk_cnt(5 downto 0)="011111") else '0';
    
    process(iCLK_IN)
    begin
        if (iCLK_IN'event and iCLK_IN='1') then            
            if (aud_valid_out = '1') then
                if (aud_channel_out=cVECTOR0(gCH_NUM-1 downto 0)) then
                    aud_out_page<= aud_in_page - "10";
                end if;
                aud_out_ch      <= aud_channel_out; 
                mem_ren         <= '1';
                case(aud_channel_out) is
                when "0000" =>  aud_out_rd_addr  <= "0000";
                when "0001" =>  aud_out_rd_addr  <= "0010";
                when "0010" =>  aud_out_rd_addr  <= "1000";
                when "0011" =>  aud_out_rd_addr  <= "1010";
                when "1000" =>  aud_out_rd_addr  <= "0001";
                when "1001" =>  aud_out_rd_addr  <= "0011";
                when "1010" =>  aud_out_rd_addr  <= "1001";
                when "1011" =>  aud_out_rd_addr  <= "1011";
                when others =>
                end case;
            else
                mem_ren         <= '0';                          
            end if;                     
        end if;
    end process;

    mem_raddr   <= aud_out_page & aud_out_rd_addr;
    
    aud_out_chan_re <= aud_out_rd_addr(2)&aud_out_rd_addr(3)&aud_out_rd_addr(1 downto 0) ;
    -- latch out
    process(iCLK_IN)
    begin
        if (iCLK_IN'event and iCLK_IN='1') then
            mem_ren_d   <= mem_ren;
            
            aud_val_out <= mem_ren_d;
            aud_chan_out<= aud_out_ch;
            if(aud_out_chan_re < aud_ch_hold) then
                aud_data_out<= mem_dout(23 downto 0);
            else
                aud_data_out<= (others=>'0');
            end if;
            aud_cuvz_out<= mem_dout(27 downto 24);            
        end if;
    end process;
    
    oAUD_VALID_OUT  <= aud_val_out;
    oAUD_CHAN_OUT   <= aud_chan_out;
    oAUD_DATA_OUT   <= aud_data_out;
    oAUD_CUVZ_OUT   <= aud_cuvz_out;
    
    -- memory
    process(iCLK_IN)
    begin
        if (iCLK_IN'event and iCLK_IN='1') then
            if (mem_wen='1') then
                memory(conv_integer(mem_waddr)) <= mem_din;
            end if;
            
            if (mem_ren='1') then
                mem_dout    <= memory(conv_integer(mem_raddr));
            end if;
        end if;
    end process;
    
    end generate reorder_mode_rx;
    
--========================================================================
    
    reorder_mode_tx: if(gDIR = '1') generate
    
    cVECTOR0    <= (others=>'0');
    cVECTOR1    <= (others=>'1');
    lrclk       <= iAUD_CHAN_IN(iAUD_CHAN_IN'high);
    -- latch in data
    process(iCLK_IN)
    begin
        if (iCLK_IN'event and iCLK_IN='1') then            
            aud_val_in      <= iAUD_VALID_IN;
            aud_chan_in     <= iAUD_CHAN_IN;
            aud_data_in     <= iAUD_DATA_IN;
            aud_cuvz_in     <= iAUD_CUVZ_IN;
            if (iAUD_VALID_IN='1' and iAUD_CHAN_IN=cVECTOR0(gCH_NUM-1 downto 0)) then
                aud_in_page <= aud_in_page + '1';
            end if; 
            
            mem_wen <= aud_val_in;
            if (aud_val_in = '1') then
                mem_waddr   <= aud_in_page & aud_chan_in;
                mem_din     <= aud_cuvz_in & aud_data_in;            
            end if;
            
            aud_val_in_d1   <= aud_val_in;
            aud_chan_in_d1  <= aud_chan_in; 
        end if;
    end process; 

    
    
    -- Generate output channel id in sequential order regardless of the order of upstream channel id.
    -- Only suitable for iCLK_IN is 49.152MHz and audio sample is 48KHz.
    -- In RB8 design, the upstream channel id may be not sequential when buffer is re-enabled (refer to proc_out_strg2aud.vhd). When this occurs,
    --      the HDMI core may receive non-sequential channel id and leads to audio channel mapping shifted if no reset is asserted.
    --      However, in this situation, the reset is not expected because this would lead audio comes out somehow late.
    -- Note: the iRST should be held until iTX_AUDIO_AXIS_RSTN of HDMI_SS_wrapper module is inactive.
    
    process(iCLK_IN)
    begin
        if (iCLK_IN'event and iCLK_IN='1') then 
            if (iRST='1') then
                reset_out   <= '1';
            elsif (iAUD_VALID_IN='1' and iAUD_CHAN_IN=cVECTOR0(gCH_NUM-1 downto 0)) then
                reset_out   <= '0';
            end if;
        end if;
    end process;
    
    process(iCLK_IN)
    begin
        if (iCLK_IN'event and iCLK_IN='1') then   
            if (reset_out='1') then
                aud_clk_cnt <= (others=>'0');
            else
                aud_clk_cnt <= aud_clk_cnt + '1';
            end if;
        end if;
    end process;
    aud_channel_out <= aud_clk_cnt(9 downto 6);
    aud_valid_out   <= '1' when (aud_channel_out(2)='0' and aud_clk_cnt(5 downto 0)="011111") else '0';
    
    process(iCLK_IN)
    begin
        if (iCLK_IN'event and iCLK_IN='1') then         
            if (aud_valid_out = '1') then
                if (aud_channel_out=cVECTOR0(gCH_NUM-1 downto 0)) then
                    if (aud_out_page="00" and (aud_in_page="00" or aud_in_page="11")) then
                        aud_out_page    <= "10";
                        aud_out_page_rst<= '1'; -- this signal is only used for debug
                    else
                        aud_out_page    <= aud_out_page + '1';
                    end if;
                else
                    aud_out_page_rst    <= '0';
                end if;
                aud_out_ch      <= aud_channel_out; 
                mem_ren         <= '1';
                case(aud_channel_out) is
                when "0000" =>  aud_out_rd_addr  <= "0000";
                when "0001" =>  aud_out_rd_addr  <= "1000";
                when "0010" =>  aud_out_rd_addr  <= "0001";
                when "0011" =>  aud_out_rd_addr  <= "1001";
                when "1000" =>  aud_out_rd_addr  <= "0010";
                when "1001" =>  aud_out_rd_addr  <= "1010";
                when "1010" =>  aud_out_rd_addr  <= "0011";
                when "1011" =>  aud_out_rd_addr  <= "1011";
                when others =>
                end case;
            else
                mem_ren         <= '0';                          
            end if;                     
        end if;
    end process;
    
    mem_raddr   <= aud_out_page & aud_out_rd_addr;
    
    -- latch out
    process(iCLK_IN)
    begin
        if (iCLK_IN'event and iCLK_IN='1') then
            mem_ren_d   <= mem_ren;
            
            aud_val_out <= mem_ren_d;
            aud_chan_out<= aud_out_ch;
            aud_data_out<= mem_dout(23 downto 0);
            aud_cuvz_out<= mem_dout(27 downto 24);            
        end if;
    end process;
    
    oAUD_VALID_OUT  <= aud_val_out;
    oAUD_CHAN_OUT   <= aud_chan_out;
    oAUD_DATA_OUT   <= aud_data_out;
    oAUD_CUVZ_OUT   <= aud_cuvz_out;
    
    -- memory
    process(iCLK_IN)
    begin
        if (iCLK_IN'event and iCLK_IN='1') then
            if (mem_wen='1') then
                memory(conv_integer(mem_waddr)) <= mem_din;
            end if;
            
            if (mem_ren='1') then
                mem_dout    <= memory(conv_integer(mem_raddr));
            end if;
        end if;
    end process;
    
    end generate reorder_mode_tx;
    
end RTL;
