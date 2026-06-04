--*******************************************************************************************************************
--  Description:
--  axi stream audio data format,iRX_AUD_tdata:
--  31    30    29    28  |    27-4      |       3-0
--  P     C     U     V   | audio_sample |  preamble code
-- preamble code:0001 ->subframe1/start of audio block
--               0010 ->subframe1
--               0011 ->subframe2
--
--  audio bus data format,oAUD_DATA:
--  27    26    25    24  |    23-0      
--  C     U     V     Z   | audio_sample 
--
-- channel map
--axi stream£º iRX_AUD_tid     0, 1, 2, 3, 4, 5, 6, 7
--             iRX_AUD_tdata   L1,R1,L2,R2,L3,R3,L4,R4
--audio bus:  oAUD_CH          0, 1, 2, 3, ....8, 9, 10,11,....
--            oAUD_DATA        L1,L2,L3,L4,....R1,R2,R3,R4,....
--      
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/09/15  LIGX          First draft
--  1.2     2018/03/22  ligx        Add 48K audio regenerate from tmds clock
--  1.3     2018/04/11  ligx        Audio ok
--  1.4     2018/04/28  ligx        update aud_ch_reorder port
--  1.5     2018/06/05  ligx        set high 8 channels mute
--                                  fixed audio channel error
--	1.6		2018/06/19	ligx		Add oAUD_ERR port
--  1.7     2018/10/31  ZK          Add iAUD_RST for aud_ch_reorder (not useful for Rx mode)
--*******************************************************************************************************************

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

library work;
use work.smpte_4k_pkg.all;
use work.smpte_pkg_conv.all;
-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

entity rx_axis_to_audio is
    port(
         iTMDS_CLK          : in    std_logic;
         iAUD_CLK           : in    std_logic;  --aud_clk 150M   
         iAUD_RST           : in    std_logic; 
         
         iRX_VID_STD        : in    std_logic_vector(8 downto 0);
             
         --rx audio axi bus
         iRX_AUD_tdata      : in   std_logic_vector(31 downto 0);
         iRX_AUD_tid        : in   std_logic_vector(2 downto 0);         
         iRX_AUD_tvalid     : in   std_logic;
         oRX_AUD_tready     : out  std_logic;
         
         oAUD_ERR           : out   std_logic;
         oAUD_VALID         : out   std_logic;
         oAUD_CH            : out   std_logic_vector(3 downto 0);  --0-3 left channel; 8-11 right
         oAUD_DATA          : out   std_logic_vector(27 downto 0);
             
         oDEBUG              : out   std_logic_vector(7 downto 0)                  
    );
end rx_axis_to_audio;

architecture Behavioral of rx_axis_to_audio is    
    
    signal  rx_aud_start    : std_logic;
    signal  rx_aud_valid    : std_logic;
    signal  rx_aud_valid_in : std_logic;
    signal  rx_aud_ch_in    : std_logic_vector(3 downto 0);         
    signal  rx_aud_data_in  : std_logic_vector(23 downto 0); 
    signal  rx_aud_cuvz_in  : std_logic_vector(3 downto 0);    
    signal  rx_aud_zbit_in  : std_logic;
    
    signal  aud_ch          : std_logic_vector(3 downto 0);
    signal  aud_data        : std_logic_vector(23 downto 0);
    signal  aud_cuvz        : std_logic_vector(3 downto 0);
    signal  aud_valid       : std_logic; 
        
    signal  aud_ch_out      : std_logic_vector(3 downto 0);
    signal  aud_data_out    : std_logic_vector(23 downto 0);
    signal  aud_cuvz_out    : std_logic_vector(3 downto 0);
    signal  aud_valid_out   : std_logic; 
    
    signal  aud_out_state   : std_logic_vector(1 downto 0);
    signal  aud_chan_cnt    : std_logic_vector(2 downto 0);
    signal  aud_clk_cnt     : std_logic_vector(5 downto 0);
    
    signal aud_err          : std_logic;
    signal aud_err_d1       : std_logic;
    signal aud_no_sig_cnt   : std_logic_vector(15 downto 0);     
    
    signal  fifo_err        : std_logic;
    signal  fifo_rst        : std_logic;
    signal fifo_ren_i       : std_logic;
    signal fifo_wen_i       : std_logic;
    signal fifo_ren         : std_logic;
    signal fifo_wen         : std_logic;
    signal fifo_empty       : std_logic;
    signal fifo_alempty     : std_logic;
    signal fifo_full        : std_logic;
    signal fifo_alfull      : std_logic;
    signal fifo_rdata       : std_logic_vector(31 downto 0);
    signal fifo_wdata       : std_logic_vector(31 downto 0); 
    
    signal vid_rate_6G      : std_logic;
    signal vid_rate_12G     : std_logic; 
    signal vid_rx_std       : std_logic_vector(7 downto 0);
    
    signal lrclk_48khz      : std_logic;
    signal lrclk_48khz_d1   : std_logic;
    signal lrclk_48khz_d2   : std_logic;
    signal lrclk_48khz_up   : std_logic;
    signal lrclk_48khz_dn   : std_logic;
    signal tmds_clk_en      : std_logic; 
    signal tmds_clk_cnt     : std_logic_vector(1 downto 0); 
    
