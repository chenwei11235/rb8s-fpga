
set_property BITSTREAM.CONFIG.CONFIGRATE 82 [current_design]
set_property BITSTREAM.CONFIG.SPI_BUSWIDTH 4 [current_design]
set_property BITSTREAM.CONFIG.EXTMASTERCCLK_EN DISABLE [current_design]
set_property BITSTREAM.GENERAL.COMPRESS TRUE [current_design]

######################################################
# Tandem Bootup
######################################################
## Must specify a CONFIG_MODE to set property HD.OVERRIDE_PERSIST. 
#set_property CONFIG_MODE SPIx4 [current_design]

### Since the refclk is within the range of the main pblock, add the refclk IBUF 
### and its BUFG_GT to the main pblock.
#set_property HD.TANDEM_IP_PBLOCK Stage1_Main [get_cells pcie_core_gen.pcie_dma_top_inst/pcie_refclk_us7.pcie_refclk_ibuf]

### Since the reset pin is within the config IO Bank, add the Reset IOB to the config IO Bank pblock that is already created by the solution IP
#set_property HD.TANDEM_IP_PBLOCK Stage1_Config_IO [get_cells iPCIe_RSTn_IBUF_inst]

### All the other IOs in bank 65 should be included in pblock because of the iPCIe_RSTn_IBUF_inst
#set_property HD.TANDEM_IP_PBLOCK Stage1_Config_IO [get_cells oLMH1983_F_OBUF_inst]
#set_property HD.TANDEM_IP_PBLOCK Stage1_Config_IO [get_cells oLMH1983_V_OBUF_inst]
#set_property HD.TANDEM_IP_PBLOCK Stage1_Config_IO [get_cells oLMH1983_H_OBUF_inst]

#set_property HD.TANDEM_IP_PBLOCK Stage1_Config_IO [get_cells ioJ14_P38_OBUF_inst]
#set_property HD.TANDEM_IP_PBLOCK Stage1_Config_IO [get_cells ioJ14_P39_IBUF_inst]
#set_property HD.TANDEM_IP_PBLOCK Stage1_Config_IO [get_cells ioJ14_P79_OBUF_inst]

#set_property HD.TANDEM_IP_PBLOCK Stage1_Config_IO [get_cells hdmi20_gen.hdmi_top_inst/HDMI_SS_wrapper_inst/rx_ddc_scl_iobuf]
#set_property HD.TANDEM_IP_PBLOCK Stage1_Config_IO [get_cells hdmi20_gen.hdmi_top_inst/HDMI_SS_wrapper_inst/rx_ddc_sda_iobuf]
#set_property HD.TANDEM_IP_PBLOCK Stage1_Config_IO [get_cells hdmi20_gen.hdmi_top_inst/HDMI_SS_wrapper_inst/tx_ddc_scl_iobuf]
#set_property HD.TANDEM_IP_PBLOCK Stage1_Config_IO [get_cells hdmi20_gen.hdmi_top_inst/HDMI_SS_wrapper_inst/tx_ddc_sda_iobuf]