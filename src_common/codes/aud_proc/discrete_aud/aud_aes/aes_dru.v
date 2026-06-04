//------------------------------------------------------------------------------ 
// Copyright (c) 2006 Xilinx, Inc. 
// All Rights Reserved 
//------------------------------------------------------------------------------ 
//   ____  ____ 
//  /   /\/   / 
// /___/  \  /   Vendor: Xilinx 
// \   \   \/    Author: John F. Snow, Advanced Product Division, Xilinx, Inc.
//  \   \        Filename: $RCSfile: aes_dru.v,rcs $
//  /   /        Date Last Modified:  $Date: 2006-05-22 15:19:07-06 $
// /___/   /\    Date Created: Mar 29, 2006 
// \   \  /  \ 
//  \___\/\___\ 
// 
//
// Revision History: 
// $Log: aes_dru.v,rcs $
// Revision 1.2  2006-05-22 15:19:07-06  jsnow
// Initial release of multi-rate data recovery unit for AES3 audio.
//
//------------------------------------------------------------------------------ 
//
//     XILINX IS PROVIDING THIS DESIGN, CODE, OR INFORMATION "AS IS"
//     SOLELY FOR USE IN DEVELOPING PROGRAMS AND SOLUTIONS FOR
//     XILINX DEVICES.  BY PROVIDING THIS DESIGN, CODE, OR INFORMATION
//     AS ONE POSSIBLE IMPLEMENTATION OF THIS FEATURE, APPLICATION
//     OR STANDARD, XILINX IS MAKING NO REPRESENTATION THAT THIS
//     IMPLEMENTATION IS FREE FROM ANY CLAIMS OF INFRINGEMENT,
//     AND YOU ARE RESPONSIBLE FOR OBTAINING ANY RIGHTS YOU MAY REQUIRE
//     FOR YOUR IMPLEMENTATION.  XILINX EXPRESSLY DISCLAIMS ANY
//     WARRANTY WHATSOEVER WITH RESPECT TO THE ADEQUACY OF THE
//     IMPLEMENTATION, INCLUDING BUT NOT LIMITED TO ANY WARRANTIES OR
//     REPRESENTATIONS THAT THIS IMPLEMENTATION IS FREE FROM CLAIMS OF
//     INFRINGEMENT, IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS
//     FOR A PARTICULAR PURPOSE.
//
//------------------------------------------------------------------------------ 
/*
This is the multirate data recovery unit for the AES3 receiver. The DRU uses
a high speed oversampling circuit. It determines the minimum time between
transitions in the bitstream and then uses 1/2 the value as the offset from 
the last edge position to sample the bitstream.

The DRU produces a single recovered bit out whenever data_valid is asserted.
*/
//------------------------------------------------------------------------------

//Important: min_hold fixed set 8 for clk is 49.152M

