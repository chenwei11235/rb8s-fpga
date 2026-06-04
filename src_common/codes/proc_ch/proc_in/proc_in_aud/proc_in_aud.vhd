--*******************************************************************************************************************
-- Description:
-- output timing of embeded audio and discrete audio should be aligned with lrclk_48khz,
-- and both should be kept consistent
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/02/22  ZK          Initial version 
--  1.2     2018/03/01  ligx        Add audio_proc_in_router module 
--  l.3     2018/03/06  ligx        re-design module struction
--  1.4     2018/03/19  ligx        Modify the audio routing assignments
--  1.5     2018/03/20  ZK          Connect sdi_aud_pres
--  1.6     2018/03/21  ZK          Correct the aud_ch_src_sel mapping
--	1.7		2018/04/12	ligx		Add hdmi1.3 ports
--									remove debug code
--									Add lrclk_48khz routing from hdmi1.3 and hdmi2.0
--  1.8     2018/08/20  ligx        Add discrete_audio_proc
--  1.9     2018/08/31  ligx        Add iAES_RX_PRES port
--  1.10    2019/01/15  ZK          Distribute standard 48KHz clock to lrclk_48khz when video is lost
--  1.11    2019/08/07  ZK          Support ST2110
--  1.12    2019/08/13  ZK          Support adjust video/audio delay 
--  1.13 	2019/10/08	WYK			hi3531d video and audio sync
--  1.14 	2019/10/08	WYK			Add the signal iIPG_FLAG
--  1.15    201910/30   ligx        Force set aud_present to '0' when current channel selected audio mute
--  1.16    2019/11/07  ligx        Removed port iIPG_FLAG and iHI3531_AO_LRCLK_VO_DOMAIN
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.array_data_pkg.all;
use work.smpte_4k_pkg.all;
use work.smpte_pkg_conv.all;
use work.audio_proc_pkg.all;
entity proc_in_aud is
generic(
    gAUD_DMX_EN         : std_logic:='1';
    gAUD_SRC_EN         : std_logic:='1'
    );
port (
    -- General    
    iSYS_RESET          : in    std_logic;
    iCLK_48KHz          : in    std_logic;
    -- Video Inputs
    iVID_CLK            : in    std_logic;
    iVID_CE             : in    std_logic;                       -- 27M/74M/148M
    iVID_DATA           : in    std_logic_vector(19 downto 0);  -- 10b for SD; 20b for HD/3G; 80b for 4K
    iVID_PRES           : in    std_logic;
    iVID_STD            : in    std_logic_vector(8 downto 0);
    
    iST2110_AUD_EN      : in    std_logic;
    iST2110_AUD_VALID   : in    std_logic;
    iST2110_AUD_CHAN    : in    std_logic_vector(3 downto 0);
    iST2110_AUD_DATA    : in    std_logic_vector(23 downto 0);
    iST2110_AUD_PRES    : in    std_logic;
    iST2110_AUD_ADJ     : in    std_logic_vector(7 downto 0);
    
    iHDMI20_AUD_VALID   : in    std_logic;
    iHDMI20_AUD_CHAN    : in    std_logic_vector(3 downto 0);
    iHDMI20_AUD_DATA    : in    std_logic_vector(27 downto 0);
    iHDMI20_AUD_PRES    : in    std_logic_vector(3 downto 0);
    
    -- HDMI1.3 RX AUDIO    
    iHDMI13_AUD_VALID   : in    std_logic;
    iHDMI13_AUD_CHAN    : in    std_logic_vector(3 downto 0);
    iHDMI13_AUD_DATA    : in    std_logic_vector(27 downto 0);
    iHDMI13_AUD_PRES    : in    std_logic_vector(3 downto 0);
    
    -- Discrete Audio;parallel data
    iAUD_LRCLK          : in    std_logic;      --i2s lrclk;aes and analog audio are both synchronized with this clock
    iAES_RX_DATA        : in    tD28_x16;        --parallel audio data; cuvz & audio data(24bits)
    iAES_RX_PRES        : in    std_logic_vector(7 downto 0);   --audio pair
    iANA_RX_DATA        : in    tD28_x16;        --parallel audio data; cuvz & audio data(24bits) ;L0R0L1R1...L7R7
    -- SRC BYPASS
    iAES_SRC_BYPASS     : in    std_logic_vector(7 downto 0);          --audio pair 1: src bypass; 0:src available  
    iANA_SRC_BYPASS     : in    std_logic_vector(7 downto 0);          --audio pair 1: src bypass; 0:src available     
            
        
    -- Audio TSG
    iAUD_TSG_MODE       : in    std_logic_vector(1 downto 0);   -- "00": mute; "01": test counter; "10": 1KHz tone out
    
    --Audio Proc Control register
    iAUD_PROC_IN_CTRL   : in    tAUDIO_PROC_IN_CTRL;
    
    -- 48KHz LR Clock
    oLRCLK_48KHZ        : out   std_logic; 
     
    -- Audio Bus & Status
    oPROC_AUD_VALID     : out   std_logic;
    oPROC_AUD_CHAN      : out   std_logic_vector(3 downto 0);
    oPROC_AUD_DATA      : out   std_logic_vector(23 downto 0);
    oPROC_AUD_CUVZ      : out   std_logic_vector(3 downto 0);
    oPROC_AUD_PRES      : out   std_logic_vector(15 downto 0);
    oPROC_AUD_ADJ       : out   std_logic_vector(7 downto 0)
);
end proc_in_aud;

