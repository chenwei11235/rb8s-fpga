--*******************************************************************************************************************
--  Description:
--  only support yuv12bit format
------------------iTX_VID_DATA format----------------------
--YUV422 12bit: 96bit  84   72    60   48    36   24    12    0  | 
--                 Y0   Cb0   Y1   Cr0   Y2   Cb2   Y3   Cr2     | 4k 96bits
--YUV422 10bit:                                     19    9   0  | 
--                 --    --   --    --   --    --     Y0    C0   | hd,3g 20 bits
--                                                          C/Y  | sd, 10bits, CY multiplexed

    -------------oRX_VID_DATA format-----------------------
--YUV422 12bit: 96bit  84   72    60   48    36   24    12  0  | 
--                 Y0   Cb0   Y1   Cr0   Y2   Cb2   Y3   Cr2   | 4k 96bits
--YUV422 10bit:                                 19    10 9  0  | 
--                 --    --   --    --   --    --  Y0     C0   | hd,3g 20 bits
--                                                        Y/C  | sd 10bits

    --audio data form reference Description part of rx_axis_to_audio.vhd and tx_audio_to_axis.vhd
    
    -- tx audio channel map
    --audio bus:  iAUD_CH          0, 1, 2, 3, ....8, 9, 10,11
    --            iAUD_DATA        L1,L2,L3,L4,....R1,R2,R3,R4
    --axi stream£º oTX_AUD_tid     0, 1, 2, 3, 4, 5, 6, 7
    --             oTX_AUD_tdata   L1,R1,L2,R2,L3,R3,L4,R4
    
    -- rx audio channel map
    --axi stream£º iRX_AUD_tid     0, 1, 2, 3, 4, 5, 6, 7
    --             iRX_AUD_tdata   L1,R1,L2,R2,L3,R3,L4,R4
    --audio bus:  oAUD_CH          0, 1, 2, 3, ....8, 9, 10,11,....
    --            oAUD_DATA        L1,L2,L3,L4,....R1,R2,R3,R4,....
--      
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/09/13  LIGX        First draft
--  1.2     2017/12/18  ligx        Remove 150M to 100M clock_wizard in microblaze_ss,input 100M to microblaze_ss
--                                  Add tx_vid_std_sw for detect iTX_VID_STD changed, reset hdmi_tx_ss
--  1.3     2017/12/26  ligx        Add video_bus_swap module
--  1.4     2018/01/17  ZK          Add module sd_10to20b_fvh and modify the tx video bus to 27MHz-10b for SD format
--  1.5     2018/02/06  ligx        Add iic bus control signal
--  1.6     2018/03/05  ligx        Add vid_trs_emb module
--  1.7     2018/03/20  ligx        trigger microblaze interrupt on iic_cmd_trig risign edge
--  1.8     2018/03/21  ligx        Add oRX_VID_PRES port;remove oRX_VID_SOF/EOF/SOL/EOL port
--	1.9		2018/04/09	ligx		Add Tx acr parameter
--									update rx_axi_to_audio module ports,Add oRX_AUD_PRES port
--								    Add some debug signals
--  1.10    2018/04/12  ligx        remove oDEBUG_PIN; commented mark_debug signal
--  1.11    2018/04/12  ZK          Update the port for SD20TO10BIT
--  1.12    2018/04/16  ligx        re-organize code struction;merge rx/tx related code into rx_vid_top and tx_vid_top
--                                  fixed sd mode capture error in buffer Interleave mode
--  1.13    2018/04/16  ligx        oRX_AUD_PRES assigned by rx_state.aud_pres
--	1.14	2018/04/28	ligx		update tx_audio_axis module
--  1.15    2018/05/15  ligx        generate ACR parameter every 1ms
--  1.16    2018/06/04  ligx        Add rxpolarity_in and txpolarity_in ports in HDMI_SS for swapped differential data polarity
--  1.17    2018/06/06  ligx        Add tx_ss_rst and rx_ss_rst and connect to tx/rx aud_rst
--                                  Add watchdog reset prevent microblaze halt
--	1.18	2018/06/19	ligx		connect with rx_aud_err signal as mb interrupt request for decteting rx audio state changed
--									Add watchdog exception counter for debug
--  1.19    2018/07/12  ligx        Add iLM0397_MODE port for hdmi20_sdi4x sub board
--	1.20	2018/07/19	ligx		Add mb_watchdog_disable for microblaze debug
--  1.21    2018/09/05  ligx        Corrected Audio CTS/N value in 2160p50/60
--  1.22    2018/10/28  ZK          Modify reset mechanism of audio Tx and disable reset by silence
--  1.23    2018/10/31  ZK          Simplify reset mechanism for audio tx
--  1.24    2018/11/10  ZK          Assert tx audio reset by video format error to avoid audio channel shifting
--  1.25    2019/02/12  ligx        Support rx video rgb color format
--  1.26    2019/10/25  ligx        Support rx 4K RGB standard
--*******************************************************************************************************************

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

library UNISIM;
use UNISIM.VComponents.all;

