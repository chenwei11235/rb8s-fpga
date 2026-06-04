------------------------------------------------------------------------------- 
-- Copyright (c) 2006 Xilinx, Inc. 
-- All Rights Reserved 
-------------------------------------------------------------------------------- 
--   ____  ____ 
--  /   /\/   / 
-- /___/  \  /   Vendor: Xilinx 
-- \   \   \/    Author: Reed Tidwell, Advanced Product Division, Xilinx, Inc.
--  \   \        Filename: $RCSfile: ratio_calc.vhd,v $
--  /   /        Date Last Modified:  $Date: 2010/12/24 03:35:53 $
-- /___/   /\    Date Created: Aug 26, 2006 
-- \   \  /  \ 
--  \___\/\___\ 
-- 
--
-- Revision History: 
-- $Log: ratio_calc.vhd,v $
-- Revision 1.2  2010/12/24 03:35:53  jsu01
-- remove tabs
--
-- Revision 1.1  2010/08/02 02:43:59  jsu01
-- asrc_s6 intial version
--
-- Revision 1.2  2007-01-30 14:42:35-07  reedt
-- Initial Release for Spartan-3E
--
--
-- This module performs the ratio caclulation  for sample rate conversion
-- including  rate regulation. 
-- The shareed_divider in the timing_control module is used to perform the 
-- ratio division. 
-- The main output is a  output/input conversion ratio to be  used by the 
-- Re-Sampler.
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

entity ratio_calc is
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
end entity ratio_calc;

architecture ratio_calc_arch of ratio_calc is
          constant  LOCK_THRESH   :integer := 32;
          constant  UNLOCK_THRESH :integer := 96;
          constant  LOCK_DEADZONE :integer := 2;
          constant  VARI_DEADZONE :integer := 0;
          constant  LOCK_GAIN_LOG :integer := 0;        -- default = -1 , max = 4
          constant  VARI_GAIN_LOG :integer := 0;        -- default = 0 , max = 4
          constant  LOCK_SLEW     :integer := 1;
          constant  LOCK_SLEW_DIVIDER :integer := 0;
          signal    term_cnt_out :std_logic;                       -- flag: output_count = max_count
          signal    clkout_1 :std_logic;                           -- sampled and delayed version of I/O clocks 
          signal    clkout_2 :std_logic;
          signal    clkout_3 :std_logic; 
          signal    clkout_4 :std_logic; 
          signal    clkout_5 :std_logic; 
          signal    clkout_6 :std_logic; 
          signal    clkin_1 :std_logic;
          signal    clkin_2 :std_logic;
          signal    clkin_3 :std_logic;
          signal    clkin_4 :std_logic;
          signal    clkin_5 :std_logic;
          signal    clkin_6 :std_logic;
          signal    clkout_rising :std_logic;                      -- denotes a rising edge of clkout
          signal    clkin_rising :std_logic;                       -- denotes a rising edge of clkin
          signal    input_count :std_logic_vector(13 downto 0);
          signal    output_count :std_logic_vector(13 downto 0);
          signal    in_period :std_logic_vector(24 downto 0);      -- period of input clock 
          signal    out_period :std_logic_vector(24 downto 0);     -- period of output clock
          signal    calc_ratio_reg :std_logic_vector(25 downto 0); -- signalistered calc_ratio 4.22
  
          signal    sum_lock :std_logic_vector(25 downto 0);       -- intermedeiate sum of calc_ratio and err
          signal    sum_vari :std_logic_vector(25 downto 0);         -- intermediate sum in varispeed mode
          signal    err_below_thresh :std_logic; -- syncronous SR FF  detects error
          signal    ebt_1:std_logic;  -- error_below_thresh delayed  1 term cnt
          signal    ebt_2:std_logic;  -- error_below_thresh delayed  2 term cnt
          signal    ebt_3:std_logic;  -- error_below_thresh delayed  3 term cnt
          signal    ebt_4:std_logic;  -- error_below_thresh delayed  4 term cnt
          signal    ebt_5:std_logic;  -- error_below_thresh delayed  5 term cnt
          signal    ebt_6:std_logic;  -- error_below_thresh delayed  6 term cnt
          signal    ebt_7:std_logic;  -- error_below_thresh delayed  7 term cnt
          signal    ebt_8:std_logic;  -- error_below_thresh delayed  8 term cnt

          signal    locked_ratio :std_logic_vector(25 downto 0);   -- error term per locked mode
          signal    error_term :std_logic_vector(12 downto 0);     -- combinatorial  9.4
          signal    error_sign:std_logic;                                    -- combinatorial
          signal    error_sign_reg:std_logic;                                -- error_sign_signal
          signal    error_mag_reg :std_logic_vector(12 downto 0);  -- error magnitude reg   9.4
          signal    error_mag_vari :std_logic_vector(23 downto 0); -- registered after_deadzone_subtr
          signal    error_mag_lock :std_logic_vector(16 downto 0); -- combinatorial after deadzone subtr
          signal    slew_ltd_err :std_logic_vector(3 downto 0);   -- error_mag_lock  slew limited 
          signal    first_in_cnt:std_logic;                                  -- first in_cnt has been taken
          signal    in_cnt_valid:std_logic;                                  -- flag: in_cnt is valid
          signal      in_out_cnt_valid:std_logic;                              -- input and output counts are valid
          signal    vari_gain :std_logic_vector(3 downto 0);       -- gain factor per error magnitude
          signal    vari_gain_sat :std_logic_vector(3 downto 0);   -- gain factor saturated to max 
          signal    move_start_ptr_1:std_logic;                              -- register delays                    
          signal    move_start_ptr_2:std_logic;
          signal    move_start_ptr_3:std_logic;
          signal    move_start_ptr_4:std_logic;
          signal    buffer_reset_1:std_logic;
          signal    buffer_reset_2:std_logic;
          signal    buffer_reset_3:std_logic;
          signal    module_reset:std_logic;                                  -- reset for this module
          signal    samp_counter :std_logic_vector(9 downto 0);
          signal    change_ratio:std_logic;
          signal    mclk_counter :std_logic_vector(5 downto 0);
          signal    mclk_en:std_logic;
          signal    incr_lock_ratio:std_logic;
          signal    decr_lock_ratio:std_logic;
             
             signal    temp_start_ptr_step:std_logic;
             signal    temp_reg_ratio:std_logic_vector(25 downto 0);
             signal    temp_term_cnt_in:std_logic;
             signal    temp_locked:std_logic;
             signal    temp_buffer_reset:std_logic;
             signal    sum_vari_add:std_logic_vector(25 downto 0);
          signal    sum_vari_sub:std_logic_vector(25 downto 0);
             signal    temp_vari_gain:std_logic_vector(3 downto 0);
             signal    temp_error_vari:bit_vector(23 downto 0);
             signal    temp_error_lock:bit_vector(16 downto 0);
             signal    temp_in_period_sync : std_logic_vector (24 downto 0); 
