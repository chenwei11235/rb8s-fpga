###################################################################
## PCIE (only when gPCIE_EN=1 / pcie_core_gen exists)
###################################################################
## Reference: original static set_false_path (备查)
# set_false_path -through [get_pins pcie_core_gen.pcie_dma_top_inst/pcie_gen3_8x.pcie_gen3_8x_uscl_inst/inst/pcie3_ip_i/inst/pcie3_uscale_top_inst/pcie3_uscale_wrapper_inst/PCIE_3_1_inst/CFGMAX*]
# set_false_path -through [get_nets pcie_core_gen.pcie_dma_top_inst/pcie_gen3_8x.pcie_gen3_8x_uscl_inst/inst/cfg_max*]
# set_false_path -from [get_ports iPCIe_RSTn]
## PCIe: XDC allows only constraint commands (no if/catch). Use get_* -quiet so missing IP nets/pins do not abort; iPCIe_RSTn is a top port.
set_false_path -through [get_pins -quiet pcie_core_gen.pcie_dma_top_inst/pcie_gen3_8x.pcie_gen3_8x_uscl_inst/inst/pcie3_ip_i/inst/pcie3_uscale_top_inst/pcie3_uscale_wrapper_inst/PCIE_3_1_inst/CFGMAX*]
set_false_path -through [get_nets -quiet pcie_core_gen.pcie_dma_top_inst/pcie_gen3_8x.pcie_gen3_8x_uscl_inst/inst/cfg_max*]
set_false_path -from [get_ports iPCIe_RSTn]
set_property CONFIG_VOLTAGE 1.8 [current_design]
set_property CFGBVS GND [current_design]
## Avoid Errors
###################################################################
set_property CLOCK_DEDICATED_ROUTE FALSE [get_nets clock_manager_inst/lmh1983_clk49m152_bufds/O]
set_property CLOCK_DEDICATED_ROUTE FALSE [get_nets iVAOP_DEC_CLK_IBUF_inst/O]
###################################################################
## clocks
###################################################################
create_clock -period 20.000 -name sys_clk50m            [get_pins clock_manager_inst/sys_clk100m_bufgdiv/O]
create_clock -period 37.037 -name lmh1983_clk27m        [get_pins clock_manager_inst/lmh1983_clk27m_bufg/O]
create_clock -period 20.345 -name lmh1983_clk49m152     [get_pins clock_manager_inst/lmh1983_clk49m152_bufg/O]
create_clock -period 6.734  -name lmh1983_148m5         [get_pins clock_manager_inst/lmh1983_clk148m5_bufg/O]
create_clock -period 6.740  -name lmh1983_148m35        [get_pins clock_manager_inst/lmh1983_clk148m35_bufg/O]
create_clock -period 6.734  -name lmh1983_muxclk_0      [get_pins clock_manager_inst/lmh1983_clock_multiplex[0].lmh1983_clock_mux_en.lmh1983_clk_mux_inst/O]
create_clock -period 6.734  -name lmh1983_muxclk_1      [get_pins clock_manager_inst/lmh1983_clock_multiplex[1].lmh1983_clock_mux_en.lmh1983_clk_mux_inst/O]
create_clock -period 6.666  -name ddr1_refclk_150m      [get_pins clock_manager_inst/ddr1_refclk_150m_bufg/O]

# HDMI 2.0 PHY Clock — rb8s_hdmi20 uses prod_def_pkg_hdmi20 (gHDMI20_EN=1)
## Reference: original static create_clock (备查)
# create_clock -period 3.367  -name hdmi20_phy_clock      [get_pins hdmi20_gen.hdmi_top_inst/HDMI_SS_wrapper_inst/HDMI_SS_i/vid_phy_controller_0/inst/gt_usrclk_source_inst/rx_mmcm.rxoutclk_mmcm0_i/rx_video_clk]
create_clock -period 3.367 -name hdmi20_phy_clock [get_pins hdmi20_gen.hdmi_top_inst/HDMI_SS_wrapper_inst/HDMI_SS_i/vid_phy_controller_0/inst/gt_usrclk_source_inst/rx_mmcm.rxoutclk_mmcm0_i/rx_video_clk]

