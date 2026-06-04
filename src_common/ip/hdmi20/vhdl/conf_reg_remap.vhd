------------------------------------------------------------------------------------
-- Description:
---------------microblaze to FPGA--------------
-- oHDMI_RX_STATE(49 downto 32) : video standard
-- oHDMI_RX_STATE(0)          : vid_pres
-- oHDMI_RX_STATE(1)          : vid_is4K
-- oHDMI_RX_STATE(2)          : fmt_supported
-- oHDMI_RX_STATE(3)          : isHDMI
-- oHDMI_RX_STATE(4)          : is_connected
-- oHDMI_RX_STATE(9 downto 8) : color_depth   --00:8bits; 01:10bits;  10:12bits;  11:16bits;
-- oHDMI_RX_STATE(11 downto 10) : color_format  --00:rgb444;  01:yuv420;  10:yuv422;  11:yuv444  
-- oHDMI_RX_STATE(13 downto 12) : EOTF  
-- oHDMI_RX_STATE(15 downto 14) : colorimetry 
-- oHDMI_RX_STATE(19 downto 16): aud_ch3-aud_ch0 pres

-- oHDMI_TX_STATE(0)    : reg_updated
-- oHDMI_TX_STATE(28)    : sink_hpd
-- oHDMI_TX_STATE(29)    : stream_state  up/down
-- oHDMI_TX_STATE(30)    : is_hdmi
-- oHDMI_TX_STATE(31)    : is_hdmi20

----------------FPGA to microblaze---------------
--offset address: 0x30
--hdmi rx control
-- iHDMI_CTRL(0)      : vid_reset  
-- iHDMI_CTRL(1)      : aud_reset       
-- iHDMI_CTRL(2)     : dbg_reset
--hdmi tx control
-- iHDMI_CTRL(8)     : dbg_reset
-- iHDMI_CTRL(9)      : vid_reset
-- iHDMI_CTRL(10)      : aud_reset
-- iHDMI_CTRL(11)      : aud_mute
-- iHDMI_CTRL(12)      : aud_enable
-- iHDMI_CTRL(14 downto 13)      : vid_color_depth      --color depth. 00:8bit,01:10bit,10:12bit,11:16bit
-- iHDMI_CTRL(16 downto 15)      : vid_color_space      --0:RGB; 1:YUV444; 2:YUV422; 3:YUV420
-- iHDMI_CTRL(31 downto 23) : vid_standard
-- ---- -------------- ---------- ---------------------------------------------------
-- Rev  Author          Date            Changes
-- 1.0  ligx            2017/09/15      Initial draft
-- 1.1  ligx            2017/12/19      add oCTRL_IRQ port for generate irq for microblaze when iHDMI_CTRL changed
-- 1.2  ligx            2018/02/12      modified oHDMI_RX_STATE bit define accroding to "FPGA_Register_list.xls"
-- 1.3  ligx            2018/02/23      modified iTX_STATE bit define accroding to "FPGA_Register_list.xls"
-- 1.4  ligx            2018/04/18      fixed oHDMI_RX_STATE.vid_standard assign width error
-- 1.5  ligx            2019/01/31      Add colorimetry and EOTF
-- 1.6  ligx            2019/02/13      Add RGB_Quan_Range
-- 1.7  ligx            2019/10/29      Add hdmiin_yuv for HDMI RX in 4K 25/30p standard
-------------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

library work;
use work.hdmi20_pkg.all;

entity conf_reg_remap is 
    generic (
        gREG_WIDTH          : integer   := 64
        );   
    port (        
        -----------  connect with register bus --------------- 
        iREG_CLK            : in    std_logic; 
        oHDMI_CTRL          : out   std_logic_vector(31 downto 0);
        oCTRL_IRQ           : out   std_logic;    --rising edge trigger microblaze reg interrupt
        iRX_STATE           : in    std_logic_vector(gREG_WIDTH-1 downto 0);
        iTX_STATE           : in    std_logic_vector(gREG_WIDTH-1 downto 0);
        
        iHDMI_CTRL          : in    tHDMI20_ctrl;
        oHDMI_RX_STATE      : out   tHDMI20_IN_state;
        oHDMI_TX_STATE      : out   tHDMI20_OUT_state
    );
end conf_reg_remap;

