module threegb_demux(
    vid_clk,
    vid_rst,

    rx_datain_valid,
    rx_datain,
    rx_datain_eav,
    rx_std,
    rx_align_locked,          
    rx_trs_locked,          

    rx_dataout_a,
    rx_dataout_b,
    rx_dataout_en,
    rx_dataout_eav,
    rx_level_b
);

input vid_clk;
input vid_rst;

input rx_datain_valid;
input [19:0]rx_datain;
input rx_datain_eav;
input [1:0]rx_std;
input rx_align_locked;
input rx_trs_locked;

output [19:0]rx_dataout_a;
output [19:0]rx_dataout_b;
output rx_dataout_en;
output rx_dataout_eav;
output rx_level_b;

reg [19:0]rx_dataout_a;
reg [19:0]rx_dataout_b;
reg rx_dataout_en;
reg rx_level_b;

reg data_ena;
reg demux_ena;
reg demux_ena_dly;
reg [19:0]rx_data_dly;
reg rx_eav_dly;

wire all_locked;
wire hd_sdn;
wire threegb;
wire [19:0]rx_dataout_a_temp;
wire [19:0]rx_dataout_b_temp;
wire rx_dataout_en_temp;
wire rx_dataout_eav;
wire rx_eav_risedge;

assign all_locked = rx_align_locked & rx_trs_locked;
assign hd_sdn = rx_std != 2'b00;
assign threegb = rx_std == 2'b10;

always @(posedge vid_clk or posedge vid_rst)
begin
  if(vid_rst)
    demux_ena <= 1'b0;
  else if(all_locked && rx_datain_eav && threegb)               //align to the active data of each line
    demux_ena <= 1'b1;
  else if(all_locked && rx_std != 2'b10)
    demux_ena <= 1'b0;
  else if(!all_locked)
    demux_ena <= 1'b0;
end

always @(posedge vid_clk or posedge vid_rst)
begin
  if(vid_rst)
    demux_ena_dly <= 1'b0;
  else
    demux_ena_dly <= demux_ena;
end

always @(posedge vid_clk or posedge vid_rst)
begin
  if(vid_rst)
    rx_data_dly <= 20'd0;
  else
    rx_data_dly <= rx_datain;
end

always @(posedge vid_clk or posedge vid_rst)
begin
  if(vid_rst)
    rx_eav_dly <= 1'b0;
  else
    rx_eav_dly <= rx_datain_eav;
end

assign rx_eav_risedge = (rx_eav_dly==1'b0 && rx_datain_eav==1'b1) ? 1'b1 : 1'b0;

always @(posedge vid_clk or posedge vid_rst)
begin
  if(vid_rst)
    data_ena <= 1'b0;
  else if(rx_eav_risedge)
    data_ena <= 1'b1;
  else  
    data_ena <= ~data_ena;
  //else
    //data_ena <= 1'b0;
end    

assign rx_dataout_a_temp = demux_ena_dly ? {rx_datain[19:10],rx_data_dly[19:10]} : hd_sdn ? rx_datain : {rx_datain[9:0],rx_datain[9:0]};
assign rx_dataout_b_temp = demux_ena_dly ? {rx_datain[9:0],rx_data_dly[9:0]} : hd_sdn ? rx_datain : {rx_datain[9:0],rx_datain[9:0]};
assign rx_dataout_en_temp = demux_ena_dly ? data_ena : rx_datain_valid;

always @(posedge vid_clk or posedge vid_rst)
begin
  if(vid_rst)
  begin
    rx_dataout_a <= 20'd0;
    rx_dataout_b <= 20'd0;
    rx_dataout_en <= 1'b0;
  end
  else
  begin
    rx_dataout_a <= rx_dataout_a_temp;
    rx_dataout_b <= rx_dataout_b_temp;
    rx_dataout_en <= rx_dataout_en_temp;
  end
end 

assign  rx_dataout_eav = rx_eav_dly;
always @(posedge vid_clk or posedge vid_rst)
begin
  if(vid_rst)
    rx_level_b <= 1'b0;
  else
    rx_level_b <= demux_ena_dly;
end

endmodule