## Reference: DDR / AXI (gDDR_MIG_EN=0 时用 MMCM 路径，见下方注释)
# DDR 150MHz Clock (MIG Enabled)
# create_clock -period 6.666 -name vid_proc_clk150m_1     [get_pins ddr_mig_top_inst/ddr_mig_gen.ddr4_64_inst/inst/u_ddr4_infrastructure/u_bufg_addn_ui_clk_3/O]
# DDR 150MHz Clock (MIG Disabled)
# create_clock -period 6.666 -name vid_proc_clk150m_1     [get_pins ddr_mig_top_inst/ddr_clock_gen.ddr_clock_mmcm_inst/inst/mmcme3_adv_inst/CLKOUT2]
# AXI Clock
# create_clock -period 4.000 -name axi_aclk               [get_pins pcie_core_gen.pcie_dma_top_inst/pcie_gen3_8x.pcie_gen3_8x_uscl_inst/inst/pcie3_ip_i/inst/gt_top_i/phy_clk_i/bufg_gt_userclk/O]

# DDR 150MHz MIG ui_clk (prod_def gDDR_MIG_EN=1) + AXI (gPCIE_EN=1)
create_clock -period 6.666 -name vid_proc_clk150m_1 [get_pins ddr_mig_top_inst/ddr_mig_gen.ddr4_64_inst/inst/u_ddr4_infrastructure/u_bufg_addn_ui_clk_3/O]
# If gDDR_MIG_EN=0: comment the line above and uncomment: create_clock -period 6.666 -name vid_proc_clk150m_1 [get_pins ddr_mig_top_inst/ddr_clock_gen.ddr_clock_mmcm_inst/inst/mmcme3_adv_inst/CLKOUT2]

create_clock -period 4.000 -name axi_aclk [get_pins pcie_core_gen.pcie_dma_top_inst/pcie_gen3_8x.pcie_gen3_8x_uscl_inst/inst/pcie3_ip_i/inst/gt_top_i/phy_clk_i/bufg_gt_userclk/O]

# SDI Clock
create_clock -period 6.734  -name sdi_refclk_148m5      [get_ports iMGTREFCLKP_227[0]]
create_clock -period 6.740  -name sdi_refclk_148m35     [get_ports iMGTREFCLKP_227[1]]

create_clock -period 3.367  -name sdi_rxclk_0           [get_pins xcku_sdi_rxtx_12g_top_inst/GTHio_12g_inst/gth_group[0].gth_channel.ultrascale_0_gthe3_channel_wrapper_inst/bufg_gt_rxusrclk_inst/I]
create_clock -period 3.367  -name sdi_rxclk_1           [get_pins xcku_sdi_rxtx_12g_top_inst/GTHio_12g_inst/gth_group[1].gth_channel.ultrascale_0_gthe3_channel_wrapper_inst/bufg_gt_rxusrclk_inst/I]
create_clock -period 6.734  -name sdi_rxclk_2           [get_pins xcku_sdi_rxtx_top_inst/GTHio_inst/sdi_gth_inst[2].gth_channel_gen.ultrascale_0_gthe3_channel_wrapper_inst/bufg_gt_rxusrclk_inst/I]
create_clock -period 6.734  -name sdi_rxclk_3           [get_pins xcku_sdi_rxtx_top_inst/GTHio_inst/sdi_gth_inst[3].gth_channel_gen.ultrascale_0_gthe3_channel_wrapper_inst/bufg_gt_rxusrclk_inst/I]
create_clock -period 6.734  -name sdi_rxclk_4           [get_pins xcku_sdi_rxtx_top_inst/GTHio_inst/sdi_gth_inst[4].gth_channel_gen.ultrascale_0_gthe3_channel_wrapper_inst/bufg_gt_rxusrclk_inst/I]
create_clock -period 6.734  -name sdi_rxclk_5           [get_pins xcku_sdi_rxtx_top_inst/GTHio_inst/sdi_gth_inst[5].gth_channel_gen.ultrascale_0_gthe3_channel_wrapper_inst/bufg_gt_rxusrclk_inst/I]
create_clock -period 6.734  -name sdi_rxclk_6           [get_pins xcku_sdi_rxtx_top_inst/GTHio_inst/sdi_gth_inst[6].gth_channel_gen.ultrascale_0_gthe3_channel_wrapper_inst/bufg_gt_rxusrclk_inst/I]
create_clock -period 6.734  -name sdi_rxclk_7           [get_pins xcku_sdi_rxtx_top_inst/GTHio_inst/sdi_gth_inst[7].gth_channel_gen.ultrascale_0_gthe3_channel_wrapper_inst/bufg_gt_rxusrclk_inst/I]
create_clock -period 6.734  -name sdi_rxclk_8           [get_pins xcku_sdi_rxtx_top_inst/GTHio_inst/sdi_gth_inst[8].gth_channel_gen.ultrascale_0_gthe3_channel_wrapper_inst/bufg_gt_rxusrclk_inst/I]
create_clock -period 6.734  -name sdi_rxclk_9           [get_pins xcku_sdi_rxtx_top_inst/GTHio_inst/sdi_gth_inst[9].gth_channel_gen.ultrascale_0_gthe3_channel_wrapper_inst/bufg_gt_rxusrclk_inst/I]
create_clock -period 3.367  -name sdi_rxclk_10          [get_pins xcku_sdi_rxtx_12g_top_inst/GTHio_12g_inst/gth_group[2].gth_channel.ultrascale_0_gthe3_channel_wrapper_inst/bufg_gt_rxusrclk_inst/I]
create_clock -period 3.367  -name sdi_rxclk_11          [get_pins xcku_sdi_rxtx_12g_top_inst/GTHio_12g_inst/gth_group[3].gth_channel.ultrascale_0_gthe3_channel_wrapper_inst/bufg_gt_rxusrclk_inst/I]

