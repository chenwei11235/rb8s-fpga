--------------------------------------------------------------------------------
-- Copyright (c) 2007 Xilinx, Inc. 
-- All Rights Reserved 
--------------------------------------------------------------------------------
--   ____  ____ 
--  /   /\/   / 
-- /___/  \  /   Vendor: Xilinx 
-- \   \   \/    Author: Reed Tidwell, Xilinx, Inc.
--  \   \        Filename: $RCSfile: filt_interp_gold.vhd,v $
--  /   /        Date Last Modified:  $Date: 2010/12/24 03:35:52 $
-- /___/   /\    Date Created: November 8, 2007 
-- \   \  /  \ 
--  \___\/\___\ 
-- 
--
-- Revision History: 
-- $Log: filt_interp_gold.vhd,v $
-- Revision 1.2  2010/12/24 03:35:52  jsu01
-- remove tabs
--
-- Revision 1.1  2010/08/02 02:43:59  jsu01
-- asrc_s6 intial version
--
-- Revision 1.0  2010-07-01 14:36:56-06  reedt
-- Changes for S6/V6.  Works in HW.
--
-- Revision 1.1  2007-11-08 16:10:55-07  reedt
-- Initial release.  Version 2.
--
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
--
--  This module interpolates FIR coefficients from the prototype filter based 
--  on the position of the output sample with respect to the input sample
--  as indicated by first_isample_f.  
--
--  In this version, Version 2, the timing has been modified slighly to allow
--  for an extra output register on the filter memory ROM.  The total latency 
--  through filt_mem_gold is now 2 clocks.
--
--------------------------------------------------------------------------------
library IEEE;
library UNISIM;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use UNISIM.VComponents.all;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity filt_interp_gold is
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
end filt_interp_gold;


architecture Behavioral of filt_interp_gold is

constant   CENTER_COEF1 :std_logic_vector(23 downto 0) := "011110111111101111011111";
constant   D_NEG_ONE       :std_logic_vector(24 downto 0):= "1110000000000000000000000"; 
constant   D_NEG_TWO       :std_logic_vector(24 downto 0) :="1100000000000000000000000";
constant   D_NEG_THREE     :std_logic_vector(24 downto 0):= "1010000000000000000000000";
constant   D_NEG_ONE_36      :std_logic_vector(35 downto 0):=
 "111111111111110000000000000000000000"; 


signal curr_pos_f:std_logic_vector(35 downto 0);   --current position in filter, 14.22
signal h0:std_logic_vector(23 downto 0);         -- ROM coefficient h0  
signal h1:std_logic_vector(23 downto 0);         -- ROM coefficient h1
signal h2:std_logic_vector(23 downto 0);         -- ROM coefficient h2
signal h3:std_logic_vector(23 downto 0);         -- ROM coefficient h3   
signal h0_div3:std_logic_vector(25 downto 0);    -- h0 divided by 3
signal h3_div3:std_logic_vector(25 downto 0);    -- h3 divided by 3
signal addr_counter:std_logic_vector(13 downto 0); -- address counter for filt mem, 13 bits+ wrap
signal m1_a:std_logic_vector(34 downto 0);         -- registers holding data for multipliers
signal m1_b:        std_logic_vector(34 downto 0);
signal m2_a:        std_logic_vector(34 downto 0);
signal m2_b:        std_logic_vector(34 downto 0); 
signal delta:       std_logic_vector(24 downto 0);       -- delta signalisters
signal neg_d_minus1:std_logic_vector(24 downto 0);
signal d_minus1_div2:std_logic_vector(24 downto 0);
signal d_minus2_reg:std_logic_vector(24 downto 0);
signal neg_d_minus3:std_logic_vector(24 downto 0);
signal d_minus3_div2:std_logic_vector(24 downto 0);
signal m1_p1:       std_logic_vector(34 downto 0);          -- intermediate products for interpolation 
signal m1_p1_buf:std_logic_vector(34 downto 0);       
signal m1_p2:std_logic_vector(34 downto 0);
signal m1_p2_buf:std_logic_vector(34 downto 0);
signal m1_p3:std_logic_vector(34 downto 0);                       
signal m2_p1:std_logic_vector(34 downto 0);  
signal m2_p1_buf:std_logic_vector(34 downto 0);  
signal m2_p2:std_logic_vector(34 downto 0);
signal m2_p2_buf:std_logic_vector(34 downto 0);
signal m2_p3:std_logic_vector(34 downto 0);                       
signal coef:std_logic_vector(32 downto 0);            --  final coeffiecient after interp S1.31
signal state_bits:std_logic_vector(26 downto 0);      -- state bits to control muxes and takes
signal first_pass:std_logic;     -- indicates first pass for new output samp
signal wait_1:std_logic;         -- first pass is complete
signal wait_2:std_logic;         -- second pass is complete
signal addr_overflow:std_logic;  -- address into  filter has overflowed.
signal addr_overflow_1:std_logic;    -- delayed addr_overflow
signal last_coef:std_logic;      -- this pass finises last coef.  for osample

  -- stete machine bits 
