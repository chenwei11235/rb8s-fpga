
###################################################################
## Clocks
###################################################################
# System Clock
set_property IOSTANDARD LVCMOS33        [get_ports iCLK_100MHz]
set_property PACKAGE_PIN AF10           [get_ports iCLK_100MHz]

# SI5338 Ref Clock Out
set_property IOSTANDARD DIFF_SSTL18_I   [get_ports oSI5338_REF100M_P]
set_property PACKAGE_PIN AN14           [get_ports oSI5338_REF100M_P]
set_property IOSTANDARD DIFF_SSTL18_I   [get_ports oSI5338_REF100M_N]
set_property PACKAGE_PIN AP14           [get_ports oSI5338_REF100M_N]
    
# LMH1983
set_property IOSTANDARD LVDS            [get_ports iLMH1983_CLK27M_P]
set_property PACKAGE_PIN AK17           [get_ports iLMH1983_CLK27M_P]
set_property DIFF_TERM true            [get_ports iLMH1983_CLK27M_P]

set_property IOSTANDARD LVDS            [get_ports iLMH1983_CLK27M_N]
set_property PACKAGE_PIN AK16           [get_ports iLMH1983_CLK27M_N]

set_property IOSTANDARD LVDS            [get_ports iLMH1983_CLK49M152_P]
set_property PACKAGE_PIN AN19           [get_ports iLMH1983_CLK49M152_P]
set_property DIFF_TERM true            [get_ports iLMH1983_CLK49M152_P]

set_property IOSTANDARD LVDS            [get_ports iLMH1983_CLK49M152_N]
set_property PACKAGE_PIN AP18           [get_ports iLMH1983_CLK49M152_N]

set_property IOSTANDARD LVDS            [get_ports iLMH1983_CLK148M5_P]
set_property PACKAGE_PIN AK31           [get_ports iLMH1983_CLK148M5_P]
set_property DIFF_TERM true            [get_ports iLMH1983_CLK148M5_P]

set_property IOSTANDARD LVDS            [get_ports iLMH1983_CLK148M5_N]
set_property PACKAGE_PIN AK32           [get_ports iLMH1983_CLK148M5_N]

set_property IOSTANDARD LVDS            [get_ports iLMH1983_CLK148M35_P]
set_property PACKAGE_PIN AJ29           [get_ports iLMH1983_CLK148M35_P]
set_property DIFF_TERM  true           [get_ports iLMH1983_CLK148M35_P]

set_property IOSTANDARD LVDS            [get_ports iLMH1983_CLK148M35_N]
set_property PACKAGE_PIN AK30           [get_ports iLMH1983_CLK148M35_N]

set_property IOSTANDARD LVCMOS33        [get_ports oLMH1983_F]
set_property PACKAGE_PIN K26            [get_ports oLMH1983_F]

set_property IOSTANDARD LVCMOS33        [get_ports oLMH1983_V]
set_property PACKAGE_PIN J25            [get_ports oLMH1983_V]

set_property IOSTANDARD LVCMOS33        [get_ports oLMH1983_H]
set_property PACKAGE_PIN J24            [get_ports oLMH1983_H]

# VCO27M
set_property IOSTANDARD LVCMOS33        [get_ports iVCO_CLK27M]
set_property PACKAGE_PIN AF9            [get_ports iVCO_CLK27M]

set_property IOSTANDARD LVCMOS33        [get_ports oVCO_27M_PU]
set_property PACKAGE_PIN AE8            [get_ports oVCO_27M_PU]

set_property IOSTANDARD LVCMOS33        [get_ports oVCO_27M_PD]
set_property PACKAGE_PIN AF8            [get_ports oVCO_27M_PD]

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

set_property PACKAGE_PIN AB6            [get_ports iPCIe_REFCLK_p]
set_property PACKAGE_PIN AB5            [get_ports iPCIe_REFCLK_n]
    