library work;
use work.hdmi20_pkg.all;
use work.smpte_4k_pkg.all;
entity HDMI_TOP is
    port (
        iSYSTEM_RST             : in    std_logic;  --active high
        --tx video bus
        iTX_VID_RST             : in    std_logic;
        iTX_VID_CLK             : in    std_logic;  --run at 150m   
        iTX_VID_EN              : in    std_logic;  --clk & clk_en: clock of video bus,27M in sd;74.25M in hd;148.5M in 3g and 4k
        iTX_VID_DATA            : in    std_logic_vector(95 downto 0);
        iTX_VID_FVH             : in    std_logic_vector(2 downto 0);  --aligned to  iTX_VID_DATA
        iTX_VID_STD             : in    std_logic_vector(8 downto 0);
        --tx audio bus
        iTX_AUD_CLK48M          : in    std_logic;  --aud_clk 49.152M 
        iTX_AUD_RST             : in    std_logic;  --active high
        iTX_AUD_VALID           : in    std_logic;  
        iTX_AUD_CHAN            : in    std_logic_vector(3 downto 0);   --max 8 audio channel in hdmi,compatible with 16 channels
        iTX_AUD_DATA            : in    std_logic_vector(27 downto 0);  --cuvz  & 24bit audio data
        
        oAXI_CLK_OUT            : out   std_logic;  --always is 100M,drive axi lite bus 
        iCLK_100M               : in    std_logic;  -- only for microblaze and axi               
        iCLK_150M               : in    std_logic;  --used as rx video and rx audio clock      
        --rx video bus 
        iRX_VID_RST             : in    std_logic;
        oRX_VID_EN              : out   std_logic;  --27M in sd;74.25M in hd;148.5M in 3g and 4k
        oRX_VID_DATA            : out   std_logic_vector(95 downto 0);  --same as iTX_VID_DATA format
        oRX_VID_FVH             : out   std_logic_vector(2 downto 0);
        oRX_VID_STD             : out   std_logic_vector(8 downto 0);   -- generated by microblaze via register update
        oRX_VID_PRES            : out   std_logic;
        oRX_VID_4K              : out   std_logic;                       --1:indicate rx video standard is 4K .0:none 4K
        --rx audio bus 
        iRX_AUD_RST             : in    std_logic;                      --audio processor reset,active high
        oRX_AUD_VALID           : out   std_logic;                      --1: valid
        oRX_AUD_CHAN            : out   std_logic_vector(3 downto 0);   --0, 1, 2, 3,.... 8, 9, 10, 11 <=> L1,L2,L3,L4,....R1,R2,R3, R4           
        oRX_AUD_DATA            : out   std_logic_vector(27 downto 0);  --cuvz  & 24bit audio data
        oRX_AUD_PRES            : out   std_logic_vector(3 downto 0);
        
        -- Register Bus
        -----------  connect with register bus ---------------              
        iHDMI_CTRL              : in    tHDMI20_ctrl;        --hdmi rx control register        
        oHDMI_RX_STATE          : out   tHDMI20_IN_state;       --hdmi tx state register
        oHDMI_TX_STATE          : out   tHDMI20_OUT_state;      --hdmi tx state register
        oMB_VERSION             : out   std_logic_vector(31 downto 0);  --microblaze version,BCD code,yymmddss
        oHDMI_STATE_UPDATED     : out   std_logic;             --high indicate hdmi oHDMI_RX_STATE and oHDMI_TX_STATE have changed,need read them
        -----------------------  iic bus ----------------------- 
        iIIC_BUS_CTRL           : in    std_logic_vector(31 downto 0);          --bit0:ctrl_en
                                                                                  --bit1:init_irq
                                                                                  --bit2:cmd_trig; trigger on rising edge of cmd_trig
                                                                                  --bit3:r/w  0:write; 1:read
                                                                                  --bit15-8: slv_addr
                                                                                  --bit23-16:reg_addr
                                                                                  --bit31-24:wr_data
        oIIC_BUS_BUSY           : out   std_logic;                              --1:iic bus is busy
        oIIC_BUS_RDATA          : out   std_logic_vector(7 downto 0);          --0: iic read data
        
        -----------------------  sdi sub card lm0397  ---------------------
        iLM0397_MODE            : in    std_logic_vector(7 downto 0);   --1:cd  0:eq
        
        ---------------------------------------------------------
        --external port
        ---------------------------------------------------------
        -----------------------SI5324 related signal-------------------
        iTX_MGTREFCLK1_P        : in    std_logic;      --from si5324 clkout1,61.25M in sd,148.5M in other standards
        iTX_MGTREFCLK1_N        : in    std_logic; 
        iSI5324_LOL             : in    std_logic;     --si5324 pll loss of lock,0:pll locked; 1:pll unlocked
        oSI5324_RST_N           : out   std_logic;     --active low,to si5324 reset port
        ---------------------hdmi tx port to hdmi cable------------------------
        oTX_TMDS_CLK_P          : out   std_logic;    --to hdmi clk channel
        oTX_TMDS_CLK_N          : out   std_logic;
        oTX_TMDS_OUT_P          : out   std_logic_vector ( 2 downto 0 ); --to hdmi data channel
        oTX_TMDS_OUT_N          : out   std_logic_vector ( 2 downto 0 );
        oTX_TMDS_CLK            : out   std_logic;      --frequency equal to oTX_TMDS_CLK_P/N
        ioTX_DDC_SCL            : inout std_logic;      --to ddc channel
        ioTX_DDC_SDA            : inout std_logic;
        iTX_HDMI_HPD            : in    std_logic;      --from hdmi cable hot plug  ,active low             
        ---------------------dru clock ---------------------------- 
        iDRU_CLK_IN_P           : in    std_logic;      --dru clk,from other GTE
        iDRU_CLK_IN_N           : in    std_logic;      --dru clk,from other GTE   
        
        ---------------------hdmi rx/tx differential polarity control----------------------------  
        --0: Not inverted.  RXP is positive and RXN is negative.
        --1: Inverted.      RXP is negative and RXN is positive.
        rxpolarity_in           : in STD_LOGIC_VECTOR ( 2 downto 0 );        
        txpolarity_in           : in STD_LOGIC_VECTOR ( 2 downto 0 ); 
           
        ---------------------hdmi rx port from cable----------------------------      
        iRX_MGTREFCLK0_P        : in std_logic;         --from hdmi clk channel
        iRX_MGTREFCLK0_N        : in std_logic;
        iRX_TMDS_IN_P           : in std_logic_vector ( 2 downto 0 );   --from hdim data channel
        iRX_TMDS_IN_N           : in std_logic_vector ( 2 downto 0 );
        ioRX_DDC_SCL            : inout std_logic;      --rx ddc channel
        ioRX_DDC_SDA            : inout std_logic;
        oRX_HDMI_HPD            : out std_logic;        --when iRX_DET_IN assert,oRX_HDMI_HPD output high
        iRX_DET_IN              : in std_logic;         --detect hdmi 5v,active low
        --------------------hdmi rx recovered clock----------------------
        oRX_TMDS_CLK            : out   std_logic;      --singal port clock        
        oRX_TMDS_CLK_P          : out   std_logic;      --differential clock;HDMI recovered clock,from vphy rx_tmds_clk port
        oRX_TMDS_CLK_N          : out   std_logic;
         
        ---------------------EXT IIC TO OFFCHIP SI5324 and dp159 ------------------------------------------
        ioEXT_IIC_SCL           : inout std_logic;      --
        ioEXT_IIC_SDA           : inout std_logic;  
        
        iUART_RX                : in    std_logic;  --for microblaze debug
        oUART_TX                : out   std_logic;
        
        iDEBUG                  : in    std_logic_vector(31 downto 0);   --bit8: cpu_rst;    bit9: system_rst; 
        oDEBUG                  : out   std_logic_vector(31 downto 0) 
    );
end HDMI_TOP;

architecture    RTL of HDMI_TOP is

