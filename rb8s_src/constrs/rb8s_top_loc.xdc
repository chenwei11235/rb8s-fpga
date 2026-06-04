
###################################################################
## Clocks
###################################################################
# System Clock
set_property IOSTANDARD LVCMOS33        [get_ports iCLK_100MHz]
set_property PACKAGE_PIN AF10           [get_ports iCLK_100MHz]
create_clock -period 10                 [get_ports iCLK_100MHz]

# SI5338 Ref Clock Out
set_property IOSTANDARD DIFF_SSTL18_I   [get_ports oSI5338_REF100M_P]
set_property PACKAGE_PIN AN14           [get_ports oSI5338_REF100M_P]
set_property IOSTANDARD DIFF_SSTL18_I   [get_ports oSI5338_REF100M_N]
set_property PACKAGE_PIN AP14           [get_ports oSI5338_REF100M_N]
    
# LMH1983
set_property IOSTANDARD SLVS_400_18     [get_ports iLMH1983_CLK27M_P]
set_property PACKAGE_PIN AK17           [get_ports iLMH1983_CLK27M_P]
set_property DIFF_TERM true             [get_ports iLMH1983_CLK27M_P]
create_clock -period 37.037             [get_ports iLMH1983_CLK27M_P]

set_property IOSTANDARD SLVS_400_18     [get_ports iLMH1983_CLK27M_N]
set_property PACKAGE_PIN AK16           [get_ports iLMH1983_CLK27M_N]


set_property IOSTANDARD LVDS            [get_ports iLMH1983_CLK49M152_P]
set_property PACKAGE_PIN AN19           [get_ports iLMH1983_CLK49M152_P]
set_property DIFF_TERM true             [get_ports iLMH1983_CLK49M152_P]
create_clock -period 20.345             [get_ports iLMH1983_CLK27M_P]

set_property IOSTANDARD LVDS            [get_ports iLMH1983_CLK49M152_N]
set_property PACKAGE_PIN AP18           [get_ports iLMH1983_CLK49M152_N]

set_property IOSTANDARD SLVS_400_18     [get_ports iLMH1983_CLK148M5_P]
set_property PACKAGE_PIN AK31           [get_ports iLMH1983_CLK148M5_P]
set_property DIFF_TERM true             [get_ports iLMH1983_CLK148M5_P]
create_clock -period 6.734              [get_ports iLMH1983_CLK148M5_P]

set_property IOSTANDARD SLVS_400_18     [get_ports iLMH1983_CLK148M5_N]
set_property PACKAGE_PIN AK32           [get_ports iLMH1983_CLK148M5_N]

set_property IOSTANDARD SLVS_400_18     [get_ports iLMH1983_CLK148M35_P]
set_property PACKAGE_PIN AJ29           [get_ports iLMH1983_CLK148M35_P]
set_property DIFF_TERM  true            [get_ports iLMH1983_CLK148M35_P]
create_clock -period 6.741              [get_ports iLMH1983_CLK148M35_P]

set_property IOSTANDARD SLVS_400_18     [get_ports iLMH1983_CLK148M35_N]
set_property PACKAGE_PIN AK30           [get_ports iLMH1983_CLK148M35_N]

set_property IOSTANDARD LVCMOS33        [get_ports iSTATUS_RSVD[0]]    
set_property PACKAGE_PIN AH9            [get_ports iSTATUS_RSVD[0]]

set_property IOSTANDARD LVCMOS33        [get_ports iSTATUS_RSVD[1]]
set_property PACKAGE_PIN AH8            [get_ports iSTATUS_RSVD[1]]

set_property IOSTANDARD LVCMOS33        [get_ports oLMH1983_F]
set_property PACKAGE_PIN K26            [get_ports oLMH1983_F]

set_property IOSTANDARD LVCMOS33        [get_ports oLMH1983_V]
set_property PACKAGE_PIN J25            [get_ports oLMH1983_V]

set_property IOSTANDARD LVCMOS33        [get_ports oLMH1983_H]
set_property PACKAGE_PIN J24            [get_ports oLMH1983_H]

