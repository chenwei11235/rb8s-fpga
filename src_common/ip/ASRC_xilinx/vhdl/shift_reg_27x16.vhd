-------------------------------------------------------------------------------- 
-- Copyright (c) 2010 Xilinx, Inc. 
-- All Rights Reserved 
-------------------------------------------------------------------------------- 
--   ____  ____ 
--  /   /\/   / 
-- /___/  \  /   Vendor: Xilinx 
-- \   \   \/    Author: Reed P. Tidwell
--  \   \        Filename: $RCSfile: shift_reg_27x16.vhd,v $
--  /   /        Date Last Modified:  $Date: 2010/12/24 03:35:54 $
-- /___/   /\    Date Created: June 29, 2010
-- \   \  /  \ 
--  \___\/\___\ 
-- 
--
-- Revision History: 
-- $Log: shift_reg_27x16.vhd,v $
-- Revision 1.2  2010/12/24 03:35:54  jsu01
-- remove tabs
--
-- Revision 1.1  2010/08/02 02:44:00  jsu01
-- asrc_s6 intial version
--
-- Revision 1.0  2010-06-29 12:28:30-06  reedt
-- Initial Checkin.  Working in hardware.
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
--This module replaces infers a 27 wide x 16 deep shift register.
--------------------------------------------------------------------------------
 
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;


entity shift_reg_27x16 is
  port( 
    clk : in  std_logic;             
    d   : in  std_logic_vector (26 downto 0);    
    q   : out std_logic_vector (26 downto 0);    
    ce  : in  std_logic            
   );
end shift_reg_27x16;

architecture  shift_reg_27x16_arch  of shift_reg_27x16 is
    type shift_reg_type is array (15 downto 0) of std_logic_vector (26 downto 0);
    signal shift_reg : shift_reg_type;
begin    
    process (clk)
    begin
      if (clk'event and CLK = '1') then
        if (ce = '1') then
          for i in 0 to 14 loop
            shift_reg(i+1) <= shift_reg(i);
          end loop;
          shift_reg(0) <= d;
        end if;
      end if;
    end process;
    
    q <= shift_reg(15);
    
end shift_reg_27x16_arch;




