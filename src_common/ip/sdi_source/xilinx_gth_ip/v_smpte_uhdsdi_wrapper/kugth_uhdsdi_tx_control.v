// (c) Copyright 2013 Xilinx, Inc. All rights reserved.
//
// This file contains confidential and proprietary information
// of Xilinx, Inc. and is protected under U.S. and
// international copyright and other intellectual property
// laws.
//
//------------------------------------------------------------------------------
//   ____  ____
//  /   /\/   /
// /___/  \  /    Vendor: Xilinx
// \   \   \/     
//  \   \         
//  /   /         
// /___/   /\     
// \   \  /  \
//  \___\/\___\
//
// Description:
//  This module modifies attributes in the GTH transceiver in response to 
//  changes in the TX SDI mode and bit rate. This module is specifically designed 
//  to support SDI interfaces implemented in the GTH. It changes the TXPLLCLKSEL, 
//  TXOUT_DIV, TX_DATA_WIDTH, TX_INT_DATA_WIDTH attributes when the 
//  tx_mode and tx_m input changes.
//------------------------------------------------------------------------------
// DISCLAIMER
// This disclaimer is not a license and does not grant any
// rights to the materials distributed herewith. Except as
// otherwise provided in a valid license issued to you by
// Xilinx, and to the maximum extent permitted by applicable
// law: (1) THESE MATERIALS ARE MADE AVAILABLE "AS IS" AND
// WITH ALL FAULTS, AND XILINX HEREBY DISCLAIMS ALL WARRANTIES
// AND CONDITIONS, EXPRESS, IMPLIED, OR STATUTORY, INCLUDING
// BUT NOT LIMITED TO WARRANTIES OF MERCHANTABILITY, NON-
// INFRINGEMENT, OR FITNESS FOR ANY PARTICULAR PURPOSE; and
// (2) Xilinx shall not be liable (whether in contract or tort,
// including negligence, or under any other theory of
// liability) for any loss or damage of any kind or nature
// related to, arising under or in connection with these
// materials, including for any direct, or any indirect,
// special, incidental, or consequential loss or damage
// (including loss of data, profits, goodwill, or any type of
// loss or damage suffered as a result of any action brought
// by a third party) even if such damage or loss was
// reasonably foreseeable or Xilinx had been advised of the
// possibility of the same.
//
// CRITICAL APPLICATIONS
// Xilinx products are not designed or intended to be fail-
// safe, or for use in any application requiring fail-safe
// performance, such as life-support or safety devices or
// systems, Class III medical devices, nuclear facilities,
// applications related to the deployment of airbags, or any
// other applications that could lead to death, personal
// injury, or severe property or environmental damage
// (individually and collectively, "Critical
// Applications"). Customer assumes the sole risk and
// liability of any use of Xilinx products in Critical
// Applications, subject only to applicable laws and
// regulations governing limitations on product liability.
//
// THIS COPYRIGHT NOTICE AND DISCLAIMER MUST BE RETAINED AS
// PART OF THIS FILE AT ALL TIMES.