set_property IOSTANDARD LVCMOS33        [get_ports iLMH1983_NO_LOCK]
set_property PACKAGE_PIN H26            [get_ports iLMH1983_NO_LOCK]

set_property IOSTANDARD LVCMOS33        [get_ports iLMH1983_NO_REF]
set_property PACKAGE_PIN J26            [get_ports iLMH1983_NO_REF]

set_property IOSTANDARD LVCMOS33        [get_ports oLMH1983_RST]
set_property PACKAGE_PIN H24            [get_ports oLMH1983_RST]

# LMH1981
set_property IOSTANDARD LVCMOS33        [get_ports iLMH1981_OE]
set_property PACKAGE_PIN AL8            [get_ports iLMH1981_OE]

set_property IOSTANDARD LVCMOS33        [get_ports iLMH1981_VS]
set_property PACKAGE_PIN AN8            [get_ports iLMH1981_VS]

set_property IOSTANDARD LVCMOS33        [get_ports iLMH1981_HS]
set_property PACKAGE_PIN AK8            [get_ports iLMH1981_HS]
    
###################################################################
## PCIe
###################################################################
set_property IOSTANDARD LVCMOS33        [get_ports iPCIe_RSTn]
set_property PACKAGE_PIN K22            [get_ports iPCIe_RSTn]

    
###################################################################
## DDR Clocks
###################################################################
set_property PACKAGE_PIN D24            [get_ports iCLK_64_150M_P]
set_property PACKAGE_PIN C24            [get_ports iCLK_64_150M_N]
set_property IOSTANDARD DIFF_POD12_DCI  [get_ports iCLK_64_150M_P]
set_property IOSTANDARD DIFF_POD12_DCI  [get_ports iCLK_64_150M_N]
create_clock -period 6.667              [get_ports iCLK_64_150M_P]
###################################################################
## I2C
###################################################################
set_property IOSTANDARD LVCMOS18        [get_ports oI2C_EXP_RSTn]
set_property PACKAGE_PIN AK26           [get_ports oI2C_EXP_RSTn]

set_property IOSTANDARD LVCMOS18        [get_ports oSCL_I2C_EXP]
set_property PACKAGE_PIN AJ26           [get_ports oSCL_I2C_EXP]

set_property IOSTANDARD LVCMOS18        [get_ports ioSDA_I2C_EXP]
set_property PACKAGE_PIN AH26           [get_ports ioSDA_I2C_EXP]  

set_property IOSTANDARD LVCMOS33        [get_ports oSCL_IO_EXP]
set_property PACKAGE_PIN AJ9            [get_ports oSCL_IO_EXP]
set_property PULLUP true                [get_ports oSCL_IO_EXP]

set_property IOSTANDARD LVCMOS33        [get_ports ioSDA_IO_EXP]
set_property PACKAGE_PIN AM9            [get_ports ioSDA_IO_EXP]
set_property PULLUP true                [get_ports ioSDA_IO_EXP]

set_property IOSTANDARD LVCMOS33        [get_ports oSCL_RB8S_SDI]
set_property PACKAGE_PIN AM10           [get_ports oSCL_RB8S_SDI]

set_property IOSTANDARD LVCMOS33        [get_ports ioSDA_RB8S_SDI]
set_property PACKAGE_PIN AL10           [get_ports ioSDA_RB8S_SDI]

###################################################################
## Audio Headphone Output
###################################################################
set_property IOSTANDARD LVCMOS18        [get_ports oAUD_HP_MCLK]
set_property PACKAGE_PIN AK27           [get_ports oAUD_HP_MCLK]

set_property IOSTANDARD LVCMOS18        [get_ports oAUD_HP_BCLK]
set_property PACKAGE_PIN AM26           [get_ports oAUD_HP_BCLK]

set_property IOSTANDARD LVCMOS18        [get_ports oAUD_HP_WCLK]
set_property PACKAGE_PIN AM27           [get_ports oAUD_HP_WCLK]

set_property IOSTANDARD LVCMOS18        [get_ports oAUD_HP_SDATA]
set_property PACKAGE_PIN AJ31           [get_ports oAUD_HP_SDATA]