`timescale 1 ps / 1ps

module aes_dru (
    input  wire             clk,            // oversampling clock
    input  wire             rst,            // async reset
    input  wire             serin,          // serial bitstream input
    output reg              data_out,       // recovered data serial out
    output reg              data_valid);    // asserted when data_out is valid
    
//
// Internal signal definitions
//
parameter   UPDATE_CNTR_WIDTH = 10;
parameter   MIN_VAL_WIDTH = 10;

reg  [2:0]                      inffs;              // edge detection FFs
wire                            edge_detect;        // edge detection signal
reg  [MIN_VAL_WIDTH-1:0]        min_cntr;           // counts clocks between edges
reg  [MIN_VAL_WIDTH-1:0]        min_capture;        // minimum capture reg
wire  [MIN_VAL_WIDTH-1:0]       min_hold;           // minimum value hold reg
wire                            update_min;         // update the min cap & hold regs
wire                            new_min;            // symlen_cntr < min_capture
reg  [UPDATE_CNTR_WIDTH - 1:0]  update_cntr;        // update period counter
reg  [MIN_VAL_WIDTH-1:0]        sample_cntr;        // finds sample points
wire                            sample_now;         // asserted when time to sample

reg [2:0]                       filter_ffs;
reg                             serin_fil;     

                
//
// Input FFs
//
// A shift register of three FFs is used to sample the incoming bitstream.
// The first and second FF remove metastability from the signal. The outputs
// of the second FF and the third FF are compared to determine when an edge
// occurs.
//
always @ (posedge clk or posedge rst)
begin
    if(rst)
       filter_ffs <= 3'b0; 
    else
       filter_ffs <= {filter_ffs[1:0], serin};
end

always@(filter_ffs)
    begin
      case (filter_ffs)
        3'b000 : begin
                    serin_fil <= 0;
                 end
        3'b001 : begin
                    serin_fil <= 0;
                 end
        3'b010 : begin
                    serin_fil <= 0;
                 end
        3'b011 : begin
                    serin_fil <= 1;
                 end
        3'b100 : begin
                    serin_fil <= 0;
                 end
        3'b101 : begin
                    serin_fil <= 1;
                 end
        3'b110 : begin
                    serin_fil <= 1;
                 end
        3'b111 : begin
                    serin_fil <= 1;
                 end
        default: begin
                    serin_fil <= 0;
                 end
      endcase 
    end      

always @ (posedge clk)
    inffs <= {inffs[1:0], serin_fil};//serin};

assign edge_detect = ^inffs[2:1];

//
// Min counter
//
// The min counter is reset when an edge is detected and increments by 1
// the rest of the time, counting the number of clock cycles between edges.
//
always @ (posedge clk)
    if (edge_detect)
        min_cntr <= 0;
    else
        min_cntr <= min_cntr + 1;

//
// Minimum capture register
//
// This register loads with a value of all ones when update_min is asserted.
// Otherwise, when edge is asserted, it loads with the value of the min
// counter if the min count is less than the current value in the register.
//
always @ (posedge clk)
    if (edge_detect) begin
        if (update_min)
            min_capture <= {MIN_VAL_WIDTH {1'b1}};
        else if (new_min)
            min_capture <= min_cntr;
    end

assign new_min = min_cntr < min_capture;

//
// Minimum hold register
//
// When ever edge_detect and update_min are both asserted, this register loads
// with the current contents of the min_capture register, holding the minimum
// value found while min_capture begins searching for a new minimum value.
//
//always @ (posedge clk)
//    if (edge_detect & update_min)
//        min_hold <= min_capture;
        
//assign min_hold = 10'd33;
assign min_hold = 10'd8;

//
// Update period counter
//
// The update period counter increments by one on every detected edge. When
// this counter reaches its maximum count, update_min is asserted and the
// counter rolls over to zero.
//
always @ (posedge clk)
    if (edge_detect)
        update_cntr <= update_cntr + 1;

assign update_min = update_cntr == {UPDATE_CNTR_WIDTH {1'b1}};

//
// Sample counter
//
// The sample counter determines when it is time to sample the bitstream output
// of inffs[2]. This counter resets to zero when edge_detect is asserted
// or when the sample count is equal to or greater than the min_hold value.
// Thus, this counter counts from 0 to the min_hold value which is then length
// of time of one symbol (half an encoded bit), then it resets and starts over.
// The bitstream is sampled each time the sample counter reaches one half the
// min_hold value which is approximately the middle of the symbol.
//
always @ (posedge clk)
    if (edge_detect | (sample_cntr >= min_hold))
        sample_cntr <= 0;
    else
        sample_cntr <= sample_cntr + 1;

assign sample_now = sample_cntr == ({1'b0, min_hold[MIN_VAL_WIDTH-1:1]});

//
// Output data
//
always @ (posedge clk)
    if (sample_now)
        data_out <= inffs[2];

always @ (posedge clk)
    data_valid <= sample_now;

endmodule
