//------------------------------------------------------------------------------ 
// Copyright (c) 2006 Xilinx, Inc. 
// All Rights Reserved 
//------------------------------------------------------------------------------ 
//   ____  ____ 
//  /   /\/   / 
// /___/  \  /   Vendor: Xilinx 
// \   \   \/    Author: John F. Snow, Advanced Product Division, Xilinx, Inc.
//  \   \        Filename: $RCSfile: aes_rx_formatter.v,rcs $
//  /   /        Date Last Modified:  $Date: 2006-01-26 10:15:13-07 $
// /___/   /\    Date Created: Oct 5, 2005
// \   \  /  \ 
//  \___\/\___\ 
// 
//
// Revision History: 
// $Log: aes_rx_formatter.v,rcs $
// Revision 1.1  2006-01-26 10:15:13-07  jsnow
// Added initial values for signals for simulation.
//
// Revision 1.0  2006-01-25 14:29:10-07  jsnow
// Initial version.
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
This is the AES3 data formatter module. It takes framed data bytes from the
framer and formats them into a 24-bit audio word, valid bit, user data bit, and
channel status bit for each channel.
*/
//------------------------------------------------------------------------------

`timescale 1 ps / 1ps

module aes_rx_formatter (
    input  wire             clk,            // input clock
    input  wire             din_valid,      // input clock enable
    input  wire [7:0]       din,            // 16-bit input data
    input  wire             x_preamble,     // preamble detection inputs
    input  wire             y_preamble,
    input  wire             z_preamble,
    output reg              channel1,       // 1 when channel 1 output data valid
    output reg              channel2,       // 1 when channel 2 output data valid
    output reg  [23:0]      audio,          // audio data
    output reg              valid,          // valid bit for each word
    output reg              parity_err,     // 1 = parity error
    output reg              user,           // user data bit
    output reg              cs,             // channel status bit
    output wire [7:0]       frames);        // frame counter (0 to 191)

//
// Internal signal definitions
//
reg  [31:4]     in_reg = 0;         // input register
reg             sub = 1'b0;         // 1 = subframe 2 (Y), 0 = subframe 1 (X)
reg  [3:0]      bytes = 0;          // byte counter
wire            preamble_in;        // OR of three preamble signals
reg             ce = 1'b0;          // din_valid delayed by one clock cycle
wire            ld_out;             // loads the output registers
reg  [7:0]      frames_int = 0;     // frame counter

assign preamble_in = x_preamble | y_preamble | z_preamble;
assign frames = frames_int;

//
// Byte counter
//
// This is a 4-bit one-hot encoded counter. It is set to 0001 when a preamble 
// preamble_in is asserted. It then sequences through its four possible states 
// on each clock cycle when din_valid is asserted. The counter will terminate in
// a count of all zeros if a preamble does not occur every four bytes.
// 
always @ (posedge clk)
    if (din_valid) begin
        if (preamble_in)
            bytes <= 4'b0001;
        else
            bytes <= {bytes[2:0], 1'b0};
    end

//
// Input register
//
// The 32-bit input register is loaded with four consecutive input bytes using
// the bytes counter to determine which byte is to be loaded.
//
always @ (posedge clk)
    if (din_valid) begin
        if (preamble_in)
            in_reg[7:4] <= din[7:4];
        else if (bytes[0])
            in_reg[15:8] <= din;
        else if (bytes[1])
            in_reg[23:16] <= din;
        else if (bytes[2])
            in_reg[31:24] <= din;
    end
    

//
// Subframe tracker
//
// The subframe tracker keeps track of whether the current subframe is for
// channel 0 or channel 1.
always @ (posedge clk)
    if (din_valid) begin
        if (y_preamble)
            sub <= 1'b1;
        else if (z_preamble | x_preamble)
            sub <= 1'b0;
    end

//
// Frame counter
//
// The 8-bit frame counter is reset to zero on a Z preamble and increments on
// X preambles.
//
always @ (posedge clk)
    if (din_valid) begin
        if (z_preamble)
            frames_int <= 0;
        else if (x_preamble)
            frames_int <= frames_int + 1;
    end
                    
//
// Output clock enable 
//
// The output register clock enable is simply din_valid delayed by one clock
// cycle. The output register loads when ce is asserted and the bytes counter
// reaches terminal count indicating that all four input bytes have been
// loaded into the input register.
//
always @ (posedge clk)
    ce <= din_valid;

assign ld_out = ce & bytes[3];

//
// Audio output register
//
always @ (posedge clk)
    if (ld_out)     
        audio <= in_reg[27:4];

//
// Channel indicator
//
always @ (posedge clk)
    begin
        channel1 <= ld_out & ~sub;
        channel2 <= ld_out & sub;
    end

//
// Valid bit output register
//
always @ (posedge clk)
    if (ld_out)
        valid <= in_reg[28];

//
// User data bit output register
//
always @ (posedge clk)
    if (ld_out)
        user <= in_reg[29];

//
// Channel status output register
//
always @ (posedge clk)
    if (ld_out)
        cs <= in_reg[30];

//
// Parity error detection
//
always @ (posedge clk)
    if (ld_out)
        parity_err <= ^in_reg[31:4];

endmodule