set_property IOSTANDARD LVCMOS18        [get_ports oAUD_HP_RSTn]
set_property PACKAGE_PIN AH29           [get_ports oAUD_HP_RSTn]

set_property IOSTANDARD LVCMOS33        [get_ports oAUD_LINEOUT_MUTE]
set_property PACKAGE_PIN K27            [get_ports oAUD_LINEOUT_MUTE]
    
###################################################################
## J14 IOs
###################################################################
set_property IOSTANDARD LVCMOS33        [get_ports ioJ14_P32]
set_property PACKAGE_PIN H23            [get_ports ioJ14_P32]

set_property IOSTANDARD LVCMOS33        [get_ports ioJ14_P33]
set_property PACKAGE_PIN H27            [get_ports ioJ14_P33]

set_property IOSTANDARD LVCMOS18        [get_ports ioJ14_P35]
set_property PACKAGE_PIN AM17           [get_ports ioJ14_P35]

set_property IOSTANDARD LVCMOS18        [get_ports ioJ14_P36]
set_property PACKAGE_PIN AN16           [get_ports ioJ14_P36]

set_property IOSTANDARD LVCMOS33        [get_ports ioJ14_P38]
set_property PACKAGE_PIN N24            [get_ports ioJ14_P38]

set_property IOSTANDARD LVCMOS33        [get_ports ioJ14_P39]
set_property PACKAGE_PIN N23            [get_ports ioJ14_P39]

set_property IOSTANDARD LVCMOS33        [get_ports ioJ14_P72]
set_property PACKAGE_PIN G25            [get_ports ioJ14_P72]

set_property IOSTANDARD LVCMOS33        [get_ports ioJ14_P73]
set_property PACKAGE_PIN G26            [get_ports ioJ14_P73]

set_property IOSTANDARD LVCMOS33        [get_ports ioJ14_P78]
set_property PACKAGE_PIN N26            [get_ports ioJ14_P78]

set_property IOSTANDARD LVCMOS33        [get_ports ioJ14_P79]
set_property PACKAGE_PIN M24            [get_ports ioJ14_P79]

set_property IOSTANDARD DIFF_SSTL18_I   [get_ports oJ14_P29_LVDS_P]
set_property PACKAGE_PIN AH18           [get_ports oJ14_P29_LVDS_P]

set_property IOSTANDARD DIFF_SSTL18_I   [get_ports oJ14_P30_LVDS_N]
set_property PACKAGE_PIN AH17           [get_ports oJ14_P30_LVDS_N]

set_property IOSTANDARD DIFF_SSTL18_I   [get_ports oJ14_P69_LVDS_P]
set_property PACKAGE_PIN AH16           [get_ports oJ14_P69_LVDS_P]

set_property IOSTANDARD DIFF_SSTL18_I   [get_ports oJ14_P70_LVDS_N]
set_property PACKAGE_PIN AJ16           [get_ports oJ14_P70_LVDS_N]

###################################################################
## VAOP IOs
###################################################################
set_property IOSTANDARD LVCMOS33        [get_ports ioJ15_P24]
set_property PACKAGE_PIN R25            [get_ports ioJ15_P24]

set_property IOSTANDARD LVCMOS33        [get_ports ioJ15_P4]
set_property PACKAGE_PIN M22            [get_ports ioJ15_P4]

set_property IOSTANDARD LVCMOS33        [get_ports ioJ15_P1]
set_property PACKAGE_PIN L20            [get_ports ioJ15_P1]

set_property IOSTANDARD LVCMOS33        [get_ports ioJ15_P5]
set_property PACKAGE_PIN N22            [get_ports ioJ15_P5]

set_property IOSTANDARD LVCMOS33        [get_ports ioJ15_P8]
set_property PACKAGE_PIN N21            [get_ports ioJ15_P8]

set_property IOSTANDARD LVCMOS33        [get_ports ioJ15_P7]
set_property PACKAGE_PIN P21            [get_ports ioJ15_P7]

