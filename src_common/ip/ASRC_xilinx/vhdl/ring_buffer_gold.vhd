------------------------------------------------------------------------------- 
-- Copyright (c) 2006 Xilinx, Inc. 
-- All Rights Reserved 
--------------------------------------------------------------------------------
--   ____  ____ 
--  /   /\/   / 
-- /___/  \  /   Vendor: Xilinx 
-- \   \   \/    Author: Lakshmi Narayanan, Xilinx, Inc.
--  \   \        Filename: $RCSfile: ring_buffer_gold.vhd,v $
--  /   /        Date Last Modified:  $Date: 2010/12/24 03:35:54 $
-- /___/   /\    Date Created: July 6, 2006
-- \   \  /  \ 
--  \___\/\___\ 
-- 
--
-- Revision History: 
--  $Log: ring_buffer_gold.vhd,v $
--  Revision 1.2  2010/12/24 03:35:54  jsu01
--  remove tabs
--
--  Revision 1.1  2010/08/02 02:43:59  jsu01
--  asrc_s6 intial version
--
--  Revision 1.0  2010-06-29 14:21:05-06  reedt
--  Removed  clkb port form buffer momory for S6/V6 conversion.
--
--  Revision 1.1  2006-09-26 12:57:36-06  reedt
--  Initital Release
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
library IEEE;
library UNISIM;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use UNISIM.VComponents.all;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity ring_buffer_gold is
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
           fifo_level : out  STD_LOGIC_VECTOR (12 downto 0));
end ring_buffer_gold;

architecture ring_buffer_gold_arch of ring_buffer_gold is

  signal                   clkin_1:std_logic;       -- clkin delayed by  mclk
  signal                   clkin_2:std_logic;       -- to syncrhonize it into clock domain
  signal                   clkin_3:std_logic;       -- _3,4 registers for rising edge detect
  signal                   clkin_4:std_logic;
  signal                   clkin_5:std_logic;
  signal                   clkin_6:std_logic;
  signal                          fetch_sample_1:std_logic; -- fetch_sample delayed 
  signal                   write_ptr:std_logic_vector(8 downto 0);     -- address counter
  signal                   start_ptr:std_logic_vector(8 downto 0);     -- start pointer
  signal                   start_ptr_subsamp:std_logic_vector(12 downto 0); -- fractional start_ptr  9.4
  signal                   write_ptr_subsamp:std_logic_vector(12 downto 0); -- fractional write_ptr  9.4
  signal                            write_en:std_logic;    -- write enable to memory
  signal                         read_addr:std_logic_vector(8 downto 0);        -- read address to memory
  signal                   fract_period_count:std_logic_vector(9 downto 0); -- counter to measure 1/16 input per.
  signal                   delta_in_count:std_logic_vector(3 downto 0);-- counts 1/16 periods. Fractional pos
  
  signal                   clkin_rising:std_logic;  -- rising edge detect on clkin
  signal                   write_data:std_logic_vector(47 downto 0);    -- sdelected data to be written to buffer
  signal                   read_data:std_logic_vector(47 downto 0);     -- read data from buffer memory
  signal                   pointer_diff:std_logic_vector(12 downto 0);  -- diff between write ptr & start ptr 9.4
  signal                   incr_delta_in:std_logic; -- term cnt for fract_period_count
  signal                   delta_in_sat:std_logic;  -- saturate flag for delta_in_count
  signal                   module_reset:std_logic;  -- combined reset for this module

  component buffer_mem_gold
  PORT(
  addra : IN std_logic_vector(8 downto 0);
  addrb : IN std_logic_vector(8 downto 0);
  clka  : IN std_logic;
  dina  : IN std_logic_vector(47 downto 0);
  doutb : OUT std_logic_vector(47 downto 0);
  wea   : IN std_logic
      );
  end component buffer_mem_gold;
  
begin

--  instantiate buffer memory 
   buffer_mem_gold_inst: buffer_mem_gold
    port map(
    addra => write_ptr,     -- 9 bits
    addrb => read_addr,     -- 9 bits
    clka  => mclk,
    dina  => write_data,    -- 48 bits
    doutb => read_data,    -- 48 bits
    wea   => write_en);

  module_reset <= reset or buffer_reset;
  clkin_rising <= (clkin_1 and clkin_2 and not clkin_5 and not clkin_6
                        and (clkin_3 xor clkin_4));
  write_data <= input_sample;
  pointer_diff <= write_ptr_subsamp- start_ptr_subsamp;
  isample_b <= read_data(47 downto 24);
  isample_a <= read_data(23 downto 0);
  start_ptr_subsamp <=  (start_ptr & delta_in_ctr_i);
  write_ptr_subsamp <=  (write_ptr & delta_in_count);
  incr_delta_in <='1' when (fract_period_count = in_period_div16) else '0';
  delta_in_sat <= delta_in_count(0) and delta_in_count(1) and delta_in_count(2) and delta_in_count(3);
  
  PROCESS(mclk, module_reset)
  begin 
    if ( module_reset='1') then
      write_ptr <= "000010000";  
      start_ptr <= "000000000";
      clkin_1   <= '0';
      clkin_2   <= '0';
      clkin_3   <= '0';
      clkin_4   <= '0';
      clkin_5   <= '0';
      clkin_6   <= '0';
      write_en  <= '0';   
    elsif(mclk'event and mclk='1') then
      --****************** synchronizing delay registers *****************
      clkin_1 <= clkin;
      clkin_2 <= clkin_1;
      clkin_3 <= clkin_2;
      clkin_4 <= clkin_3;
      clkin_5 <= clkin_4;
      clkin_6 <= clkin_5;
      --*************************** memory write *************************
      write_en <= clkin_rising ;
      -- write pointer
      if (write_en='1') then
        write_ptr <= write_ptr + 1; 
        end if;
      -- ******************** read controller ******************************
      if (go_fir='1') then
        read_addr <= start_ptr;
      end if; 
      if (not reg_ratio_valid ='1') then            
        start_ptr <= write_ptr - fifo_set_point ;  -- added for fast lock     
      else if (move_start_ptr ='1') then
        start_ptr <= start_ptr + start_ptr_step;
        end if;
        end if;
       
      if (fetch_sample ='1') then
        read_addr <=  read_addr - 1;
        end if;
      fetch_sample_1 <= fetch_sample;
      data_valid <= fetch_sample_1; 
      --********************** fifo_level logic ****************************
      fifo_level <= pointer_diff; 

      -- ********************* fractional input period count ***************
      if  (write_en='1' or incr_delta_in='1')  then
        fract_period_count <= "0000000000";
      else
        fract_period_count <= fract_period_count+1;
      end if; 
      if (write_en ='1') then
        delta_in_count <= "0000";
      else if ( incr_delta_in='1' and not delta_in_sat ='1')then
        delta_in_count <= delta_in_count + 1;
      end if;
      end if;
    end if;
 
  
     
END PROCESS;



end architecture ring_buffer_gold_arch;

