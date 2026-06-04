library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.ALL; 

package hdmi20_pkg is
    
    type tHDMI20_IN_state  is record
        vid_standard        : std_logic_vector(8 downto 0);
        reg_updated         : std_logic;        --rx state updated,this port shoule be connected with pcie irq
        vid_pres            : std_logic;        --hdmi video is present 1:present 0:not present
        vid_is4K            : std_logic;        --video format. 0:not 4k; 1:4k
        isHDMI              : std_logic;        --hdmi flag. 1:hdmi 0:dvi
        fmt_supported       : std_logic;        --supported video format,0:not supported; 1:supported
        is_connected        : std_logic;        --hdmi cable status. 0:not connected 1:connected
        
        aud_pres            : std_logic_vector(3 downto 0);  --pair  
        color_depth         : std_logic_vector(1 downto 0); --00:8bits; 01:10bits;  10:12bits;  11:16bits;
        color_format        : std_logic_vector(1 downto 0);  --00:rgb;  01:yuv420;  10:yuv422;  11:yuv444   
        colorimetry         : std_logic_vector(1 downto 0); --00:BT709; 10:BT2020     
        EOTF                : std_logic_vector(1 downto 0); --00:SDR;   01:HLG      10:PQ       11:unspecified
        RGB_Quan_Range      : std_logic_vector(1 downto 0); --00:depends on Video Format; 01:Limited Range; 10:Full Range; 11:Reserved
    end record;
    
    ----------------------hdmi out parameter----------------
    type tHDMI20_OUT_state   is record 
        reg_updated         : std_logic;        --tx state updated,shoule be connected with pcie irq
        sink_hpd            : std_logic;        --sink hot plug 1:sink plug
        stream_state        : std_logic;        --1:up  0:down
        is_hdmi             : std_logic;        --1:hdmi stream  0:dvi stream
        is_hdmi20           : std_logic;        --1:hdmi2.0
    end record; 
    
    type tHDMI20_ctrl  is record
        ---------hdmi in control--------        
        hdmiin_aud_reset            : std_logic;
        hdmiin_vid_reset            : std_logic;                
        hdmiin_dbg_reset            : std_logic;        --1:reset hdmi_rx_ss 
        hdmiin_yuv                  : std_logic;        --1: yuv mode in 4K 25/30p
        
         ---------hdmi out control-------- 
        hdmiout_vid_standard        : std_logic_vector(8 downto 0);
        hdmiout_vid_color_depth     : std_logic_vector(1 downto 0);     --color depth. 8bit,10bit,12bit,16bit
        hdmiout_vid_color_space     : std_logic_vector(1 downto 0);     --00:RGB; 01:YUV420; 10:YUV422; 11:YUV444      
        hdmiout_colorimetry         : std_logic_vector(1 downto 0);     --00:No Data; 01:SMPTE 170M; 10:ITU-R BT.709; 11:ITU-R BT.2020  
        hdmiout_EOTF                : std_logic_vector(2 downto 0);     --Electro-Optical Transfer Function;0->SDR;1->HDR;2->SMPTE ST 2084;3->HLG
        hdmiout_aud_disable         : std_logic;    --1:audio disable; 0:audio enable
        hdmiout_aud_mute            : std_logic;    --0:not mute; 1:mute 
        hdmiout_aud_reset           : std_logic;
        hdmiout_vid_reset           : std_logic;       
        hdmiout_dbg_reset           : std_logic;    --1:reset hdmi_tx_ss    
        mb_watchdog_disable         : std_logic;    --microbalze watchdog disable; 1:disable; 0:enable;                
    end record;       
    
end package;
