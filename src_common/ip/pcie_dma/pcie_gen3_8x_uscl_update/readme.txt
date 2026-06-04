**********************************************************************
IP中的两个文件经过了手动修改，分别为：
**********************************************************************
-----------------------------------------------------
\pcie_gen3_8x_uscl\synth\pcie_gen3_8x_uscl.v
-----------------------------------------------------
其中cfg_mgmt_read_data分配给了cfg_negotiated_width_o和cfg_current_speed_o，修改如下：

wire [3:0] cfg_negotiated_width_o;
wire [2:0] cfg_current_speed_o;
assign cfg_mgmt_read_data[3:0]= cfg_negotiated_width_o;
assign cfg_mgmt_read_data[6:4]= cfg_current_speed_o;

    .cfg_mgmt_read_data(),		//(cfg_mgmt_read_data),

    .cfg_negotiated_width_o(cfg_negotiated_width_o),
    .cfg_current_speed_o(cfg_current_speed_o),

-----------------------------------------------------
\pcie_gen3_8x_uscl\ip_0\source\pcie_gen3_8x_uscl_pcie3_ip_pcie3_uscale_core_top.v
-----------------------------------------------------
去掉对store_ltssm信号的mark_debug约束。修改如下：
(* mark_debug *) wire store_ltssm;  =》  wire store_ltssm;

**********************************************************************
IP更新方法（参考ug896-Editing Subsystem IP）
**********************************************************************
1. 替换原有的代码文件（或者使用其它文本编辑器修改代码文件）
2. 在tcl命令行中，输入“reset_run pcie_gen3_8x_uscl_synth_1”
3. 在tcl命令行中，输入“launch_run pcie_gen3_8x_uscl_synth_1”
（运行前，建议将工程目录下的.runs中的pcie_gen3_8x_uscl_synth_1目录以及.cache文件夹全部清空）