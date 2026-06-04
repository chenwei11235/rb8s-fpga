//------------------------------------------------------------------------------ 
// Copyright (c) 2006 Xilinx, Inc. 
// All Rights Reserved 
//------------------------------------------------------------------------------ 
//   ____  ____ 
//  /   /\/   / 
// /___/  \  /   Vendor: Xilinx 
// \   \   \/    Author: John F. Snow, Advanced Product Division, Xilinx, Inc.
//  \   \        Filename: $RCSfile: aes_framer.v,rcs $
//  /   /        Date Last Modified:  $Date: 2006-01-26 10:15:49-07 $
// /___/   /\    Date Created: Sep 19, 2005
// \   \  /  \ 
//  \___\/\___\ 
// 
//
// Revision History: 
// $Log: aes_framer.v,rcs $
// Revision 1.1  2006-01-26 10:15:49-07  jsnow
// Added initial values for signals for simulation.
//
// Revision 1.0  2006-01-25 14:28:35-07  jsnow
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
This module accepts the serial bit stream from the AES data recovery unit with
the accompanying data valid bit. It identifies the preamble words and uses them
to align the data. It does the bi-phase decoding and outputs 8-bit recovered
data words with a data valid bit and X, Y, and Z preamble indicators.
*/
//------------------------------------------------------------------------------

`timescale 1 ps / 1ps

module aes_framer (
    input  wire             clk,            // input clock
    input  wire             rst,            // async reset
    input  wire             din_valid,      // input clock enable
    input  wire             din,            // serial input data
    output reg              dout_valid,     // output data valid
    output reg  [7:0]       dout,           // output decoded & framed data
    output reg              x_preamble,     // x preamble
    output reg              y_preamble,     // y preamble
    output reg              z_preamble);    // z preamble

//
// Internal signal definitions
//
reg [8:0]       in_sr = 0;      // 9-bit input shift register
reg [7:0]       deser = 0;      // 8-bit deserialization registers
wire            deser_ce;       // clock enable for deserialization register
wire [7:0]      predet_in;      // 8-bit input to preamble detector
wire            x_detect;       // X preamble detect
wire            y_detect;       // Y preamble detect
wire            z_detect;       // Z preamble detect
wire            pre_detect;     // any preamble detect
wire            fixed_match;    // partial result used in preamble detection
wire            dout_ld;        // load enable for dout register
reg             state = 1'b0;   // control state bit
reg  [2:0]      bitcntr = 0;    // deserialization bit counter
reg  [2:0]      int_xyz = 0;    // internal X, Y, Z preamble indicator bits

//
// Input shift register
//
// This register holds nine bits received serially from the data recovery unit.
// The nine bits are prior to bi-phase decoding so they are really half bits,
// not full bits. These nine bits are fed to the preamble detection logic.
//
always @ (posedge clk)
    if (din_valid)
        in_sr <= {din, in_sr[8:1]};

//
// Preamble detect logic
//
// This logic examines the 9 bits in the input shift register to see if they
// match the known patterns for the preamble sequences. The LSB is actually
// from the previous word, not part of the preamble, but it dictates the
// polarity of the preamble.
//

// Invert the 8-bits of the potential preamble if the bit received just prior
// was 1. This allows the preamble detection logic to only detect one polarity 
// of the preamble.
assign predet_in = in_sr[0] ? ~in_sr[8:1] : in_sr[8:1];

// See if the five fixed value bits of the preamble match.
assign fixed_match = predet_in[0] & predet_in[1] & predet_in[2] & 
                     ~predet_in[3] & ~predet_in[7];

// If one, and only one, of the X, Y, or Z bits is asserted, then assert the
// corresponding preamble detect signal and the pre_detect signal.
assign x_detect = fixed_match & (predet_in[6:4] == 3'b100);
assign y_detect = fixed_match & (predet_in[6:4] == 3'b010);
assign z_detect = fixed_match & (predet_in[6:4] == 3'b001);

assign pre_detect = fixed_match & ((predet_in[6:4] == 3'b001) |
                                   (predet_in[6:4] == 3'b010) |
                                   (predet_in[6:4] == 3'b100));

//
// Deserialization register
//
// This eight bit shift register shifts in one decoded bit whenever the control
// logic asserts the deser_ce signal. Once eight bits have been shifted into 
// this register, the output register loads them to generate the eight-bit
// parallel output word. Proper framing of the bytes is accomplished by
// resetting a bit counter when the preamble is detected.
//
// Note that in_sr shifts with every input bit, but deser shifts every other
// input bits because it takes two input bits from the AES bitstream to
// produce one decoded bit in the deser register.
//
always @ (posedge clk)
    if (deser_ce)
        deser <= {in_sr[1] ^ in_sr[2], deser[7:1]};

//
// Output register
//
// This 8-bit output data register loads from the deserialization register
// whenever the dout_ld signal is asserted by the control logic.
//
always @ (posedge clk)
    if (dout_ld)
        dout <= deser;

//
// Framer control logic
//
// The framer control logic consists of a two-state state machine. The state is 
// forced to 0 when pre_detect is asserted. Otherwise, it toggles states every
// time din_valid is asserted. The state bit tracks the status of the two 
// input bits required to decode a bi-phase encoded bit. When the state bit
// is 1, the in_sr[2:1] bits contain the two values needed to decode a bi-phase
// encoded bit.  
//
// A 3-bit bit counter is cleared to 0 when pre_detect is asserted. Otherwise,
// it increments by one every time a bit is shifted into the deserialization
// register. The counter is to generate the dout_ld signal when the 
// deserialization register is full.
// 
always @ (posedge clk or posedge rst)
    if (rst)
        state <= 1'b0;
    else if (din_valid) begin
        if (pre_detect)
            state <= 1'b0;
        else
            state <= ~state;
    end

always @ (posedge clk or posedge rst)
    if (rst)
        bitcntr <= 0;
    else if (din_valid) begin
        if (pre_detect)
            bitcntr <= 0;
        else if (deser_ce)
            bitcntr <= bitcntr + 1;
    end

assign deser_ce = state & din_valid;
assign dout_ld = ~state & din_valid & (bitcntr == 3'b111);

//
// Delay register for preamble detect bits
//
// This register implements an internal pipeline delay so that the x_preamble, 
// y_preamble, and z_preamble outputs can be asserted synchronously with the 
// outgoing word containing the preamble.
always @ (posedge clk or posedge rst)
    if (rst)
        int_xyz <= 0;
    else if (din_valid) begin
        if (pre_detect)
            int_xyz <= {x_detect, y_detect, z_detect};
        else if (bitcntr == 3'b111)
            int_xyz <= 3'b000;
    end

always @ (posedge clk or posedge rst)
    if (rst) begin
        x_preamble <= 1'b0;
        y_preamble <= 1'b0;
        z_preamble <= 1'b0;
    end else if (dout_ld) begin
        x_preamble <= int_xyz[2];
        y_preamble <= int_xyz[1];
        z_preamble <= int_xyz[0];
    end

// 
// dout_valid generator
//
// This implements a pipeline delay so that dout_valid is asserted when the
// data word in the dout register has been updated.
// 
always @ (posedge clk or posedge rst)
    if (rst)
        dout_valid <= 1'b0;
    else
        dout_valid <= dout_ld;

endmodule
