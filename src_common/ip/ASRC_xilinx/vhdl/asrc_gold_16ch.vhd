------------------------------------------------------------------------------- 
-- Copyright (c) 2007 Xilinx, Inc. 
-- All Rights Reserved 
--------------------------------------------------------------------------------
--   ____  ____ 
--  /   /\/   / 
-- /___/  \  /   Vendor: Xilinx 
-- \   \   \/    Author: Reed Tidwell Xilinx, Inc.
--  \   \        Filename: $RCSfile: asrc_gold_16ch.vhd,v $
--  /   /        Date Last Modified:  $Date: 2010/12/24 03:35:52 $
-- /___/   /\    Date Created: November 28, 2007
-- \   \  /  \ 
--  \___\/\___\ 
-- 
--
-- Revision History: 
-- $Log: asrc_gold_16ch.vhd,v $
-- Revision 1.2  2010/12/24 03:35:52  jsu01
-- remove tabs
--
-- Revision 1.1  2010/08/02 02:43:59  jsu01
-- asrc_s6 intial version
--
-- Revision 1.0  2007-11-29 12:06:30-07  reedt
-- Initial revision
--
--------------------------------------------------------------------------------
--
-- This is the top level module for the asyncronous sample rate converter 
-- reference design.
-- 
-------------------------------------------------------------------------------- 
--
--     XILINX IS PROVIDING THIS DESIGN, CODE, OR INFORMATION "AS IS"
--     SOLELY FOR USE IN DEVELOPING PROGRAMS AND SOLUTIONS FOR
--     XILINX DEVICES.  BY PROVIDING THIS DESIGN, CODE, OR INFORMATION
--     AS ONE POSSIBLE IMPLEMENTATION OF THIS FEATURE, APPLICATION
--     OR STANDARD, XILINX IS MAKING NO REPRESENTATION THAT THIS
--     IMPLEMENTATION IS FREE FROM ANY CLAIMS OF INFRINGEMENT,
--     AND YOU ARE RESPONSIBLE FOR OBTAINING ANY RIGHTS YOU MAY REQUIRE
--     FOR YOUR IMPLEMENTATION.  XILINX EXPRESSLY DISCLAIMS ANY
--     WARRANTY WHATSOEVER WITH RESPECT TO THE ADEQUACY OF THE
--     IMPLEMENTATION, INCLUDING BUT NOT LIMITED TO ANY WARRANTIES OR
--     REPRESENTATIONS THAT THIS IMPLEMENTATION IS FREE FROM CLAIMS OF
--     INFRINGEMENT, IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS
--     FOR A PARTICULAR PURPOSE.
--
--------------------------------------------------------------------------------
library IEEE;
library UNISIM;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use UNISIM.VComponents.all;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity asrc_gold_16ch is
    Port ( mclk             : in  STD_LOGIC;
           clkin            : in  STD_LOGIC;
           clkout           : in  STD_LOGIC;
           reset            : in  STD_LOGIC;
           manual_ratio_en  : in  STD_LOGIC;
           manual_ratio     : in  STD_LOGIC_VECTOR (25 downto 0);
           input_sample_1a   : in  STD_LOGIC_VECTOR (23 downto 0);
           input_sample_1b   : in  STD_LOGIC_VECTOR (23 downto 0);
           input_sample_2a   : in  STD_LOGIC_VECTOR (23 downto 0);
           input_sample_2b   : in  STD_LOGIC_VECTOR (23 downto 0);
           input_sample_3a   : in  STD_LOGIC_VECTOR (23 downto 0);
           input_sample_3b   : in  STD_LOGIC_VECTOR (23 downto 0);
           input_sample_4a   : in  STD_LOGIC_VECTOR (23 downto 0);
           input_sample_4b   : in  STD_LOGIC_VECTOR (23 downto 0);
           input_sample_5a   : in  STD_LOGIC_VECTOR (23 downto 0);
           input_sample_5b   : in  STD_LOGIC_VECTOR (23 downto 0);
           input_sample_6a   : in  STD_LOGIC_VECTOR (23 downto 0);
           input_sample_6b   : in  STD_LOGIC_VECTOR (23 downto 0);
           input_sample_7a   : in  STD_LOGIC_VECTOR (23 downto 0);
           input_sample_7b   : in  STD_LOGIC_VECTOR (23 downto 0);
           input_sample_8a   : in  STD_LOGIC_VECTOR (23 downto 0);
           input_sample_8b   : in  STD_LOGIC_VECTOR (23 downto 0);
           
           output_sample_1a  : out  STD_LOGIC_VECTOR (23 downto 0);
           output_sample_1b  : out  STD_LOGIC_VECTOR (23 downto 0);
           output_sample_2a  : out  STD_LOGIC_VECTOR (23 downto 0);
           output_sample_2b  : out  STD_LOGIC_VECTOR (23 downto 0);
           output_sample_3a  : out  STD_LOGIC_VECTOR (23 downto 0);
           output_sample_3b  : out  STD_LOGIC_VECTOR (23 downto 0);
           output_sample_4a  : out  STD_LOGIC_VECTOR (23 downto 0);
           output_sample_4b  : out  STD_LOGIC_VECTOR (23 downto 0);
           output_sample_5a  : out  STD_LOGIC_VECTOR (23 downto 0);
           output_sample_5b  : out  STD_LOGIC_VECTOR (23 downto 0);
           output_sample_6a  : out  STD_LOGIC_VECTOR (23 downto 0);
           output_sample_6b  : out  STD_LOGIC_VECTOR (23 downto 0);
           output_sample_7a  : out  STD_LOGIC_VECTOR (23 downto 0);
           output_sample_7b  : out  STD_LOGIC_VECTOR (23 downto 0);
           output_sample_8a  : out  STD_LOGIC_VECTOR (23 downto 0);
           output_sample_8b  : out  STD_LOGIC_VECTOR (23 downto 0);
           fifo_level_out   : out  STD_LOGIC_VECTOR (8  downto 0);
           calc_ratio_out   : out  STD_LOGIC_VECTOR (25 downto 0);
           locked           : out  STD_LOGIC;
           fifo_overflow    : out  STD_LOGIC);