component HDMI_SS_wrapper
    port (
        oAXI_CLK_OUT            : out std_logic;
        M_AXI_REG_GRP_araddr    : out STD_LOGIC_VECTOR ( 31 downto 0 );
        M_AXI_REG_GRP_arprot    : out STD_LOGIC_VECTOR ( 2 downto 0 );
        M_AXI_REG_GRP_arready   : in STD_LOGIC;
        M_AXI_REG_GRP_arvalid   : out STD_LOGIC;
        M_AXI_REG_GRP_awaddr    : out STD_LOGIC_VECTOR ( 31 downto 0 );
        M_AXI_REG_GRP_awprot    : out STD_LOGIC_VECTOR ( 2 downto 0 );
        M_AXI_REG_GRP_awready   : in STD_LOGIC;
        M_AXI_REG_GRP_awvalid   : out STD_LOGIC;
        M_AXI_REG_GRP_bready    : out STD_LOGIC;
        M_AXI_REG_GRP_bresp     : in STD_LOGIC_VECTOR ( 1 downto 0 );
        M_AXI_REG_GRP_bvalid    : in STD_LOGIC;
        M_AXI_REG_GRP_rdata     : in STD_LOGIC_VECTOR ( 31 downto 0 );
        M_AXI_REG_GRP_rready    : out STD_LOGIC;
        M_AXI_REG_GRP_rresp     : in STD_LOGIC_VECTOR ( 1 downto 0 );
        M_AXI_REG_GRP_rvalid    : in STD_LOGIC;
        M_AXI_REG_GRP_wdata     : out STD_LOGIC_VECTOR ( 31 downto 0 );
        M_AXI_REG_GRP_wready    : in STD_LOGIC;
        M_AXI_REG_GRP_wstrb     : out STD_LOGIC_VECTOR ( 3 downto 0 );
        M_AXI_REG_GRP_wvalid    : out STD_LOGIC;
        
        --------------------rx audio port---------------------        
        iRX_AUDIO_AXIS_CLK      : in  STD_LOGIC;
        iRX_AUDIO_AXIS_RSTN     : in  STD_LOGIC;
        RX_AUDIO_OUT_tdata      : out STD_LOGIC_VECTOR ( 31 downto 0 );
        RX_AUDIO_OUT_tid        : out STD_LOGIC_VECTOR ( 2 downto 0 );
        RX_AUDIO_OUT_tready     : in STD_LOGIC;
        RX_AUDIO_OUT_tvalid     : out STD_LOGIC;        
        --------------------rx video port---------------------  
        iRX_VID_AXIS_CLK        : in STD_LOGIC;
        iRX_VID_RST_N           : in STD_LOGIC;
        RX_VIDEO_OUT_tdata      : out STD_LOGIC_VECTOR ( 71 downto 0 );
        RX_VIDEO_OUT_tlast      : out STD_LOGIC;
        RX_VIDEO_OUT_tready     : in STD_LOGIC;
        RX_VIDEO_OUT_tuser      : out STD_LOGIC;
        RX_VIDEO_OUT_tvalid     : out STD_LOGIC;
        oRX_FID                 : out STD_LOGIC;
        oRX_VIDEO_CLK           : out STD_LOGIC;
        
        ---------------------tx audio port------------------
        iTX_AUDIO_AXIS_CLK      : in std_logic;
        iTX_AUDIO_AXIS_RSTN     : in std_logic;
        TX_AUDIO_IN_tdata       : in STD_LOGIC_VECTOR ( 31 downto 0 );
        TX_AUDIO_IN_tid         : in STD_LOGIC_VECTOR ( 2 downto 0 );
        TX_AUDIO_IN_tready      : out STD_LOGIC;
        TX_AUDIO_IN_tvalid      : in STD_LOGIC;
        iTX_FID                 : in STD_LOGIC;
        acr_cts                 : in STD_LOGIC_VECTOR ( 19 downto 0 );
        acr_n                   : in STD_LOGIC_VECTOR ( 19 downto 0 );
        acr_valid               : in STD_LOGIC;        
        --------------------tx audio port---------------------  
        iTX_VID_AXIS_CLK        : in STD_LOGIC;
        iTX_VID_RST_N           : in STD_LOGIC;
        TX_VIDEO_IN_tdata       : in STD_LOGIC_VECTOR ( 71 downto 0 );
        TX_VIDEO_IN_tlast       : in STD_LOGIC;
        TX_VIDEO_IN_tready      : out STD_LOGIC;
        TX_VIDEO_IN_tuser       : in STD_LOGIC;
        TX_VIDEO_IN_tvalid      : in STD_LOGIC;       
        oTX_VIDEO_CLK           : out STD_LOGIC;
        oTX_SS_LOCKED           : out STD_LOGIC;  
        
        ----------debug uart--------------------
        dbg_uart_rxd            : in    STD_LOGIC;
        dbg_uart_txd            : out   STD_LOGIC; 
        
        iCPU_RST                : in    STD_LOGIC;
        iCLK_IN                 : in    STD_LOGIC;
        iDCM_LOCKED             : in 	STD_LOGIC;
        iREG_IRQ                : in    STD_LOGIC_VECTOR ( 0 to 0 );        
       
        ------------------hdmi rx channel--------------------
        iCABLE_DET              : in    STD_LOGIC;
        oRX_HPD_OUT             : out STD_LOGIC;
        iRX_MGTREFCLK0_P        : in    STD_LOGIC;
        iRX_MGTREFCLK0_N        : in    STD_LOGIC;
        iRX_TMDS_IN_P           : in    STD_LOGIC_VECTOR ( 2 downto 0 );
        iRX_TMDS_IN_N           : in    STD_LOGIC_VECTOR ( 2 downto 0 );
        oRX_TMDS_CLK_P          : out   STD_LOGIC;    --recovered clock from HDMI receiver channel,differential pairs
        oRX_TMDS_CLK_N          : out   STD_LOGIC;
        oRX_TMDS_CLK            : out   STD_LOGIC;    --recovered clock from HDMI receiver channel,single port
        ------------------hdmi rx dru clock--------------------
        iDRU_CLK_IN_P           : in    std_logic;      --dru clk,from other GTE
        iDRU_CLK_IN_N           : in    std_logic;      --dru clk,from other GTE
               
        ------------------hdmi rx ddc channel--------------------
        rx_ddc_scl_io           : inout STD_LOGIC;
        rx_ddc_sda_io           : inout STD_LOGIC;
        ------------------hdmi tx channel--------------------
        iTX_HPD                 : in STD_LOGIC;
        iTX_MGTREFCLK1_P        : in STD_LOGIC;
        iTX_MGTREFCLK1_N        : in STD_LOGIC;         
        oTX_TMDS_CLK_P          : out STD_LOGIC;       
        oTX_TMDS_CLK_N          : out STD_LOGIC; 
        oTX_TMDS_OUT_P          : out STD_LOGIC_VECTOR ( 2 downto 0 );       
        oTX_TMDS_OUT_N          : out STD_LOGIC_VECTOR ( 2 downto 0 );
        oTX_TMDS_CLK            : out   std_logic;      --singal port clock
        
        rxpolarity_in           : in STD_LOGIC_VECTOR ( 2 downto 0 );
        txpolarity_in           : in STD_LOGIC_VECTOR ( 2 downto 0 );
        
        ------------------hdmi tx ddc channel--------------------
        tx_ddc_scl_io           : inout STD_LOGIC;
        tx_ddc_sda_io           : inout STD_LOGIC;
        ------------------extern iic--------------------
        iic_scl_io              : inout STD_LOGIC;
        iic_sda_io              : inout STD_LOGIC;      
        ------------------si5324 control signal--------------------
        iTX_REFCLK_RDY          : in STD_LOGIC  --connect to si5324 pll locked
    );
end component;