architecture Behavioral of conf_reg_remap is
    signal control_reg          : std_logic_vector(31 downto 0);
    signal control_reg_d1       : std_logic_vector(31 downto 0);
    signal control_reg_d2       : std_logic_vector(31 downto 0);
    signal control_reg_x        : std_logic;
    signal control_irq_ext      : std_logic;
    signal control_irq_ext_dly  : std_logic_vector(7 downto 0);
    signal con_irq_cnt          : std_logic_vector(3 downto 0);
    
     --attribute mark_debug    : string;    
     --attribute mark_debug of iRX_STATE     : signal is "true";    
begin
        ------------------state register----------
        oHDMI_TX_STATE.is_hdmi20    <= iTX_STATE(31);
        oHDMI_TX_STATE.is_hdmi      <= iTX_STATE(30);
        oHDMI_TX_STATE.stream_state <= iTX_STATE(29);
        oHDMI_TX_STATE.sink_hpd     <= iTX_STATE(28);
        oHDMI_TX_STATE.reg_updated  <= iTX_STATE(0);   
          
        oHDMI_RX_STATE.vid_standard <= iRX_STATE(40 downto 32);
        oHDMI_RX_STATE.aud_pres     <= iRX_STATE(19 downto 16);
        oHDMI_RX_STATE.colorimetry  <= iRX_STATE(15 downto 14);
        oHDMI_RX_STATE.EOTF         <= iRX_STATE(13 downto 12);
        oHDMI_RX_STATE.color_format <= iRX_STATE(11 downto 10);   
        oHDMI_RX_STATE.color_depth  <= iRX_STATE(9 downto 8);  
        oHDMI_RX_STATE.RGB_Quan_Range   <= iRX_STATE(7 downto 6);     
        oHDMI_RX_STATE.is_connected <= iRX_STATE(4);
        oHDMI_RX_STATE.isHDMI       <= iRX_STATE(3);
        oHDMI_RX_STATE.fmt_supported<= iRX_STATE(2);
        oHDMI_RX_STATE.vid_is4K     <= iRX_STATE(1);                     
        oHDMI_RX_STATE.vid_pres     <= iRX_STATE(0);
 
        ----------------control register--------------
        --hdmi in ctrl
        control_reg(0)            <= iHDMI_CTRL.hdmiin_vid_reset; 
        control_reg(1)            <= iHDMI_CTRL.hdmiin_aud_reset;         
        control_reg(2)            <= iHDMI_CTRL.hdmiin_dbg_reset;
        control_reg(3)            <= iHDMI_CTRL.hdmiin_yuv;
        --hdmi out ctrl               
        control_reg(31 downto 23) <= iHDMI_CTRL.hdmiout_vid_standard;    
        control_reg(20)           <= iHDMI_CTRL.hdmiout_dbg_reset;
        control_reg(19)           <= iHDMI_CTRL.hdmiout_aud_reset;
        control_reg(18)           <= iHDMI_CTRL.hdmiout_vid_reset;
        control_reg(17)           <= iHDMI_CTRL.hdmiout_aud_mute;
        control_reg(16)           <= iHDMI_CTRL.hdmiout_aud_disable;
        control_reg(15 downto 14) <= iHDMI_CTRL.hdmiout_vid_color_space;
        control_reg(13 downto 12) <= iHDMI_CTRL.hdmiout_vid_color_depth;
        control_reg(9 downto 8)   <= iHDMI_CTRL.hdmiout_colorimetry;
        control_reg(7 downto 5)   <= iHDMI_CTRL.hdmiout_EOTF;
        
        control_reg_x <= '1' when control_reg_d1/=control_reg_d2 else '0';
        process(iREG_CLK)
        begin
            if(iREG_CLK'event and iREG_CLK='1') then
                control_reg_d1  <= control_reg;
                control_reg_d2  <= control_reg_d1;
                if(control_reg_x = '1') then
                    con_irq_cnt <= (others=>'1');
                else
                    if(con_irq_cnt(con_irq_cnt'high) = '1') then
                        con_irq_cnt <= con_irq_cnt - '1';
                    end if;
                end if;
                control_irq_ext         <= con_irq_cnt(con_irq_cnt'high);
                control_irq_ext_dly     <= control_irq_ext_dly(control_irq_ext_dly'high-1 downto 0) & control_irq_ext; 
            end if;
        end process;
        oHDMI_CTRL  <= control_reg_d2;
        oCTRL_IRQ   <= control_irq_ext_dly(control_irq_ext_dly'high);
        
end Behavioral;