end asrc_gold_16ch;

architecture asrc_gold_16ch_arch of asrc_gold_16ch is

  constant  FIFO_SET_POINT1 :std_logic_vector:= "000010000";        -- optimal fifo level
  constant  MAX_COUNT1      :std_logic_vector:= "00001111111111";      -- number of clock cycles to average

  signal reg_ratio:std_logic_vector(25 downto 0);   -- regulated output/input clk freq. ratio
  signal reg_ratio_valid:std_logic; -- flag: reg_ratio is valid
  signal go_fir:std_logic;        -- starts FIR sequence
  signal move_start_ptr:std_logic;-- update ring buffer start pointer
  signal start_ptr_step:std_logic_vector(3 downto 0);-- amount to add to start pointer 
  signal cf_if:std_logic_vector(29 downto 0);         -- conv. factor, 8.22
  signal first_isample_f:std_logic_vector(30 downto 0);-- start pos. in filter 9.22
  signal aux_a:std_logic_vector(22 downto 0);         -- auxiliary inputs to multiplier 1.22
  signal aux_b:std_logic_vector(30 downto 0);         --    9.22
  signal aux_mult_reset:std_logic;-- reset to multiplier in fir_gold
  signal aux_sel:std_logic;       -- selec aux inputs to multiplier 
  signal calc_ratio:std_logic_vector(25 downto 0);      -- raw ratio divide, fout/fin  4.22
  signal calc_ratio_filt:std_logic_vector(25 downto 0); -- calculated ratio after filtering
  signal take_calc_ratio:std_logic;-- calc_ratio is valid
  signal take_c_ratio_filt:std_logic; -- take  filtered calc ratio
  signal data_valid:std_logic;      -- handshaking: data has been fetched
  signal isample_1a  :std_logic_vector(23 downto 0);       -- input sample data  from buffer
  signal isample_1b  :std_logic_vector(23 downto 0);       
  signal isample_2a  :std_logic_vector(23 downto 0);       -- input sample data  from buffer
  signal isample_2b  :std_logic_vector(23 downto 0);       
  signal isample_3a  :std_logic_vector(23 downto 0);       -- input sample data  from buffer
  signal isample_3b  :std_logic_vector(23 downto 0);       
  signal isample_4a  :std_logic_vector(23 downto 0);       -- input sample data  from buffer
  signal isample_4b  :std_logic_vector(23 downto 0);       
  signal isample_5a  :std_logic_vector(23 downto 0);       -- input sample data  from buffer
  signal isample_5b  :std_logic_vector(23 downto 0);       
  signal isample_6a  :std_logic_vector(23 downto 0);       -- input sample data  from buffer
  signal isample_6b  :std_logic_vector(23 downto 0);       
  signal isample_7a  :std_logic_vector(23 downto 0);       -- input sample data  from buffer
  signal isample_7b  :std_logic_vector(23 downto 0);       
  signal isample_8a  :std_logic_vector(23 downto 0);       -- input sample data  from buffer
  signal isample_8b  :std_logic_vector(23 downto 0);       
  signal fifo_level:std_logic_vector(12 downto 0);      -- fifo level  9.4
  signal in_period_sync:std_logic_vector(24 downto 0);  -- in_period count synced w/out_period
  signal out_period_sync:std_logic_vector(24 downto 0); -- latest out_period
  signal coef_fir:std_logic_vector(34 downto 0);        -- Interpolated coefficient 
  signal cycle:std_logic_vector(2 downto 0);           -- multiplier cycle
  signal sub_cycle:std_logic_vector(1 downto 0);       -- multiplier sub-cycle 
  signal wait_3:std_logic;          -- third pass is complete
  signal coef_accum:std_logic_vector(34 downto 0);      -- coefficient accumulator s3.31
  signal interp_done:std_logic;      -- all coef's have been interpolated
  signal fetch_sample:std_logic;   -- request for new input samples
  signal osamp_done:std_logic;     -- pulses when osample regs are loaded  
  signal prod_out:std_logic_vector(69 downto 0);        -- multiplier product 
  signal fifo_set_point:std_logic_vector(8 downto 0) := FIFO_SET_POINT1;
  signal max_count:std_logic_vector(13 downto 0) := MAX_COUNT1;
  signal in_period_div16:std_logic_vector(9 downto 0); -- number of mclks in 1/16 input period
  signal delta_in_ctr_i:std_logic_vector(21 downto 0);-- fractional ouput pos. in units of isamp
  signal buffer_reset:std_logic;  -- reset ring buffer
  signal term_cnt_in:std_logic;-- input clock terminal count; new ratio
  signal norm_en    :std_logic;
  signal sum_inv    :std_logic_vector(23 downto 0);
  signal sum_shift  :std_logic_vector(1  downto 0);