component conf_reg_remap 
    generic (
        gREG_WIDTH          : integer   := 64
    );   
    port (        
        -----------  connect with register bus ---------------  
        iREG_CLK            : in    std_logic; 
        oHDMI_CTRL          : out   std_logic_vector(31 downto 0);
        oCTRL_IRQ           : out   std_logic;
        iRX_STATE           : in    std_logic_vector(gREG_WIDTH-1 downto 0);
        iTX_STATE           : in    std_logic_vector(gREG_WIDTH-1 downto 0);
        
        iHDMI_CTRL          : in    tHDMI20_ctrl;
        oHDMI_RX_STATE      : out   tHDMI20_IN_state;
        oHDMI_TX_STATE      : out   tHDMI20_OUT_state
    );
end component;

    signal  system_rst      : std_logic;
    signal  system_rst_n    : std_logic;
    signal  si5324_int_rstn : std_logic;
    signal  tx_ss_rst       : std_logic;
    signal  rx_ss_rst       : std_logic;
        
    signal  vid_rst         : std_logic;
    signal  cpu_rst         : std_logic;
    signal  dcm_locked      : std_logic;
    signal  rx_vid_rst      : std_logic;
    signal  tx_vid_rst      : std_logic;
    signal  aud_rx_rst      : std_logic;
    signal  aud_tx_rst      : std_logic;
    signal  aud_rx_rstn     : std_logic;
    signal  aud_tx_rstn     : std_logic;
    signal  rx_vidstream_rstn    : std_logic;
    signal  tx_vidstream_rstn    : std_logic;
    signal  tx_ss_locked    : std_logic;
    
    constant  watchdog_overtime   : std_logic_vector(19 downto 0) := x"01387";  --5S
    constant  TIMER_1MS_UP        : std_logic_vector(19 downto 0) := x"1869F";
    signal  clk_100m_cnt        : std_logic_vector(19 downto 0);
    signal  timer_1ms           : std_logic;
    
    signal  watchdog_en         : std_logic;        --controlled by microblaze
    signal  watchdog_disable    : std_logic;        --controller by pcie register
    signal  clr_watchdog        : std_logic;         --controlled by microblaze
    signal  clr_watchdog_d1     : std_logic;
    signal  watchdog_cnt        : std_logic_vector(19 downto 0);  --every 1ms increased 1 by FPGA
    signal  watchdog_exception  : std_logic;                        --reset microblaze 5s without clear watchdog continuously
    signal  watchdog_exp_cnt    : std_logic_vector(15 downto 0);    
    
    signal  mb_axi_clk      : std_logic;
    signal  mb_interrupt    : std_logic;
    signal  axi_m_araddr    : std_logic_vector(31 downto 0);
    signal  axi_m_arready   : std_logic;
    signal  axi_m_arvalid   : std_logic;
    signal  axi_m_awready   : std_logic;
    signal  axi_m_awvalid   : std_logic;
    signal  axi_m_bready    : std_logic;
    signal  axi_m_bvalid    : std_logic;
    signal  axi_m_rready    : std_logic;
    signal  axi_m_rvalid    : std_logic;
    signal  axi_m_wready    : std_logic;
    signal  axi_m_wvalid    : std_logic;
    signal  axi_m_awaddr    : std_logic_vector(31 downto 0);
    signal  axi_m_rdata     : std_logic_vector(31 downto 0);
    signal  axi_m_wdata     : std_logic_vector(31 downto 0);
    signal  axi_m_bresp     : std_logic_vector(1 downto 0);
    signal  axi_m_rresp     : std_logic_vector(1 downto 0);
    signal  axi_m_wstrb     : std_logic_vector(3 downto 0);
    
    signal  para_update_int_reg : std_logic_vector(0 downto 0);
    signal  reg_waddr       : std_logic_vector(31 downto 0);
    signal  reg_wen         : std_logic;
    signal  reg_wen_be      : std_logic_vector(3 downto 0);
    signal  reg_wdata       : std_logic_vector(31 downto 0);
    signal  reg_ren         : std_logic;
    signal  reg_raddr       : std_logic_vector(31 downto 0);
    signal  reg_rdata       : std_logic_vector(31 downto 0);    
    
    signal  rx_video_clk    : std_logic;
    signal  rx_tmds_clk     : std_logic;
    signal  rx_tmds_clk_cnt : std_logic_vector(31 downto 0);
    signal  tx_video_clk    : std_logic;
    signal  si5324_rst_n    : std_logic_vector(0 downto 0);
    signal  si5324_ref_clk  : std_logic;
    signal  si5324_lol      : std_logic;
    signal  si5324rstn      : std_logic;
    signal  rx_tmds_clk_p   : std_logic;
    signal  rx_tmds_clk_n   : std_logic;
    
    signal  dbg_uart_rx     : std_logic;
    signal  dbg_uart_tx     : std_logic;
    
    signal  rx_aud_axi_clk  : std_logic;
    signal  tx_aud_axi_clk  : std_logic;    
    
    signal  aud_rx_tid      : std_logic_vector(2 downto 0);
    signal  aud_rx_tvalid   : std_logic;
    signal  aud_rx_tready   : std_logic;
    signal  aud_rx_tdata    : std_logic_vector(31 downto 0);
    
    signal  aud_rx_changed  : std_logic;
    signal  aud_rx_err      : std_logic;
    signal  aud_rx_err_d1   : std_logic;
    signal  aud_rx_err_d2   : std_logic;
    
    signal  aud_rx_acr_cts  : std_logic_vector ( 19 downto 0 );
    signal  aud_rx_acr_n    : std_logic_vector ( 19 downto 0 );
    signal  aud_rx_acr_valid  : std_logic;
    
    signal  aud_tx_tid      : std_logic_vector(2 downto 0);
    signal  aud_tx_tvalid   : std_logic;
    signal  aud_tx_tready   : std_logic;
    signal  aud_tx_tdata    : std_logic_vector(31 downto 0);
    
    signal  aud_tx_acr_cts  : std_logic_vector(19 downto 0);
    signal  aud_tx_acr_n    : std_logic_vector(19 downto 0);
    signal  aud_tx_acr_valid: std_logic;   
    signal  tx_aud_smpl_cnt : std_logic_vector(7 downto 0); 
    signal  tx_audio_err    : std_logic;
      
    signal  vid_tx_tdata    : std_logic_vector(71 downto 0); 
    signal  vid_tx_tlast    : std_logic; 
    signal  vid_tx_tready   : std_logic;
    signal  vid_tx_tuser    : std_logic;
    signal  vid_tx_tvalid   : std_logic;
    signal  vid_tx_fid      : std_logic;
    signal  vid_rx_tdata    : std_logic_vector(71 downto 0); 
    signal  vid_rx_tlast    : std_logic; 
    signal  vid_rx_tready   : std_logic;
    signal  vid_rx_tuser    : std_logic;
    signal  vid_rx_tvalid   : std_logic;
    signal  vid_rx_fid      : std_logic;    
    
    signal tx_vid_std_whole     : std_logic;
    signal tx_vid_std_sd        : std_logic;
    signal tx_vid_std_hd        : std_logic;
    signal tx_vid_std_3g        : std_logic;
    signal tx_vid_std_4k        : std_logic;    
    
    signal rx_vid_chromaticity_2020 : std_logic;
    signal rx_vid_color_type    : std_logic;
    signal rx_vid_rgb_full_range: std_logic;
    
    signal  hdmi_ctrl_vec   : std_logic_vector(31 downto 0); 
    signal  rx_state_vec    : std_logic_vector(63 downto 0); 
    signal  tx_state_vec    : std_logic_vector(63 downto 0);
  
    signal  hdmi_ctrl       : tHDMI20_ctrl;     
    signal  rx_state        : tHDMI20_IN_state;
    signal  tx_state        : tHDMI20_OUT_state;  
    
    signal  iic_cmd_trig    : std_logic;
    signal  iic_cmd_trig_d1 : std_logic;
    signal  iic_cmd_trig_d2 : std_logic;
    signal  iic_cmd_trig_up : std_logic;
    
    signal  aud_rx_debug_sig: std_logic_vector(7 downto 0);
    
    signal aud_tx_rstcnt    : std_logic_vector(10 downto 0);
    signal aud_tx_axis_rst  : std_logic;
    signal tx_vid_err       : std_logic;
    
    attribute mark_debug : string;