signal  div3_clear_accum :std_logic;         
signal  div3_mult_sel    :std_logic;         
signal  div3_input_sel   :std_logic;         
signal  mult_input_sel:std_logic_vector(1 downto 0);   
signal  reset_mult:std_logic;
signal  load_addr:std_logic;
signal  incr_addr :std_logic;
signal  take_h0 :std_logic;
signal  take_h1:std_logic;
signal  take_h2:std_logic;
signal  take_h3:std_logic;
signal  take_deltas:std_logic;
signal  take_h0_div3:std_logic;
signal  take_h3_div3:std_logic;
signal  take_p1:std_logic;
signal  take_p2:std_logic;
signal  accum_p2:std_logic;
signal  take_p1_p2_buf:std_logic;
signal  take_p3:std_logic;
signal  take_coef:std_logic;
signal  take_coef_fir:std_logic;
signal  take_coef_accum:std_logic;
  
signal  mem_addr:std_logic_vector(10 downto 0);       -- memory address
signal  center_coef:std_logic;    -- center coefficient flag
signal  center_coef_1:std_logic;  -- center coefficient flag delayed
signal  center_coef_2:std_logic;  -- center coefficient flag delayed
signal  out_of_range:std_logic;   --    1= filt mem addr out of range
signal  out_of_range_1:std_logic; --    out_of_range delayed 1
signal  out_of_range_2:std_logic; --    out_of_range delayed 2
signal  mem_out:std_logic_vector(23 downto 0);        -- output from filter memory
signal  prod_1_out:std_logic_vector(69 downto 0);     -- output form multipier 1
signal  prod_2_out:std_logic_vector(69 downto 0);     -- output form multipier 2
signal  d_minus1:std_logic_vector(24 downto 0);       -- result of subtract, delta - 1
signal  d_minus2:std_logic_vector(24 downto 0);       -- result of subtract, delta - 2
signal  d_minus3:std_logic_vector(24 downto 0);       -- result of subtract, delta - 3
signal  filt_index_f:std_logic_vector(13 downto 0);   -- integer part of curr_pos_f
signal  delta_interp_f:std_logic_vector(21 downto 0); -- fractional part of curr_pos_f
signal  delta_interp_f_reg:std_logic_vector(22 downto 0); -- registered version to match address
signal  div3_p_out:std_logic_vector(46 downto 0);     -- output of hO_divider
signal  h_div_out:std_logic_vector(25 downto 0);     -- output of h3_divider
signal  sum_p3:std_logic_vector(35 downto 0);         -- sum of P3 signalisters
signal  reset_mult_state:std_logic; -- reset multiplier state to match cycles


signal  temp_sub_cycle:std_logic_vector(1 downto 0);
signal  temp_interp_done:std_logic;
signal  temp_cycle:std_logic_vector(2 downto 0);
signal  temp_coef_accum:std_logic_vector(34 downto 0);
signal  temp_wait_3:std_logic; 

component filter_mem_gold
port(
    addra: IN std_logic_VECTOR(10 downto 0);
    clka: IN std_logic;
    douta: OUT std_logic_VECTOR(23 downto 0)
     );
end component;

component mult35x35_hdl
  port (     
    clk       : in  STD_LOGIC;
    rst       : in  STD_LOGIC;
    rst_state : in  STD_LOGIC;
    a_in      : in  STD_LOGIC_VECTOR (34 downto 0);
    b_in      : in  STD_LOGIC_VECTOR (34 downto 0);
    prod_out  : out  STD_LOGIC_VECTOR (69 downto 0)
              );
end component;

component mult_one_third_dual
port (
    clk:         IN  std_logic;
 input_sel:   IN  std_logic;
 mult_sel:    IN  std_logic;
 clear_accum: IN  std_logic;
    input0:      IN  std_logic_VECTOR(23 downto 0);
    input1:      IN  std_logic_VECTOR(23 downto 0);
    p_out:       OUT std_logic_VECTOR(46 downto 0)
      );