-- Round enable wires
-- Best linearity results are obtained by rounding in the divider 
-- and not rounding the final result.   
  signal divider_round_en  :std_logic := '1';
  signal external_round_en :std_logic := '0';
  signal ring_buf_reset :std_logic;
  
  
  -- Temp signals
  signal temp_locked:std_logic;
  signal temp_input_sample_1:std_logic_vector(47 downto 0);
  signal temp_input_sample_2:std_logic_vector(47 downto 0);
  signal temp_input_sample_3:std_logic_vector(47 downto 0);
  signal temp_input_sample_4:std_logic_vector(47 downto 0);
  signal temp_input_sample_5:std_logic_vector(47 downto 0);
  signal temp_input_sample_6:std_logic_vector(47 downto 0);
  signal temp_input_sample_7:std_logic_vector(47 downto 0);
  signal temp_input_sample_8:std_logic_vector(47 downto 0);
  
  component timing_control_multi_ch
  port(    mclk : in  STD_LOGIC;
           clkout : in  STD_LOGIC;
           reset : in  STD_LOGIC;
           ratio : in  STD_LOGIC_VECTOR (25 downto 0);
           ratio_valid : in  STD_LOGIC;
           osamp_done : in  STD_LOGIC;
           product : in  STD_LOGIC_VECTOR (69 downto 0);
           coef_accum : in  STD_LOGIC_VECTOR (34 downto 0);
           in_period_sync : in  STD_LOGIC_VECTOR (24 downto 0);
           out_period_sync : in  STD_LOGIC_VECTOR (24 downto 0);
           buffer_reset : in  STD_LOGIC;
           divider_round_en: in  STD_LOGIC;
           manual_ratio_en : in  STD_LOGIC;
           manual_ratio    : in  STD_LOGIC_VECTOR (25 downto 0);
           
           go_fir : out  STD_LOGIC;
           move_start_ptr : out  STD_LOGIC;
           start_ptr_step : out  STD_LOGIC_VECTOR (3 downto 0);
           cf_if : out  STD_LOGIC_VECTOR (29 downto 0);
           first_isample_f : out  STD_LOGIC_VECTOR (30 downto 0);
           aux_a : out  STD_LOGIC_VECTOR (22 downto 0);
           aux_b : out  STD_LOGIC_VECTOR (30 downto 0);
           aux_mult_reset : out  STD_LOGIC;
           aux_sel : out  STD_LOGIC;
           calc_ratio : out  STD_LOGIC_VECTOR (25 downto 0);
           take_calc_ratio : out  STD_LOGIC;
           norm_en         : out  STD_LOGIC;
           sum_inv         : out  STD_LOGIC_VECTOR (23 downto 0);
           sum_shift       : out  STD_LOGIC_VECTOR (1 downto 0);
           delta_in_ctr_i : out  STD_LOGIC_VECTOR (21 downto 0)
     );
  end component timing_control_multi_ch;
  
  component ratio_filt
  Port ( mclk : in  STD_LOGIC;
           reset : in  STD_LOGIC;
           ptr_reset : in  STD_LOGIC;
           locked : in  STD_LOGIC;
           calc_ratio : in  STD_LOGIC_VECTOR (25 downto 0);
           take_calc_ratio : in  STD_LOGIC;
           term_cnt_in : in  STD_LOGIC;
           calc_ratio_filt : out  STD_LOGIC_VECTOR (25 downto 0);
           tk_c_ratio_filt : out  STD_LOGIC);
  end component ratio_filt;
  
  component ring_buffer_gold
  Port ( mclk : in  STD_LOGIC;
           clkin : in  STD_LOGIC;
           reset : in  STD_LOGIC;
           input_sample : in  STD_LOGIC_VECTOR (47 downto 0);
           move_start_ptr : in  STD_LOGIC;
           start_ptr_step : in  STD_LOGIC_VECTOR (3 downto 0);
           go_fir : in  STD_LOGIC;
              fetch_sample :in STD_LOGIC;
           fifo_set_point : in  STD_LOGIC_VECTOR (8 downto 0);
           reg_ratio_valid : in  STD_LOGIC;
           in_period_div16 : in  STD_LOGIC_VECTOR (9 downto 0);
           delta_in_ctr_i : in  STD_LOGIC_VECTOR (3 downto 0);
           buffer_reset : in  STD_LOGIC;
           data_valid : out  STD_LOGIC;
           isample_a : out  STD_LOGIC_VECTOR (23 downto 0);
           isample_b : out  STD_LOGIC_VECTOR (23 downto 0);
           fifo_level : out  STD_LOGIC_VECTOR (12 downto 0)
            );
    end component ring_buffer_gold;
    
    component ratio_calc
    Port ( mclk : in  STD_LOGIC;
           clkin : in  STD_LOGIC;
           clkout : in  STD_LOGIC;
           reset : in  STD_LOGIC;
           fifo_level : in  STD_LOGIC_VECTOR (12 downto 0);
           fifo_set_point : in  STD_LOGIC_VECTOR (8 downto 0);
           max_count : in  STD_LOGIC_VECTOR (13 downto 0);
           calc_ratio : in  STD_LOGIC_VECTOR (25 downto 0);
           take_calc_ratio : in  STD_LOGIC;
           move_start_ptr : in  STD_LOGIC;
           start_ptr_step : in  STD_LOGIC_VECTOR (3 downto 0);
           mclk_divider : in  STD_LOGIC_VECTOR (5 downto 0);
           reg_ratio : out  STD_LOGIC_VECTOR (25 downto 0);
           reg_ratio_valid : out  STD_LOGIC;
           in_period_sync : out  STD_LOGIC_VECTOR (24 downto 0);
           out_period_sync : out  STD_LOGIC_VECTOR (24 downto 0);
           locked : out  STD_LOGIC;
           in_period_div16 : out  STD_LOGIC_VECTOR (9 downto 0);
           buffer_reset : out  STD_LOGIC;
           fifo_overflow : out  STD_LOGIC;
           term_cnt_in : out  STD_LOGIC);
    end component ratio_calc;
    
    component filt_interp_gold
    Port ( mclk : in  STD_LOGIC;
           reset : in  STD_LOGIC;
           first_isample_f : in  STD_LOGIC_VECTOR (30 downto 0);
           cf_if : in  STD_LOGIC_VECTOR (29 downto 0);
           go_fir : in  STD_LOGIC;
           coef_fir : out  STD_LOGIC_VECTOR (34 downto 0);
           cycle : out  STD_LOGIC_VECTOR (2 downto 0);
           sub_cycle : out  STD_LOGIC_VECTOR (1 downto 0);
           wait_3 : out  STD_LOGIC;
           coef_accum : out  STD_LOGIC_VECTOR (34 downto 0);
           interp_done : out  STD_LOGIC);
    end component filt_interp_gold;
    
    component fir_gold_4ch
    PORT(   
    
         mclk                  :IN std_logic;                         -- high frequency processing clock   
        reset                 :IN std_logic;
        go_fir                :IN std_logic;                         -- start the fir sequence
        cycle                 :IN std_logic_vector(2 downto 0);      -- multiplier cycle
        sub_cycle             :IN std_logic_vector(1 downto 0);      -- multiplier sub-cycle (4 clks/35x35 mult)
        wait_3                :IN std_logic;                         -- indicates that
        coef_fir              :IN std_logic_vector(34 downto 0);     -- filter coefficient S1.33
        isample_a             :IN std_logic_vector(23 downto 0);     -- input samples
          isample_b             :IN std_logic_vector(23 downto 0);
          isample_c             :IN std_logic_vector(23 downto 0);
          isample_d             :IN std_logic_vector(23 downto 0);
          aux_a                 :IN std_logic_vector(22 downto 0);     -- auxiliary inputs to multiplier 1.22
          aux_b                 :IN std_logic_vector(30 downto 0);     -- 9.22
     aux_mult_reset        :IN std_logic;
     aux_sel               :IN std_logic;
     norm_en               :IN std_logic;                     -- enable bit for normalization cycle
     sum_inv               :IN std_logic_vector(23 downto 0); -- inverse (reciprocated) sum of coefficients
     sum_shift             :IN std_logic_vector(1 downto 0);  -- shift value (exponent) used for sum_inv. 
     external_round_en     :IN std_logic;                     -- enable rounding on final output sample
     interp_done           :IN std_logic;                         -- interpolations done for an output sample
  
 
        fetch_sample          :OUT std_logic;                        -- request for new input samples
        osamp_done            :OUT std_logic;                        -- pulses when osample regs are loaded
             output_samp_a         :OUT std_logic_vector(23 downto 0);    -- completed output samples
             output_samp_b         :OUT std_logic_vector(23 downto 0);    
             output_samp_c         :OUT std_logic_vector(23 downto 0);    
             output_samp_d         :OUT std_logic_vector(23 downto 0);    
        prod_out              :OUT std_logic_vector(69 downto 0)     -- product out
     );
     end component fir_gold_4ch;
     
