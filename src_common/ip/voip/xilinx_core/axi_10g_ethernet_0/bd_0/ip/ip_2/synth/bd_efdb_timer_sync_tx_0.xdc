# This is the critical clock domain signal crossing upon which this entire design is hinged
set_max_delay -from [get_cells {*bit8_sample_rising/source_data_in_reg*_reg}] -to [get_cells {*bit8_sample_rising/data_sync1_reg}] 0.800 -datapath_only
set_max_delay -from [get_cells {*bit8_sample_falling/source_data_in_reg*_reg}] -to [get_cells {*bit8_sample_falling/data_sync1_reg}] 0.800 -datapath_only

# RLOC constraints to ensure that above CDC-flops have least routing delay
set cell0_x0y0 bit8_sample_rising/source_data_in_reg1_reg
set cell1_x0y0 bit8_sample_falling/source_data_in_reg1_reg
set cell0_x0y1 bit8_sample_rising/data_sync1_reg 
set cell1_x0y1 bit8_sample_falling/data_sync1_reg 
create_macro [current_instance .]_timer_sync_1588_rising_macro
create_macro [current_instance .]_timer_sync_1588_falling_macro
update_macro [current_instance .]_timer_sync_1588_rising_macro  "$cell0_x0y0 X0Y0 $cell0_x0y1 X0Y1"
update_macro [current_instance .]_timer_sync_1588_falling_macro "$cell1_x0y0 X0Y0 $cell1_x0y1 X0Y1"

# Constrain the static busses for sampling onto the local clock domain
set_max_delay -from [get_cells {*source_nanosec_sample_reg[*]}] -to [get_cells {*source_nanosec_8_0_wrap_value_reg[*]}] 6.4 -datapath_only
set_max_delay -from [get_cells {*timer_sec_sample_reg[*]}]      -to [get_cells {*resync_sec_reg[*]}] 6.4 -datapath_only
set_max_delay -from [get_cells {*source_nanosec_sample_reg[*]}] -to [get_cells {*resync_nanosec_reg[*]}] 6.4 -datapath_only