--    attribute mark_debug of iic_cmd_trig          : signal is "true"; 
--    attribute mark_debug of vid_trs_emb_vdin      : signal is "true";
--    attribute mark_debug of vid_trs_emb_fvhin     : signal is "true"; 
--    attribute mark_debug of aud_rx_tid     : signal is "true"; 
--    attribute mark_debug of aud_rx_tdata     : signal is "true"; 
--    attribute mark_debug of aud_rx_tvalid     : signal is "true"; 
--    attribute mark_debug of aud_rx_tready     : signal is "true";     
--    attribute mark_debug of vid_trs_emb_vdout     : signal is "true";     
--    attribute mark_debug of vid_trs_emb_fvhout    : signal is "true";     
--    attribute mark_debug of oRX_VID_EN            : signal is "true";   
--    attribute mark_debug of oRX_VID_DATA          : signal is "true"; 
--    attribute mark_debug of oRX_VID_FVH           : signal is "true";   

--    attribute mark_debug of aud_rx_err          : signal is "true"; 
--    attribute mark_debug of aud_rx_changed      : signal is "true";
   
begin  

    system_rst              <= iSYSTEM_RST;
    system_rst_n            <= not system_rst;
    oHDMI_STATE_UPDATED     <= tx_state.reg_updated or rx_state.reg_updated;            --microblaze set to high after update hdmi state register
    si5324_lol              <= not iSI5324_LOL;  --
    oSI5324_RST_N           <= si5324rstn;       
    cpu_rst                 <= system_rst or watchdog_exception;
    aud_rx_rst              <= system_rst or hdmi_ctrl.hdmiin_aud_reset or iRX_AUD_RST or (not rx_state.vid_pres) or rx_ss_rst;
