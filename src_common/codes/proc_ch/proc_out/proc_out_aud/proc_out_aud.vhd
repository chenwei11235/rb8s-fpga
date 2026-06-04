--*******************************************************************************************************************
-- Description:
--
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/03/08  ligx        Initial version
--  1.2     2018/03/20  ZK          Re-organize the generic structure
--  1.3     2018/03/22  ZK          Add I2S ports and debug codes for headphone out
--  1.4     2018/03/22  ZK          Correct a typo
--  1.5     2018/04/04  ligx        map AES/I2S/HP into par2ser
--                					rename some signal 
--									Add  iHDMI13_PROC_OUT_SEL/iHP_PROC_OUT_SEL/iHP_PAIR_SRC_SEL port
--  1.6     2018/04/14  ZK          Update the ports of video_info  
--  1.7     2018/04/27  ligx        Add hdmi2.0 audio out routing 
--  1.8     2018/05/15  ligx        changed hdmi2.0 routing
--  1.9     2018/05/17  ligx        add hdmi2.0 uhd routing
--  1.10    2018/07/04  ZK          Optimize resource assignemnt under gPROC_AUD_EN    
--  1.11    2018/08/21  ZK          Align video processing delay when audio embedder module is disabled            
--	1.12	2018/08/31	ligx		Add analog_tx_data_conv module
--									Add iAUD_TX_CONV_EN port      
--  1.13    2018/10/18  ligx        Correct Analog Audio output channel milposition
--  1.14    2019/03/08  ZK          Add module audio_mute
--  1.15    2019/04/05  ZK          Add iAUD_FORCE_MUTE to support mute audio when gAUD_MUTE_EN is false
--  1.16    2010/04/28  ligx        Increase gDELAYS of pipe_delay to 16 for UHD four links phase aligned accurately
--  1.17    2019/08/07  ZK          Support ST2110
--  1.18    2026/04/01  CW          copy CH14's embed audio data from CH0; copy CH15's embed audio data from CH(4); because CH14/15 is downscale from CH0/4
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.array_data_pkg.all;
use work.port_io_cap_pkg.all;
use work.smpte_4k_pkg.all;
use work.smpte_pkg_conv.all;
use work.vam_proc_pkg.all;
use work.audio_proc_pkg.all;
use work.AudEmb3Gpkg.all;
use work.AudEmb3GLocalPkg.all;
use work.cuvzdata64pkg.all;

entity proc_out_aud is
generic(
    gPROC_OUT_EN        : std_logic_vector(15 downto 0) := x"ffff";
    gPROC_AUD_EN        : std_logic_vector(15 downto 0) := x"ffff";
    gAUD_MUTE_EN        : std_logic_vector(15 downto 0) := x"0000";
    gAUD_EMB_EN         : std_logic_vector(15 downto 0) := x"ffff";
    gAES_OUT_EN         : std_logic_vector(15 downto 0) := x"ffff";
    gI2S_OUT_EN         : std_logic_vector(15 downto 0) := x"ffff"
);
port (
    -- Video Input
    iVID_CLK            : in    tD1_x16;
    iVID_CLK_EN         : in    tD1_x16;                -- 27M/74M/148M
    iVID_DATA           : in    tD20_x16;               -- 10b for SD; 20b for HD/3G; 80b for 4K
    iVID_STD            : in    tD9_x16;    
    --Audio clock
    iAUD_CLK            : in    tD1_x16;                --Audio Clock - Must be locked to video clock    
    --Audio Input from proc_buff         
    iAUD_VALID          : in    tD1_x16;                -- Audio Sample Valid
    iAUD_CHAN           : in    tD4_x16;                -- Audio Channel 0 to F, AudCh(3)=LRclk
    iAUD_DATA           : in    tD24_x16;
    iAUD_CUVZ           : in    tD4_x16;
    -- Controls
    iPROC_OUT_CTRL_x16  : in    tPROC_OUT_CTRL_x16;
    iAUD_FORCE_MUTE     : in    tD1_x16;
    iAES_PROC_OUT_SEL   : in    tD4_x8;     
    iAES_CHAN_SRC_SEL   : in    tD3_x8;
    iI2S_PROC_OUT_SEL   : in    tD4_x8;
    iI2S_CHAN_SRC_SEL   : in    tD3_x8;
    iHDMI13_PROC_OUT_SEL: in    std_logic_vector(3 downto 0); 
    iHDMI20_PROC_OUT_SEL: in    std_logic_vector(4 downto 0); 
      
    iHP_PROC_OUT_SEL    : in    std_logic_vector(3 downto 0);
    iHP_PAIR_SRC_SEL    : in    std_logic_vector(2 downto 0);
    
    -- Video Output with Embeded Audio 
    oVID_CE             : out   tD1_x16;                      -- 27M/74M/148M
    oVID_FVH            : out   tD3_x16;
    oVID_DATA           : out   tD20_x16;
    -- HDMI2.0 Audio output
    oHDMI20_AUD_VALID   : out   std_logic;
    oHDMI20_AUD_CHAN    : out   std_logic_vector(3 downto 0);
    oHDMI20_AUD_DATA    : out   std_logic_vector(27 downto 0); 
    
    -- AES audio output
    oAES_OUT            : out   tD1_x8;
    -- I2S audio output
    iAUD_TX_CONV_EN     : in    std_logic;          --'1': convert from 22dBu to 24dBu; '0': no convert
    oI2S_MCLK           : out   tD1_x16;  
    oI2S_BCLK           : out   tD1_x16;  
    oI2S_LRCLK          : out   tD1_x16;
    oI2S_SDATA          : out   tD1_x16;
    
    -- st2110 audio
    iSFP1_TX_SRC        : in    tD5_x8;
    oSFP1_TX_AUD_CLK    : out   tD1_x8;
    oSFP1_TX_AUD_VALID  : out   tD1_x8;
    oSFP1_TX_AUD_CHAN   : out   tD4_x8;
    oSFP1_TX_AUD_DATA   : out   tD24_x8;
    oSFP1_TX_AUD_CUVZ   : out   tD4_x8;
    
    iSFP2_TX_SRC        : in    tD5_x8;
    oSFP2_TX_AUD_CLK    : out   tD1_x8;
    oSFP2_TX_AUD_VALID  : out   tD1_x8;
    oSFP2_TX_AUD_CHAN   : out   tD4_x8;
    oSFP2_TX_AUD_DATA   : out   tD24_x8;
    oSFP2_TX_AUD_CUVZ   : out   tD4_x8
);
end proc_out_aud;