architecture rtl of proc_in_aud is
    
    ---------------   sdi demux    -------------
    signal dmx_aud_valid    : std_logic;
    signal dmx_aud_chan     : std_logic_vector(3 downto 0);
    signal dmx_aud_data     : std_logic_vector(23 downto 0);
    signal dmx_aud_cuvz     : std_logic_vector(3 downto 0);
    signal dmx_aud_pres     : std_logic_vector(15 downto 0);
    
    --------------- sdi -------------
    signal sdi_aud_valid   : std_logic;
    signal sdi_aud_chan    : std_logic_vector(3 downto 0);
    signal sdi_aud_data    : std_logic_vector(23 downto 0);
    signal sdi_aud_cuvz    : std_logic_vector(3 downto 0);
    signal sdi_aud_pres    : std_logic_vector(15 downto 0);
    
    --------------- hdmi1.3 -------------
    signal lrclk_48khz_ao   : std_logic;
    signal hdmi_aud_valid   : std_logic;
    signal hdmi_aud_chan    : std_logic_vector(3 downto 0);
    signal hdmi_aud_data    : std_logic_vector(23 downto 0);
    signal hdmi_aud_cuvz    : std_logic_vector(3 downto 0);
    signal hdmi_aud_pres    : std_logic_vector(3 downto 0);
    
    --------------- hdmi2.0 -------------    
    signal hdmi20_aud_valid : std_logic;
    signal hdmi20_aud_chan  : std_logic_vector(3 downto 0);
    signal hdmi20_aud_data  : std_logic_vector(23 downto 0);
    signal hdmi20_aud_cuvz  : std_logic_vector(3 downto 0);
    signal hdmi20_aud_pres  : std_logic_vector(3 downto 0);
    
    signal emb_aud_src_sel  : std_logic_vector(2 downto 0);   
    signal emb_aud_valid    : std_logic;
    signal emb_aud_chan     : std_logic_vector(3 downto 0);
    signal emb_aud_data     : std_logic_vector(27 downto 0);
    signal emb_aud_pres     : std_logic_vector(15 downto 0);
    
     --discrete audio
    signal aes_aud_valid    : std_logic;
    signal aes_aud_chan     : std_logic_vector(3 downto 0);
    signal aes_aud_data     : std_logic_vector(27 downto 0);
    signal aes_aud_pres     : std_logic_vector(15 downto 0);
    
    signal ana_aud_valid    : std_logic;
    signal ana_aud_chan     : std_logic_vector(3 downto 0);
    signal ana_aud_data     : std_logic_vector(27 downto 0);
    signal ana_aud_pres     : std_logic_vector(15 downto 0);

    signal aud_ch_src_sel   : tD7_x16;    
    
    signal lrclk_48khz      : std_logic;
    signal lrclk_48khz_gen  : std_logic;
    signal lrclk_48khz_fr   : std_logic;
    signal lrclk_d1         : std_logic;
    signal lrclk_d2         : std_logic;
    signal lrclk_d3         : std_logic;
    signal lrclk_d4         : std_logic;
    signal lrclk_dn         : std_logic;
    signal lrclk_up         : std_logic;
    signal interval_cnt     : std_logic_vector(2 downto 0);    
    
    signal aud_in_grp       : tD28_x8;
    
    signal aud_merged_data  : std_logic_vector(27 downto 0); 
    signal aud_merged_chan  : std_logic_vector(6 downto 0);   
    signal aud_merged_valid : std_logic;   
    signal aud_merged_pres  : std_logic_vector(127 downto 0);    
    
    signal aud_valid_out    : std_logic;
    signal aud_chan_out     : std_logic_vector(3 downto 0);
    signal aud_data_out     : std_logic_vector(27 downto 0);
    signal aud_pres_out     : std_logic_vector(15 downto 0);       
   
    signal aud_data_tsg     : std_logic_vector(23 downto 0);      
    
    attribute mark_debug    : string;