end component;

begin

div3_clear_accum <= state_bits(26);
div3_mult_sel    <= state_bits(25);
div3_input_sel   <= state_bits(24);
mult_input_sel <= state_bits(23 downto 22);
reset_mult     <= state_bits(21);
load_addr      <= state_bits(20);
incr_addr      <= state_bits(19);
take_h0        <= state_bits(18);
take_h1        <= state_bits(17);
take_h2        <= state_bits(16);
take_h3        <= state_bits(15);
take_deltas    <= state_bits(14);
take_h0_div3   <= state_bits(13);
take_h3_div3   <= state_bits(12);
take_p1        <= state_bits(11);
take_p2        <= state_bits(10) ;
accum_p2       <= state_bits(9);
take_p1_p2_buf <= state_bits(8) ;
take_p3        <= state_bits(7) ;
take_coef      <= state_bits(6) ;
take_coef_fir  <= state_bits(5) ;
take_coef_accum<= state_bits(4) ;
  
-- *********************  inastance filter memory ****************************  
filter_mem_gold_inst: filter_mem_gold 
port map(
    addra => mem_addr,
    clka  => mclk,
    douta => mem_out
         );

--********************* instance multipliers ******************************
multiplier_1 : mult35x35_hdl 
port map(
     clk        => mclk,
     rst        => reset,
     rst_state  => reset_mult_state,
     a_in       => m1_a,
     b_in       => m1_b,
     prod_out   => prod_1_out
   );
    
multiplier_2 : mult35x35_hdl 
port map(
     clk         => mclk,
     rst         => reset,
     rst_state   => reset_mult_state,
     a_in        => m2_a,
     b_in        => m2_b,
     prod_out    => prod_2_out
   );

h_divider  : mult_one_third_dual 
port map(
     clk         =>   mclk,
     input_sel   =>   div3_input_sel,
     mult_sel    =>   div3_mult_sel,
  clear_accum =>   div3_clear_accum,       
  input0      =>   h0,            -- [23:0] 
  input1      =>   h3,            -- [23:0]  
  p_out       =>   div3_p_out  
);
          