architecture rtl of proc_out_aud is 
    signal clk_48m              : std_logic;
    signal vid_std_sd           : tD1_x16;
    
    signal aud_mute_val_out     : tD1_x16;
    signal aud_mute_chan_out    : tD4_x16;
    signal aud_mute_data_out    : tD24_x16;
                        
    signal algn_tone_level      : D64x2array;
    signal max_word_len         : tD64_x16;
    signal enc_word_len         : tD64_x16;
    signal npcm_value           : tD64_x16;
    signal bits_valid_in        : tD1_x16;
    signal bits_chan_in         : tD6_x16;
    signal bits_data_in         : tD24_x16;
    signal bits_cuvz_in         : tD4_x16;
    signal bits_vbit_in         : tD1_x16;
    signal bits_valid_out       : tD1_x16;
    signal bits_valid_out_d1    : tD1_x16;
    signal bits_chan_out        : tD6_x16;
    signal bits_data_out        : tD24_x16;
    signal bits_cuvz_out        : tD4_x16;
       
    signal emb_aud_valid_x16    : tD1_x16;
    signal emb_aud_chan_x16     : tD4_x16; 
    signal emb_aud_data_x16     : tD24_x16;
    signal emb_aud_cuvz_x16     : tD4_x16; 
    
    signal emb_vid_clk_en       : tD1_x16;
    signal emb_vid_data         : tD20_x16; 
    signal tm_vid_en_in         : tD1_x16;
    signal tm_vid_data_in       : tD20_x16;
    
    signal vid_info_dout        : tD96_x16;
    signal vid_info_fvh         : tD3_x16;
    
    signal vid_clk_en_embout    : tD1_x16;
    signal vid_fvh_embout       : tD3_x16;
    signal vid_data_embout      : tD20_x16;
    type tEMB_CTRL_ARRAY is array (0 to 15) of audemb3GctrlArray;
    signal emb_ctrl             : tEMB_CTRL_ARRAY;
    signal aud_emb_en           : tD4_x16;     
    
    signal aud_proc_sel_x64     : tD4_x64;   --select proc_out channel for aes output
    signal aud_chan_sel_x64     : tD3_x64;   --select audio channel in selected proc_out channel 
  
    signal aud_proc_valid_x64   : tD1_x64;
    signal aud_proc_chan_x64    : tD4_x64;     
    signal aud_proc_data_x64    : tD24_x64;     
    signal aud_proc_cuvz_x64    : tD4_x64;  
   
    signal aes_out              : std_logic_vector(31 downto 0);  
 
    signal tdm_merge_valid      : std_logic;
    signal tdm_merge_chan       : std_logic_vector(5 downto 0);
    signal tdm_merge_data       : std_logic_vector(23 downto 0);
    signal tdm_merge_cuvz       : std_logic_vector(3 downto 0);
    
    signal ana_data_valid_in    : tD1_x16;
    signal ana_data_in          : tD24_x16;
    signal ana_chan_in          : tD4_x16;
    signal ana_data_valid_out   : tD1_x16;
    signal ana_data_out         : tD24_x16;
    signal ana_chan_out         : tD4_x16;
    
    signal i2s_mclk_out         : std_logic;   
    signal i2s_bclk_out         : std_logic;  
    signal i2s_lrclk_out        : std_logic;
    signal i2s_sdata_out        : std_logic_vector(31 downto 0); 
    
    signal hdmi20_src_sel       : std_logic_vector(3 downto 0);
    
    signal sfp1_tx_src          : tD4_x8;
    signal sfp2_tx_src          : tD4_x8;
    
    --------------for debug------------   
--    signal aud_out_valid0           : std_logic;
--    signal aud_out_data0           : std_logic_vector(23 downto 0);
--    signal aud_out_chan0            : std_logic_vector(3 downto 0);     
--     signal aud_in_valid0           : std_logic;
--       signal aud_in_data0           : std_logic_vector(23 downto 0);
--       signal aud_in_chan0            : std_logic_vector(3 downto 0);     
    
--    signal aud_proc_valid48       : std_logic;
--    signal aud_proc_chan48        : std_logic_vector(3 downto 0);
--    signal aud_proc_data48        : std_logic_vector(23 downto 0);
    
