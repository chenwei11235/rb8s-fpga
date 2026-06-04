
######################################################################################################################
# MGT io Locations
# Normally this constrains is not necessary because the locations of most IOs are available in the MGT IP cores.
######################################################################################################################

# MGT 225 & 224 for PCIe
set_property PACKAGE_PIN AB6            [get_ports iPCIe_REFCLK_p]
set_property PACKAGE_PIN AB5            [get_ports iPCIe_REFCLK_n]
create_clock -name iPCIe_REFCLK         -period 10 [get_ports iPCIe_REFCLK_p]

set_property PACKAGE_PIN AB2            [get_ports iPCIe_RX_p[0]]
set_property PACKAGE_PIN AB1            [get_ports iPCIe_RX_n[0]]

set_property PACKAGE_PIN AD2            [get_ports iPCIe_RX_p[1]]
set_property PACKAGE_PIN AD1            [get_ports iPCIe_RX_n[1]]

set_property PACKAGE_PIN AF2            [get_ports iPCIe_RX_p[2]]
set_property PACKAGE_PIN AF1            [get_ports iPCIe_RX_n[2]]

set_property PACKAGE_PIN AH2            [get_ports iPCIe_RX_p[3]]
set_property PACKAGE_PIN AH1            [get_ports iPCIe_RX_n[3]]

set_property PACKAGE_PIN AJ4            [get_ports iPCIe_RX_p[4]]
set_property PACKAGE_PIN AJ3            [get_ports iPCIe_RX_n[4]]

set_property PACKAGE_PIN AK2            [get_ports iPCIe_RX_p[5]]
set_property PACKAGE_PIN AK1            [get_ports iPCIe_RX_n[5]]

set_property PACKAGE_PIN AM2            [get_ports iPCIe_RX_p[6]]
set_property PACKAGE_PIN AM1            [get_ports iPCIe_RX_n[6]]

set_property PACKAGE_PIN AP2            [get_ports iPCIe_RX_p[7]]
set_property PACKAGE_PIN AP1            [get_ports iPCIe_RX_n[7]]

set_property PACKAGE_PIN AC4            [get_ports oPCIe_TX_p[0]]
set_property PACKAGE_PIN AC3            [get_ports oPCIe_TX_n[0]]

set_property PACKAGE_PIN AE4            [get_ports oPCIe_TX_p[1]]
set_property PACKAGE_PIN AE3            [get_ports oPCIe_TX_n[1]]

set_property PACKAGE_PIN AG4            [get_ports oPCIe_TX_p[2]]
set_property PACKAGE_PIN AG3            [get_ports oPCIe_TX_n[2]]

set_property PACKAGE_PIN AH6            [get_ports oPCIe_TX_p[3]]
set_property PACKAGE_PIN AH5            [get_ports oPCIe_TX_n[3]]

set_property PACKAGE_PIN AK6            [get_ports oPCIe_TX_p[4]]
set_property PACKAGE_PIN AK5            [get_ports oPCIe_TX_n[4]]

set_property PACKAGE_PIN AL4            [get_ports oPCIe_TX_p[5]]
set_property PACKAGE_PIN AL3            [get_ports oPCIe_TX_n[5]]

set_property PACKAGE_PIN AM6            [get_ports oPCIe_TX_p[6]]
set_property PACKAGE_PIN AM5            [get_ports oPCIe_TX_n[6]]

set_property PACKAGE_PIN AN4            [get_ports oPCIe_TX_p[7]]
set_property PACKAGE_PIN AN3            [get_ports oPCIe_TX_n[7]]

# MGT 225 & 224 unused IOs
set_property PACKAGE_PIN AF6            [get_ports iMGTREFCLKP_224[0]]
set_property PACKAGE_PIN AF5            [get_ports iMGTREFCLKN_224[0]]

set_property PACKAGE_PIN AD6            [get_ports iMGTREFCLKP_224[1]]
set_property PACKAGE_PIN AD5            [get_ports iMGTREFCLKN_224[1]]

set_property PACKAGE_PIN Y6             [get_ports iMGTREFCLK1P_225]
set_property PACKAGE_PIN Y5             [get_ports iMGTREFCLK1N_225]


# MGT 226
set_property PACKAGE_PIN V6             [get_ports iMGTREFCLKP_226[0]]
set_property PACKAGE_PIN V5             [get_ports iMGTREFCLKN_226[0]]

set_property PACKAGE_PIN T6             [get_ports iMGTREFCLKP_226[1]]
set_property PACKAGE_PIN T5             [get_ports iMGTREFCLKN_226[1]]

set_property PACKAGE_PIN Y2             [get_ports iMGTHRXP_226[0]]
set_property PACKAGE_PIN Y1             [get_ports iMGTHRXN_226[0]]

set_property PACKAGE_PIN V2             [get_ports iMGTHRXP_226[1]]
set_property PACKAGE_PIN V1             [get_ports iMGTHRXN_226[1]]

set_property PACKAGE_PIN T2             [get_ports iMGTHRXP_226[2]]
set_property PACKAGE_PIN T1             [get_ports iMGTHRXN_226[2]]

set_property PACKAGE_PIN P2             [get_ports iMGTHRXP_226[3]]
set_property PACKAGE_PIN P1             [get_ports iMGTHRXN_226[3]]