begin
ring_buf_reset <= reset when manual_ratio_en = '1' else buffer_reset;
fifo_level_out <= fifo_level(12 downto 4);
calc_ratio_out <= calc_ratio; 

timing_control_multi_ch_inst: timing_control_multi_ch 
port map(                          
    mclk                =>mclk,                          
    clkout              =>clkout,                        
    reset               =>reset,                         
    ratio               =>reg_ratio,                     
    ratio_valid         =>reg_ratio_valid ,              
    osamp_done          =>osamp_done,                    
    product             =>prod_out,                      
    coef_accum          =>coef_accum,                    
    in_period_sync      =>in_period_sync,                
    out_period_sync     =>out_period_sync, 
    buffer_reset        =>ring_buf_reset, 
    divider_round_en    =>divider_round_en,
    manual_ratio_en     =>manual_ratio_en,
    manual_ratio        =>manual_ratio,           

    go_fir              =>go_fir,                        
    move_start_ptr      =>move_start_ptr,                
    start_ptr_step      =>start_ptr_step,                
    cf_if               =>cf_if,                         
    first_isample_f     =>first_isample_f ,              
    aux_a               =>aux_a,                         
    aux_b               =>aux_b,                         
    aux_mult_reset      =>aux_mult_reset,                
    aux_sel             =>aux_sel,                       
    calc_ratio          =>calc_ratio,                    
    take_calc_ratio     =>take_calc_ratio,
    norm_en             =>norm_en,  
    sum_inv             =>sum_inv,  
    sum_shift           =>sum_shift,    
    delta_in_ctr_i      =>delta_in_ctr_i                               
  );                                                      
                                                                        
  -- ratio filter
  ratio_filt_inst: ratio_filt
  port map(
    mclk            =>mclk,
    reset           =>reset,
    ptr_reset       =>'0',
    locked          => temp_locked,
    calc_ratio      =>calc_ratio,
    take_calc_ratio =>take_calc_ratio,
    term_cnt_in     =>term_cnt_in,
    
    calc_ratio_filt =>calc_ratio_filt,
    tk_c_ratio_filt =>take_c_ratio_filt   
  );