--    attribute mark_debug of lrclk_48khz         : signal is "true";
--    attribute mark_debug of interval_cnt        : signal is "true";
--    attribute mark_debug of dmx_aud_valid       : signal is "true";
--    attribute mark_debug of dmx_aud_chan        : signal is "true";
--    attribute mark_debug of dmx_aud_data        : signal is "true";
--    attribute mark_debug of emb_aud_valid       : signal is "true";
--    attribute mark_debug of emb_aud_chan        : signal is "true";
--    attribute mark_debug of emb_aud_data        : signal is "true";
--    attribute mark_debug of aud_merged_valid    : signal is "true";
--    attribute mark_debug of aud_merged_chan     : signal is "true";
--    attribute mark_debug of aud_merged_data     : signal is "true";
    
--    attribute mark_debug of aud_valid_out       : signal is "true";
--    attribute mark_debug of aud_chan_out        : signal is "true";
--    attribute mark_debug of aud_data_out        : signal is "true";
    
--    attribute mark_debug of emb_aud_src_sel     : signal is "true";
    
--    attribute mark_debug of sdi_aud_pres        : signal is "true";
--    attribute mark_debug of emb_aud_pres        : signal is "true";
--    attribute mark_debug of aud_merged_pres     : signal is "true";
--    attribute mark_debug of aud_pres_out        : signal is "true";

