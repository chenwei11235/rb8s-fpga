--------------------------------------------------------------------------------
-- Copyright (c) 2006 Xilinx, Inc. 
-- All Rights Reserved 
--------------------------------------------------------------------------------
--   ____  ____ 
--  /   /\/   / 
-- /___/  \  /   Vendor: Xilinx 
-- \   \   \/    Author: Lakshmi Narayanan, Xilinx, Inc.
--  \   \        Filename: $RCSfile: ratio_filt.vhd,v $
--  /   /        Date Last Modified:  $Date: 2010/12/24 03:35:53 $
-- /___/   /\    Date Created: July 7, 2006 
-- \   \  /  \ 
--  \___\/\___\ 
-- 
--
-- Revision History: 
-- $Log: ratio_filt.vhd,v $
-- Revision 1.2  2010/12/24 03:35:53  jsu01
-- remove tabs
--
-- Revision 1.1  2010/08/02 02:43:59  jsu01
-- asrc_s6 intial version
--
-- Revision 1.2  2006-09-26 12:49:06-06  reedt
-- Initial release
--
--
--
-- This module  performs an averaging filter on the calculated ratio.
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
use UNISIM.VComponents.all;
use IEEE.STD_LOGIC_UNSIGNED.ALL;


entity ratio_filt is
    Port ( mclk : in  STD_LOGIC;
           reset : in  STD_LOGIC;
           ptr_reset : in  STD_LOGIC;
           locked : in  STD_LOGIC;
           calc_ratio : in  STD_LOGIC_VECTOR (25 downto 0);
           take_calc_ratio : in  STD_LOGIC;
           term_cnt_in : in  STD_LOGIC;
           calc_ratio_filt : out  STD_LOGIC_VECTOR (25 downto 0);
           tk_c_ratio_filt : out  STD_LOGIC);
end ratio_filt;

architecture ratio_filt_arch of ratio_filt is
component moving_ave_26
PORT(

    clk   :IN std_logic;
    reset  :IN std_logic; 
    ptr_reset :IN std_logic;
    data_in :IN std_logic_vector(25 downto 0);
    data_en : IN std_logic;
    ave_out:OUT std_logic_vector(25 downto 0);
    ave_valid:OUT std_logic
  );
end component moving_ave_26; 
signal                  new_ratio_pending:std_logic;                 -- the next ratio calculation is new
signal                  take_new_ratio:std_logic;                              -- signals a new calculated ratio
signal                  ave_reset:std_logic;                                   -- resets the average to current input
  
begin

-- determine the timing of a new ratio calculation
PROCESS(mclk,reset)
begin
    if (reset='1') then
      new_ratio_pending <= '0';
      take_new_ratio  <= '0';
      ave_reset <= '0';
    elsif(mclk'event and mclk='1') then
       take_new_ratio <= new_ratio_pending and take_calc_ratio;      
      if (term_cnt_in='1')then
        new_ratio_pending <= '1';
      else if (take_new_ratio='1')then
        new_ratio_pending <= '0';  
        end if;
        end if;
      ave_reset <= ptr_reset or (take_calc_ratio and not locked);
    end if; 
END PROCESS;
  
  
 
  
-- ratio filter
moving_ave_26_inst :moving_ave_26
port map(

    clk             =>mclk,
    reset           =>reset,
    ptr_reset       =>ave_reset,
    data_in         =>calc_ratio,
    data_en         =>take_new_ratio,
    ave_out         =>calc_ratio_filt,
    ave_valid       =>tk_c_ratio_filt   
  );

end ratio_filt_arch;