--    signal aud_in_cnt       : std_logic_vector(23 downto 0);
--    signal lrclk_48k_cnt    : std_logic_vector(23 downto 0);
    
    attribute mark_debug    : string;
--    attribute mark_debug of iRX_AUD_tdata         : signal is "true";
--    attribute mark_debug of iRX_AUD_tid         : signal is "true";
--    attribute mark_debug of iRX_AUD_tvalid         : signal is "true";
--    attribute mark_debug of oRX_AUD_tready         : signal is "true";
--    attribute mark_debug of lrclk_48khz         : signal is "true";
--    attribute mark_debug of rx_aud_start        : signal is "true";
--    attribute mark_debug of fifo_ren         : signal is "true";
   
--    attribute mark_debug of fifo_ren_i         : signal is "true";
--    attribute mark_debug of fifo_wen_i         : signal is "true";
--    attribute mark_debug of fifo_empty         : signal is "true";
--    attribute mark_debug of fifo_alempty         : signal is "true";
--    attribute mark_debug of fifo_full         : signal is "true";
--    attribute mark_debug of fifo_alfull         : signal is "true";
--    attribute mark_debug of fifo_rdata         : signal is "true";
--    attribute mark_debug of fifo_wen         : signal is "true";
--    attribute mark_debug of fifo_wdata         : signal is "true";
--    attribute mark_debug of fifo_wr_cnt         : signal is "true";
--    attribute mark_debug of fifo_rd_cnt         : signal is "true";
--    attribute mark_debug of lrclk_48k_cnt         : signal is "true";
--    attribute mark_debug of aud_in_cnt           : signal is "true";
--    attribute mark_debug of aud_err         : signal is "true";
--    attribute mark_debug of aud_clk_cnt         : signal is "true";
--    attribute mark_debug of aud_chan_cnt         : signal is "true";
--    attribute mark_debug of fifo_rst         : signal is "true";
--    attribute mark_debug of rx_aud_ch_in         : signal is "true";
--    attribute mark_debug of rx_aud_valid_in         : signal is "true";
--    attribute mark_debug of rx_aud_data_in         : signal is "true";
--    attribute mark_debug of aud_out_state           : signal is "true";
--    attribute mark_debug of aud_valid_out         : signal is "true";
--    attribute mark_debug of aud_ch_out         : signal is "true";
--    attribute mark_debug of aud_data_out         : signal is "true";
    