create_clock -period 3.367  -name sdi_txclk_0           [get_pins xcku_sdi_rxtx_12g_top_inst/GTHio_12g_inst/gth_group[0].gth_channel.ultrascale_0_gthe3_channel_wrapper_inst/bufg_gt_txusrclk_inst/I]
create_clock -period 3.367  -name sdi_txclk_1           [get_pins xcku_sdi_rxtx_12g_top_inst/GTHio_12g_inst/gth_group[1].gth_channel.ultrascale_0_gthe3_channel_wrapper_inst/bufg_gt_txusrclk_inst/I]
create_clock -period 6.734  -name sdi_txclk_2           [get_pins xcku_sdi_rxtx_top_inst/GTHio_inst/sdi_gth_inst[2].gth_channel_gen.ultrascale_0_gthe3_channel_wrapper_inst/bufg_gt_txusrclk_inst/I]
create_clock -period 6.734  -name sdi_txclk_3           [get_pins xcku_sdi_rxtx_top_inst/GTHio_inst/sdi_gth_inst[3].gth_channel_gen.ultrascale_0_gthe3_channel_wrapper_inst/bufg_gt_txusrclk_inst/I]
create_clock -period 6.734  -name sdi_txclk_4           [get_pins xcku_sdi_rxtx_top_inst/GTHio_inst/sdi_gth_inst[4].gth_channel_gen.ultrascale_0_gthe3_channel_wrapper_inst/bufg_gt_txusrclk_inst/I]
create_clock -period 6.734  -name sdi_txclk_5           [get_pins xcku_sdi_rxtx_top_inst/GTHio_inst/sdi_gth_inst[5].gth_channel_gen.ultrascale_0_gthe3_channel_wrapper_inst/bufg_gt_txusrclk_inst/I]
create_clock -period 6.734  -name sdi_txclk_6           [get_pins xcku_sdi_rxtx_top_inst/GTHio_inst/sdi_gth_inst[6].gth_channel_gen.ultrascale_0_gthe3_channel_wrapper_inst/bufg_gt_txusrclk_inst/I]
create_clock -period 6.734  -name sdi_txclk_7           [get_pins xcku_sdi_rxtx_top_inst/GTHio_inst/sdi_gth_inst[7].gth_channel_gen.ultrascale_0_gthe3_channel_wrapper_inst/bufg_gt_txusrclk_inst/I]
create_clock -period 6.734  -name sdi_txclk_8           [get_pins xcku_sdi_rxtx_top_inst/GTHio_inst/sdi_gth_inst[8].gth_channel_gen.ultrascale_0_gthe3_channel_wrapper_inst/bufg_gt_txusrclk_inst/I]
create_clock -period 6.734  -name sdi_txclk_9           [get_pins xcku_sdi_rxtx_top_inst/GTHio_inst/sdi_gth_inst[9].gth_channel_gen.ultrascale_0_gthe3_channel_wrapper_inst/bufg_gt_txusrclk_inst/I]
create_clock -period 3.367  -name sdi_txclk_10          [get_pins xcku_sdi_rxtx_12g_top_inst/GTHio_12g_inst/gth_group[2].gth_channel.ultrascale_0_gthe3_channel_wrapper_inst/bufg_gt_txusrclk_inst/I]
create_clock -period 3.367  -name sdi_txclk_11          [get_pins xcku_sdi_rxtx_12g_top_inst/GTHio_12g_inst/gth_group[3].gth_channel.ultrascale_0_gthe3_channel_wrapper_inst/bufg_gt_txusrclk_inst/I]