set_property PACKAGE_PIN AA4            [get_ports oMGTHTXP_226[0]]
set_property PACKAGE_PIN AA3            [get_ports oMGTHTXN_226[0]]

set_property PACKAGE_PIN W4             [get_ports oMGTHTXP_226[1]]
set_property PACKAGE_PIN W3             [get_ports oMGTHTXN_226[1]]

set_property PACKAGE_PIN U4             [get_ports oMGTHTXP_226[2]]
set_property PACKAGE_PIN U3             [get_ports oMGTHTXN_226[2]]

set_property PACKAGE_PIN R4             [get_ports oMGTHTXP_226[3]]
set_property PACKAGE_PIN R3             [get_ports oMGTHTXN_226[3]]

# MGT 227
set_property PACKAGE_PIN P6             [get_ports iMGTREFCLKP_227[0]]
set_property PACKAGE_PIN P5             [get_ports iMGTREFCLKN_227[0]]

set_property PACKAGE_PIN M6             [get_ports iMGTREFCLKP_227[1]]
set_property PACKAGE_PIN M5             [get_ports iMGTREFCLKN_227[1]]

set_property PACKAGE_PIN M2             [get_ports iMGTHRXP_227[0]]
set_property PACKAGE_PIN M1             [get_ports iMGTHRXN_227[0]]

set_property PACKAGE_PIN K2             [get_ports iMGTHRXP_227[1]]
set_property PACKAGE_PIN K1             [get_ports iMGTHRXN_227[1]]

set_property PACKAGE_PIN H2             [get_ports iMGTHRXP_227[2]]
set_property PACKAGE_PIN H1             [get_ports iMGTHRXN_227[2]]

set_property PACKAGE_PIN F2             [get_ports iMGTHRXP_227[3]]
set_property PACKAGE_PIN F1             [get_ports iMGTHRXN_227[3]]

set_property PACKAGE_PIN N4             [get_ports oMGTHTXP_227[0]]
set_property PACKAGE_PIN N3             [get_ports oMGTHTXN_227[0]]

set_property PACKAGE_PIN L4             [get_ports oMGTHTXP_227[1]]
set_property PACKAGE_PIN L3             [get_ports oMGTHTXN_227[1]]

set_property PACKAGE_PIN J4             [get_ports oMGTHTXP_227[2]]
set_property PACKAGE_PIN J3             [get_ports oMGTHTXN_227[2]]

set_property PACKAGE_PIN G4             [get_ports oMGTHTXP_227[3]]
set_property PACKAGE_PIN G3             [get_ports oMGTHTXN_227[3]]

# MGT 228
set_property PACKAGE_PIN K6             [get_ports iMGTREFCLKP_228[0]]
set_property PACKAGE_PIN K5             [get_ports iMGTREFCLKN_228[0]]

set_property PACKAGE_PIN H6             [get_ports iMGTREFCLKP_228[1]]
set_property PACKAGE_PIN H5             [get_ports iMGTREFCLKN_228[1]]

set_property PACKAGE_PIN E4             [get_ports iMGTHRXP_228[0]]
set_property PACKAGE_PIN E3             [get_ports iMGTHRXN_228[0]]

set_property PACKAGE_PIN D2             [get_ports iMGTHRXP_228[1]]
set_property PACKAGE_PIN D1             [get_ports iMGTHRXN_228[1]]

set_property PACKAGE_PIN B2             [get_ports iMGTHRXP_228[2]]
set_property PACKAGE_PIN B1             [get_ports iMGTHRXN_228[2]]

set_property PACKAGE_PIN A4             [get_ports iMGTHRXP_228[3]]
set_property PACKAGE_PIN A3             [get_ports iMGTHRXN_228[3]]

set_property PACKAGE_PIN F6             [get_ports oMGTHTXP_228[0]]
set_property PACKAGE_PIN F5             [get_ports oMGTHTXN_228[0]]

set_property PACKAGE_PIN D6             [get_ports oMGTHTXP_228[1]]
set_property PACKAGE_PIN D5             [get_ports oMGTHTXN_228[1]]

set_property PACKAGE_PIN C4             [get_ports oMGTHTXP_228[2]]
set_property PACKAGE_PIN C3             [get_ports oMGTHTXN_228[2]]

set_property PACKAGE_PIN B6             [get_ports oMGTHTXP_228[3]]
set_property PACKAGE_PIN B5             [get_ports oMGTHTXN_228[3]]

## For HDMI 2.0, the channel 4 are treated as common IOs
#set_property PACKAGE_PIN AB21           [get_ports iMGTHRXP_228[3]]
#set_property PACKAGE_PIN AC21           [get_ports iMGTHRXN_228[3]]
#set_property PACKAGE_PIN AA20           [get_ports oMGTHTXP_228[3]]
#set_property PACKAGE_PIN AB20           [get_ports oMGTHTXN_228[3]]
#set_property IOSTANDARD SSTL12_DCI      [get_ports iMGTHRXP_228[3]]
#set_property IOSTANDARD SSTL12_DCI      [get_ports iMGTHRXN_228[3]]
#set_property IOSTANDARD SSTL12_DCI      [get_ports oMGTHTXP_228[3]]
#set_property IOSTANDARD SSTL12_DCI      [get_ports oMGTHTXN_228[3]]