set_property IOSTANDARD LVCMOS33        [get_ports ioJ15_P10]
set_property PACKAGE_PIN P20            [get_ports ioJ15_P10]

set_property IOSTANDARD LVCMOS33        [get_ports ioJ15_P12]
set_property PACKAGE_PIN M20            [get_ports ioJ15_P12]

set_property IOSTANDARD LVCMOS33        [get_ports ioJ15_P9]
set_property PACKAGE_PIN M21            [get_ports ioJ15_P9]

set_property IOSTANDARD LVCMOS33        [get_ports ioJ15_P13]
set_property PACKAGE_PIN P26            [get_ports ioJ15_P13]

set_property IOSTANDARD LVCMOS33        [get_ports ioJ15_P16]
set_property PACKAGE_PIN N27            [get_ports ioJ15_P16]

set_property IOSTANDARD LVCMOS33        [get_ports ioJ15_P17]
set_property PACKAGE_PIN P25            [get_ports ioJ15_P17]

set_property IOSTANDARD LVCMOS33        [get_ports ioJ15_P18]
set_property PACKAGE_PIN P23            [get_ports ioJ15_P18]

set_property IOSTANDARD LVCMOS33        [get_ports ioJ15_P20]
set_property PACKAGE_PIN P24            [get_ports ioJ15_P20]

set_property IOSTANDARD LVCMOS33        [get_ports ioJ15_P45]
set_property PACKAGE_PIN AE10           [get_ports ioJ15_P45]

set_property IOSTANDARD LVCMOS33        [get_ports ioJ15_P48]
set_property PACKAGE_PIN AE8            [get_ports ioJ15_P48]

set_property IOSTANDARD LVCMOS33        [get_ports ioJ15_P49]
set_property PACKAGE_PIN AD10           [get_ports ioJ15_P49]

set_property IOSTANDARD LVCMOS33        [get_ports ioJ15_P44]
set_property PACKAGE_PIN AD8            [get_ports ioJ15_P44]

set_property IOSTANDARD LVCMOS33        [get_ports ioJ15_P40]
set_property PACKAGE_PIN T24            [get_ports ioJ15_P40]

set_property IOSTANDARD LVCMOS33        [get_ports ioJ15_P41]
set_property PACKAGE_PIN T25            [get_ports ioJ15_P41]

set_property IOSTANDARD LVCMOS33        [get_ports ioJ15_P36]
set_property PACKAGE_PIN T27            [get_ports ioJ15_P36]

set_property IOSTANDARD LVCMOS33        [get_ports ioJ15_P37]
set_property PACKAGE_PIN R27            [get_ports ioJ15_P37]

set_property IOSTANDARD LVCMOS33        [get_ports ioJ15_P47]
set_property PACKAGE_PIN AF8            [get_ports ioJ15_P47]

set_property IOSTANDARD LVCMOS33        [get_ports oVAOP_VID_RST_N]
set_property PACKAGE_PIN AK13           [get_ports oVAOP_VID_RST_N]

set_property IOSTANDARD LVCMOS33        [get_ports oVAOP_ENC_CLK_OUT]
set_property PACKAGE_PIN AL12           [get_ports oVAOP_ENC_CLK_OUT]

set_property IOSTANDARD LVCMOS33        [get_ports oVAOP_ENC_Y_OUT[0]]
set_property PACKAGE_PIN AP13           [get_ports oVAOP_ENC_Y_OUT[0]]

set_property IOSTANDARD LVCMOS33        [get_ports oVAOP_ENC_Y_OUT[1]]
set_property PACKAGE_PIN AP11           [get_ports oVAOP_ENC_Y_OUT[1]]

set_property IOSTANDARD LVCMOS33        [get_ports oVAOP_ENC_Y_OUT[2]]
set_property PACKAGE_PIN AN13           [get_ports oVAOP_ENC_Y_OUT[2]]

set_property IOSTANDARD LVCMOS33        [get_ports oVAOP_ENC_Y_OUT[3]]
set_property PACKAGE_PIN AN12           [get_ports oVAOP_ENC_Y_OUT[3]]