h_div_out <= div3_p_out(46 downto 21);
filt_index_f <= curr_pos_f(35 downto 22);
delta_interp_f <= curr_pos_f(21 downto 0);
d_minus1 <= (("00" & delta_interp_f_reg) + D_NEG_ONE);
d_minus2 <= (("00" & delta_interp_f_reg) + D_NEG_TWO);
d_minus3 <= (("00" & delta_interp_f_reg) + D_NEG_THREE);
sum_p3 <=  (m1_p3(34)&m1_p3) + (m2_p3(34)&m2_p3);
reset_mult_state <= reset_mult and first_pass;

  PROCESS(mclk,reset)  
    variable  temp_cy:    std_logic_vector(4 downto 0);
    variable  mem_addr_right:  std_logic_vector(13 downto 0);
  begin
    temp_cy := temp_cycle & temp_sub_cycle;
    if (reset='1') then  -- reset
    elsif(mclk'event and mclk='1') then  --not reset
      -- cycle and subcycle counters,  Begin and End sequence bits
      if (go_fir='1') then
        temp_cycle <= "000";
        temp_sub_cycle <= "00";
        first_pass <= '1';
        wait_1 <= '0';
        wait_2 <= '0';
        temp_wait_3 <= '0';
        addr_overflow_1 <= '0';
        last_coef <= '0';
        temp_interp_done <= '0';
      else
        temp_sub_cycle <= temp_sub_cycle + 1;
        if (temp_sub_cycle ="11")then    -- end of cycle
          if (temp_cycle = "011") then  -- end of pass
            wait_1 <= first_pass or wait_1;
            wait_2 <= wait_1;
            temp_wait_3 <= wait_2;
            addr_overflow_1 <= addr_overflow_1 or addr_overflow;
            last_coef <= last_coef or addr_overflow_1;
            temp_interp_done <= temp_interp_done or last_coef;
            first_pass <= '0';
            temp_cycle <= "000";
          else
            temp_cycle <= temp_cycle + 1;
          end if;  
        end if;    -- sub_cycle == 3
      end if;
        
      if (temp_interp_done='1')then
        state_bits <= "000000000000000000000000000";     -- suppress state bits when interp is done
      else
        --  assign state bits 
        case  temp_cy is
         -- ms to ls
        --  take_accum_b
          when "01111" => state_bits <= "000000000000000000100000000";--0 0
          when "00000" => state_bits <= "000000000000000000000000000";--0 1 
          when "00001" => state_bits <= "000000100000000000000000000";--0 2 
          when "00010" => state_bits <= "000010010000000000010000000";--0 3 
        
          when "00011" => state_bits <= "000010010000000000000000000"; --1 0 
          when "00100" => state_bits <= "000010010000001000001000000"; --1 1 
          when "00101" => state_bits <= "000010001000000000000000000"; --1 2 
          when "00110" => state_bits <= "110100000100000100000010000";  --1 3 
        
          when "00111" => state_bits <= "000100000010000000000000000"; --2 0 
          when "01000" => state_bits <= "000100000001000000000000000"; --2 1 
          when "01001" => state_bits <= "000100000000000000000000000"; --2 2 
          when "01010" => state_bits <= "000110000000100010000000000"; --2 3 
        
          when "01011" => state_bits <= "000110000000000000000000000"; --3 0 
          when "01100" => state_bits <= "000110000000000000000000000"; --3 1 
          when "01101" => state_bits <= "111110000000010000000100000"; --3 2 
          when "01110" => state_bits <= "000001000000000011000000000"; --3 3 
          when others =>
                 state_bits <= "111111111111111111111111111";     
        end case;
      end if;
      -- current position accumulator
      if (go_fir='1')then 
        curr_pos_f <= ("00000" & first_isample_f) + D_NEG_ONE_36;
      elsif (take_p3='1' and not addr_overflow='1')then   -- take_p3 used for proper timing.
          curr_pos_f <= curr_pos_f + cf_if;
      end if;
----------  -1  end if;   
      if (go_fir ='1') then
           addr_overflow <= '0';
      elsif (take_p3='1' and not filt_index_f(13)='1' and (filt_index_f(12 downto 0) > 4096)) then
           addr_overflow <= '1';    -- take_p3 used for proper timing.
      end if;
------  -2           end if;
         
      -- Address counter 
      if (load_addr='1') then
        addr_counter <= filt_index_f ;
        delta_interp_f_reg <= ('1' & delta_interp_f ) ;--interp between 1,2
      elsif (incr_addr='1' and not addr_overflow='1')then
        addr_counter <= addr_counter + 1;
      end if;
----  -3      end if;
          
     -- address translation
      mem_addr_right := 4096 + not addr_counter + 1;
      if (not addr_counter(11)='1' and not addr_counter(12)='1')then
        mem_addr <= addr_counter(10 downto 0);
      else 
        mem_addr <= mem_addr_right(10 downto 0);
      end if;
          
      if (addr_counter = 2048)then  -- check for center
        center_coef <= '1';
      else
        center_coef <= '0';
      end if;
        
      center_coef_1 <= center_coef; -- match ROM delay
      center_coef_2 <= center_coef_1; -- match ROM delay
          
      if (addr_counter(13)='1' or addr_counter > 4096)then
        out_of_range <= '1';
      else 
        out_of_range <= '0';
      end if;           
          
      out_of_range_1 <= out_of_range;-- match ROM delay
      out_of_range_2 <= out_of_range_1;-- match ROM delay
     --coefficients from filter mem
      if (take_h0='1') then
        if (center_coef_2='1')then
          h0 <= CENTER_COEF1;
        elsif (out_of_range_2='1') then
          h0 <= "000000000000000000000000";
        else
          h0 <= mem_out;
        end if;
      end if;
---  -3  end if;
          
      if (take_h1='1') then
        if (center_coef_2='1')then
          h1 <= CENTER_COEF1;
        elsif (out_of_range_2='1')then
          h1 <= "000000000000000000000000";
        else
          h1 <= mem_out;
        end if;
      end if;
---- -4   end if;
      
      if (take_h2='1') then
        if (center_coef_2='1')then
          h2 <= CENTER_COEF1;
        elsif (out_of_range_2='1')then
          h2 <= "000000000000000000000000";
        else
          h2 <= mem_out;
        end if;
      end if;
---- -5   end if;
       
      if (take_h3='1')then
        if (center_coef_2='1')then
          h3 <= CENTER_COEF1;
        elsif (out_of_range_2='1') then
          h3 <= "000000000000000000000000";
        else
          h3 <= mem_out;
        end if;
      end if;
----- -6  end if;
       
      -- h divide by 3 registers
      if (take_h0_div3='1')then 
        h0_div3 <= (h_div_out(25)& h_div_out(25 downto 1)); -- right shift by 1 
      end if;
      if (take_h3_div3='1')then 
        h3_div3 <=  (h_div_out(25) & h_div_out(25 downto 1)); 
      end if;             
               
     --  delta registers
      if (take_deltas='1')then
        delta <= ("00"& delta_interp_f_reg);
        neg_d_minus1  <=  not d_minus1 + 1;
        d_minus1_div2 <=  (d_minus1(24)&d_minus1(24 downto 1));
        d_minus2_reg  <=  d_minus2;
        neg_d_minus3  <=  not d_minus3 + 1;
        d_minus3_div2   <=  (d_minus3(24)& d_minus3(24 downto 1));
      end if;
        
       -- Multiplier input registers
      if (temp_sub_cycle = "11")  then -- change mult inputs only at cycle change
        case  mult_input_sel is
          when "00"=>
            m1_a <= (d_minus2_reg   &"0000000000");
            m1_b <= (d_minus3_div2  &"0000000000");
            m2_a <= (delta          &"0000000000");
            m2_b <= (d_minus1_div2  &"0000000000");
          when "01"=>
            m1_a <= (neg_d_minus1   &"0000000000");
--           m1_b <= {{2{h0_div3[25]}}, h0_div3, 7'h00} ;
            m1_b <= (h0_div3(25)&h0_div3(25)& h0_div3&h0_div3(24 downto 18));
            m2_a <= (neg_d_minus3   &"0000000000");
            m2_b <= (h2(23)&h2(23)&h2&"000000000");
          when "10"=>
            m1_a <= (delta          &"0000000000");
            m1_b <= (h1(23)&h1(23)&h1&"000000000");
            m2_a <= (d_minus2_reg   &"0000000000");
--           m2_b <= {{2{h3_div3[25]}}, h3_div3, 7'h00};
            m2_b <= (h3_div3(25)&h3_div3(25)&h3_div3&h3_div3(24 downto 18));
          when others=>
            m1_a <= m1_p1_buf;
            m1_b <= m1_p2_buf;
            m2_a <= m2_p1_buf;
            m2_b <= m2_p2_buf;          
        end case;
      end if;
        
       -- Multiplier output registers
      if (take_p1='1')then
        m1_p1 <=  prod_1_out(66 downto 32);
        m2_p1 <=  prod_2_out(66 downto 32) ;
      end if;
      if (take_p2='1')then
        if (accum_p2='1') then
          m1_p2 <= m1_p2 + prod_1_out(66 downto 32);-- msb of sum can be ignored
          m2_p2 <= m2_p2 + prod_2_out(66 downto 32); 
        else
          m1_p2 <=  prod_1_out(66 downto 32);
          m2_p2 <=  prod_2_out(66 downto 32);
        end if;
      end if;
      if (take_p3='1') then
        m1_p3 <=  prod_1_out(67 downto 33);
        m2_p3 <=  prod_2_out(67 downto 33);
      end if;

    -- P1 and P2 buffer registers
      if (take_p1_p2_buf='1') then
        m1_p1_buf <= m1_p1;
        m1_p2_buf <= m1_p2;
        m2_p1_buf <= m2_p1;
        m2_p2_buf <= m2_p2;
      end if;
        
        -- Coefficient registers
      if (take_coef='1') then
         coef <=  sum_p3(32 downto 0);
      end if;
      if (take_coef_fir='1')then
        coef_fir <= (coef&"00");         
      end if;
     -- Coefficient accumulator
      if (take_coef_accum='1') then
        if (wait_2 ='1' and not temp_wait_3='1') then  -- reset the pass befor coef is valid
           temp_coef_accum <= "00000000000000000000000000000000000";
        elsif (temp_wait_3='1' and not temp_interp_done='1')then
           temp_coef_accum <= temp_coef_accum + (coef(32)&coef(32)&coef);--sign smear
        end if;
      end if;

    end if;      -- not reset
---- -7  end if;        
  END PROCESS;

sub_cycle<=temp_sub_cycle;
interp_done <=temp_interp_done;
cycle<=temp_cycle;
coef_accum<=temp_coef_accum;
wait_3<=temp_wait_3;

end Behavioral;