#VAOP CMPST RX Clock
create_clock -period 37.037  -name cmpst_rx_clk_27m      [get_ports iVAOP_DEC_CLK]

###################################################################
## asynchronous groups
###################################################################
set_clock_groups -asynchronous -group [get_clocks sys_clk50m -include_generated_clocks]
set_clock_groups -asynchronous -group [get_clocks lmh1983_clk27m -include_generated_clocks]
set_clock_groups -asynchronous -group [get_clocks lmh1983_clk49m152 -include_generated_clocks]
set_clock_groups -asynchronous -group [get_clocks lmh1983_148m5 -include_generated_clocks]
set_clock_groups -asynchronous -group [get_clocks lmh1983_148m35 -include_generated_clocks]
set_clock_groups -asynchronous -group [get_clocks lmh1983_muxclk_0 -include_generated_clocks]
set_clock_groups -asynchronous -group [get_clocks lmh1983_muxclk_1 -include_generated_clocks]
set_clock_groups -asynchronous -group [get_clocks ddr1_refclk_150m -include_generated_clocks]
set_clock_groups -asynchronous -group [get_clocks vid_proc_clk150m_1 -include_generated_clocks]
set_clock_groups -asynchronous -group [get_clocks axi_aclk -include_generated_clocks]

## Reference: original static set_clock_groups (同上，仅作备查)
# set_clock_groups -asynchronous -group [get_clocks vid_proc_clk150m_1 -include_generated_clocks]
# #set_clock_groups -asynchronous -group [get_clocks vid_proc_clk150m_2 -include_generated_clocks]
# set_clock_groups -asynchronous -group [get_clocks axi_aclk -include_generated_clocks]

set_clock_groups -asynchronous -group [get_clocks sdi_rxclk_0 -include_generated_clocks]
set_clock_groups -asynchronous -group [get_clocks sdi_rxclk_1 -include_generated_clocks]
set_clock_groups -asynchronous -group [get_clocks sdi_rxclk_2 -include_generated_clocks]
set_clock_groups -asynchronous -group [get_clocks sdi_rxclk_3 -include_generated_clocks]
set_clock_groups -asynchronous -group [get_clocks sdi_rxclk_4 -include_generated_clocks]
set_clock_groups -asynchronous -group [get_clocks sdi_rxclk_5 -include_generated_clocks]
set_clock_groups -asynchronous -group [get_clocks sdi_rxclk_6 -include_generated_clocks]
set_clock_groups -asynchronous -group [get_clocks sdi_rxclk_7 -include_generated_clocks]
set_clock_groups -asynchronous -group [get_clocks sdi_rxclk_8 -include_generated_clocks]
set_clock_groups -asynchronous -group [get_clocks sdi_rxclk_9 -include_generated_clocks]
set_clock_groups -asynchronous -group [get_clocks sdi_rxclk_10 -include_generated_clocks]
set_clock_groups -asynchronous -group [get_clocks sdi_rxclk_11 -include_generated_clocks]
set_clock_groups -asynchronous -group [get_clocks sdi_txclk_0 -include_generated_clocks]
set_clock_groups -asynchronous -group [get_clocks sdi_txclk_1 -include_generated_clocks]
set_clock_groups -asynchronous -group [get_clocks sdi_txclk_2 -include_generated_clocks]
set_clock_groups -asynchronous -group [get_clocks sdi_txclk_3 -include_generated_clocks]
set_clock_groups -asynchronous -group [get_clocks sdi_txclk_4 -include_generated_clocks]
set_clock_groups -asynchronous -group [get_clocks sdi_txclk_5 -include_generated_clocks]
set_clock_groups -asynchronous -group [get_clocks sdi_txclk_6 -include_generated_clocks]
set_clock_groups -asynchronous -group [get_clocks sdi_txclk_7 -include_generated_clocks]
set_clock_groups -asynchronous -group [get_clocks sdi_txclk_8 -include_generated_clocks]
set_clock_groups -asynchronous -group [get_clocks sdi_txclk_9 -include_generated_clocks]
set_clock_groups -asynchronous -group [get_clocks sdi_txclk_10 -include_generated_clocks]
set_clock_groups -asynchronous -group [get_clocks sdi_txclk_11 -include_generated_clocks]