###################################################################
## DDR Clocks
###################################################################
set_property PACKAGE_PIN D24            [get_ports iCLK_64_150M_P]
set_property PACKAGE_PIN C24            [get_ports iCLK_64_150M_N]
set_property IOSTANDARD DIFF_POD12_DCI  [get_ports iCLK_64_150M_P]
set_property IOSTANDARD DIFF_POD12_DCI  [get_ports iCLK_64_150M_N]

set_property PACKAGE_PIN W25        [get_ports iCLK_32_150M_P]
set_property PACKAGE_PIN Y25        [get_ports iCLK_32_150M_N]
set_property IOSTANDARD DIFF_POD12_DCI [get_ports iCLK_32_150M_P]
set_property IOSTANDARD DIFF_POD12_DCI [get_ports iCLK_32_150M_N]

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

set_property IOSTANDARD LVCMOS33        [get_ports ioSDA_IO_EXP]
set_property PACKAGE_PIN AM9            [get_ports ioSDA_IO_EXP]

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
## VAOP/Analog Audio J15 IOs
###################################################################
set_property IOSTANDARD LVCMOS18        [get_ports ioJ15_P24]
set_property PACKAGE_PIN AM22           [get_ports ioJ15_P24]

set_property IOSTANDARD LVCMOS18        [get_ports ioJ15_P4]
set_property PACKAGE_PIN AP23           [get_ports ioJ15_P4]

set_property IOSTANDARD LVCMOS18        [get_ports ioJ15_P1]
set_property PACKAGE_PIN AN23           [get_ports ioJ15_P1]

set_property IOSTANDARD LVCMOS18        [get_ports ioJ15_P5]
set_property PACKAGE_PIN AL25           [get_ports ioJ15_P5]

set_property IOSTANDARD LVCMOS18        [get_ports ioJ15_P7]
set_property PACKAGE_PIN AN24           [get_ports ioJ15_P7]

set_property IOSTANDARD LVCMOS18        [get_ports ioJ15_P8]
set_property PACKAGE_PIN AL24           [get_ports ioJ15_P8]

set_property IOSTANDARD LVCMOS18        [get_ports ioJ15_P10]
set_property PACKAGE_PIN AK25           [get_ports ioJ15_P10]

set_property IOSTANDARD LVCMOS18        [get_ports ioJ15_P12]
set_property PACKAGE_PIN AP24           [get_ports ioJ15_P12]

set_property IOSTANDARD LVCMOS18        [get_ports ioJ15_P9]
set_property PACKAGE_PIN AM25           [get_ports ioJ15_P9]

set_property IOSTANDARD LVCMOS18        [get_ports ioJ15_P13]
set_property PACKAGE_PIN AP25           [get_ports ioJ15_P13]

set_property IOSTANDARD LVCMOS18        [get_ports ioJ15_P16]
set_property PACKAGE_PIN AP20           [get_ports ioJ15_P16]

set_property IOSTANDARD LVCMOS18        [get_ports ioJ15_P17]
set_property PACKAGE_PIN AP21           [get_ports ioJ15_P17]

set_property IOSTANDARD LVCMOS18        [get_ports ioJ15_P18]
set_property PACKAGE_PIN AN22           [get_ports ioJ15_P18]

set_property IOSTANDARD LVCMOS18        [get_ports ioJ15_P20]
set_property PACKAGE_PIN AM24           [get_ports ioJ15_P20]

set_property IOSTANDARD LVCMOS18        [get_ports ioJ15_P45]
set_property PACKAGE_PIN AK23           [get_ports ioJ15_P45]

set_property IOSTANDARD LVCMOS18        [get_ports ioJ15_P48]
set_property PACKAGE_PIN AM20           [get_ports ioJ15_P48]

set_property IOSTANDARD LVCMOS18        [get_ports ioJ15_P49]
set_property PACKAGE_PIN AL22           [get_ports ioJ15_P49]

set_property IOSTANDARD LVCMOS18        [get_ports ioJ15_P44]
set_property PACKAGE_PIN AL23           [get_ports ioJ15_P44]