--    attribute mark_debug        : string;    
--    attribute mark_debug of aud_out_valid0   : signal is "true";
--    attribute mark_debug of aud_out_data0    : signal is "true";
--    attribute mark_debug of aud_out_chan0    : signal is "true";
--    attribute mark_debug of aud_in_valid0   : signal is "true";
--        attribute mark_debug of aud_in_data0    : signal is "true";
--        attribute mark_debug of aud_in_chan0    : signal is "true";
--    attribute mark_debug of aud_in_data0    : signal is "true";
    
--    attribute mark_debug of tdm_merge_valid : signal is "true";
--    attribute mark_debug of tdm_merge_chan : signal is "true";
--    attribute mark_debug of tdm_merge_data : signal is "true";
    
--    attribute mark_debug of aud_proc_valid48 : signal is "true";
--    attribute mark_debug of aud_proc_chan48 : signal is "true";
--    attribute mark_debug of aud_proc_data48 : signal is "true";
    
--    attribute mark_debug of aud_in_valid0 : signal is "true";
--    attribute mark_debug of aud_in_chan0 : signal is "true";
--    attribute mark_debug of aud_in_data0 : signal is "true";
    
--    attribute mark_debug of i2s_mclk_out : signal is "true";
--    attribute mark_debug of i2s_bclk_out : signal is "true";
--    attribute mark_debug of i2s_lrclk_out : signal is "true";
    