begin
    oRX_AUD_tready  <= '1';  
    
    vid_rate_6G     <= vidStd_is_rate_6Gb(iRX_VID_STD);  -- only 6G tmds clock rate is 297m
    --vid_rate_12G    <= vidStd_is_rate_12Gb(iRX_VID_STD);  -- only 6G tmds clock rate is 297m
    
    vid_rx_std      <= std_conv_4k_to_3g('0' & iRX_VID_STD(7 downto 0));
    
    -----------------------------reorder output channel-------------------------------
    rx_aud_zbit_in      <= '1' when iRX_AUD_tdata(3 downto 0) = "0001" else '0';    --decode start of audio block      
    
    --generate start flag of subframe,make sure a whole subframe write into fifo
    process(iAUD_CLK)
    begin
        if(iAUD_CLK'event and iAUD_CLK = '1') then
            if(fifo_rst = '1') then
                rx_aud_start    <= '0';
            elsif(iRX_AUD_tvalid = '1' and iRX_AUD_tid = "000") then
                rx_aud_start    <= '1';
            end if;
        end if;
    end process; 
        
    --latch audio input       
    process(iAUD_CLK)
    begin
       if(iAUD_CLK'event and iAUD_CLK = '1') then
           rx_aud_valid         <= iRX_AUD_tvalid;
           rx_aud_ch_in         <= iRX_AUD_tid(2) & '0' &  iRX_AUD_tid(1 downto 0);  --0,1,2,3,8,9,10,11
           rx_aud_data_in       <= iRX_AUD_tdata(27 downto 4);
           rx_aud_cuvz_in       <= iRX_AUD_tdata(30 downto 28) & rx_aud_zbit_in;                  
       end if;
    end process;
    rx_aud_valid_in <= rx_aud_valid and rx_aud_start;   
    
    --------------------------------------------------
    -- audio channel remap
    -- in:  L1,R1,L2,R2,L3,R3,L4,R4
    -- out: L1,L2,L3,L4,....R1,R2,R3,R4,....
    --------------------------------------------------
    aud_ch_reorder_inst : entity work.aud_ch_reorder
    generic map(
        gCH_NUM     => 4,
        gDIR        => '0'        
        )
    port map(            
        iCLK_IN             =>  iAUD_CLK,                      -- Audio Clock
        iRST                =>  '0',
        
        iAUD_VALID_IN       =>  rx_aud_valid_in,
        iAUD_CHAN_IN        =>  rx_aud_ch_in,
        iAUD_DATA_IN        =>  rx_aud_data_in,
        iAUD_CUVZ_IN        =>  rx_aud_cuvz_in,
        
        oAUD_VALID_OUT      =>  aud_valid,
        oAUD_CHAN_OUT       =>  aud_ch, 
        oAUD_DATA_OUT       =>  aud_data,
        oAUD_CUVZ_OUT       =>  aud_cuvz        
    ); 
    
    process(iAUD_CLK)
    begin
        if(iAUD_CLK'event and iAUD_CLK = '1') then
            fifo_wen_i  <= aud_valid;
            fifo_wdata  <= aud_ch & aud_cuvz & aud_data;
--            fifo_wen_i  <= rx_aud_valid_in;
--            fifo_wdata  <= rx_aud_ch_in & rx_aud_cuvz_in & rx_aud_data_in;
        end if;
    end process;    
    
    --------------------------------------------------
    -- 48Khz regenerate from hdmi rx tmds clock
    --------------------------------------------------
    process(iTMDS_CLK)
    begin
        if(iTMDS_CLK'event and iTMDS_CLK = '1') then
            if(vid_rate_6G = '1') then          --tmds clock is 297M
                tmds_clk_cnt <= tmds_clk_cnt + '1'; 
            else
                tmds_clk_cnt <= "00";
            end if;
        end if;
    end process;    
    tmds_clk_en <= '1' when tmds_clk_cnt = "00" else '0';--divide into 74.25m
    
    -- Audio 48KHz Generation
    audio_48k_gen_inst: entity work.audio_48k_gen    
    port map(
        iVID_CLK    => iTMDS_CLK,
        iVID_CLK_EN => tmds_clk_en,   
        iVID_STD    => vid_rx_std,
        oCLK_48K    => lrclk_48khz,
        oCLK_48K_EN => open                         -- one iVID_CLK high
    );
    
    --------------------------------------------------
    -- audio output timing
    -------------------------------------------------- 
    process(iAUD_CLK)
    begin
        if(iAUD_CLK'event and iAUD_CLK = '1') then
            lrclk_48khz_d1  <= lrclk_48khz;
            lrclk_48khz_d2  <= lrclk_48khz_d1;
            lrclk_48khz_up  <= not lrclk_48khz_d2 and lrclk_48khz_d1;
            lrclk_48khz_dn  <= lrclk_48khz_d2 and not lrclk_48khz_d1;
            
            if(lrclk_48khz_up = '1' or lrclk_48khz_dn = '1' or aud_out_state = "00") then
                aud_clk_cnt <= (others=>'0');
            elsif (aud_clk_cnt /= "111111") or (aud_chan_cnt /= "111") then
                aud_clk_cnt <= aud_clk_cnt + '1';
            end if;
            
            if(lrclk_48khz_up = '1' or lrclk_48khz_dn = '1' or aud_out_state = "00") then
                aud_chan_cnt    <= (others=>'0');
            else
                if(aud_clk_cnt = "111111") and (aud_chan_cnt /= "111") then
                    aud_chan_cnt    <= aud_chan_cnt + '1'; 
                end if;     
            end if;    
        end if;
    end process;
    
    --detect 
    aud_err <= '1' when aud_no_sig_cnt = x"ffff" else '0';    
    process(iAUD_CLK)
    begin
        if(iAUD_CLK'event and iAUD_CLK = '1') then
            oAUD_ERR  <= aud_err;
            
            if(fifo_empty = '0') then
                aud_no_sig_cnt  <= (others=>'0');
            elsif(aud_no_sig_cnt /= x"ffff") then 
                aud_no_sig_cnt  <= aud_no_sig_cnt + '1';
            end if;
        end if;
    end process;        
    
    process(iAUD_CLK)
    begin
        if(iAUD_CLK'event and iAUD_CLK = '1') then
            if(fifo_rst = '1' or aud_err = '1') then
                 aud_out_state  <= "00";
                 fifo_ren_i     <= '0';
            else         
                case aud_out_state is
                when "00" =>
                    fifo_ren_i  <= '0';
                    if(fifo_alempty = '0') and (lrclk_48khz_up = '1') then
                        aud_out_state   <= "01";
                    end if;            
                when "01" =>
                    if(fifo_empty = '1') then
                        aud_out_state   <= "00";
                        fifo_ren_i      <= '0';
                    else                    
                        if (aud_clk_cnt = "111100") then  
                            fifo_ren_i      <= not aud_chan_cnt(2);  
                        else
                            fifo_ren_i      <= '0';
                        end if;
                                             
                        if (aud_clk_cnt = "111110") then                                                          
                            aud_valid_out   <= '1';
                            if(aud_chan_cnt(2) = '0') then
                                aud_data_out    <= fifo_rdata(23 downto 0);
                            else
                                aud_data_out    <= (others=>'0');
                            end if;
                            aud_ch_out      <= fifo_rdata(31 downto 28);
                            aud_cuvz_out    <= fifo_rdata(27 downto 24);                            
                        else                            
                            aud_valid_out   <= '0';
                        end if;  
                    end if;                  
                when others =>
                end case;
            end if;            
        end if;
    end process;    
    
    oAUD_VALID      <= aud_valid_out;
    oAUD_CH         <= aud_ch_out;  --
    oAUD_DATA       <= aud_cuvz_out & aud_data_out;
    
    ---------------------------------------------------------------------------------------------
    -- audio data fifo for smooth audio in rate;
    -- write/read clocks are 150M re-sample clock.
    -- write average rate lock to hdmi source audio smaple rate, but audio stream is not smooth.
    -- read rate is regenerate 48K ,locked to hdmi rx tmds clock.audio data rate is smooth.
    ---------------------------------------------------------------------------------------------   
    fifo_wen    <= fifo_wen_i and (not fifo_full);
    fifo_ren    <= fifo_ren_i and (not fifo_empty);
    
    fifo_err    <= (fifo_full and fifo_wen_i) or (fifo_empty and fifo_ren_i);
    fifo_rst    <= iAUD_RST or fifo_err;    
    axi_awbuf_inst: entity work.sync_fifo_top
    generic map(
        RAM_TYPE            => "distributed",
        --RAM_TYPE            => "block",
        FIFO_DEPTH_LOG2     => 9,       -- fifo_depth = (2**FIFO_DEPTH_LOG2) = 512
        FIFO_WIDTH          => 32,      
        ALMOST_FULL_OFFSET  => 64,       -- offset to full status
        ALMOST_EMPTY_OFFSET => 128        -- offset to empty status
    )
    port map(
        iRST            => fifo_rst,   -- reset, active high
        iCLK            => iAUD_CLK,
               
        iWR_EN          => fifo_wen,    
        iWR_DIN         => fifo_wdata,
 
        iRD_EN          => fifo_ren,   
        oRD_DOUT        => fifo_rdata,
        
        oFULL           => fifo_full,
        oALMOST_FULL    => fifo_alfull,
        oEMPTY          => fifo_empty,
        oALMOST_EMPTY   => fifo_alempty
    );
    
end Behavioral;
