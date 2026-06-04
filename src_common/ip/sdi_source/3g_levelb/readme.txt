3G Level B转换模块v0.1
顶层模块threegb_test.v,信号定义如下：

vid_clk 时钟信号
vid_rst 上电复位信号

与SDI II MegeCore接口：
rx_datain_valid 与SDI II的rx_dataout_valid口连接
rx_datain 与SDI II rx_dataout口连接
rx_datain_eav 与SDI II 的rx_eav口连接
rx_std_phy 与SDI II 的rx_std口连接，2bit
rx_std 与解码后的rx_std_i连接，32bit
rx_align_locked 与SDI II 的rx_align_locked口连接
rx_trs_locked 与SDI II 的rx_trs_locked口连接

与video_in_trs_20b模块接口：
vid_out 与vid_in_data连接
vid_out_en与vid_ce连接
rx_level_b与level_b连接