-------------------------------------------------------------------------------- 
-- Copyright (c) 2010 Xilinx, Inc. 
-- All Rights Reserved 
-------------------------------------------------------------------------------- 
--   ____  ____ 
--  /   /\/   / 
-- /___/  \  /   Vendor: Xilinx 
-- \   \   \/    Author: Reed P. Tidwell
--  \   \        Filename: $RCSfile: mult_one_third_dual.vhd,v $
--  /   /        Date Last Modified:  $Date: 2010/12/24 03:35:53 $
-- /___/   /\    Date Created: June 29, 2010
-- \   \  /  \ 
--  \___\/\___\ 
-- 
--
-- Revision History: 
-- $Log: mult_one_third_dual.vhd,v $
-- Revision 1.2  2010/12/24 03:35:53  jsu01
-- remove tabs
--
-- Revision 1.1  2010/08/02 02:43:59  jsu01
-- asrc_s6 intial version
--
-- Revision 1.0  2010-06-29 15:22:13-06  reedt
-- Initial checkin.  Working in HW.
--
-------------------------------------------------------------------------------- 
--
-- LIMITED WARRANTY AND DISCLAMER. These designs are provided to you "as is" or 
-- as a template to make your own working designs exclusively with Xilinx
-- products. Xilinx and its licensors make and you receive no warranties or 
-- conditions, express, implied, statutory or otherwise, and Xilinx specifically
-- disclaims any implied warranties of merchantability, non-infringement, or 
-- fitness for a particular purpose. Xilinx does not warrant that the functions
-- contained in these designs will meet your requirements, or that the operation
-- of these designs will be uninterrupted or error free, or that defects in the 
-- Designs will be corrected. Furthermore, Xilinx does not warrant or make any 
-- representations regarding use or the results of the use of the designs in 
-- terms of correctness, accuracy, reliability, or otherwise. The designs are 
-- not covered by any other agreement that you may have with Xilinx. 
--
-- LIMITATION OF LIABILITY. In no event will Xilinx or its licensors be liable 
-- for any damages, including without limitation direct, indirect, incidental, 
-- special, reliance or consequential damages arising from the use or operation 
-- of the designs or accompanying documentation, however caused and on any 
-- theory of liability. This limitation will apply even if Xilinx has been 
-- advised of the possibility of such damage. This limitation shall apply 
-- not-withstanding the failure of the essential purpose of any limited 
-- remedies herein.
-------------------------------------------------------------------------------- 
--
--Module Description:
--
--This module performs a constant coefficient multiply of a 24 bit signed number. 
--it is specifically targeted at the ASRC design as part of the filter coefficient 
--interpolation.
--
--The constant multiplier is 555555hex,  which is equivalent to a divide by 3 for 
--the purposes of the filter interepolater. This module is used to obtain the h0/3 and 
--h3/3 factors used in coefficient interpolation.
--
--It is implemented by doing 6 successive 
--operations over 6 states.  In each state, the multiplicand is multiplied by 5 and added
--to the accumulator.  The multiplicand is also left shifted by 4 each state in preparation
--for the next. The full multiplication cycle takes 7 clocks, so two can be done in
--the 16-state coefficient interpolation cycle.
--
--Control signals for muxes and the accumulator are inputs to the module and
--are designed to be driven bythe main state machine in the coefficient interpolater.
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;


entity mult_one_third_dual is
  port( 
    clk        : in  std_logic;                  
    input_sel  : in  std_logic;                  
    mult_sel   : in  std_logic;                  
    clear_accum: in  std_logic;                  
    input0     : in  std_logic_vector(23 downto 0);    
    input1     : in  std_logic_vector(23 downto 0);    
                   
    p_out      : out std_logic_vector(46 downto 0)    
  );
end mult_one_third_dual;

architecture  mult_one_third_dual_arch of mult_one_third_dual is
  signal    cur_multiplicand: std_logic_vector(46 downto 0);           
  signal    accum           : std_logic_vector(46 downto 0);           
begin  
  p_out <= accum;
  
  process (clk) begin
    if (clk'event and clk = '1') then
      if (clear_accum = '1') then
        accum <= (others => '0'); 
      else
        accum <= accum + cur_multiplicand + (cur_multiplicand(44 downto 0)&"00"); -- * 5
      end if;
    end if;
  end process;
     
  process (clk) begin
    if (clk'event and clk = '1') then
       if (mult_sel = '1')   then
         if input_sel = '1' then 
           cur_multiplicand <= (46 downto 24 => input1(23)) & input1; 
         else
           cur_multiplicand <= (46 downto 24 => input0(23)) & input0;
         end if;
       else
         cur_multiplicand <= cur_multiplicand(42 downto 0) & "0000"; -- << 4 
       end if;    
    end if;
  end process;
end architecture  mult_one_third_dual_arch;