begin    
--    aud_out_valid0  <= ana_data_valid_out(0);
--    aud_out_data0   <= ana_data_out(0);
--    aud_out_chan0   <= ana_chan_out(0);
--    aud_in_valid0  <= ana_data_valid_in(0);
--    aud_in_data0   <= ana_data_in(0);
--    aud_in_chan0   <= ana_chan_in(0);
    
    -- all the tx channels share the identical audio clock
    clk_48m         <= iAUD_CLK(0);  
    hdmi20_src_sel  <= "0000" when iHDMI20_PROC_OUT_SEL(4)= '1' and iHDMI20_PROC_OUT_SEL(3 downto 0) = "1100" else   --proc 1
                       "0100" when iHDMI20_PROC_OUT_SEL(4)= '1' and iHDMI20_PROC_OUT_SEL(3 downto 0) = "1101" else   --proc 5
                       "1000" when iHDMI20_PROC_OUT_SEL(4)= '1' and iHDMI20_PROC_OUT_SEL(3 downto 0) = "1110" else   --proc 9
                       "1100" when iHDMI20_PROC_OUT_SEL(4)= '1' and iHDMI20_PROC_OUT_SEL(3 downto 0) = "1111" else   --proc 13
                       iHDMI20_PROC_OUT_SEL(3 downto 0);       
                        
    -- hdmi2.0 audio out routing
    process(clk_48m)
    begin
       if(clk_48m'event and clk_48m = '1') then
           oHDMI20_AUD_VALID   <= bits_valid_out_d1(conv_integer(hdmi20_src_sel));
           oHDMI20_AUD_CHAN    <= bits_chan_out(conv_integer(hdmi20_src_sel))(5) & bits_chan_out(conv_integer(hdmi20_src_sel))(2 downto 0);
           oHDMI20_AUD_DATA    <= bits_cuvz_out(conv_integer(hdmi20_src_sel)) & bits_data_out(conv_integer(hdmi20_src_sel));
       end if;
    end process;
    
    -- ST2110 audio output
    st2110_aud_multiplex: for i in 0 to 5 generate
    
        oSFP1_TX_AUD_CLK(i) <= clk_48m;
        sfp1_tx_src(i)      <= iSFP1_TX_SRC(i)(3 downto 0);
        process(clk_48m)
        begin
            if (clk_48m'event and clk_48m='1') then 
                oSFP1_TX_AUD_VALID(i)   <= emb_aud_valid_x16(conv_integer(sfp1_tx_src(i)));
                oSFP1_TX_AUD_CHAN(i)    <= emb_aud_chan_x16(conv_integer(sfp1_tx_src(i)));
                oSFP1_TX_AUD_DATA(i)    <= emb_aud_data_x16(conv_integer(sfp1_tx_src(i)));
                oSFP1_TX_AUD_CUVZ(i)    <= emb_aud_cuvz_x16(conv_integer(sfp1_tx_src(i)));
            end if;
        end process; 
        
        oSFP2_TX_AUD_CLK(i) <= clk_48m;
        sfp2_tx_src(i)      <= iSFP2_TX_SRC(i)(3 downto 0);
        process(clk_48m)
        begin
            if (clk_48m'event and clk_48m='1') then 
                oSFP2_TX_AUD_VALID(i)   <= emb_aud_valid_x16(conv_integer(sfp2_tx_src(i)));
                oSFP2_TX_AUD_CHAN(i)    <= emb_aud_chan_x16(conv_integer(sfp2_tx_src(i)));
                oSFP2_TX_AUD_DATA(i)    <= emb_aud_data_x16(conv_integer(sfp2_tx_src(i)));
                oSFP2_TX_AUD_CUVZ(i)    <= emb_aud_cuvz_x16(conv_integer(sfp2_tx_src(i)));
            end if;
        end process; 
        
    end generate st2110_aud_multiplex;
    
    ------------------------------------------------------
    -- proc out
    ------------------------------------------------------
    proc_grp:for i in 0 to 15 generate
    proc_ch: if(gPROC_OUT_EN(i) = '1') generate
         
        vid_std_sd(i)   <= vidStd_is_rate_SD(iVID_STD(i));
        
        -- -----------------------------------------------------
        -- Audio Processing
        -- ----------------------------------------------------- 
        aud_proc_en: if (gPROC_AUD_EN(i) = '1') generate
        
            -- Audio CUVZ Insertion
            max_word_len(i) <= (others=>'1') when vid_std_sd(i)='0' else (others=>'0');  -- 20b for SD, 24b for HD
            enc_word_len(i) <= (others=>'1');
            npcm_value(i)(7 downto 0)   <= iPROC_OUT_CTRL_x16(i).aud_out_ctrl.aud_emb_nonPCM_bit;
            algn_tone_level <= (others=>(others=>'0'));     -- just to avoid grammer error during the test
            
            -- Audio Mute
            audio_mute_enable: if gAUD_MUTE_EN(i)='1' generate

                audio_mute_inst: entity work.audio_mute
                port map(
                    -- Global Control
                    iFORCE_MUTE     => (iPROC_OUT_CTRL_x16(i).aud_out_ctrl.aud_force_mute or iAUD_FORCE_MUTE(i)),   -- '1' to force mute audio outputs
                    iMUTE_CH_EN     => (others=>'1'),                                               -- '1' to enable mute for the specified channel, otherwise always bypassed
                    iFADE_CH_EN     => (others=> (not iPROC_OUT_CTRL_x16(i).aud_out_ctrl.aud_fade_disable)),   -- '1' to enable fading effects for the specified channel, otherwise mute directly
                    iFADE_STEP_UP   => (others=>'0'),   --iPROC_OUT_CTRL_x16(i).aud_out_ctrl.aud_fade_step_up,     -- gain step for V-fade from low-to-high, accounted every audio sample (use default value)
                    iFADE_STEP_DN   => (others=>'0'),   --iPROC_OUT_CTRL_x16(i).aud_out_ctrl.aud_fade_step_dn,     -- gain step for V-fade from high-to-low, accounted every audio sample (use default value)
                    -- Audio Clock
                    iAUD_CLK        => iAUD_CLK(i),                      -- Audio Clock (49.152M)
                    -- Audio Input
                    iAUD_VAL_IN     => iAUD_VALID(i),
                    iAUD_CHAN_IN    => iAUD_CHAN(i),
                    iAUD_DATA_IN    => iAUD_DATA(i),
                    iAUD_CUVZ_IN    => (others=>'0'),
                    -- Audio Output
                    oAUD_VAL_OUT    => aud_mute_val_out(i),
                    oAUD_CHAN_OUT   => aud_mute_chan_out(i),
                    oAUD_DATA_OUT   => aud_mute_data_out(i),
                    oAUD_CUVZ_OUT   => open
                );
                
                process(iAUD_CLK(i))
                begin
                    if (iAUD_CLK(i)'event and iAUD_CLK(i)='1') then
                        bits_valid_in(i)<= aud_mute_val_out(i);
                        bits_chan_in(i) <= aud_mute_chan_out(i)(3) & "00" & aud_mute_chan_out(i)(2 downto 0);
                        bits_data_in(i) <= aud_mute_data_out(i);
                        bits_vbit_in(i) <= iPROC_OUT_CTRL_x16(i).aud_out_ctrl.aud_emb_Vbit(conv_integer(aud_mute_chan_out(i)(2 downto 0)));
                    end if;
                end process; 

            end generate audio_mute_enable;
            
            audio_mute_disable: if gAUD_MUTE_EN(i)='0' generate
                process(iAUD_CLK(i))
                begin
                    if (iAUD_CLK(i)'event and iAUD_CLK(i)='1') then
                        bits_valid_in(i)<= iAUD_VALID(i);
                        bits_chan_in(i) <= iAUD_CHAN(i)(3) & "00" & iAUD_CHAN(i)(2 downto 0);
                        bits_vbit_in(i) <= iPROC_OUT_CTRL_x16(i).aud_out_ctrl.aud_emb_Vbit(conv_integer(iAUD_CHAN(i)(2 downto 0)));
                        if (iAUD_FORCE_MUTE(i)='1') then
                            bits_data_in(i) <= (others=>'0'); 
                        else
                            bits_data_in(i) <= iAUD_DATA(i);
                        end if;    
                    end if;
                end process; 
            end generate audio_mute_disable;
            
            aud_cuvz_emb:entity work.cuvzdata64_simple
            port map(
                iClk48Mdn   => iAUD_CLK(i),
                iZFrmRst    => '0',
                inPCMvalue  => npcm_value(i),
                SmplRate    => "01",            -- 48K
                iMaxWrdLen  => max_word_len(i),
                iEncWrdLen  => enc_word_len(i),
                inSmplLock  => '1',
                iSmplScal   => '0',
                iAlgnTnLvl  => algn_tone_level,
        
                iAudDatIn   => bits_data_in(i),
                iAudvBitIn  => bits_vbit_in(i),
                iAudChIn    => bits_chan_in(i),
                iAudValIn   => bits_valid_in(i),
        
                oAudDatOut  => bits_data_out(i),
                oAudVBitOut => bits_cuvz_out(i)(1),
                oAudCBitOut => bits_cuvz_out(i)(3),
                oAudUBitOut => bits_cuvz_out(i)(2),
                oAudZBitOut => bits_cuvz_out(i)(0),
                oAudChOut   => bits_chan_out(i),
                oAudValOut  => bits_valid_out(i)
            );  
            bits_valid_out_d1(i)    <=  bits_valid_out(i);
            
            -- bus for embedded audio and discrete audio
            process(clk_48m)
            begin
                if (clk_48m'event and clk_48m='1') then 
                    emb_aud_valid_x16(i)    <= bits_valid_out(i);
                    emb_aud_chan_x16(i)     <= bits_chan_out(i)(5) & bits_chan_out(i)(2 downto 0);
                    emb_aud_data_x16(i)     <= bits_data_out(i);
                    emb_aud_cuvz_x16(i)     <= bits_cuvz_out(i);
                end if;
            end process; 
        end generate aud_proc_en;
        
        -- -----------------------------------------------------
        -- Audio Mux
        -- -----------------------------------------------------
        aud_mux_en: if (gPROC_AUD_EN(i) = '1' and gAUD_EMB_EN(i) = '1') generate
            emb_vid_clk_en(i)   <= iVID_CLK_EN(i);
            emb_vid_data(i)     <= iVID_DATA(i);
             
            aud_emb_en(i)   <= iPROC_OUT_CTRL_x16(i).aud_out_ctrl.aud_emb_en;
            emb_ctrl_grp:for j in 0 to 3 generate
                emb_ctrl(i)(j).EmbChEn      <= aud_emb_en(i)(j) & aud_emb_en(i)(j);          
                emb_ctrl(i)(j).EmbMode      <= "01";            -- 00=Off / 01=Append / 10=Overwrite / 11=Auto
                emb_ctrl(i)(j).EmbExtd      <= '0';             -- 0=Disable/1=Enable Extended Packet for 270 Mb/s
                emb_ctrl(i)(j).EmbdlyEn     <= '1';             -- Ctrl Packet Audio Delay Enabled (Control Packet not inserted for 270 Mb/s)
                emb_ctrl(i)(j).EmbCh0dly    <= (others=>'0');   -- Ctrl Packet AES 0 Audio Delay wrt Video
                emb_ctrl(i)(j).EmbCh1dly    <= (others=>'0');   -- Ctrl Packet AES 1 Audio Delay wrt Video
            end generate emb_ctrl_grp;

            AudEmb3G_proc13: if (i = 13)  generate
            AudEmb3G_inst13 : entity work.AudEmb3G
            generic map(
                VENDOR  => "ANY"--"XILINX"--
            )
            port map(
               iAclk               => iAUD_CLK(0),                      -- Audio Clock - Must be locked to video clock
               iAudCh              => emb_aud_chan_x16(0),                  -- Audio Channel 0 to F, AudCh(3)=LRclk
               iAudData            => emb_aud_data_x16(0),                  -- Audio Data
               iAudCUVZbits        => emb_aud_cuvz_x16(0),                  -- Audio C,U,V,Z Data Bits
               iAudValid           => emb_aud_valid_x16(0),                 -- Audio Sample Valid
               -- Input Reference Signals
               iDARSrst            => '0',                              -- DARS Ref - Correctly phases LR audio clock to video to provide correct embedded audio frame sequences
               -- Input/Output Video Bus
               iVidStd             => std_conv_4k_to_3g(iVID_STD(13)),   -- Video Standard
               iVidClk             => iVID_CLK(13),                      -- Video Clock
               iVidIn              => emb_vid_data(13),                  -- Video Input (Lower 10b for SD)
               iVidInEn            => emb_vid_clk_en(13),                -- Video Input Enable (27M for SD)
               oVidOut             => vid_data_embout(13),               -- Video Output
               oVidOutEn           => vid_clk_en_embout(13),             -- Video Output Enable
               -- Embedder Control / Status ( 0=Grp1; 1=Grp2; 2=Grp3; 3=Grp4 )       
               iADSclean           => '1',                              -- ADS Clean All - cleans all ADS space except EDH space for 270 Mb/s
               iEmbCtrl            => emb_ctrl(13),                      -- Audio Embedder Control
               oEmbStat            => open,                             -- Audio Embedder Status
               oWrBuffErr          => open,                             -- Audio Input Buffer Error
               --Debug Port
               oDebug              => open
            );          
            end generate AudEmb3G_proc13;

            AudEmb3G_proc14: if (i = 14)  generate
            AudEmb3G_inst14 : entity work.AudEmb3G
            generic map(
                VENDOR  => "ANY"--"XILINX"--
            )
            port map(
               iAclk               => iAUD_CLK(4),                      -- Audio Clock - Must be locked to video clock
               iAudCh              => emb_aud_chan_x16(4),                  -- Audio Channel 0 to F, AudCh(3)=LRclk
               iAudData            => emb_aud_data_x16(4),                  -- Audio Data
               iAudCUVZbits        => emb_aud_cuvz_x16(4),                  -- Audio C,U,V,Z Data Bits
               iAudValid           => emb_aud_valid_x16(4),                 -- Audio Sample Valid
               -- Input Reference Signals
               iDARSrst            => '0',                              -- DARS Ref - Correctly phases LR audio clock to video to provide correct embedded audio frame sequences
               -- Input/Output Video Bus
               iVidStd             => std_conv_4k_to_3g(iVID_STD(14)),   -- Video Standard
               iVidClk             => iVID_CLK(14),                      -- Video Clock
               iVidIn              => emb_vid_data(14),                  -- Video Input (Lower 10b for SD)
               iVidInEn            => emb_vid_clk_en(14),                -- Video Input Enable (27M for SD)
               oVidOut             => vid_data_embout(14),               -- Video Output
               oVidOutEn           => vid_clk_en_embout(14),             -- Video Output Enable
               -- Embedder Control / Status ( 0=Grp1; 1=Grp2; 2=Grp3; 3=Grp4 )       
               iADSclean           => '1',                              -- ADS Clean All - cleans all ADS space except EDH space for 270 Mb/s
               iEmbCtrl            => emb_ctrl(14),                      -- Audio Embedder Control
               oEmbStat            => open,                             -- Audio Embedder Status
               oWrBuffErr          => open,                             -- Audio Input Buffer Error
               --Debug Port
               oDebug              => open
            );          
            end generate AudEmb3G_proc14;
                        
            -- audio embedder
            -- d1=AES2 enable; d0=AES1 enable ( 00 disables group embedding)  
--            AudEmb3G_others: if ((i /= 14) and (i /= 15)) generate
            AudEmb3G_others: if ((i /= 13) and (i /= 14)) generate
            AudEmb3G_inst : entity work.AudEmb3G
            generic map(
                VENDOR  => "ANY"
            )
            port map(
               iAclk               => iAUD_CLK(i),                      -- Audio Clock - Must be locked to video clock
               iAudCh              => emb_aud_chan_x16(i),                  -- Audio Channel 0 to F, AudCh(3)=LRclk
               iAudData            => emb_aud_data_x16(i),                  -- Audio Data
               iAudCUVZbits        => emb_aud_cuvz_x16(i),                  -- Audio C,U,V,Z Data Bits
               iAudValid           => emb_aud_valid_x16(i),                 -- Audio Sample Valid
               -- Input Reference Signals
               iDARSrst            => '0',                              -- DARS Ref - Correctly phases LR audio clock to video to provide correct embedded audio frame sequences
               -- Input/Output Video Bus
               iVidStd             => std_conv_4k_to_3g(iVID_STD(i)),   -- Video Standard
               iVidClk             => iVID_CLK(i),                      -- Video Clock
               iVidIn              => emb_vid_data(i),                  -- Video Input (Lower 10b for SD)
               iVidInEn            => emb_vid_clk_en(i),                -- Video Input Enable (27M for SD)
               oVidOut             => vid_data_embout(i),               -- Video Output
               oVidOutEn           => vid_clk_en_embout(i),             -- Video Output Enable
               -- Embedder Control / Status ( 0=Grp1; 1=Grp2; 2=Grp3; 3=Grp4 )       
               iADSclean           => '1',                              -- ADS Clean All - cleans all ADS space except EDH space for 270 Mb/s
               iEmbCtrl            => emb_ctrl(i),                      -- Audio Embedder Control
               oEmbStat            => open,                             -- Audio Embedder Status
               oWrBuffErr          => open,                             -- Audio Input Buffer Error
               --Debug Port
               oDebug              => open
            );     
            end generate AudEmb3G_others;     
        end generate aud_mux_en;  
           
        -- align to AudEmb3G processing delay, this is for UHD four links phase aligned
        aud_mux_dis: if (gPROC_AUD_EN(i) = '0' or gAUD_EMB_EN(i) = '0') generate
            aud_mux_pipe_delay: entity work.pipe_delay
            generic map(
                gBUS_WID    => 20,
                gDELAYS     => 16
            )
            port map(
                iCLK        => iVID_CLK(i),
                iCLK_EN     => iVID_CLK_EN(i),
                -- bus delay
                iDIN_BUS    => iVID_DATA(i),
                oDOUT_BUS   => vid_data_embout(i),
                -- bit delay
                iDIN_BIT    => '0',
                oDOUT_BIT   => open
            );
            vid_clk_en_embout(i)    <= iVID_CLK_EN(i);
        end generate aud_mux_dis;
           
        -- -----------------------------------------------------
        -- Video FVH Generation
        -- -----------------------------------------------------    
        tm_vid_en_in(i)     <= vid_clk_en_embout(i);
        tm_vid_data_in(i)   <= vid_data_embout(i);                
        proc_in_vid_info_inst: entity work.video_info
        generic map(
            gSD_BUS_20b => '0'    -- '0': 27MHz with 10b; '1':13.5MHz with 20b
            )
        port map(
            iSTD_4K     => '0',
            iSTD_SD     => vid_std_sd(i),
            iCLK        => iVID_CLK(i),
            iCLK_EN     => tm_vid_en_in(i),         -- 27M(13.5MHz)/74M/148M
            iVID_IN     => conv_std_logic_vector(0,96-20) & tm_vid_data_in(i),
            iALPHA_IN   => (others=>'0'),
            oVID_OUT    => vid_info_dout(i),
            oALPHA_OUT  => open,
            oVID_YnC    => open,
            oVID_TRS    => open,
            oVID_FVH    => vid_info_fvh(i)
        );
        oVID_CE(i)      <= tm_vid_en_in(i);
        oVID_DATA(i)    <= vid_info_dout(i)(19 downto 0);   
        oVID_FVH(i)     <= vid_info_fvh(i);   
    
    end generate proc_ch;        
    end generate proc_grp;
    
    ------------------------------------------------------
    -- AES/I2S MAP
    -- mapping: low 32 ch: aes/i2s left channel; high 32 ch: aes/i2s right
    -- ch31:    HP/Lne-out
    -- ch30-27: HDMI1.3 Audio out
    -- ch23-16: I2S 
    -- ch7-0:   AES   
    ------------------------------------------------------
    AUD_PROC_MAP:for i in 0 to 7 generate
        --left ch    
        aud_proc_sel_x64(i)         <= iAES_PROC_OUT_SEL(i);
        aud_chan_sel_x64(i)         <= iAES_CHAN_SRC_SEL(i);
        --right ch
        aud_proc_sel_x64(i+32)      <= iAES_PROC_OUT_SEL(i);
        aud_chan_sel_x64(i+32)      <= iAES_CHAN_SRC_SEL(i);
        
        --left ch
        aud_proc_sel_x64(i+16)      <= iI2S_PROC_OUT_SEL(i);
        aud_chan_sel_x64(i+16)      <= iI2S_CHAN_SRC_SEL(i); 
        -- right ch
        aud_proc_sel_x64(i+32+16)   <= iI2S_PROC_OUT_SEL(i);
        aud_chan_sel_x64(i+32+16)   <= iI2S_CHAN_SRC_SEL(i); 
    end generate AUD_PROC_MAP;
    
    --hdmi1.3 audio out proc source map
    --left
    aud_proc_sel_x64(59-32)      <= iHDMI13_PROC_OUT_SEL;
    aud_proc_sel_x64(60-32)      <= iHDMI13_PROC_OUT_SEL;
    aud_proc_sel_x64(61-32)      <= iHDMI13_PROC_OUT_SEL;
    aud_proc_sel_x64(62-32)      <= iHDMI13_PROC_OUT_SEL;
    --right
    aud_proc_sel_x64(59)         <= iHDMI13_PROC_OUT_SEL;
    aud_proc_sel_x64(60)         <= iHDMI13_PROC_OUT_SEL;
    aud_proc_sel_x64(61)         <= iHDMI13_PROC_OUT_SEL;
    aud_proc_sel_x64(62)         <= iHDMI13_PROC_OUT_SEL;   
    
    --hdmi1.3 audio pair out source map
    --right
    aud_chan_sel_x64(59-32)      <= "000";    
    aud_chan_sel_x64(60-32)      <= "001";    
    aud_chan_sel_x64(61-32)      <= "010";    
    aud_chan_sel_x64(62-32)      <= "011";
    --left
    aud_chan_sel_x64(59)         <= "000";    
    aud_chan_sel_x64(60)         <= "001";    
    aud_chan_sel_x64(61)         <= "010";    
    aud_chan_sel_x64(62)         <= "011";
    
    --Headphone source select
    aud_proc_sel_x64(63-32)      <= iHP_PROC_OUT_SEL;
    aud_chan_sel_x64(63-32)      <= iHP_PAIR_SRC_SEL;
    aud_proc_sel_x64(63)         <= iHP_PROC_OUT_SEL;
    aud_chan_sel_x64(63)         <= iHP_PAIR_SRC_SEL;
    
    --analog audio proc
    ANA_PROC_DATA:for i in 0 to 7 generate       
        
        ana_data_valid_in(i)    <= emb_aud_valid_x16(conv_integer(aud_proc_sel_x64(i+16)));     --left
        ana_chan_in(i)          <= emb_aud_chan_x16(conv_integer(aud_proc_sel_x64(i+16)));
        ana_data_in(i)          <= emb_aud_data_x16(conv_integer(aud_proc_sel_x64(i+16)));              
        ana_data_valid_in(i+8)  <= emb_aud_valid_x16(conv_integer(aud_proc_sel_x64(i+32+16)));  --right
        ana_data_in(i+8)        <= emb_aud_data_x16(conv_integer(aud_proc_sel_x64(i+32+16)));        
        ana_chan_in(i+8)        <= emb_aud_chan_x16(conv_integer(aud_proc_sel_x64(i+32+16)));
        
        analog_tx_data_conv_left :entity work.analog_tx_data_conv
        Port map(
        iSYS_CLK        => clk_48m,
        iSYS_RST        => '0',
        
        iCONV_SIG       => iAUD_TX_CONV_EN,
        iAUD_DATA_VALID => ana_data_valid_in(i),
        iAUD_CHAN       => ana_chan_in(i),
        iAUD_DATA_IN    => ana_data_in(i),
        
        oAUD_DATA_VALID => ana_data_valid_out(i),
        oAUD_CHAN       => ana_chan_out(i),
        oAUD_DATA_OUT   => ana_data_out(i)
         );
         
        analog_tx_data_conv_right :entity work.analog_tx_data_conv
        Port map(
        iSYS_CLK        => clk_48m,
        iSYS_RST        => '0',
        
        iCONV_SIG       => iAUD_TX_CONV_EN,
        iAUD_DATA_VALID => ana_data_valid_in(i+8),
        iAUD_CHAN       => ana_chan_in(i+8),
        iAUD_DATA_IN    => ana_data_in(i+8),
        
        oAUD_DATA_VALID => ana_data_valid_out(i+8),
        oAUD_CHAN       => ana_chan_out(i+8),
        oAUD_DATA_OUT   => ana_data_out(i+8)
        );
        --through analog_tx_data_conv,delay 1 audio sample
        process(clk_48m)
        begin
            if (clk_48m'event and clk_48m='1') then
                aud_proc_valid_x64(i+16)       <= ana_data_valid_out(i);      --analog left
                aud_proc_chan_x64(i+16)        <= ana_chan_out(i);
                aud_proc_data_x64(i+16)        <= ana_data_out(i); 
                aud_proc_valid_x64(i+32+16)    <= ana_data_valid_out(i+8);    --analog right    
                aud_proc_data_x64(i+32+16)     <= ana_data_out(i+8); 
                aud_proc_chan_x64(i+32+16)     <= ana_chan_out(i+8);  
            end if;
        end process;
    end generate ANA_PROC_DATA;          
     
    -- audio proc out source mux.16x64 
    AUD_PROC_MUX0:for i in 0 to 15 generate
    process(clk_48m)
    begin
        if (clk_48m'event and clk_48m='1') then
            aud_proc_valid_x64(i)       <= emb_aud_valid_x16(conv_integer(aud_proc_sel_x64(i)));
            aud_proc_chan_x64(i)        <= emb_aud_chan_x16(conv_integer(aud_proc_sel_x64(i)));
            aud_proc_data_x64(i)        <= emb_aud_data_x16(conv_integer(aud_proc_sel_x64(i)));
            aud_proc_cuvz_x64(i)        <= emb_aud_cuvz_x16(conv_integer(aud_proc_sel_x64(i))); 
        end if;
    end process;
    end generate AUD_PROC_MUX0;
    
    --16 to 23 assigned to analog left
    
    AUD_PROC_MUX2:for i in 24 to 47 generate
    process(clk_48m)
    begin
        if (clk_48m'event and clk_48m='1') then
            aud_proc_valid_x64(i)       <= emb_aud_valid_x16(conv_integer(aud_proc_sel_x64(i)));
            aud_proc_chan_x64(i)        <= emb_aud_chan_x16(conv_integer(aud_proc_sel_x64(i)));
            aud_proc_data_x64(i)        <= emb_aud_data_x16(conv_integer(aud_proc_sel_x64(i)));
            aud_proc_cuvz_x64(i)        <= emb_aud_cuvz_x16(conv_integer(aud_proc_sel_x64(i))); 
        end if;
    end process;
    end generate AUD_PROC_MUX2;    
    
    --32+16 to 32+16+8-1 analog right
    
    AUD_PROC_MUX4:for i in 56 to 63 generate
    process(clk_48m)
    begin
        if (clk_48m'event and clk_48m='1') then
            aud_proc_valid_x64(i)       <= emb_aud_valid_x16(conv_integer(aud_proc_sel_x64(i)));
            aud_proc_chan_x64(i)        <= emb_aud_chan_x16(conv_integer(aud_proc_sel_x64(i)));
            aud_proc_data_x64(i)        <= emb_aud_data_x16(conv_integer(aud_proc_sel_x64(i)));
            aud_proc_cuvz_x64(i)        <= emb_aud_cuvz_x16(conv_integer(aud_proc_sel_x64(i))); 
        end if;
    end process;
    end generate AUD_PROC_MUX4;
    
    -- 64 proc convert to tdm 64 channels
    aes_out_merge : entity work.aud_out_merge
    port map(
        -- General
        iAUD_CLK            => clk_48m,                     --49.152M 
        -- Audio Group Input
        iAUD_GRP_VALID      => aud_proc_valid_x64,
        iAUD_GRP_CHAN       => aud_proc_chan_x64,
        iAUD_GRP_DATA       => aud_proc_data_x64,
        iAUD_GRP_CUVZ       => aud_proc_cuvz_x64,
        
        -- audio out source selection register. x64
        iAUD_OUT_CHAN_SEL   => aud_chan_sel_x64,
        
        -- Video Output
        oAUD_VALID          => tdm_merge_valid,                   
        oAUD_CHAN           => tdm_merge_chan,
        oAUD_DATA           => tdm_merge_data,
        oAUD_CUVZ           => tdm_merge_cuvz
    );
    
    -------------------------------------------------------
    -- valid_in must be aligned with end of data_in/ch_in 
    -------------------------------------------------------
    aud_par2ser64 : entity work.par2ser64
    generic map( 
        I2Sen      => (gI2S_OUT_EN & x"0000"),
        AESen      => x"0000" & gAES_OUT_EN
    )
    port map(
        clk48m      => clk_48m,
        SmplRate    => "01",        --48K
        valid_in    => tdm_merge_valid,
        ch_in       => tdm_merge_chan,
        data_in     => tdm_merge_data,
        Cbit_in     => tdm_merge_cuvz(3),
        Ubit_in     => tdm_merge_cuvz(2),
        Vbit_in     => tdm_merge_cuvz(1),
        Zbit_in     => tdm_merge_cuvz(0),
        LRclk       => i2s_lrclk_out,
        Bclk        => i2s_bclk_out,
        Mclk        => i2s_mclk_out,
        I2S         => i2s_sdata_out,
        AES         => aes_out
    );
    aes_out_ch: for i in 0 to 7 generate
        oAES_OUT(i)    <= aes_out(i);
    end generate aes_out_ch; 
    
    i2s_out_ch: for i in 0 to 15 generate
        oI2S_MCLK(i)    <= i2s_mclk_out;
        oI2S_BCLK(i)    <= i2s_bclk_out;
        oI2S_LRCLK(i)   <= i2s_lrclk_out;
        oI2S_SDATA(i)   <= i2s_sdata_out(i+16);
    end generate i2s_out_ch; 
    
    ---------------------------------------------------------
    -- Debug Signals
    ---------------------------------------------------------      
--    process(clk_48m)
--    begin
--        if (clk_48m'event and clk_48m='1') then 
--            aud_proc_valid0  <= aud_proc_valid_x64(63);
--            aud_proc_chan0   <= aud_proc_chan_x64(63);
--            aud_proc_data0   <= aud_proc_data_x64(63);         
--        end if;
--    end process;

        
end rtl;