--    aud_tx_rst              <= system_rst or hdmi_ctrl.hdmiout_aud_reset or iTX_AUD_RST or tx_ss_rst or tx_audio_err;
    aud_rx_rstn             <= not aud_rx_rst;
    aud_tx_rstn             <= not aud_tx_rst;
    rx_vid_rst              <= system_rst or hdmi_ctrl.hdmiin_vid_reset or iRX_VID_RST;
    tx_vid_rst              <= system_rst or hdmi_ctrl.hdmiout_vid_reset or iTX_VID_RST;
    rx_vidstream_rstn       <= not rx_vid_rst;
    tx_vidstream_rstn       <= not tx_vid_rst;
    
    tx_vid_std_4k           <= vidStd_is_rate_6Gb(iTX_VID_STD) or vidStd_is_rate_12Gb(iTX_VID_STD); --UHD AND FILM
    tx_vid_std_whole        <= vidStd_is_framerate_whole(iTX_VID_STD);   
    tx_vid_std_sd           <= vidStd_is_rate_SD(iTX_VID_STD);
    tx_vid_std_hd           <= vidStd_is_rate_HD(iTX_VID_STD);
    tx_vid_std_3g           <= vidStd_is_rate_3Gb(iTX_VID_STD);
    
    rx_aud_axi_clk          <= iCLK_150M;           --only for high sample rate,,don't be related with external audio clock
    tx_aud_axi_clk          <= iTX_AUD_CLK48M;      --generate 48K sample rate clock
    oAXI_CLK_OUT            <= mb_axi_clk;          --
    dcm_locked              <= not cpu_rst;
    
    -- tx audio reset control
    process(iCLK_100M)
    begin
        if (iCLK_100M'event and iCLK_100M='1') then
            if (system_rst='1' or tx_ss_rst='1' or tx_vid_err='1' or hdmi_ctrl.hdmiout_aud_reset='1') then
                aud_tx_rstcnt   <= (others=>'1');
            elsif (timer_1ms='1' and aud_tx_rstcnt(aud_tx_rstcnt'high)='1') then
                aud_tx_rstcnt   <= aud_tx_rstcnt - '1';
            end if;
            
            aud_tx_rst      <= aud_tx_rstcnt(aud_tx_rstcnt'high) and aud_tx_rstcnt(aud_tx_rstcnt'high-1);
            aud_tx_axis_rst <= aud_tx_rstcnt(aud_tx_rstcnt'high);
        end if;
    end process;
    oDEBUG(30)      <= aud_tx_rst;
    oDEBUG(31)      <= aud_tx_axis_rst;
                  
    process(mb_axi_clk) 
    begin
        if(mb_axi_clk'event and mb_axi_clk = '1') then
            iic_cmd_trig    <= iIIC_BUS_CTRL(2);
            iic_cmd_trig_d1 <= iic_cmd_trig;
            iic_cmd_trig_d2 <= iic_cmd_trig_d1;
            if(iic_cmd_trig_d1 = '1' and iic_cmd_trig_d2 = '0') then  --rising edge of iic_cmd_trig
                iic_cmd_trig_up <= '1';
            else
                iic_cmd_trig_up <= '0';
            end if;
        end if;
    end process;   
    
     
    para_update_int_reg(0)  <= mb_interrupt or iic_cmd_trig_up or aud_rx_changed;    
    
    --SET ACR(audio clock regeneration parameter),fix 48k audio sample rate
    --128*Faud_smpl=Ftmds*N/CTS
    process(iTX_AUD_CLK48M)
    begin
        if(iTX_AUD_CLK48M'event and iTX_AUD_CLK48M = '1') then
            if(tx_vid_std_sd = '1') then                                --27m
                aud_tx_acr_cts  <= x"06978";
            elsif(tx_vid_std_whole = '0') then
                if(vidStd_is_rate_12Gb(iTX_VID_STD) = '1') then        --594/1.001
                    aud_tx_acr_cts  <= x"89544";
                elsif(vidStd_is_rate_6Gb(iTX_VID_STD) = '1') then      --297/1.001m
                    aud_tx_acr_cts  <= x"486ff";
                elsif(tx_vid_std_3g = '1') then                        --148.5/1.001m
                    aud_tx_acr_cts  <= x"24380";
                elsif(tx_vid_std_hd = '1') then                        --74.25/1.001m
                    aud_tx_acr_cts  <= x"121c0";
                end if;
            else
                if(vidStd_is_rate_12Gb(iTX_VID_STD) = '1') then         --594m
                    aud_tx_acr_cts  <= x"91050";
                elsif(vidStd_is_rate_6Gb(iTX_VID_STD) = '1') then       --297m
                    aud_tx_acr_cts  <= x"48828";
                elsif(tx_vid_std_3g = '1') then                         --148.5m
                    aud_tx_acr_cts  <= x"24414";
                elsif(tx_vid_std_hd = '1') then                         --74.25m
                    aud_tx_acr_cts  <= x"1220A";
                end if;
            end if;
            
            if(tx_vid_std_whole = '0') then
                if(tx_vid_std_hd = '1') then                            --74.25/1.001m
                    aud_tx_acr_n  <= x"02d80";
                else                                                    --297/1.001m ;148.5/1.001m
                    aud_tx_acr_n  <= x"016c0";
                end if;
             else
                aud_tx_acr_n    <=  x"01800";       --6144
             end if;
        end if;
    end process;
    --generate aud_tx_acr_valid plus every 1ms                  
    process(iTX_AUD_CLK48M)
    begin
        if(iTX_AUD_CLK48M'event and iTX_AUD_CLK48M = '1') then
            if(iTX_AUD_CHAN = "0000" and iTX_AUD_VALID = '1') then                
                if(tx_aud_smpl_cnt = x"30") then
                    aud_tx_acr_valid    <= '1';
                    tx_aud_smpl_cnt     <= (others=>'0');
                else
                    tx_aud_smpl_cnt     <= tx_aud_smpl_cnt + '1';
                    aud_tx_acr_valid    <= '0';
                end if;
            end if;
        end if;
    end process;        
    
    HDMI_SS_wrapper_inst : HDMI_SS_wrapper 
    port map (
        oAXI_CLK_OUT            => mb_axi_clk,  --must run at 100M,drive axi lite of hdmi_rxss/hdmi_txss/hdmi_vphy
        ---------------axi4 lite register group---------------
        M_AXI_REG_GRP_araddr    =>  axi_m_araddr,
        M_AXI_REG_GRP_arprot    =>  open,
        M_AXI_REG_GRP_arready   =>  axi_m_arready,  
        M_AXI_REG_GRP_arvalid   =>  axi_m_arvalid,
        M_AXI_REG_GRP_awaddr    =>  axi_m_awaddr,
        M_AXI_REG_GRP_awprot    =>  open,
        M_AXI_REG_GRP_awready   =>  axi_m_awready,
        M_AXI_REG_GRP_awvalid   =>  axi_m_awvalid,
        M_AXI_REG_GRP_bready    =>  axi_m_bready,
        M_AXI_REG_GRP_bresp     =>  axi_m_bresp,
        M_AXI_REG_GRP_bvalid    =>  axi_m_bvalid,
        M_AXI_REG_GRP_rdata     =>  axi_m_rdata,
        M_AXI_REG_GRP_rready    =>  axi_m_rready,
        M_AXI_REG_GRP_rresp     =>  axi_m_rresp,
        M_AXI_REG_GRP_rvalid    =>  axi_m_rvalid,
        M_AXI_REG_GRP_wdata     =>  axi_m_wdata,
        M_AXI_REG_GRP_wready    =>  axi_m_wready,
        M_AXI_REG_GRP_wstrb     =>  axi_m_wstrb,
        M_AXI_REG_GRP_wvalid    =>  axi_m_wvalid,
        
        -----------------rx stream audio ---------------------
        iRX_AUDIO_AXIS_CLK      => rx_aud_axi_clk,
        iRX_AUDIO_AXIS_RSTN     => aud_rx_rstn,
        RX_AUDIO_OUT_tdata      => aud_rx_tdata,
        RX_AUDIO_OUT_tid        => aud_rx_tid,
        RX_AUDIO_OUT_tready     => aud_rx_tready,
        RX_AUDIO_OUT_tvalid     => aud_rx_tvalid,
        -----------------rx stream video ---------------------
        iRX_VID_AXIS_CLK        => rx_video_clk,
        iRX_VID_RST_N           => rx_vidstream_rstn,
        RX_VIDEO_OUT_tdata      => vid_rx_tdata,
        RX_VIDEO_OUT_tlast      => vid_rx_tlast,
        RX_VIDEO_OUT_tready     => vid_rx_tready,
        RX_VIDEO_OUT_tuser      => vid_rx_tuser,
        RX_VIDEO_OUT_tvalid     => vid_rx_tvalid,
        oRX_FID                 => vid_rx_fid,        
        oRX_VIDEO_CLK           => rx_video_clk,  --rx video clock;half of video rate
        
        -----------------tx axi stream audio ---------------------
        iTX_AUDIO_AXIS_CLK      => tx_aud_axi_clk,
        iTX_AUDIO_AXIS_RSTN     => aud_tx_rstn,
        TX_AUDIO_IN_tdata       => aud_tx_tdata,
        TX_AUDIO_IN_tid         => aud_tx_tid,
        TX_AUDIO_IN_tready      => aud_tx_tready,
        TX_AUDIO_IN_tvalid      => aud_tx_tvalid,
        acr_cts                 => aud_tx_acr_cts,
        acr_n                   => aud_tx_acr_n,
        acr_valid               => aud_tx_acr_valid,       
        -----------------rx axi stream video ---------------------
        iTX_VID_AXIS_CLK        => tx_video_clk,
        iTX_VID_RST_N           => tx_vidstream_rstn,
        TX_VIDEO_IN_tdata       => vid_tx_tdata,
        TX_VIDEO_IN_tlast       => vid_tx_tlast,
        TX_VIDEO_IN_tready      => vid_tx_tready,
        TX_VIDEO_IN_tuser       => vid_tx_tuser,
        TX_VIDEO_IN_tvalid      => vid_tx_tvalid,        
        iTX_FID                 => vid_tx_fid,
        oTX_VIDEO_CLK           => tx_video_clk,  
        
        -----------------microblaze signal ---------------------
        iCLK_IN                 => iCLK_100M,  --microblaze system clock
        iCPU_RST                => cpu_rst,    --microblaze system reset   
        iDCM_LOCKED             => dcm_locked, 
        iREG_IRQ                => para_update_int_reg,   --axi register update irq
             
         -----------------hdmi rx channel ---------------------
        oRX_HPD_OUT             => oRX_HDMI_HPD,    --hot plug detect
        iCABLE_DET              => iRX_DET_IN,      --detect +5v  
        iRX_TMDS_IN_P           => iRX_TMDS_IN_P,       --hdmi rx data channel
        iRX_TMDS_IN_N           => iRX_TMDS_IN_N,
        iRX_MGTREFCLK0_P        => iRX_MGTREFCLK0_P,--hdmi rx clock channel
        iRX_MGTREFCLK0_N        => iRX_MGTREFCLK0_N,
        -----------------hdmi dru clk in ---------------------
        iDRU_CLK_IN_P           => iDRU_CLK_IN_P,
        iDRU_CLK_IN_N           => iDRU_CLK_IN_N,
         -----------------restore hdmi rx clock ---------------------
        oRX_TMDS_CLK_P          => oRX_TMDS_CLK_P,   --recovered clock from HDMI receiver channel,differential pairs
        oRX_TMDS_CLK_N          => oRX_TMDS_CLK_N,
        oRX_TMDS_CLK            => rx_tmds_clk,      --sd: 13.5M; hd:74.25M; 3g\full 4k:148.5M; half 4k:297M    
        
        -----------------hdmi tx channel ---------------------
        iTX_HPD                 => iTX_HDMI_HPD,        --hdmi tx hot plug detect
        iTX_MGTREFCLK1_P        => iTX_MGTREFCLK1_P,    --hdmi tx ref clk
        iTX_MGTREFCLK1_N        => iTX_MGTREFCLK1_N,              
        oTX_TMDS_CLK_P          => oTX_TMDS_CLK_P,      --hdmi tx clk channel
        oTX_TMDS_CLK_N          => oTX_TMDS_CLK_N,
        oTX_TMDS_OUT_P          => oTX_TMDS_OUT_P,      --hdmi tx data channle
        oTX_TMDS_OUT_N          => oTX_TMDS_OUT_N,
        oTX_TMDS_CLK            => oTX_TMDS_CLK,     --singal port clock
        oTX_SS_LOCKED           => tx_ss_locked,
        
        rxpolarity_in           =>  rxpolarity_in,
        txpolarity_in           =>  txpolarity_in,
        -----------------hdmi rx ddc channel ---------------------
        rx_ddc_scl_io           => ioRX_DDC_SCL,
        rx_ddc_sda_io           => ioRX_DDC_SDA,
        -----------------hdmi tx ddc channel ---------------------
        tx_ddc_scl_io           => ioTX_DDC_SCL,
        tx_ddc_sda_io           => ioTX_DDC_SDA,
        -----------------si5324 control signal ---------------------
        iTX_REFCLK_RDY          => si5324_lol,       
        
        -----------------extern iic,connect to si5324 and dp159 ---------------------
        iic_scl_io              => ioEXT_IIC_SCL,
        iic_sda_io              => ioEXT_IIC_SDA,
                
        -----------------debug uart ---------------------
        dbg_uart_rxd            => iUART_RX,     
        dbg_uart_txd            => oUART_TX        
                
    ); 
    oRX_TMDS_CLK  <= rx_tmds_clk;
    
    watchdog_disable    <= hdmi_ctrl.mb_watchdog_disable;
    --------------------- microblaze watchdog ------------------
    process(iCLK_100M)
    begin
      if(iCLK_100M'event and iCLK_100M = '1') then            
          if(clk_100m_cnt = TIMER_1MS_UP) then
              clk_100m_cnt    <= (others=>'0');
              timer_1ms       <= '1';
          else
              clk_100m_cnt    <= clk_100m_cnt + '1';
              timer_1ms       <= '0';
          end if;        
      end if;
    end process;
  
    process(iCLK_100M)
    begin
    if(iCLK_100M'event and iCLK_100M = '1') then
        if(system_rst = '1') then
            watchdog_cnt          <= (others=>'0');
            watchdog_exception    <= '0';
            watchdog_exp_cnt      <= (others=>'0');
        else        
            clr_watchdog_d1 <= clr_watchdog;
            if(clr_watchdog /= clr_watchdog_d1) then
                watchdog_cnt    <= (others=>'0');
            elsif(timer_1ms = '1') then                
                if(watchdog_cnt = watchdog_overtime) then
                    watchdog_exception <= not watchdog_disable;
                    if(watchdog_exp_cnt /= x"ffff") then
                        watchdog_exp_cnt  <= watchdog_exp_cnt + '1';
                    end if;
                    watchdog_cnt    <= (others=>'0');
                else
                    watchdog_cnt    <= watchdog_cnt + '1';
                    watchdog_exception <= '0';
                end if;
            end if;            
      end if;
    end if;
    end process;
    oDEBUG(15 downto 0) <= watchdog_exp_cnt;
  
    process(iCLK_100M)
    begin
        if(iCLK_100M'event and iCLK_100M = '1') then
            aud_rx_err_d1   <= aud_rx_err;
            aud_rx_err_d2   <= aud_rx_err_d1;
            if(aud_rx_err_d1 /= aud_rx_err_d2) then
                aud_rx_changed  <= '1';
            else
                aud_rx_changed  <= '0';
            end if;
        end if;
    end process;
  
  hdmi20_reg_grp_inst: entity work.hdmi20_reg_grp  
  generic map(
        gREG_WIDTH          => 64
        )
  port map(
      -- Reset and Clock
        iAXI_RESETn         =>  system_rst_n,
        iAXI_CLK            =>  mb_axi_clk,  --100M
        -- AXI4 Lite Write Master Interface Signals
        iM_AWADDR           =>  axi_m_awaddr,-- This signal is the address for a memory mapped write to the user logic from the host
        iM_AWVALID          =>  axi_m_awvalid,                     -- The assertion of this signal means there is a valid write request to the address on m_axil_awaddr
        oM_AWREADY          =>  axi_m_awready,       -- Master write address ready
        iM_WDATA            =>  axi_m_wdata,-- Master write data
        iM_WSTRB            =>  axi_m_wstrb,-- Master write strobe
        iM_WVALID           =>  axi_m_wvalid,                     -- Master write valid
        oM_WREADY           =>  axi_m_wready,                     -- Master write ready
        oM_BVALID           =>  axi_m_bvalid,                     -- Master write response valid
        oM_BRESP            =>  axi_m_bresp, -- Master write responese
        iM_BREADY           =>  axi_m_bready,                     -- Master response ready
        -- AXI4 Lite Read Master Interface Signals
        iM_ARADDR           =>  axi_m_araddr,-- This signal is the address for a memory mapped read to the user logic from the host
        iM_ARVALID          =>  axi_m_arvalid,                     -- The assertion of this signal means there is a valid read request to the address on m_axil_araddr
        oM_ARREADY          =>  axi_m_arready,                     -- Master read address ready
        oM_RDATA            =>  axi_m_rdata,-- Master read data
        oM_RRESP            =>  axi_m_rresp, -- Master read response
        oM_RVALID           =>  axi_m_rvalid,                     -- Master read valid
        iM_RREADY           =>  axi_m_rready,                     -- Master read ready
        --user signal        
        iIIC_CTRL           => iIIC_BUS_CTRL,
        oIIC_BUS_BUSY       => oIIC_BUS_BUSY,
        oIIC_BUS_RDATA      => oIIC_BUS_RDATA,
        
        iHDMI_CTRL          => hdmi_ctrl_vec,
        iLM0397_MODE        => iLM0397_MODE,
        oMB_VERSION         => oMB_VERSION,
        
        oCLR_WATCHDOG       => clr_watchdog,
        oSI5324_RST_N       => si5324rstn,
        oTX_SS_RST          => tx_ss_rst,
        oRX_SS_RST          => rx_ss_rst,
        oHDMI_RX_STATE      => rx_state_vec,
        oHDMI_TX_STATE      => tx_state_vec
    ); 
    
    conf_reg_remap_inst : conf_reg_remap
    generic map(
        gREG_WIDTH          => 64
        )  
    port map(        
        -----------  connect with register bus ---------------
        iREG_CLK            => mb_axi_clk,
        oHDMI_CTRL          => hdmi_ctrl_vec,
        oCTRL_IRQ           => mb_interrupt,
        iRX_STATE           => rx_state_vec,
        iTX_STATE           => tx_state_vec,
           
        iHDMI_CTRL          => hdmi_ctrl,
        oHDMI_RX_STATE      => rx_state,
        oHDMI_TX_STATE      => tx_state
    );
    
    hdmi_ctrl       <= iHDMI_CTRL;
    oHDMI_RX_STATE  <= rx_state;
    oHDMI_TX_STATE  <= tx_state;  
    
    -------------------------------------------------------
    -- tx video
    -------------------------------------------------------
    tx_vid_top_inst : entity work.tx_vid_top
    port map(
      --tx video bus
      iTX_VID_RST         => tx_vid_rst,
      iTX_VID_CLK         => iTX_VID_CLK,  --run at 150m   
      iTX_VID_EN          => iTX_VID_EN,  --clk & clk_en: clock of video bus,27M in sd;74.25M in hd;148.5M in 3g and 4k
      iTX_VID_DATA        => iTX_VID_DATA,
      iTX_VID_FVH         => iTX_VID_FVH,  --aligned to  iTX_VID_DATA
      iTX_VID_STD         => iTX_VID_STD,
      
      iAXIS_CLK           => tx_video_clk,  --axi stream clock,video clk of vphy,tx_video_clk=pixel_clk/2 in 2ppc
      oVIDEO_tdata        => vid_tx_tdata,  --2 pixel per clk
      oVIDEO_tlast        => vid_tx_tlast,  --indicate end of each line
      iVIDEO_tready       => vid_tx_tready,  --
      oVIDEO_tuser        => vid_tx_tuser,  --indicate start of each frame
      oVIDEO_tvalid       => vid_tx_tvalid, --   
      oVIDEO_FID          => vid_tx_fid
      
    );  
    
    tx_vid_err_det:entity work.line_err
    port map(
        iVID_CLK        => iTX_VID_CLK,
        iVID_CLK_EN     => iTX_VID_EN,
        iVID_FVH        => iTX_VID_FVH,
        iVID_STD        => iTX_VID_STD,
        oERR_FLAG       => tx_vid_err       -- active high to indicate error asserted
        );
    
    -------------------------------------------------------
    -- tx audio
    -------------------------------------------------------
    tx_audio_to_axis_inst :entity work.tx_audio_to_axis
    port map(
      iAUD_CLK            => tx_aud_axi_clk,--aud_clk 49.152M
      iAUD_RST            => aud_tx_axis_rst,
      iAUD_VALID          => iTX_AUD_VALID,
      iAUD_CH             => iTX_AUD_CHAN,
      iAUD_DATA           => iTX_AUD_DATA,      
      
      iAUD_MUTE           => hdmi_ctrl.hdmiout_aud_mute,
      oAUD_ERR            => tx_audio_err,
      
      oTX_AUD_tvalid      => aud_tx_tvalid,
      oTX_AUD_tid         => aud_tx_tid,
      oTX_AUD_tdata       => aud_tx_tdata,
      iTX_AUD_tready      => aud_tx_tready
      ); 
    
    -------------------------------------------------------
    -- rx video
    ------------------------------------------------------- 
    rx_vid_chromaticity_2020    <= '1' when rx_state.colorimetry = "10" else '0'; 
    rx_vid_color_type           <= '1' when rx_state.color_format = "00" else '0';      --"00":rgb; others:yuv
    rx_vid_rgb_full_range       <= '1' when rx_state.RGB_Quan_Range = "10" else '0';    --"10":full range; "01":limited range
    rx_vid_top_inst : entity work.rx_vid_top
    port map(
        iVID_CLK                => rx_video_clk,  --hdmi2.0 ip axi clock; sd:13.5m/2; hd:74.25m/2; 3g:148.5m/2; 6g: 297m/2; 12g:594m/2
        iCLK_150M               => iCLK_150M,
        iRX_VID_RST             => rx_vid_rst,           
        iRX_VID_STD             => rx_state.vid_standard,
        iRX_VID_2020            => rx_vid_chromaticity_2020,
        iRX_VID_CLOR_TYPE       => rx_vid_color_type,
        iRX_VID_RGB_FULL_RANGE  => rx_vid_rgb_full_range,
        iHDMI_RX_TLAST          => vid_rx_tlast,
        oHDMI_RX_TREADY         => vid_rx_tready, 
        iHDMI_RX_TUSER          => vid_rx_tuser,
        iHDMI_RX_TVALID         => vid_rx_tvalid,
        iHDMI_RX_FID            => vid_rx_fid, 
        iHDMI_RX_TDATA          => vid_rx_tdata,
        
        --rx video bus 
        oRX_VID_EN              => oRX_VID_EN,             --27M in sd; 74.25M in hd; 148.5M in 3g and 4k
        oRX_VID_DATA            => oRX_VID_DATA       
    );  
    
    oRX_VID_STD   <= rx_state.vid_standard(8 downto 0);
    oRX_VID_4K    <= rx_state.vid_is4K;        
    oRX_VID_PRES  <= rx_state.vid_pres;
    
    -------------------------------------------------------
    -- rx audio
    -------------------------------------------------------
    rx_axis_to_audio_inst : entity work.rx_axis_to_audio
    port map(
        iTMDS_CLK          => rx_tmds_clk,
        iAUD_CLK           => rx_aud_axi_clk, --aud_clk 150M
        iAUD_RST           => aud_rx_rst, 
        iRX_VID_STD        => rx_state.vid_standard,
        oAUD_ERR           => aud_rx_err,
        
        oAUD_VALID         => oRX_AUD_VALID,
        oAUD_CH            => oRX_AUD_CHAN,
        oAUD_DATA          => oRX_AUD_DATA,               
        --rx audio bus
        iRX_AUD_tdata      => aud_rx_tdata,
        iRX_AUD_tid        => aud_rx_tid,
        iRX_AUD_tvalid     => aud_rx_tvalid,
        oRX_AUD_tready     => aud_rx_tready,
        oDEBUG             => aud_rx_debug_sig
    );     
    oRX_AUD_PRES  <= rx_state.aud_pres;  
    
end RTL;