`timescale 1 ns / 1 ns

module kugth_uhdsdi_tx_control #( 
	parameter TX_INPUT_SETTLE_BITWIDTH  = 5,           // TX Settle Time MSB
	parameter TX_GT_RESET_TIMEOUT_MSB   = 10,          // MSB of GT TX DRP timeout counter
    parameter TX_RETRY_CNTR_MSB         = 8,           // MSB of TX retry counter
    parameter TXPLLCLKSEL_TX_M_0        = 2'b00,       // Value to output on TXPLLCLKSEL when tx_m is 0
    parameter TXPLLCLKSEL_TX_M_1        = 2'b10,       // Value to output on TXPLLCLKSEL when tx_m is 1
    parameter TX_M_0_QPLL               = 1'b0,        // PLL clock source for tx_m=0 QPLL (1) or CPLL (0) -- Default to CPLL
    parameter TX_M_1_QPLL               = 1'b1         // PLL clock source for tx_m=1 QPLL (1) or CPLL (0) -- Default to QPLL
) 
(
    input   wire        rst_in,                        // module reset                                             (async)
    input   wire        drpclk_in,                     // Fixed frequency clock                                    (drpclk)

    //SDI Interface
	input   wire        txusrclk_in,                   // TXUSRCLK                                                 (txusrclk)
    input   wire [2:0]  txmode_in,                     // TX SDI mode                                              (txusrclk)
    input   wire        tx_m_in,                       // TX bit rate select (0=1000/1000, 1=1000/1001)            (async)
    output  wire        tx_fabric_rst_out,             // SDI TX fabric reset                                      (txusrclk)

    //GT DRP Control Interface
	input   wire        drp_done_in,                   // DRP CTRL done                                            (drpclk)
    output  reg   [8:0] drp_addr_out,                  // DRP address to access                                    (drpclk)
    output  reg  [15:0] drp_wr_data_out,               // Write data                                               (drpclk)
    output  reg  [15:0] drp_wr_data_mask_out,          // Mask to indicate bits to be written                      (drpclk)
    input   wire        drp_wr_fail_in,                // DRP write fail                                           (drpclk)
    output  reg         drp_change_req_out,            // DRP change request                                       (drpclk)
    input   wire        drp_change_grant_in,           // DRP change grant                                         (drpclk)
    output  reg         drp_change_req_done_out,       // DRP change done                                          (drpclk)

	//GT Interface
	output  reg  [1:0]	gt_tx_pllclksel_out,           // TXPLLCLKSEL output
    output  reg         gt_tx_datapath_reset_out,      // GT TX datapath reset output                              (drpclk)
    input   wire        gt_tx_reset_done_in,           // GT TX reset done input                                   (txusrclk)
	
    output  reg         done_out,              		   // Sequence done output                                     (drpclk)
    output  reg         fail_out,             		   // Sequence failure output                                  (drpclk)
    output  reg  [2:0]  fail_code_out          		   // Sequence failure code                                    (drpclk)
);

//UHD-SDI MODES 
localparam MODE_SD		  = 3'b001;
localparam MODE_HD		  = 3'b000;
localparam MODE_3G		  = 3'b010;
localparam MODE_6G		  = 3'b100;
localparam MODE_12G		  = 3'b101;

//GT DRP Settings Params
localparam TXOUT_DIV_DRP_ADDR          =  9'h07C;     // GT TXOUT_DIV DRP Address
localparam TXOUT_DIV_DRP_WR_MASK       = 16'h0700;    // GT TXOUT_DIV write mask --> 1:write bit 0:no change
localparam TXOUT_DIV1                  = 16'h0000;    // GT TXOUT_DIV DRP register value for divide by 1
localparam TXOUT_DIV2                  = 16'h0100;    // GT TXOUT_DIV DRP register value for divide by 2
localparam TXOUT_DIV4                  = 16'h0200;    // GT TXOUT_DIV DRP register value for divide by 4
localparam TXOUT_DIV8                  = 16'h0300;    // GT TXOUT_DIV DRP register value for divide by 8

localparam TXDATA_WIDTH_DRP_ADDR       =  9'h07A;     // GT TX_DATA_WIDTH DRP Address
localparam TXDATA_WIDTH_DRP_WR_MASK    = 16'h000F;    // GT TX_DATA_WIDTH write mask --> 1:write bit 0:no change
localparam TXDATA_WIDTH20              = 16'h0003;    // GT TX_DATA_WIDTH DRP register value for 20 bits
localparam TXDATA_WIDTH40              = 16'h0005;    // GT TX_DATA_WIDTH DRP register value for 40 bits
localparam TXDATA_WIDTH80              = 16'h0007;    // GT TX_DATA_WIDTH DRP register value for 80 bits
localparam TXDATA_WIDTH_DUMMY          = 16'hFFF3;    // Dummy datawidth value to force change during init

localparam TXINT_DATAWIDTH_DRP_ADDR    =  9'h085;     // GT TXINT_DATAWIDTH DRP Address
localparam TXINT_DATAWIDTH_DRP_WR_MASK = 16'h0C00;    // GT TXINT_DATAWIDTH write mask --> 1:write bit 0:no change
localparam TXINT_DATAWIDTH_2_BYTES     = 16'h0000;    // GT TXINT_DATAWIDTH DRP register value for 2 bytes
localparam TXINT_DATAWIDTH_4_BYTES     = 16'h0400;    // GT TXINT_DATAWIDTH DRP register value for 4 bytes
localparam TXINT_DATAWIDTH_DUMMY       = 16'hFFFF;    // Dummy datawidth value to force change during init

//TX MODE Synchronization Params
localparam TXMODE_SD_UNARY		= 5'b00001;
localparam TXMODE_HD_UNARY		= 5'b00010;
localparam TXMODE_3G_UNARY		= 5'b00100;
localparam TXMODE_6G_UNARY		= 5'b01000;
localparam TXMODE_12G_UNARY	    = 5'b10000;

//
// These parameters define the encoding of the FSM states
//
localparam STATE_WIDTH = 5;

localparam [STATE_WIDTH-1:0]
    READY_STATE                 = 5'h00,
    SETTLE_STATE			    = 5'h01,
    FREEZE_STATE			    = 5'h02,
    PIPEDLY_STATE			    = 5'h03,
    TXDATA_WIDTH1_STATE		    = 5'h04,
    TXDATA_WIDTH2_STATE		    = 5'h05,
    TXDATA_WIDTH_ERR_STATE	    = 5'h06,
    TXINT_DATAWIDTH1_STATE      = 5'h07,
    TXINT_DATAWIDTH2_STATE      = 5'h08,
    TXINT_DATAWIDTH_ERR_STATE   = 5'h09,
    TXOUT_DIV1_STATE		    = 5'h0A,
    TXOUT_DIV2_STATE		    = 5'h0B,
    TXOUT_DIV_ERR_STATE	        = 5'h0C,
    TXPLLCLKSEL1_STATE	        = 5'h0D,
    TXPLLCLKSEL2_STATE	        = 5'h0E,
    GT_RESET_STATE      	    = 5'h0F,
    GT_RESET_WAIT_STATE    	    = 5'h10,
    GT_RESET_DONE_STATE    	    = 5'h11,
    GT_RESET_TO_STATE    	    = 5'h12,
    FAIL_STATE            	    = 5'h13;

reg     [STATE_WIDTH-1:0]				current_state = READY_STATE;
reg     [STATE_WIDTH-1:0]   			next_state;
reg     [TX_INPUT_SETTLE_BITWIDTH-1:0]	settle_cntr = 0;
reg                         			clr_settle_cntr;
reg										freeze_inputs = 1'b0;	
wire									freeze_inputs_ds;	
reg										set_freeze;
reg										clr_freeze;	
wire									settle_tc;

reg 	[2:0]		                    txmode_reg = MODE_3G;
reg		[4:0]		                    txmode_unary;
wire	[4:0]		                    txmode_unary_ds;
reg		[2:0]		                    txmode_ds = MODE_3G;
reg 				                    tx_m_reg;
wire				                    tx_m_ds;
wire 				                    txresetdone_ds;

reg		                                txdata_width_cycle;
reg		[15:0]		                    new_txdata_width = TXDATA_WIDTH20;
wire				                    txdata_width_diff;
reg 				                    load_txdata_width;
reg		[15:0]		                    txdata_width_reg = TXDATA_WIDTH_DUMMY;

reg		                                txint_datawidth_cycle;
reg		[15:0]		                    new_txint_datawidth = TXINT_DATAWIDTH_2_BYTES;
wire				                    txint_datawidth_diff;
reg 				                    load_txint_datawidth;
reg		[15:0]		                    txint_datawidth_reg = TXINT_DATAWIDTH_DUMMY;

reg		                                txout_div_cycle;
reg		[15:0]		                    new_txout_div = TXOUT_DIV4;
wire				                    txout_div_diff;
reg 				                    load_txout_div;
reg		[15:0]		                    txout_div_reg = TXOUT_DIV2;

reg 	[1:0]		                    new_txpllclksel;
wire				                    txpllclksel_diff;
reg 				                    load_txpllclksel;
reg		[1:0]		                    gt_tx_pllclksel_reg = 2'b00;

reg 				                    gt_tx_datapath_reset_reg;
reg 				                    drp_change_req_reg;
reg 				                    drp_change_req_done_reg;
reg   [8:0]                             drp_addr_reg;
reg  [15:0]                             drp_wr_data_reg;
reg  [15:0]                             drp_wr_data_mask_reg;
reg 				                    done_reg;
reg 				                    fail_reg;
reg  [2:0]  		                    fail_code_reg;

reg                                     clr_fail;
reg                                     assert_fail;
reg [TX_GT_RESET_TIMEOUT_MSB:0]         to_counter = 0;
reg                                     m_clr_to;
wire                                    timeout;
reg                                     clr_retries;
reg                                     inc_retries;
reg  [TX_RETRY_CNTR_MSB:0]              retry_counter;

wire                                    max_retries;
reg						                clr_fabric_reset;
reg						                assert_fabric_reset;
reg                                     tx_fabric_rst_int = 1'b1;
(* shreg_extract = "NO" *)              
reg  [2:0]                              tx_fabric_rst_sss = 3'b111;
reg                                     set_fail_code_1;
reg                                     set_fail_code_2;
reg                                     set_fail_code_3;
reg                                     set_fail_code_4;
reg                                     tx_ctrl_reset = 1'b1;

reg                                     assert_fabric_reset_ff;
reg                                     clr_fabric_reset_ff;

//------------------------------------------------------------------------------
// TX Control Module Reset
//
//
always @ (posedge drpclk_in)
    if (rst_in)
	    tx_ctrl_reset = 1'b1;
	else if (txresetdone_ds)
	    tx_ctrl_reset = 1'b0;

//
// Input register & unary bit encoding for txmode
//
always @ (posedge txusrclk_in) 
	if (~freeze_inputs_ds) begin
		txmode_reg         <= txmode_in;
		tx_m_reg           <= tx_m_in;
	end
	
//
// Sync signals to the txusrclk domain
//
sync_block SYNC_FRZ_INPUT (
	.clk	(txusrclk_in),
	.din	(freeze_inputs),
	.dout	(freeze_inputs_ds));

always @ (*)
	case(txmode_reg)
		MODE_SD:		txmode_unary = TXMODE_SD_UNARY;
		MODE_3G:		txmode_unary = TXMODE_3G_UNARY;
		MODE_6G:		txmode_unary = TXMODE_6G_UNARY;
		MODE_12G:		txmode_unary = TXMODE_12G_UNARY;
		default: 		txmode_unary = TXMODE_HD_UNARY;
	endcase

//
// Sync signals to the drpclk domain
//
sync_block SYNC_TXMODESD (
	.clk	(drpclk_in),
	.din	(txmode_unary[0]),
	.dout	(txmode_unary_ds[0]));

sync_block #(
	.INITIALIZE	(2'b11))		// Set this as the default txmode on startup
SYNC_TXMODEHD (
	.clk	(drpclk_in),
	.din	(txmode_unary[1]),
	.dout	(txmode_unary_ds[1]));

sync_block SYNC_TXMODE3G (
	.clk	(drpclk_in),
	.din	(txmode_unary[2]),
	.dout	(txmode_unary_ds[2]));

	
sync_block SYNC_TXMODE6G (
	.clk	(drpclk_in),
	.din	(txmode_unary[3]),
	.dout	(txmode_unary_ds[3]));

	
sync_block SYNC_TXMODE12G_0 (
	.clk	(drpclk_in),
	.din	(txmode_unary[4]),
	.dout	(txmode_unary_ds[4]));

	
sync_block SYNC_TX_M_SYNC (
	.clk	(drpclk_in),
	.din	(tx_m_reg),
	.dout	(tx_m_ds));

sync_block SYNC_TXRESETDONE_SYNC (
	.clk	(drpclk_in),
	.din	(gt_tx_reset_done_in),
	.dout	(txresetdone_ds));

//
// txmode_unary validation
//
always @ (posedge drpclk_in)
	if (txmode_unary_ds == TXMODE_SD_UNARY)
		txmode_ds <= MODE_SD;
	else if (txmode_unary_ds == TXMODE_HD_UNARY)
		txmode_ds <= MODE_HD;
	else if (txmode_unary_ds == TXMODE_3G_UNARY)
		txmode_ds <= MODE_3G;
	else if (txmode_unary_ds == TXMODE_6G_UNARY)
		txmode_ds <= MODE_6G;
	else if (txmode_unary_ds == TXMODE_12G_UNARY)
		txmode_ds <= MODE_12G;
	else
		txmode_ds <= txmode_ds;

//
// New TXDATA_WIDTH and TXINT_DATAWIDTH calculation
//
always @ (posedge drpclk_in)
	if ((txmode_ds == MODE_6G) || (txmode_ds == MODE_12G))
		    begin                                                                              
				new_txdata_width    <= TXDATA_WIDTH40;
				new_txint_datawidth <= TXINT_DATAWIDTH_4_BYTES;
		    end                                                                                
	else  //SD, HD, 3G                                                                         
		    begin                                                                              
				new_txdata_width    <= TXDATA_WIDTH20;
				new_txint_datawidth <= TXINT_DATAWIDTH_2_BYTES; 
		    end

//
// New TXOUT_DIV calculation
//
always @ (posedge drpclk_in)
	if (((tx_m_ds == 1'b0) && (TX_M_0_QPLL == 1'b1)) || ((tx_m_ds == 1'b1) && (TX_M_1_QPLL == 1'b1)))	// QPLL selected
	begin
		if (txmode_ds == MODE_HD)
			new_txout_div <= TXOUT_DIV8;
		else if (txmode_ds == MODE_6G)
			new_txout_div <= TXOUT_DIV2;
		else if (txmode_ds == MODE_12G)
			new_txout_div <= TXOUT_DIV1;
		else //SD and 3G
			new_txout_div <= TXOUT_DIV4;
	end
	else	// CPLL selected
	begin
		if (txmode_ds == MODE_HD)
			new_txout_div <= TXOUT_DIV4;
		else if (txmode_ds == MODE_6G)
			new_txout_div <= TXOUT_DIV1;
		else //SD and 3G
			new_txout_div <= TXOUT_DIV2;
		//NOTE: CPLL can't be used for 12G line rate
	end

//
// New TXPLLCLKSEL calculation
//
always @ (posedge drpclk_in)
	new_txpllclksel <= tx_m_ds ? TXPLLCLKSEL_TX_M_1	: TXPLLCLKSEL_TX_M_0;

always @ (posedge drpclk_in)
	if (load_txpllclksel) begin
		gt_tx_pllclksel_reg <= new_txpllclksel;
    end

always @ (posedge drpclk_in)
	if (load_txout_div) begin
		txout_div_reg <= new_txout_div;
    end
	
always @ (posedge drpclk_in)
	if (load_txdata_width) begin
		txdata_width_reg    <= new_txdata_width;
    end
always @ (posedge drpclk_in)
	if (load_txint_datawidth) begin
		txint_datawidth_reg <= new_txint_datawidth;
    end

//
// Change detectors
//
assign txpllclksel_diff      = new_txpllclksel     != gt_tx_pllclksel_reg;
assign txout_div_diff        = new_txout_div       != txout_div_reg;
assign txdata_width_diff     = new_txdata_width    != txdata_width_reg;
assign txint_datawidth_diff  = new_txint_datawidth != txint_datawidth_reg;
		
//
// This logic creates the correct DRP address and data values.
//
always @ (*)
    if (txout_div_cycle)
		begin
			drp_addr_reg         = TXOUT_DIV_DRP_ADDR;
			drp_wr_data_mask_reg = TXOUT_DIV_DRP_WR_MASK;
			drp_wr_data_reg      = txout_div_reg;
		end 
	else if (txdata_width_cycle)
		begin
			drp_addr_reg         = TXDATA_WIDTH_DRP_ADDR;
			drp_wr_data_mask_reg = TXDATA_WIDTH_DRP_WR_MASK;
			drp_wr_data_reg      = txdata_width_reg;
		end
	else //txint_datawidth_cycle
		begin
			drp_addr_reg         = TXINT_DATAWIDTH_DRP_ADDR;
			drp_wr_data_mask_reg = TXINT_DATAWIDTH_DRP_WR_MASK;
			drp_wr_data_reg      = txint_datawidth_reg;
		end
	
//
// Output registers
//
always @ (posedge txusrclk_in)
    tx_fabric_rst_sss <= {tx_fabric_rst_sss[1:0], tx_fabric_rst_int};
assign tx_fabric_rst_out         = tx_fabric_rst_sss[2];

always @ (posedge drpclk_in)
begin
    done_out                  <= done_reg;
    drp_addr_out              <= drp_addr_reg;
    drp_wr_data_out           <= drp_wr_data_reg;
    drp_wr_data_mask_out      <= drp_wr_data_mask_reg;
    drp_change_req_out        <= drp_change_req_reg;
    drp_change_req_done_out   <= drp_change_req_done_reg;
    gt_tx_pllclksel_out       <= gt_tx_pllclksel_reg;
    gt_tx_datapath_reset_out  <= gt_tx_datapath_reset_reg;
    fail_out                  <= fail_reg;
    fail_code_out             <= fail_code_reg;
end

//
// Input register freeze control FF
//
always @ (posedge drpclk_in)
	if (set_freeze)
		freeze_inputs <= 1'b1;
	else if (clr_freeze)
		freeze_inputs <= 1'b0;

//
// Settle counter
//
always @ (posedge drpclk_in)
	if (clr_settle_cntr)
		settle_cntr <= 0;
	else
		settle_cntr <= settle_cntr + 1;

assign settle_tc = &settle_cntr;

//
// FSM current state register
// 
always @ (posedge drpclk_in)
    if (tx_ctrl_reset)
		current_state <= READY_STATE;
	else
		current_state <= next_state;

//
// FSM next state logic
//
always @ (*)
begin
    case(current_state)
        READY_STATE:
            if (txdata_width_diff | txint_datawidth_diff | txout_div_diff | txpllclksel_diff)
                next_state = SETTLE_STATE;
            else
                next_state = READY_STATE;

        SETTLE_STATE:
            if (~settle_tc)
                next_state = SETTLE_STATE;
			else
				next_state = FREEZE_STATE;

		FREEZE_STATE:
			next_state = PIPEDLY_STATE;

		PIPEDLY_STATE:
			if (txdata_width_diff)
				next_state = TXDATA_WIDTH1_STATE;
			else if (txint_datawidth_diff)
				next_state = TXINT_DATAWIDTH1_STATE;
			else if (txout_div_diff)
				next_state = TXOUT_DIV1_STATE;
			else if (txpllclksel_diff)
				next_state = TXPLLCLKSEL1_STATE;
			else
				next_state = READY_STATE;

		TXDATA_WIDTH1_STATE:
			if (drp_change_grant_in)
				next_state = TXDATA_WIDTH2_STATE;
			else 
				next_state = TXDATA_WIDTH1_STATE;

		TXDATA_WIDTH2_STATE:
			if (drp_done_in)
				begin
					if (txint_datawidth_diff)
				        next_state = TXINT_DATAWIDTH1_STATE;
			        else if (txout_div_diff)
						next_state = TXOUT_DIV1_STATE;
					else if (txpllclksel_diff)
						next_state = TXPLLCLKSEL1_STATE;
					else
						next_state = GT_RESET_STATE;
				end
            else if (drp_wr_fail_in)
                next_state = TXDATA_WIDTH_ERR_STATE;
			else
				next_state = TXDATA_WIDTH2_STATE;
		
		TXDATA_WIDTH_ERR_STATE:
            if (max_retries)
                next_state = FAIL_STATE;
            else
                next_state = TXDATA_WIDTH1_STATE;

		TXINT_DATAWIDTH1_STATE:
			if (drp_change_grant_in)
				next_state = TXINT_DATAWIDTH2_STATE;
			else 
				next_state = TXINT_DATAWIDTH1_STATE;

		TXINT_DATAWIDTH2_STATE:
			if (drp_done_in)
				begin
					if (txout_div_diff)
						next_state = TXOUT_DIV1_STATE;
					else if (txpllclksel_diff)
						next_state = TXPLLCLKSEL1_STATE;
					else
						next_state = GT_RESET_STATE;
				end
            else if (drp_wr_fail_in)
                next_state = TXINT_DATAWIDTH_ERR_STATE;
			else
				next_state = TXINT_DATAWIDTH2_STATE;
		
		TXINT_DATAWIDTH_ERR_STATE:
            if (max_retries)
                next_state = FAIL_STATE;
            else
                next_state = TXINT_DATAWIDTH1_STATE;

		TXOUT_DIV1_STATE:
			if (drp_change_grant_in)
				next_state = TXOUT_DIV2_STATE;
			else 
				next_state = TXOUT_DIV1_STATE;

		TXOUT_DIV2_STATE:
			if (drp_done_in)
				begin
					if (txpllclksel_diff)
						next_state = TXPLLCLKSEL1_STATE;
					else
						next_state = GT_RESET_STATE;
				end
            else if (drp_wr_fail_in)
                next_state = TXOUT_DIV_ERR_STATE;
			else
				next_state = TXOUT_DIV2_STATE;
		
		TXOUT_DIV_ERR_STATE:
            if (max_retries)
                next_state = FAIL_STATE;
            else
                next_state = TXOUT_DIV1_STATE;

		TXPLLCLKSEL1_STATE:
			next_state = TXPLLCLKSEL2_STATE;

		TXPLLCLKSEL2_STATE:
		    if (~settle_tc)
                next_state = GT_RESET_STATE;
			else
				next_state = TXPLLCLKSEL2_STATE;

		GT_RESET_STATE:
			next_state = GT_RESET_WAIT_STATE;
			
		GT_RESET_WAIT_STATE:			
			if (~txresetdone_ds)
				next_state = GT_RESET_DONE_STATE;
			else
				next_state = GT_RESET_WAIT_STATE;		

		GT_RESET_DONE_STATE:			
			if (timeout)
                next_state = GT_RESET_TO_STATE;
            else if (txresetdone_ds)
				begin
					if (txout_div_diff)
						next_state = TXOUT_DIV1_STATE;
					else
						next_state = READY_STATE;
				end
			else
				next_state = GT_RESET_DONE_STATE;		
				
		GT_RESET_TO_STATE:
            if (max_retries)
                next_state = FAIL_STATE;
            else
                next_state = GT_RESET_STATE;

        FAIL_STATE:
            if (~txresetdone_ds)
                next_state = FAIL_STATE;
            else
                next_state = READY_STATE;

		default:
            next_state = READY_STATE;
    endcase
end

//
// FSM output logic
//
always @ (*)
begin
    clr_settle_cntr      	  = 1'b0;
	drp_change_req_reg		  = 1'b0;
	drp_change_req_done_reg	  = 1'b0;
	gt_tx_datapath_reset_reg  = 1'b0;
	load_txdata_width         = 1'b0;
	txdata_width_cycle        = 1'b0;
	load_txint_datawidth      = 1'b0;
	txint_datawidth_cycle     = 1'b0;
	load_txout_div            = 1'b0;
	txout_div_cycle           = 1'b0;
	load_txpllclksel          = 1'b0;
	set_freeze				  = 1'b0;
	clr_freeze				  = 1'b0;
	done_reg				  = 1'b0;
    clr_fail                  = 1'b0;
    assert_fail               = 1'b0;
    m_clr_to                  = 1'b0;
    inc_retries               = 1'b0;
    clr_retries               = 1'b0;
    set_fail_code_1           = 1'b0;
    set_fail_code_2           = 1'b0;
    set_fail_code_3           = 1'b0;
    set_fail_code_4           = 1'b0;
	clr_fabric_reset          = 1'b0;
	assert_fabric_reset       = 1'b0;

    case(current_state)
        READY_STATE:
			begin
				clr_settle_cntr    = 1'b1;
				clr_freeze         = 1'b1;
				done_reg           = 1'b1;
				clr_fail           = 1'b1;
				m_clr_to           = 1'b1;
				clr_retries        = 1'b1;
				clr_fabric_reset   = 1'b1;
			end

		FREEZE_STATE:
			set_freeze = 1'b1;

		TXDATA_WIDTH1_STATE:		
			begin
				txdata_width_cycle = 1'b1;
				load_txdata_width  = 1'b1;
				drp_change_req_reg = 1'b1;
			end

		TXDATA_WIDTH2_STATE:		
			txdata_width_cycle = 1'b1;

		TXDATA_WIDTH_ERR_STATE:	
			begin
				txdata_width_cycle = 1'b1;
				inc_retries        = 1'b1;
				m_clr_to           = 1'b1;
				if (max_retries)
					set_fail_code_1 = 1'b1;
			end

		TXINT_DATAWIDTH1_STATE:		
			begin
				txint_datawidth_cycle = 1'b1;
				load_txint_datawidth  = 1'b1;
				drp_change_req_reg    = 1'b1;
			end

		TXINT_DATAWIDTH2_STATE:		
			txint_datawidth_cycle = 1'b1;

		TXINT_DATAWIDTH_ERR_STATE:	
			begin
				txint_datawidth_cycle = 1'b1;
				inc_retries        = 1'b1;
				m_clr_to           = 1'b1;
				if (max_retries)
					set_fail_code_2 = 1'b1;
			end

		TXOUT_DIV1_STATE:
			begin
				txout_div_cycle    = 1'b1;
				load_txout_div     = 1'b1;
				drp_change_req_reg = 1'b1;
			end

		TXOUT_DIV2_STATE:	
				txout_div_cycle    = 1'b1;

        TXOUT_DIV_ERR_STATE:   
			begin
				txout_div_cycle    = 1'b1;
				inc_retries        = 1'b1;
				m_clr_to           = 1'b1;
				if (max_retries)
					set_fail_code_3 = 1'b1;
			end

		TXPLLCLKSEL1_STATE:
			begin
				load_txpllclksel    = 1'b1;
				clr_settle_cntr     = 1'b1;
			end
		
		GT_RESET_STATE:
			begin
				drp_change_req_done_reg = 1'b1;	
				gt_tx_datapath_reset_reg = 1'b1;
			end

        GT_RESET_DONE_STATE:
        begin
            m_clr_to            = 1'b1;
            clr_retries         = 1'b1;
            assert_fabric_reset = 1'b1;
        end

        GT_RESET_TO_STATE:
        begin
            inc_retries = 1'b1;
            m_clr_to    = 1'b1;
            if (max_retries)
                set_fail_code_4 = 1'b1;
        end

        FAIL_STATE:
			begin
				assert_fail              = 1'b1;	
				drp_change_req_done_reg  = 1'b1;	
				gt_tx_datapath_reset_reg = 1'b1;
				assert_fabric_reset      = 1'b1;
			end

        default:;
    endcase
end		
	
//FAIL out
always @ (posedge drpclk_in)
    if (tx_ctrl_reset | clr_fail)
        fail_reg <= 1'b0;
    else if (assert_fail)
        fail_reg <= 1'b1;
//Retry Counter
always @ (posedge drpclk_in)
    if (tx_ctrl_reset | clr_retries)
        retry_counter <= 0;
    else if (inc_retries)
        retry_counter <= retry_counter + 1;

assign max_retries = &retry_counter;

//
// A timeout counter for GT reset. If the timeout counter reaches its
// terminal count, the state machine aborts/restarts the transfer.
//
always @ (posedge drpclk_in)
    if (m_clr_to)
        to_counter <= 0;
    else if (~timeout)
        to_counter <= to_counter + 1;

assign timeout = to_counter[TX_GT_RESET_TIMEOUT_MSB];

//
// tx_fabric_rst output
//
// This output is asserted as the FPGA comes out of config and after assertion
// of tx_ctrl_reset. It is intended to be used to keep the SDI core TX section in reset
// at initialization time.  This signal goes low only after the first txresetdone.
//

// Flop the reset control logic to remove glitches.
always @ (posedge drpclk_in)
begin
   assert_fabric_reset_ff <= assert_fabric_reset;
   clr_fabric_reset_ff    <= clr_fabric_reset;
end

always @ (posedge drpclk_in)
    if (tx_ctrl_reset | assert_fabric_reset_ff)
        tx_fabric_rst_int <= 1'b1;
    else if (clr_fabric_reset_ff)
        tx_fabric_rst_int <= 1'b0;

//
// Fail code register
//
always @ (posedge drpclk_in)
    if (tx_ctrl_reset | clr_fail)
		fail_code_reg <= 3'b000;
	else if (set_fail_code_1)
		fail_code_reg <= 3'b001;
	else if (set_fail_code_2)
		fail_code_reg <= 3'b010;
	else if (set_fail_code_3)
		fail_code_reg <= 3'b011;
	else if (set_fail_code_4)
		fail_code_reg <= 3'b100;

	
endmodule