set_property IOSTANDARD LVCMOS18        [get_ports ioJ15_P40]
set_property PACKAGE_PIN AM21           [get_ports ioJ15_P40]

set_property IOSTANDARD LVCMOS18        [get_ports ioJ15_P41]
set_property PACKAGE_PIN AH22           [get_ports ioJ15_P41]

set_property IOSTANDARD LVCMOS18        [get_ports ioJ15_P36]
set_property PACKAGE_PIN AK22           [get_ports ioJ15_P36]

set_property IOSTANDARD LVCMOS18        [get_ports ioJ15_P37]
set_property PACKAGE_PIN AN21           [get_ports ioJ15_P37]

set_property IOSTANDARD LVCMOS33        [get_ports ioJ15_P47]
set_property PACKAGE_PIN AJ8            [get_ports ioJ15_P47]

###################################################################
## VAOP J16 IOs
###################################################################
set_property IOSTANDARD LVCMOS18        [get_ports oVAOP_VID_RST_N]
set_property PACKAGE_PIN AJ20           [get_ports oVAOP_VID_RST_N]

set_property IOSTANDARD LVCMOS18        [get_ports oVAOP_ENC_CLK_OUT]
set_property PACKAGE_PIN AH23           [get_ports oVAOP_ENC_CLK_OUT]

set_property IOSTANDARD LVCMOS18        [get_ports oVAOP_ENC_Y_OUT[0]]
set_property PACKAGE_PIN AF23           [get_ports oVAOP_ENC_Y_OUT[0]]

set_property IOSTANDARD LVCMOS18        [get_ports oVAOP_ENC_Y_OUT[1]]
set_property PACKAGE_PIN AG25           [get_ports oVAOP_ENC_Y_OUT[1]]

set_property IOSTANDARD LVCMOS18        [get_ports oVAOP_ENC_Y_OUT[2]]
set_property PACKAGE_PIN AG24           [get_ports oVAOP_ENC_Y_OUT[2]]

set_property IOSTANDARD LVCMOS18        [get_ports oVAOP_ENC_Y_OUT[3]]
set_property PACKAGE_PIN AJ25           [get_ports oVAOP_ENC_Y_OUT[3]]

set_property IOSTANDARD LVCMOS18        [get_ports oVAOP_ENC_Y_OUT[4]]
set_property PACKAGE_PIN AH24           [get_ports oVAOP_ENC_Y_OUT[4]]

set_property IOSTANDARD LVCMOS18        [get_ports oVAOP_ENC_Y_OUT[5]]
set_property PACKAGE_PIN AJ24           [get_ports oVAOP_ENC_Y_OUT[5]]

set_property IOSTANDARD LVCMOS18        [get_ports oVAOP_ENC_Y_OUT[6]]
set_property PACKAGE_PIN AJ23           [get_ports oVAOP_ENC_Y_OUT[6]]

set_property IOSTANDARD LVCMOS18        [get_ports oVAOP_ENC_Y_OUT[7]]
set_property PACKAGE_PIN AF25           [get_ports oVAOP_ENC_Y_OUT[7]]

set_property IOSTANDARD LVCMOS18        [get_ports iVAOP_DEC_CLK]
set_property PACKAGE_PIN AE23           [get_ports iVAOP_DEC_CLK]

set_property IOSTANDARD LVCMOS18        [get_ports iVAOP_DEC_Y_IN[0]]
set_property PACKAGE_PIN AG21           [get_ports iVAOP_DEC_Y_IN[0]]

set_property IOSTANDARD LVCMOS18        [get_ports iVAOP_DEC_Y_IN[1]]
set_property PACKAGE_PIN AH21           [get_ports iVAOP_DEC_Y_IN[1]]

set_property IOSTANDARD LVCMOS18        [get_ports iVAOP_DEC_Y_IN[2]]
set_property PACKAGE_PIN AD20           [get_ports iVAOP_DEC_Y_IN[2]]

