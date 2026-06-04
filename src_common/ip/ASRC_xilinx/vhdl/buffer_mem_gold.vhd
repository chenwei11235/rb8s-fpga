-------------------------------------------------------------------------------- 
-- Copyright (c) 2010 Xilinx, Inc. 
-- All Rights Reserved 
-------------------------------------------------------------------------------- 
--   ____  ____ 
--  /   /\/   / 
-- /___/  \  /   Vendor: Xilinx 
-- \   \   \/    Author: Reed P. Tidwell
--  \   \        Filename: $RCSfile: buffer_mem_gold.vhd,v $
--  /   /        Date Last Modified:  $Date: 2010/12/24 03:35:52 $
-- /___/   /\    Date Created: June 24, 2010
-- \   \  /  \ 
--  \___\/\___\ 
-- 
--
-- Revision History: 
-- $Log: buffer_mem_gold.vhd,v $
-- Revision 1.2  2010/12/24 03:35:52  jsu01
-- remove tabs
--
-- Revision 1.1  2010/08/02 02:43:59  jsu01
-- asrc_s6 intial version
--
-- Revision 1.0  2010-06-24 16:50:05-06  reedt
-- Created HDL version for S6/V6.  Working in HW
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
-- Module Description:
-- This module infers the buffer memory that is used to store input samples for the 
-- FIR operation of the ASRC. It is a 512 X 48 Dual-port RAM.
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;


entity buffer_mem_gold  is
  port( 
   addra : in  std_logic_vector(8 downto 0);   
   addrb : in  std_logic_vector(8 downto 0);   
   clka  : in  std_logic;        
   dina  : in  std_logic_vector(47 downto 0);  
   doutb : out std_logic_vector(47 downto 0);  
   wea   : in  std_logic          
);
end buffer_mem_gold;

architecture buffer_mem_gold_arch of buffer_mem_gold is
    type ram_type is array (511 downto 0) of std_logic_vector (47 downto 0);
    signal RAM : ram_type;
begin
    process (clka)
    begin
        if (clka'event and clka = '1') then
            if (wea = '1') then
                RAM(conv_integer(addra)) <= dina;
            end if;
            doutb <= RAM(conv_integer(addrb));
        end if;
    end process;


end  buffer_mem_gold_arch;
  