begin

    -----------------------------------------------------    
    hdmi20_aud_valid    <= iHDMI20_AUD_VALID;
    hdmi20_aud_chan     <= iHDMI20_AUD_CHAN;
    hdmi20_aud_data     <= iHDMI20_AUD_DATA(23 downto 0);
    hdmi20_aud_cuvz     <= iHDMI20_AUD_DATA(27 downto 24);
    hdmi20_aud_pres     <= iHDMI20_AUD_PRES;
    
    hdmi_aud_valid      <= iHDMI13_AUD_VALID;
    hdmi_aud_chan       <= iHDMI13_AUD_CHAN;
    hdmi_aud_data       <= iHDMI13_AUD_DATA(23 downto 0);
    hdmi_aud_cuvz       <= iHDMI13_AUD_DATA(27 downto 24);
    hdmi_aud_pres       <= iHDMI13_AUD_PRES;
    
    sdi_aud_valid       <= dmx_aud_valid;
    sdi_aud_chan        <= dmx_aud_chan;
    sdi_aud_data        <= dmx_aud_data;
    sdi_aud_cuvz        <= dmx_aud_cuvz;
    sdi_aud_pres        <= dmx_aud_pres;
    
    ----------------------------------------------------

    emb_aud_src_sel     <= iAUD_PROC_IN_CTRL.emb_aud_src_sel;
    -- in the register, ch1 is left while ch2 is right
    -- in the FPGA logic, ch1 is left while ch8 is right
    aud_ch_src_assign: for i in 0 to 7 generate
        aud_ch_src_sel(i)   <= iAUD_PROC_IN_CTRL.aud_src_sel(2*i);
        aud_ch_src_sel(i+8) <= iAUD_PROC_IN_CTRL.aud_src_sel(2*i+1);
    end generate aud_ch_src_assign;
            
    -----------------------------------------------------------
    -- Output Timing
    -----------------------------------------------------------
    -- Audio 48KHz Generation
    audio_48k_gen_inst: entity work.audio_48k_gen
    port map(
        iVID_CLK    => iVID_CLK,
        iVID_CLK_EN => iVID_CE,   
        iVID_STD    => std_conv_4k_to_3g(iVID_STD),
        oCLK_48K    => lrclk_48khz_gen,
        oCLK_48K_EN => open                         -- one iVID_CLK high
    );
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            lrclk_48khz_fr  <= iCLK_48KHz;
        end if;
    end process;    
        
    
    --select 48k audio clock source
    lrclk_48khz     <= lrclk_48khz_fr                          when iVID_PRES='0' else              -- video is not present
                       hdmi_aud_chan(hdmi_aud_chan'high)       when emb_aud_src_sel = "010" else   --hdmi1.3
                       hdmi20_aud_chan(hdmi20_aud_chan'high)   when emb_aud_src_sel = "100" else   --hdmi2.0
                       lrclk_48khz_gen; --sdi
                        
    oLRCLK_48KHZ    <=  lrclk_48khz;   
    -----------------------------------------------------------
    --128 audio channels are processed in one 48K period.
    --each audio channel takes 8 iVID_CLKs
    -----------------------------------------------------------
    --time interval of inter-channel 
    --000:load proc_in audio routing register for current output channel    
    --001: set aud_merged_valid;latch mapped audio data 
    --010: reset aud_merged_valid;
    --011-101: no use
    --110: update aud_merged_chan;
    --111: hold until lrclk_48khz changed
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            -- delay several clocks
            lrclk_d1    <= lrclk_48khz;
            lrclk_d2    <= lrclk_d1;
            lrclk_d3    <= lrclk_d2;
            lrclk_d4    <= lrclk_d3;
            lrclk_dn    <= (not lrclk_d3) and lrclk_d4;  -- start of left channels
            lrclk_up    <= lrclk_d3 and (not lrclk_d4);  -- start of right channels

            if (lrclk_dn = '1') or (lrclk_up = '1') then
                interval_cnt    <= (others=>'0');
            elsif(aud_merged_chan(5 downto 0) /= "111111") or (interval_cnt /= "111") then
                interval_cnt    <= interval_cnt + '1';
            end if; 
            
            if(lrclk_dn = '1') then
                aud_merged_chan <= "0000000";
            elsif(lrclk_up = '1') then
                aud_merged_chan <= "1000000";
            elsif(interval_cnt = "001") then
                aud_merged_valid <= '1';
            elsif(interval_cnt = "010") then
                aud_merged_valid <= '0';
            elsif(interval_cnt = "111") then
                if(aud_merged_chan(5 downto 0) /= "111111") then
                    aud_merged_chan <= aud_merged_chan + '1';                           
                end if;
            else
                aud_merged_valid <= '0';
            end if;
        end if;
    end process;
    
    -----------------------------------------------------------
    -- Audio Generator
    -----------------------------------------------------------
    aud_generator_inst: entity work.aud_generator
    port map(
        iCLK        => iVID_CLK,            -- master clock, must be higher than 24.576MHz
        iCLK_LR     => lrclk_48khz,         -- 48KHz LR clock (falling edge to start left channel)
        iAUD_MODE   => iAUD_TSG_MODE,       -- "00": mute; "01": test counter; "10": 0dBFS 1KHz tone
        oAUD_DATA   => aud_data_tsg
    );
          
    -----------------------------------------------------------
    -- Audio De-dembedder
    -----------------------------------------------------------
    aud_demux_gen: if (gAUD_DMX_EN='1') generate
        aud_demux: entity work.audio_demux_top
        port map(
            iLRCLK_48K  => lrclk_48khz, 
            -- Video Input
            iVID_CLK    => iVID_CLK,
            iVID_CLK_EN => iVID_CE,    
            iVID_DATA   => iVID_DATA(9 downto 0),  --CbCr in HD,YCbYCr in SD
            iVID_STD    => std_conv_4k_to_3g(iVID_STD),
            iVID_PRES   => iVID_PRES,
            -- Audio Outputs
            oAUD_VALID  => dmx_aud_valid,    -- one iVID_CLK high
            oAUD_CHAN   => dmx_aud_chan,     -- oAUD_CHAN(3) is L/R flag
            oAUD_DATA   => dmx_aud_data,
            oAUD_CUVZ   => dmx_aud_cuvz,
            oAUD_PRES   => dmx_aud_pres
        );
    end generate aud_demux_gen;
    
    -----------------------------------------------------------
    -- Discrete Audio Processing
    -----------------------------------------------------------
    discrete_audio_proc_inst : entity work.discrete_audio_proc
    generic map(
       gAUD_SRC_EN          => gAUD_SRC_EN
    )
    port map( 
         
        iSYS_RST            => iSYS_RESET,          -- active high               
        
        iAUD_LRCLK          => iAUD_LRCLK,          --i2s lrclk;aes and analog audio both synchronize with this clock
        --AES input
        iAES_DATA           => iAES_RX_DATA,        --cuvz & audio data  
        --Analog input         
        iANA_DATA           => iANA_RX_DATA,        --cuvz & audio data  
        
        --SRC
        iVID_CLK            => iVID_CLK,            --150m 
        iSRC_OUT_LRCLK      => lrclk_48khz,         --generated lrclk from video clock; synchronized with video clock;
        iAES_SRC_BYPASS     => iAES_SRC_BYPASS,     --1: src bypass; 0: src used
        iANA_SRC_BYPASS     => iANA_SRC_BYPASS,       
        
        -----------------Audio TDM output------------
        --AES RX TDM data output
        oAES_VALID_OUT      => aes_aud_valid,       --no use,
        oAES_CHAN_OUT       => aes_aud_chan,        --no use
        oAES_DATA_OUT       => aes_aud_data,        --synchronized with lrclk_48khz;
        --Analog RX TDM data output        
        oANA_AUD_VALID      => ana_aud_valid,       --no use       
        oANA_AUD_DATA       => ana_aud_data         --synchronized with lrclk_48khz;
    );    
    
    -----------------------------------------------------------
    -- Audio Router
    -----------------------------------------------------------     
    --embeded audio multiplex
    process(iVID_CLK)
    begin
        if(iVID_CLK'event and iVID_CLK = '1') then
            case(emb_aud_src_sel) is
            when "000"   =>
                emb_aud_valid   <= sdi_aud_valid;
                emb_aud_chan    <= sdi_aud_chan;
                emb_aud_data    <= sdi_aud_cuvz & sdi_aud_data; 
                emb_aud_pres    <= sdi_aud_pres; 
            when "010"   =>
                emb_aud_valid   <= hdmi_aud_valid;
                emb_aud_chan    <= hdmi_aud_chan;
                emb_aud_data    <= hdmi_aud_cuvz & hdmi_aud_data; 
                emb_aud_pres    <= x"0" & hdmi_aud_pres & x"0" & hdmi_aud_pres; 
            when "100"   =>
                emb_aud_valid   <= hdmi20_aud_valid;
                emb_aud_chan    <= hdmi20_aud_chan;
                emb_aud_data    <= hdmi20_aud_cuvz & hdmi20_aud_data; 
                emb_aud_pres    <= x"0" & hdmi20_aud_pres & x"0" & hdmi20_aud_pres; 
            when others =>
            end case;
        end if;
    end process;     
    
    --Input audio group map into 128ch aud_merged_bus
    --each audio group contain 16 audio channels;all channels timing are aligned with aud_merged bus
    --reference "FPGA register list\ProcInAudioRouter"
    aud_in_grp(0)   <= emb_aud_data;
    aud_in_grp(1)   <= aes_aud_data;
    aud_in_grp(2)   <= ana_aud_data;
    aud_in_grp(3)   <= (others=>'0');
    aud_in_grp(4)   <= (others=>'0');
    aud_in_grp(5)   <= (others=>'0');
    aud_in_grp(6)   <= (others=>'0');
    aud_in_grp(7)   <= (others=>'0');
     
    --audio present mapping  
    aes_pres_mapping: for i in 0 to 7 generate
        aes_aud_pres(i)   <= iAES_RX_PRES(i);
    end generate aes_pres_mapping; 
    ana_aud_pres    <= (others=> '1');
         
    emb_aud_l_chan_map: for i in 0 to 7 generate
        aud_merged_pres(i*8)        <= emb_aud_pres(i);
        aud_merged_pres(i*8+64)     <= emb_aud_pres(i+8);
        aud_merged_pres(i*8+1)      <= aes_aud_pres(i);
        aud_merged_pres(i*8+64+1)   <= aes_aud_pres(i);
        aud_merged_pres(i*8+2)      <= ana_aud_pres(i);
        aud_merged_pres(i*8+64+2)   <= ana_aud_pres(i+8);
    end generate emb_aud_l_chan_map;    
    aud_merged_pres(63)     <= '1'; --tsg
    aud_merged_pres(127)    <= '0'; --Audio Mute
    
    
    process(iVID_CLK)
    begin
        if(iVID_CLK'event and iVID_CLK = '1') then 
            --latch input audio data into aud_merged_data;
            --aligned with aud_merged_valid rising edge
            if(interval_cnt = "001") then                   
                if(aud_merged_chan = "0111111") then         --tsg
                    aud_merged_data <= "0100" & aud_data_tsg;
                elsif(aud_merged_chan = "1111111") then      --mute
                    aud_merged_data <= "0100" & x"000000";
                else                                         --input audio data
                    aud_merged_data <= aud_in_grp(conv_integer(aud_merged_chan(2 downto 0)));
                end if;
            end if;
        end if;
    end process;
    
    --audio router
    audio_proc_in_router_inst :entity work.audio_proc_in_router_128x16 
    port map(
        iAUD_CLK           =>  iVID_CLK,
        
        iAUD_SRC_SEL        =>  aud_ch_src_sel,
        -- Audio Input
        iAUD_VALID          =>  aud_merged_valid,                    
        iAUD_CHAN           =>  aud_merged_chan,
        iAUD_DATA           =>  aud_merged_data,
        
        -- Audio Outputs
        oAUD_VALID          =>  aud_valid_out,
        oAUD_CHAN           =>  aud_chan_out,
        oAUD_DATA           =>  aud_data_out
    );    
    --route aud_present;16 128x1
    AUD_PRES_ROUTE_MAP: for i in 0 to 15 generate
        process(iVID_CLK)
        begin
            if(iVID_CLK'event and iVID_CLK = '1') then
                aud_pres_out(i) <= aud_merged_pres(conv_integer(aud_ch_src_sel(i)));
            end if;
        end process;
    end generate AUD_PRES_ROUTE_MAP;
    
    process(iVID_CLK)
    begin
        if(iVID_CLK'event and iVID_CLK = '1') then
            if (iST2110_AUD_EN='1') then
                oPROC_AUD_VALID     <= iST2110_AUD_VALID;
                oPROC_AUD_PRES      <= "0000" & iST2110_AUD_PRES & iST2110_AUD_PRES & iST2110_AUD_PRES & iST2110_AUD_PRES &
                                       "0000" & iST2110_AUD_PRES & iST2110_AUD_PRES & iST2110_AUD_PRES & iST2110_AUD_PRES;
                oPROC_AUD_CHAN      <= iST2110_AUD_CHAN;
                oPROC_AUD_DATA      <= iST2110_AUD_DATA;
                oPROC_AUD_CUVZ      <= "0000";
                oPROC_AUD_ADJ       <= iST2110_AUD_ADJ;
            else
                oPROC_AUD_VALID     <= aud_valid_out;
                oPROC_AUD_PRES      <= aud_pres_out;
                oPROC_AUD_CHAN      <= aud_chan_out;
                oPROC_AUD_DATA      <= aud_data_out(23 downto 0);
                oPROC_AUD_CUVZ      <= aud_data_out(27 downto 24);
                oPROC_AUD_ADJ       <= (others=>'0');
            end if;
        end if;
    end process;
    
end rtl;
