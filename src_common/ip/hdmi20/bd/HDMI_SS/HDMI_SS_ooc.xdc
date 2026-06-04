################################################################################

# This XDC is used only for OOC mode of synthesis, implementation
# This constraints file contains default clock frequencies to be used during
# out-of-context flows such as OOC Synthesis and Hierarchical Designs.
# This constraints file is not used in normal top-down synthesis (default flow
# of Vivado)
################################################################################
create_clock -name iRX_VID_AXIS_CLK -period 13.468 [get_ports iRX_VID_AXIS_CLK]
create_clock -name iTX_VID_AXIS_CLK -period 3.367 [get_ports iTX_VID_AXIS_CLK]
create_clock -name iTX_AUDIO_AXIS_CLK -period 20.345 [get_ports iTX_AUDIO_AXIS_CLK]
create_clock -name iRX_AUDIO_AXIS_CLK -period 6.667 [get_ports iRX_AUDIO_AXIS_CLK]
create_clock -name iCLK_IN -period 10 [get_ports iCLK_IN]

################################################################################