set_property IOSTANDARD LVCMOS18        [get_ports iVAOP_DEC_Y_IN[3]]
set_property PACKAGE_PIN AE20           [get_ports iVAOP_DEC_Y_IN[3]]

set_property IOSTANDARD LVCMOS18        [get_ports iVAOP_DEC_Y_IN[4]]
set_property PACKAGE_PIN AF20           [get_ports iVAOP_DEC_Y_IN[4]]

set_property IOSTANDARD LVCMOS18        [get_ports iVAOP_DEC_Y_IN[5]]
set_property PACKAGE_PIN AG20           [get_ports iVAOP_DEC_Y_IN[5]]

set_property IOSTANDARD LVCMOS18        [get_ports iVAOP_DEC_Y_IN[6]]
set_property PACKAGE_PIN AD21           [get_ports iVAOP_DEC_Y_IN[6]]

set_property IOSTANDARD LVCMOS18        [get_ports iVAOP_DEC_Y_IN[7]]
set_property PACKAGE_PIN AE21           [get_ports iVAOP_DEC_Y_IN[7]]

set_property IOSTANDARD LVCMOS18        [get_ports iVAOP_LTC_IN]
set_property PACKAGE_PIN AG22           [get_ports iVAOP_LTC_IN]

set_property IOSTANDARD LVCMOS18        [get_ports oVAOP_LTC_OUT]
set_property PACKAGE_PIN AL20           [get_ports oVAOP_LTC_OUT]

set_property IOSTANDARD LVCMOS18        [get_ports oVAOP_LTC_AES_OUT_S]
set_property PACKAGE_PIN AK20           [get_ports oVAOP_LTC_AES_OUT_S]

set_property IOSTANDARD LVCMOS18        [get_ports oVAOP_LTC_AES_IN_S]
set_property PACKAGE_PIN AJ21           [get_ports oVAOP_LTC_AES_IN_S]

set_property IOSTANDARD LVCMOS18        [get_ports oVAOP_HP_LINE_OUT_S]
set_property PACKAGE_PIN AK21           [get_ports oVAOP_HP_LINE_OUT_S]

set_property IOSTANDARD LVCMOS18        [get_ports iVAOP_7281_INTRQ_N]
set_property PACKAGE_PIN AE22           [get_ports iVAOP_7281_INTRQ_N]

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
set_property IOSTANDARD LVCMOS12        [get_ports {oLED[0]}]
set_property PACKAGE_PIN AB25           [get_ports {oLED[0]}]

set_property IOSTANDARD LVCMOS12        [get_ports {oLED[1]}]
set_property PACKAGE_PIN AC26           [get_ports {oLED[1]}]

set_property IOSTANDARD LVCMOS12        [get_ports {oLED[2]}]
set_property PACKAGE_PIN Y26            [get_ports {oLED[2]}]

set_property IOSTANDARD LVCMOS12        [get_ports {oLED[3]}]
set_property PACKAGE_PIN Y27            [get_ports {oLED[3]}]

set_property IOSTANDARD LVCMOS12        [get_ports {oLED[4]}]
set_property PACKAGE_PIN AC27           [get_ports {oLED[4]}]

set_property IOSTANDARD LVCMOS12        [get_ports {oLED[5]}]
set_property PACKAGE_PIN AB26           [get_ports {oLED[5]}]

set_property IOSTANDARD LVCMOS12        [get_ports {oLED[6]}]
set_property PACKAGE_PIN AA27           [get_ports {oLED[6]}]

set_property IOSTANDARD LVCMOS12        [get_ports {oLED[7]}]
set_property PACKAGE_PIN AB24           [get_ports {oLED[7]}]

set_property IOSTANDARD LVCMOS12        [get_ports {oLED[8]}]
set_property PACKAGE_PIN AB27           [get_ports {oLED[8]}]

set_property IOSTANDARD LVCMOS12        [get_ports {oLED[9]}]
set_property PACKAGE_PIN AC24           [get_ports {oLED[9]}]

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