locked <= temp_locked;
temp_input_sample_1<=(input_sample_1b&input_sample_1a);
temp_input_sample_2<=(input_sample_2b&input_sample_2a);
temp_input_sample_3<=(input_sample_3b&input_sample_3a);
temp_input_sample_4<=(input_sample_4b&input_sample_4a);
temp_input_sample_5<=(input_sample_5b&input_sample_5a);
temp_input_sample_6<=(input_sample_6b&input_sample_6a);
temp_input_sample_7<=(input_sample_7b&input_sample_7a);
temp_input_sample_8<=(input_sample_8b&input_sample_8a);

  ring_buffer_gold_inst_1: ring_buffer_gold
  port map(                        
    mclk             =>mclk,                               
    clkin            =>clkin,                              
    reset            =>reset,                              
    input_sample     =>temp_input_sample_1,  
    move_start_ptr   =>move_start_ptr,                     
    start_ptr_step   =>start_ptr_step,                     
    go_fir           =>go_fir,                             
    fetch_sample     =>fetch_sample,                       
    fifo_set_point   =>fifo_set_point,                     
    reg_ratio_valid  =>reg_ratio_valid, 
    in_period_div16  =>in_period_div16, 
    delta_in_ctr_i   =>delta_in_ctr_i(21 downto 18),     
    buffer_reset     =>ring_buf_reset,                                                           
    data_valid       =>open,                                   
    isample_a        =>isample_1a,                          
    isample_b        =>isample_1b,                          
    fifo_level       =>fifo_level                          
   );                                                       
                                                                  
  ring_buffer_gold_inst_2: ring_buffer_gold
  port map(                        
    mclk             =>mclk,                               
    clkin            =>clkin,                              
    reset            =>reset,                              
    input_sample     =>temp_input_sample_2,  
    move_start_ptr   =>move_start_ptr,                     
    start_ptr_step   =>start_ptr_step,                     
    go_fir           =>go_fir,                             
    fetch_sample     =>fetch_sample,                       
    fifo_set_point   =>fifo_set_point,                     
    reg_ratio_valid  =>reg_ratio_valid, 
    in_period_div16  =>in_period_div16, 
    delta_in_ctr_i   =>delta_in_ctr_i(21 downto 18),     
    buffer_reset     =>ring_buf_reset,                                                           
    data_valid       =>open,                                   
    isample_a        =>isample_2a,                          
    isample_b        =>isample_2b,                          
    fifo_level       =>open                          
   );                                                       
                                                                  
  ring_buffer_gold_inst_3: ring_buffer_gold
  port map(                        
    mclk             =>mclk,                               
    clkin            =>clkin,                              
    reset            =>reset,                              
    input_sample     =>temp_input_sample_3,  
    move_start_ptr   =>move_start_ptr,                     
    start_ptr_step   =>start_ptr_step,                     
    go_fir           =>go_fir,                             
    fetch_sample     =>fetch_sample,                       
    fifo_set_point   =>fifo_set_point,                     
    reg_ratio_valid  =>reg_ratio_valid, 
    in_period_div16  =>in_period_div16, 
    delta_in_ctr_i   =>delta_in_ctr_i(21 downto 18),     
    buffer_reset     =>ring_buf_reset,                                                           
    data_valid       =>open,                                   
    isample_a        =>isample_3a,                          
    isample_b        =>isample_3b,                          
    fifo_level       =>open                          
   );                                                       
                                                                  
  ring_buffer_gold_inst_4: ring_buffer_gold
  port map(                        
    mclk             =>mclk,                               
    clkin            =>clkin,                              
    reset            =>reset,                              
    input_sample     =>temp_input_sample_4,  
    move_start_ptr   =>move_start_ptr,                     
    start_ptr_step   =>start_ptr_step,                     
    go_fir           =>go_fir,                             
    fetch_sample     =>fetch_sample,                       
    fifo_set_point   =>fifo_set_point,                     
    reg_ratio_valid  =>reg_ratio_valid, 
    in_period_div16  =>in_period_div16, 
    delta_in_ctr_i   =>delta_in_ctr_i(21 downto 18),     
    buffer_reset     =>ring_buf_reset,                                                           
    data_valid       =>open,                                   
    isample_a        =>isample_4a,                          
    isample_b        =>isample_4b,                          
    fifo_level       =>open                          
   );                                                       
                                                                  
  ring_buffer_gold_inst_5: ring_buffer_gold
  port map(                        
    mclk             =>mclk,                               
    clkin            =>clkin,                              
    reset            =>reset,                              
    input_sample     =>temp_input_sample_5,  
    move_start_ptr   =>move_start_ptr,                     
    start_ptr_step   =>start_ptr_step,                     
    go_fir           =>go_fir,                             
    fetch_sample     =>fetch_sample,                       
    fifo_set_point   =>fifo_set_point,                     
    reg_ratio_valid  =>reg_ratio_valid, 
    in_period_div16  =>in_period_div16, 
    delta_in_ctr_i   =>delta_in_ctr_i(21 downto 18),     
    buffer_reset     =>ring_buf_reset,                                                           
    data_valid       =>open,                                   
    isample_a        =>isample_5a,                          
    isample_b        =>isample_5b,                          
    fifo_level       =>open                          
   );                                                       
                                                                  
  ring_buffer_gold_inst_6: ring_buffer_gold
  port map(                        
    mclk             =>mclk,                               
    clkin            =>clkin,                              
    reset            =>reset,                              
    input_sample     =>temp_input_sample_6,  
    move_start_ptr   =>move_start_ptr,                     
    start_ptr_step   =>start_ptr_step,                     
    go_fir           =>go_fir,                             
    fetch_sample     =>fetch_sample,                       
    fifo_set_point   =>fifo_set_point,                     
    reg_ratio_valid  =>reg_ratio_valid, 
    in_period_div16  =>in_period_div16, 
    delta_in_ctr_i   =>delta_in_ctr_i(21 downto 18),     
    buffer_reset     =>ring_buf_reset,                                                           
    data_valid       =>open,                                   
    isample_a        =>isample_6a,                          
    isample_b        =>isample_6b,                          
    fifo_level       =>open                          
   );                                                       
                                                                  
  ring_buffer_gold_inst_7: ring_buffer_gold
  port map(                        
    mclk             =>mclk,                               
    clkin            =>clkin,                              
    reset            =>reset,                              
    input_sample     =>temp_input_sample_7,  
    move_start_ptr   =>move_start_ptr,                     
    start_ptr_step   =>start_ptr_step,                     
    go_fir           =>go_fir,                             
    fetch_sample     =>fetch_sample,                       
    fifo_set_point   =>fifo_set_point,                     
    reg_ratio_valid  =>reg_ratio_valid, 
    in_period_div16  =>in_period_div16, 
    delta_in_ctr_i   =>delta_in_ctr_i(21 downto 18),     
    buffer_reset     =>ring_buf_reset,                                                           
    data_valid       =>open,                                   
    isample_a        =>isample_7a,                          
    isample_b        =>isample_7b,                          
    fifo_level       =>open                          
   );                                                       
                                                                  
  ring_buffer_gold_inst_8: ring_buffer_gold
  port map(                        
    mclk             =>mclk,                               
    clkin            =>clkin,                              
    reset            =>reset,                              
    input_sample     =>temp_input_sample_8,  
    move_start_ptr   =>move_start_ptr,                     
    start_ptr_step   =>start_ptr_step,                     
    go_fir           =>go_fir,                             
    fetch_sample     =>fetch_sample,                       
    fifo_set_point   =>fifo_set_point,                     
    reg_ratio_valid  =>reg_ratio_valid, 
    in_period_div16  =>in_period_div16, 
    delta_in_ctr_i   =>delta_in_ctr_i(21 downto 18),     
    buffer_reset     =>ring_buf_reset,                                                           
    data_valid       =>open,                                   
    isample_a        =>isample_8a,                          
    isample_b        =>isample_8b,                          
    fifo_level       =>open                          
   );                                                       
                                                                  
  ratio_calc_inst: ratio_calc
  port map(                       
    mclk               =>mclk ,               
    clkin              =>clkin,               
    clkout             =>clkout,              
    reset              =>reset,               
    fifo_level         =>fifo_level,          
    fifo_set_point     =>fifo_set_point,      
    max_count          =>max_count,           
    calc_ratio         =>calc_ratio_filt,          
    take_calc_ratio    =>take_c_ratio_filt,
    move_start_ptr     =>move_start_ptr,
    start_ptr_step     =>start_ptr_step,
    mclk_divider       =>"000000",
                                                  
    reg_ratio          =>reg_ratio,           
    reg_ratio_valid    =>reg_ratio_valid,     
    in_period_sync     =>in_period_sync,      
    out_period_sync    =>out_period_sync,
    locked             =>temp_locked,
    in_period_div16    =>in_period_div16,      
    fifo_overflow      =>fifo_overflow ,
    buffer_reset       =>buffer_reset,
    term_cnt_in        =>term_cnt_in
  );                                           
                                               
  filt_interp_gold_inst: filt_interp_gold
  port map(       
    mclk               =>mclk,            
    reset              =>reset,           
    first_isample_f    =>first_isample_f, 
    cf_if              =>cf_if,           
    go_fir             =>go_fir,   
    
    coef_fir           =>coef_fir,        
    cycle              =>cycle,           
    sub_cycle          =>sub_cycle,       
    wait_3             =>wait_3,          
    coef_accum         =>coef_accum,      
    interp_done        =>interp_done      
   );                                      
                                           
  fir_gold_4ch_inst_1: fir_gold_4ch 
  port map(                      
    mclk               =>mclk ,           
    reset              =>reset,           
    go_fir             =>go_fir,          
    cycle              =>cycle,           
    sub_cycle          =>sub_cycle,       
    wait_3             =>wait_3,          
    coef_fir           =>coef_fir,        
    isample_a          =>isample_1a,       
    isample_b          =>isample_1b,       
    isample_c          =>isample_2a,           
    isample_d          =>isample_2b,           
    aux_a              =>aux_a,           
    aux_b              =>aux_b,           
    aux_mult_reset     =>aux_mult_reset,  
    aux_sel            =>aux_sel,
    norm_en            =>norm_en,   
    sum_inv            =>sum_inv,   
    sum_shift          =>sum_shift, 
    external_round_en  =>external_round_en,
    interp_done        =>interp_done,     
                                           
    fetch_sample       =>fetch_sample,    
    osamp_done         =>osamp_done,      
    output_samp_a       =>output_sample_1a,               
    output_samp_b       =>output_sample_1b,               
    output_samp_c       =>output_sample_2a,                              
    output_samp_d       =>output_sample_2b,
    prod_out           =>prod_out         
  );
                                         
  fir_gold_4ch_inst_2: fir_gold_4ch 
  port map(                      
    mclk               =>mclk ,           
    reset              =>reset,           
    go_fir             =>go_fir,          
    cycle              =>cycle,           
    sub_cycle          =>sub_cycle,       
    wait_3             =>wait_3,          
    coef_fir           =>coef_fir,        
    isample_a          =>isample_3a,       
    isample_b          =>isample_3b,       
    isample_c          =>isample_4a,           
    isample_d          =>isample_4b,           
    aux_a              =>aux_a,           
    aux_b              =>aux_b,           
    aux_mult_reset     =>aux_mult_reset,  
    aux_sel            =>aux_sel,
    norm_en            =>norm_en,   
    sum_inv            =>sum_inv,   
    sum_shift          =>sum_shift, 
    external_round_en  =>external_round_en,
    interp_done        =>interp_done,     
                                           
    fetch_sample       =>open,    
    osamp_done         =>open,    
    output_samp_a       =>output_sample_3a,               
    output_samp_b       =>output_sample_3b,               
    output_samp_c       =>output_sample_4a,                              
    output_samp_d       =>output_sample_4b,
    prod_out           =>open         
  );                                       
                                         
  fir_gold_4ch_inst_3: fir_gold_4ch 
  port map(                      
    mclk               =>mclk ,           
    reset              =>reset,           
    go_fir             =>go_fir,          
    cycle              =>cycle,           
    sub_cycle          =>sub_cycle,       
    wait_3             =>wait_3,          
    coef_fir           =>coef_fir,        
    isample_a          =>isample_5a,       
    isample_b          =>isample_5b,       
    isample_c          =>isample_6a,           
    isample_d          =>isample_6b,           
    aux_a              =>aux_a,           
    aux_b              =>aux_b,           
    aux_mult_reset     =>aux_mult_reset,  
    aux_sel            =>aux_sel,
    norm_en            =>norm_en,   
    sum_inv            =>sum_inv,   
    sum_shift          =>sum_shift, 
    external_round_en  =>external_round_en,
    interp_done        =>interp_done,     
                                           
    fetch_sample       =>open,    
    osamp_done         =>open,    
    output_samp_a      =>output_sample_5a,               
    output_samp_b      =>output_sample_5b,               
    output_samp_c      =>output_sample_6a,                              
    output_samp_d      =>output_sample_6b,
    prod_out           =>open         
  );                                       
                                         
  fir_gold_4ch_inst_4: fir_gold_4ch 
  port map(                      
    mclk               =>mclk ,           
    reset              =>reset,           
    go_fir             =>go_fir,          
    cycle              =>cycle,           
    sub_cycle          =>sub_cycle,       
    wait_3             =>wait_3,          
    coef_fir           =>coef_fir,        
    isample_a          =>isample_7a,       
    isample_b          =>isample_7b,       
    isample_c          =>isample_8a,           
    isample_d          =>isample_8b,           
    aux_a              =>aux_a,           
    aux_b              =>aux_b,           
    aux_mult_reset     =>aux_mult_reset,  
    aux_sel            =>aux_sel,
    norm_en            =>norm_en,   
    sum_inv            =>sum_inv,   
    sum_shift          =>sum_shift, 
    external_round_en  =>external_round_en,
    interp_done        =>interp_done,     
                                           
    fetch_sample       =>open,    
    osamp_done         =>open,      
    output_samp_a       =>output_sample_7a,               
    output_samp_b       =>output_sample_7b,               
    output_samp_c       =>output_sample_8a,                              
    output_samp_d       =>output_sample_8b,
    prod_out           =>open         
  );                                       
                                           
end architecture asrc_gold_16ch_arch;

