`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2021/02/04 15:07:58
// Design Name: 
// Module Name: dut_video_gen
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module      video_gen
(
    input               vid_clk,
    input               rst_n,
    
    output              o_clk,
    output      [2:0]   o_fvh
);

reg     [7:0]       x_cnt;
reg     [7:0]       x_cnt_d1;
reg     [7:0]       y_cnt;
reg                 vid_vs;
reg                 vid_hs;
//  reg                 vid_de;

always @ (posedge vid_clk or negedge rst_n)
begin
    if(~rst_n)
        x_cnt <= 8'd0;
    else
        x_cnt <= 8'd1 + x_cnt;
end

always @ (posedge vid_clk or negedge rst_n)
begin
    if(~rst_n)
        x_cnt_d1 <= 8'd0;
    else
        x_cnt_d1 <= x_cnt;
end

always @ (posedge vid_clk or negedge rst_n)
begin
    if(~rst_n)
        y_cnt <= 8'd0;
    else if(x_cnt_d1 == 8'hff)
        y_cnt <= 8'd1 + y_cnt;
    else
        y_cnt <= y_cnt;
end

//  use x_cnt_d1 and y_cnt to gen vs hs de
always @ (posedge vid_clk or negedge rst_n)
begin
    if(~rst_n)
        vid_hs <= 1'b0;
    else if(x_cnt_d1 <= 8'd55)
        vid_hs <= 1'b1;
    else
        vid_hs <= 1'b0;
end

always @ (posedge vid_clk or negedge rst_n)
begin
    if(~rst_n)
        vid_vs <= 1'b1;
    else if(y_cnt <= 8'd54)
        vid_vs <= 1'b1;
    else
        vid_vs <= 1'b0;
end

assign o_clk = vid_clk;
assign o_fvh[2] = 1'b0;
assign o_fvh[1] = vid_vs;
assign o_fvh[0] = vid_hs;

endmodule
