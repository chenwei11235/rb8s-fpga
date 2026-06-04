------------------------------------------------------------------------------- 
-- Copyright (c) 2006 Xilinx, Inc. 
-- All Rights Reserved 
------------------------------------------------------------------------------- 
--   ____  ____ 
--  /   /\/   / 
-- /___/  \  /   Vendor: Xilinx 
-- \   \   \/    Author: Lakshmi Narayanan, Xilinx, Inc.
--  \   \        Filename: $RCSfile: moving_ave_26.vhd,v $
--  /   /        Date Last Modified:  $Date: 2010/12/24 03:35:53 $
-- /___/   /\    Date Created: July 5, 2006 
-- \   \  /  \ 
--  \___\/\___\ 
-- 
--
-- Revision History: 
-- $Log: moving_ave_26.vhd,v $
-- Revision 1.2  2010/12/24 03:35:53  jsu01
-- remove tabs
--
-- Revision 1.1  2010/08/02 02:43:59  jsu01
-- asrc_s6 intial version
--
-- Revision 1.0  2010-06-29 12:41:27-06  reedt
-- Changed port names of shift register for S6/V6 conversion.
--
--
-- This module implements a moving average filter by adding new values as they
-- enter the module and subtracting values after a fixed delay. Input data,
-- data_in must be stable for at least one clock before data_en pulses 
-- (i.e a multi-cycle path) in order to meet timing.  This is easily doable if 
-- if data_en pulses a maximum of once per 2 clks. The ave_valid output is 
-- delayed  by 2 from the input to accomodate the multi-cycle timing.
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
----------------------------------------------------------------------------------
-- Company: 
-- Engineer: Lakshmi Narayanan
-- 
-- Create Date:    01:04:11 07/05/2006 
-- Design Name: 
-- Module Name:    moving_ave_26 - Behavioral 
-- Project Name: 
-- Target Devices: 
-- Tool versions: 
-- Description: 
--
-- Dependencies: 
--
-- Revision: 
-- Revision 0.01 - File Created
-- Additional Comments: 
--
----------------------------------------------------------------------------------
library IEEE;
library UNISIM;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use UNISIM.VComponents.all;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity moving_ave_26 is
    Port ( clk : in  STD_LOGIC;
           reset : in  STD_LOGIC;
           ptr_reset : in  STD_LOGIC;
           data_in : in  STD_LOGIC_VECTOR (25 downto 0);
           data_en : in  STD_LOGIC;
           ave_out : out  STD_LOGIC_VECTOR (25 downto 0);
           ave_valid : out  STD_LOGIC);
end moving_ave_26;

architecture moving_ave_26_arch of moving_ave_26 is

signal                  ptr_reset_1:std_logic;    -- ptr_reset synchronized to clk
signal                  ptr_reset_2:std_logic; 
signal                  data_in_reg:STD_LOGIC_VECTOR(25 downto 0);   
signal                  moving_sum:std_logic_VECTOR(29 downto 0); -- accumulator of  data in values
signal                  data_del:std_logic_vector(25 downto 0);   -- data delayed through shift register
signal                  data_en_1:std_logic;  -- data_en delayed
signal                  data_en_2:std_logic;
signal                  shift_d:std_logic_vector(26 downto 0);   -- data into shift register  
signal                  shift_q:std_logic_vector(26 downto 0);   -- data out of shift register
signal                  shift_en:std_logic;   -- shift register enable
signal                  preload_out:std_logic;-- preload signal delayed through shift reg
signal                  preload:std_logic;    -- synchronous SR forces a preload 

component shift_reg_27x16
PORT(
    CLK :IN std_logic;
    D:IN std_logic_vector(26 downto 0);
    Q:OUT std_logic_vector(26 downto 0);
    CE:IN std_logic
    );
end component shift_reg_27x16;

begin

   
shift_d <=  (preload & data_in_reg);
shift_en <= '1' when preload='1' else data_en_1;
preload_out <= shift_q(26);
data_del <= shift_q(25 downto 0);
ave_out <= moving_sum(29 downto 4);
  
-- synchronize and delay control registers  
PROCESS(clk,reset)
BEGIN
    if (reset='1') then
      preload <= '0';
    elsif(clk'event and clk='1') then
      if (ptr_reset_2='1')then
        preload <= '1';
      else if (preload_out='1') then
        preload <= '0';
      end if;
      end if;
    end if;
END PROCESS;
  
PROCESS(clk)
BEGIN
   if(clk'event and clk='1') then
      ptr_reset_1 <= ptr_reset;
      ptr_reset_2 <= ptr_reset_1;
      data_en_1 <= data_en;
      ave_valid <= data_en_1;
      if (not preload='1')then
        data_in_reg <= data_in;
    end if;
    end if;
END PROCESS;
  
-- shift register to delay data
  shift_reg_27x16_inst: shift_reg_27x16 
  port map(
    clk => clk,
    d   => shift_d,
    q   => shift_q,
    ce  => shift_en
    );


PROCESS(clk)
BEGIN
  if(clk'event and clk='1') then
    if (preload='1')then
        moving_sum <= data_in_reg & "0000";
    else
      if (data_en_1='1')then
      moving_sum <= moving_sum - data_del(25 downto 0) + data_in_reg;
      end if;
    end if;
  end if;
END PROCESS;
  
end architecture moving_ave_26_arch;