set_property IOSTANDARD LVCMOS33        [get_ports oVAOP_ENC_Y_OUT[4]]
set_property PACKAGE_PIN AN11           [get_ports oVAOP_ENC_Y_OUT[4]]

set_property IOSTANDARD LVCMOS33        [get_ports oVAOP_ENC_Y_OUT[5]]
set_property PACKAGE_PIN AM12           [get_ports oVAOP_ENC_Y_OUT[5]]

set_property IOSTANDARD LVCMOS33        [get_ports oVAOP_ENC_Y_OUT[6]]
set_property PACKAGE_PIN AM11           [get_ports oVAOP_ENC_Y_OUT[6]]

set_property IOSTANDARD LVCMOS33        [get_ports oVAOP_ENC_Y_OUT[7]]
set_property PACKAGE_PIN AL13           [get_ports oVAOP_ENC_Y_OUT[7]]

set_property IOSTANDARD LVCMOS33        [get_ports iVAOP_DEC_CLK]
set_property PACKAGE_PIN AK12           [get_ports iVAOP_DEC_CLK]

set_property IOSTANDARD LVCMOS33        [get_ports iVAOP_DEC_Y_IN[0]]
set_property PACKAGE_PIN AF13           [get_ports iVAOP_DEC_Y_IN[0]]

set_property IOSTANDARD LVCMOS33        [get_ports iVAOP_DEC_Y_IN[1]]
set_property PACKAGE_PIN AG11           [get_ports iVAOP_DEC_Y_IN[1]]

set_property IOSTANDARD LVCMOS33        [get_ports iVAOP_DEC_Y_IN[2]]
set_property PACKAGE_PIN AG12           [get_ports iVAOP_DEC_Y_IN[2]]

set_property IOSTANDARD LVCMOS33        [get_ports iVAOP_DEC_Y_IN[3]]
set_property PACKAGE_PIN AH11           [get_ports iVAOP_DEC_Y_IN[3]]

set_property IOSTANDARD LVCMOS33        [get_ports iVAOP_DEC_Y_IN[4]]
set_property PACKAGE_PIN AH12           [get_ports iVAOP_DEC_Y_IN[4]]

set_property IOSTANDARD LVCMOS33        [get_ports iVAOP_DEC_Y_IN[5]]
set_property PACKAGE_PIN AH13           [get_ports iVAOP_DEC_Y_IN[5]]

set_property IOSTANDARD LVCMOS33        [get_ports iVAOP_DEC_Y_IN[6]]
set_property PACKAGE_PIN AJ11           [get_ports iVAOP_DEC_Y_IN[6]]

set_property IOSTANDARD LVCMOS33        [get_ports iVAOP_DEC_Y_IN[7]]
set_property PACKAGE_PIN AJ13           [get_ports iVAOP_DEC_Y_IN[7]]

set_property IOSTANDARD LVCMOS33        [get_ports iVAOP_LTC_IN]
set_property PACKAGE_PIN AE12           [get_ports iVAOP_LTC_IN]

set_property IOSTANDARD LVCMOS33        [get_ports oVAOP_LTC_OUT]
set_property PACKAGE_PIN AD11           [get_ports oVAOP_LTC_OUT]

set_property IOSTANDARD LVCMOS33        [get_ports oVAOP_LTC_AES_OUT_S]
set_property PACKAGE_PIN AE13           [get_ports oVAOP_LTC_AES_OUT_S]

set_property IOSTANDARD LVCMOS33        [get_ports oVAOP_LTC_AES_IN_S]
set_property PACKAGE_PIN AF12           [get_ports oVAOP_LTC_AES_IN_S]

set_property IOSTANDARD LVCMOS33        [get_ports oVAOP_HP_LINE_OUT_S]
set_property PACKAGE_PIN AE11           [get_ports oVAOP_HP_LINE_OUT_S]

set_property IOSTANDARD LVCMOS33        [get_ports iVAOP_7281_INTRQ_N]
set_property PACKAGE_PIN AK11           [get_ports iVAOP_7281_INTRQ_N]