begin

vari_gain <=  ('0'&(error_mag_reg(12) or error_mag_reg(11) or error_mag_reg(10) or error_mag_reg(9) or error_mag_reg(8)or error_mag_reg(7)or error_mag_reg(6)or error_mag_reg(5))&(error_mag_reg(12) or error_mag_reg(11) or error_mag_reg(10) or error_mag_reg(9) or error_mag_reg(8)or error_mag_reg(7)or error_mag_reg(6)or error_mag_reg(5)or error_mag_reg(4))&(error_mag_reg(12) or error_mag_reg(11) or error_mag_reg(10) or error_mag_reg(9) or error_mag_reg(8)or error_mag_reg(7)or error_mag_reg(6)or error_mag_reg(5)or error_mag_reg(4) or error_mag_reg(3)));
module_reset <= reset;

PROCESS(mclk,module_reset)
    variable    temp_count1:std_logic;
    variable    temp_count2:std_logic;
    variable    temp_inperiod_div16:std_logic_vector(9 downto 0);
BEGIN
    if (module_reset='1') then 
       calc_ratio_reg   <= "00000000000000000000000000";
       output_count     <= "00000000000000";
       input_count      <= "00000000000000";
       in_period        <= "0000000000000000000000000";
       out_period       <= "0000000000000000000000000";
       in_cnt_valid     <= '0';
       in_out_cnt_valid <= '0';
       reg_ratio_valid  <= '0';
    elsif(mclk'event and mclk ='1') then --not reset
       if (start_ptr_step /= "0000") then
        temp_start_ptr_step <='1';
        else temp_start_ptr_step <='0';
        end if;
      move_start_ptr_1 <= move_start_ptr and temp_start_ptr_step;  -- delay move_start_ptr 
      move_start_ptr_2 <= move_start_ptr_1;  -- so that the fifo_level change     
      move_start_ptr_3 <= move_start_ptr_2;  -- can ripple through       
      move_start_ptr_4 <= move_start_ptr_3;         
            
      clkout_1 <= clkout;
      clkout_2 <= clkout_1;     -- sample output clock in mclk domain
      clkout_3 <= clkout_2;
      clkout_4 <= clkout_3;
      clkout_5 <= clkout_4;
      clkout_6 <= clkout_5;
      clkout_rising <= (clkout_1 and clkout_2 and  (not clkout_5 and  not clkout_6)
                       and (clkout_3 xor clkout_4)); -- rising edge detect
      clkin_1  <= clkin;
      clkin_2  <= clkin_1;      -- sample intput clock in mclk domain
      clkin_3  <= clkin_2;
      clkin_4  <= clkin_3;
      clkin_5  <= clkin_4;
      clkin_6  <= clkin_5;
      clkin_rising <= clkin_1 and clkin_2 and  not clkin_5 and not clkin_6 
                      and (clkin_3 xor clkin_4);
                      
      error_sign_reg <= error_sign;   
      if(error_sign ='1') then      
      error_mag_reg <= (('0' & not error_term(11 downto 0))+1);
        else error_mag_reg <= (error_mag_reg(12)&error_term(11 downto 0));
        end if;

        if(input_count = max_count) then temp_count1 :='1';
        else temp_count1:='0';
        end if;
      temp_term_cnt_in <=  temp_count1 and clkin_rising;
        if(output_count = max_count) then temp_count2 :='1';
        else temp_count2:='0';
        end if;
      term_cnt_out <= temp_count2 and clkout_rising;

-- load in ratio_calc
      if (take_calc_ratio='1')then
        calc_ratio_reg <= calc_ratio;
      end if;
      -- Input clock count
      if (temp_term_cnt_in='1') then
        input_count <= "00000000000000";
        in_period <= "0000000000000000000000001";
        temp_in_period_sync <= in_period;
        in_cnt_valid <= '1';
      else
        if (mclk_en ='1')then
          in_period <= in_period + '1';
          end if;
        if (clkin_rising='1')then
          input_count <= input_count +1; 
        end if;
        end if;
        
        
        
        --in_period_div16 is the input clock period divided by 16. 
        -- shift right 10 for max_count, 4 for divide by 16. 
        -- - 1 to account for the reset cycle  of the fractional period counter
        -- note:  max in_period count is only 24 bits for this functionality
      temp_inperiod_div16 := temp_in_period_sync (23 downto 14);
      in_period_div16 <= temp_inperiod_div16 - "0000000001"; 

      -- Output clock count
      if (term_cnt_out='1') then 
        output_count <= "00000000000000";
        out_period  <= "0000000000000000000000001";
        out_period_sync <=  out_period;
        if (in_cnt_valid='1') then 
          in_out_cnt_valid <= '1';
          reg_ratio_valid <= in_out_cnt_valid;           -- allow for additional latency
          end if;
      else if (mclk_en ='1')then
          out_period <= out_period +'1';
        end if;       
          if (clkout_rising='1') then
          output_count <= output_count +'1';
        end if;
      end if;

      -- determine if locked ratio should be bumped up or down
      if (slew_ltd_err /= "0000" and               
        temp_reg_ratio < sum_lock and error_sign_reg = '1')  then

        incr_lock_ratio <= '1';
      else 
        incr_lock_ratio <= '0';
      end if;

      if (slew_ltd_err /= "0000" and               
        temp_reg_ratio > sum_lock and error_sign_reg = '0')  then

        decr_lock_ratio <= '1';
      else 
        decr_lock_ratio <= '0';
      end if;

      -- calculate error magnitude for vari-speed case (registered)
      error_mag_vari<=To_Stdlogicvector(temp_error_vari);
      -- calculate slew limited error for locked mode (registered)              
      if (error_mag_lock > LOCK_SLEW) then
        slew_ltd_err <= CONV_STD_LOGIC_VECTOR(LOCK_SLEW,4);
      else
        slew_ltd_err <= error_mag_lock(3 downto 0);
      end if;

    end if;
    
end PROCESS; -- always
in_period_sync <= temp_in_period_sync;

-- ***************** Gain and BW Control ****************************
error_term <= fifo_level - (fifo_set_point&"0000");
error_sign <= error_term(12);
temp_vari_gain <= (vari_gain + VARI_GAIN_LOG);
temp_error_vari <= (To_bitvector( "00000000000" & error_mag_reg)) 
sll CONV_INTEGER(temp_vari_gain) when (error_mag_reg > VARI_DEADZONE ) else "000000000000000000000000";                                                 
temp_error_lock <= (To_bitvector("0000" & (error_mag_reg - LOCK_DEADZONE))) sll LOCK_GAIN_LOG when (error_mag_reg > LOCK_DEADZONE ) else "00000000000000000";
error_mag_lock <=To_Stdlogicvector(temp_error_lock);
                                                                           
sum_vari_add <=calc_ratio_reg + error_mag_vari;
sum_vari_sub <=calc_ratio_reg - error_mag_vari;
sum_vari <= sum_vari_add when error_sign_reg ='1' else sum_vari_sub;
  
PROCESS(error_mag_lock,sum_lock,temp_reg_ratio,change_ratio,slew_ltd_err)
BEGIN 
    if (incr_lock_ratio = '1' and change_ratio ='1')then
      locked_ratio <= temp_reg_ratio  + slew_ltd_err;                 
    else if (decr_lock_ratio = '1' and change_ratio='1')then
      locked_ratio <= temp_reg_ratio - slew_ltd_err;                     
    else
       locked_ratio <= temp_reg_ratio;   
    end if;
     end if;
END PROCESS;

PROCESS(mclk,module_reset)
BEGIN
    if (module_reset='1')then 
      temp_locked <= '0';
      err_below_thresh <= '1';
      temp_reg_ratio <=    "00010000000000000000000000" ;       -- ratio = 1
      samp_counter <= "0000000000";
      mclk_counter <= "000000";
    elsif(mclk'event and mclk ='1') then 
      if (mclk_counter = mclk_divider)then
        mclk_counter <= "000000";
        mclk_en <='1';
      else 
        mclk_counter <= mclk_counter + '1';
        mclk_en <= '0';
      end if;
    
    if (clkout_rising='1') then
        if (samp_counter = LOCK_SLEW_DIVIDER ) then
          samp_counter <= "0000000000";
          change_ratio <= '1';
        else
           samp_counter <= samp_counter + '1';
           change_ratio <= '0';
        end if;
     end if;
      
      if (term_cnt_out='1') then
        err_below_thresh <= '0';
        ebt_1 <= err_below_thresh;
        ebt_2 <= ebt_1;
        ebt_3 <= ebt_2;
        ebt_4 <= ebt_3;
        ebt_5 <= ebt_4;
        ebt_6 <= ebt_5;
        ebt_7 <= ebt_6;
        ebt_8 <= ebt_7;
        if (ebt_1='1' and ebt_2 ='1' and ebt_3='1' and ebt_4='1' and
            ebt_5='1' and ebt_6 ='1' and ebt_7='1' and ebt_8='1') then
          temp_locked <= '1';
        end if;
      else
        if (error_mag_reg < LOCK_THRESH)then
          err_below_thresh <= '1';
        end if;
        if (move_start_ptr_4 ='1' and (error_mag_reg > UNLOCK_THRESH))then
          temp_locked <= '0';        
        end if;
      end if;
      
        if( error_sign_reg ='1')then
      sum_lock <= calc_ratio_reg + error_mag_lock;
        else sum_lock <= calc_ratio_reg - error_mag_lock;
      end if;       
      if (move_start_ptr_4='1')then 
             if(temp_locked ='1')then
           temp_reg_ratio <= locked_ratio;
           else           
              temp_reg_ratio <= sum_vari;
              end if;
        end if;
-- calculate buffer error recovery terms 
      if (error_mag_reg(12 downto 4) > fifo_set_point)then
         fifo_overflow <= '1';
      else 
        fifo_overflow <='0';
        end if;
-- if error too great, reset buffer  
      if (reset='1' or buffer_reset_3='1')then
        temp_buffer_reset <= '0' ;
      else if (error_mag_reg(12)='1' or error_mag_reg(11)='1' )then
        temp_buffer_reset <= '1';
        end if;
        end if;
        
      buffer_reset_1 <= temp_buffer_reset;    -- pulse the buffer_reset
      buffer_reset_2 <= buffer_reset_1;  --
      buffer_reset_3 <= buffer_reset_2;

end if;                                        
END PROCESS;

reg_ratio<= temp_reg_ratio;
term_cnt_in<=temp_term_cnt_in;
locked <=temp_locked;
buffer_reset <=temp_buffer_reset;
end ratio_calc_arch;