###################################################################
## FAN
###################################################################
set_property IOSTANDARD LVCMOS33        [get_ports {iFAN_PWM_STATUS}]
set_property PACKAGE_PIN AP9            [get_ports {iFAN_PWM_STATUS}]

set_property IOSTANDARD LVCMOS33        [get_ports {oFAN_PWM_CTRL}]
set_property PACKAGE_PIN AN9            [get_ports {oFAN_PWM_CTRL}]
    
###################################################################
## LEDs/Debug Ports
###################################################################
# The assignment for LED ports refer to the order on PCB layout instead of the net name
set_property IOSTANDARD LVCMOS33        [get_ports {oLED[0]}]
set_property PACKAGE_PIN M25            [get_ports {oLED[0]}]

set_property IOSTANDARD LVCMOS33        [get_ports {oLED[1]}]
set_property PACKAGE_PIN L25            [get_ports {oLED[1]}]

set_property IOSTANDARD LVCMOS33        [get_ports {oLED[2]}]
set_property PACKAGE_PIN M27            [get_ports {oLED[2]}]

set_property IOSTANDARD LVCMOS33        [get_ports {oLED[3]}]
set_property PACKAGE_PIN L27            [get_ports {oLED[3]}]

set_property IOSTANDARD LVCMOS33        [get_ports {oLED[4]}]
set_property PACKAGE_PIN K25            [get_ports {oLED[4]}]

set_property IOSTANDARD LVCMOS33        [get_ports {oLED[5]}]
set_property PACKAGE_PIN M26            [get_ports {oLED[5]}]

set_property IOSTANDARD LVCMOS33        [get_ports {oLED[6]}]
set_property PACKAGE_PIN L22            [get_ports {oLED[6]}]

set_property IOSTANDARD LVCMOS33        [get_ports {oLED[7]}]
set_property PACKAGE_PIN L23            [get_ports {oLED[7]}]

set_property IOSTANDARD LVCMOS33        [get_ports {oLED[8]}]
set_property PACKAGE_PIN K23            [get_ports {oLED[8]}]

set_property IOSTANDARD LVCMOS33        [get_ports {oLED[9]}]
set_property PACKAGE_PIN L24            [get_ports {oLED[9]}]

###################################################################
## Jumper
###################################################################
set_property IOSTANDARD LVCMOS12        [get_ports {iJUMPER[0]}]
set_property PACKAGE_PIN D28            [get_ports {iJUMPER[0]}]

set_property IOSTANDARD LVCMOS12        [get_ports {iJUMPER[1]}]
set_property PACKAGE_PIN C28            [get_ports {iJUMPER[1]}]

set_property IOSTANDARD LVCMOS12        [get_ports {iJUMPER[2]}]
set_property PACKAGE_PIN A27            [get_ports {iJUMPER[2]}]

set_property IOSTANDARD LVCMOS12        [get_ports {iJUMPER[3]}]
set_property PACKAGE_PIN A28            [get_ports {iJUMPER[3]}]

###################################################################
## UART
###################################################################
set_property IOSTANDARD LVCMOS33        [get_ports {iSER_RX}]
set_property PACKAGE_PIN AL9            [get_ports {iSER_RX}]

set_property IOSTANDARD LVCMOS33        [get_ports {oSER_TX}]
set_property PACKAGE_PIN AK10           [get_ports {oSER_TX}]
    
###################################################################
## Loop Back Pins
###################################################################
set_property IOSTANDARD LVCMOS12        [get_ports {oLOOP_OUT0}]
set_property PACKAGE_PIN F27            [get_ports {oLOOP_OUT0}]

set_property IOSTANDARD LVCMOS12        [get_ports {iLOOP_IN0}]
set_property PACKAGE_PIN C27            [get_ports {iLOOP_IN0}]

set_property IOSTANDARD LVCMOS12        [get_ports {oLOOP_OUT1}]
set_property PACKAGE_PIN E27            [get_ports {oLOOP_OUT1}]

set_property IOSTANDARD LVCMOS12        [get_ports {iLOOP_IN1}]
set_property PACKAGE_PIN B27            [get_ports {iLOOP_IN1}]
