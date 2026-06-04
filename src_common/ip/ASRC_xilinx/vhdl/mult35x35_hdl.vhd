-------------------------------------------------------------------------------- 
-- Copyright (c) 2010 Xilinx, Inc. 
-- All Rights Reserved 
-------------------------------------------------------------------------------- 
--   ____  ____ 
--  /   /\/   / 
-- /___/  \  /   Vendor: Xilinx 
-- \   \   \/    Author: Reed P. Tidwell
--  \   \        Filename: $RCSfile: mult35x35_hdl.vhd,v $
--  /   /        Date Last Modified:  $Date: 2010/12/24 03:35:53 $
-- /___/   /\    Date Created: June 28, 2010
-- \   \  /  \ 
--  \___\/\___\ 
-- 
--
-- Revision History: 
-- $Log: mult35x35_hdl.vhd,v $
-- Revision 1.2  2010/12/24 03:35:53  jsu01
-- remove tabs
--
-- Revision 1.1  2010/08/02 02:43:59  jsu01
-- asrc_s6 intial version
--
-- Revision 1.1  2010-07-01 08:53:21-06  reedt
-- Works in HW.
--
-- Revision 1.0  2010-06-30 15:08:58-06  reedt
-- Initial checkin.  Matches in simulation.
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
--
-- This module replaces the mult35x35_sequential_pipe module in the asyncrhonous 
-- sample rate converter. It uses hdl to infer DSP elements.
-- This module performs a 35 x 35 multiply in with a latency of 7 states. New 
-- multiplicands can be registered in every 4 states.  
--
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_signed.all;
use ieee.numeric_std.all;

entity mult35x35_hdl is
  port( 
   clk       : in   std_logic;                
   rst       : in   std_logic;                
   rst_state : in   std_logic;                  -- rst_state resets the state counter
   a_in      : in   std_logic_vector(34 downto 0);  
   b_in      : in   std_logic_vector(34 downto 0);  
  
  prod_out   : out  std_logic_vector(69 downto 0) 
  );
end mult35x35_hdl;

architecture mult35x35_hdl_arch of mult35x35_hdl is
  signal   prod_out_temp :  std_logic_vector(69 downto 0) := (others => '0');   
  signal    a_in_reg     :  std_logic_vector(34 downto 0) := (others => '0');
  signal    b_in_reg     :  std_logic_vector(34 downto 0) := (others => '0');
  signal    cntr4        :  std_logic_vector(1 downto 0); 
  signal    counter_reset:  std_logic;               
                    
  -- DSP internal regs
  signal  dsp0_a_reg:  std_logic_vector(17 downto 0);  
  signal  dsp0_b_reg:  std_logic_vector(17 downto 0);  
  signal  dsp1_a_reg:  std_logic_vector(17 downto 0);  
  signal  dsp1_b_reg:  std_logic_vector(17 downto 0);  
  signal  dsp2_a_reg:  std_logic_vector(17 downto 0);  
  signal  dsp2_b_reg:  std_logic_vector(17 downto 0);  
  signal  dsp3_a_reg:  std_logic_vector(17 downto 0);  
  signal  dsp3_b_reg:  std_logic_vector(17 downto 0);  
  signal  dsp0_mult:  std_logic_vector(35 downto 0);  
  signal  dsp1_m_reg:  std_logic_vector(35 downto 0);  
  signal  dsp2_m_reg:  std_logic_vector(35 downto 0);  
  signal  dsp3_m_reg:  std_logic_vector(35 downto 0);  
  signal  dsp0_p_reg:  std_logic_vector(47 downto 0);  
  signal  dsp1_p_reg:  std_logic_vector(47 downto 0);  
  signal  dsp2_p_reg:  std_logic_vector(47 downto 0);  
  signal  dsp3_p_reg:  std_logic_vector(47 downto 0);  
  
  signal  a_ms:        std_logic_vector(17 downto 0); 
  signal  a_ls:        std_logic_vector(17 downto 0); 
  signal  b_ms:        std_logic_vector(17 downto 0); 
  signal  b_ls:        std_logic_vector(17 downto 0); 
  
  signal  dsp0_p_shift:  std_logic_vector(47 downto 0);  
  signal  dsp2_p_shift:  std_logic_vector(47 downto 0);  
  signal  dsp1_m_extend: std_logic_vector(47 downto 0);  
   
begin   
  prod_out <= prod_out_temp;
  counter_reset <= rst or rst_state;

  a_ms <= a_in_reg(34 downto 17);
  a_ls <= '0' & a_in_reg(16 downto 0);
  b_ms <= b_in_reg(34 downto 17);
  b_ls <= '0' & b_in_reg(16 downto 0);

  process (clk)
  begin
    if (clk'event and clk = '1') then
      if (counter_reset = '1') then
          cntr4 <= "11";
      else 
          cntr4 <= cntr4 + '1';
      end if;
    end if;
  end process;

  process (clk)
  begin
    if (clk'event and clk = '1') then
      if (rst = '1') then
         a_in_reg  <= (others => '0'); 
         b_in_reg  <= (others => '0');
         prod_out_temp  <= (others => '0');
      else 
        case cntr4 is
          when "00" =>  
       
          when "01" => 
            prod_out_temp <= '0' & dsp3_p_reg(34 downto 0) & dsp2_p_reg(16 downto 0)& dsp0_p_reg(16 downto 0);
       
          when "10" =>  
       
          when "11"=> 
            a_in_reg <= a_in; 
            b_in_reg <= b_in;
       
          when  others => 
        end case;
      end if;
    end if;
  end process;
   
  -- define DSP functionality
  
  dsp0_mult <= dsp0_a_reg * dsp0_b_reg;
  dsp0_p_shift  <= std_logic_vector(resize(signed(dsp0_p_reg(47downto 17)), 48));
  dsp2_p_shift  <= std_logic_vector(resize(signed(dsp2_p_reg(47downto 17)), 48));
  dsp1_m_extend <= std_logic_vector(resize(signed(dsp1_m_reg(34 downto 0)), 48));

  process (clk)
  begin
    if (clk'event and clk = '1') then

      -- DSP 0
      dsp0_a_reg <= a_ls;
      dsp0_b_reg <= b_ls;
      dsp0_p_reg <= --(47 downto 35 => dsp0_mult(34)) & dsp0_mult(34 downto 0) ;
                    std_logic_vector(resize(signed(dsp0_mult(34 downto 0)), dsp0_p_reg'length));
      -- DSP 1
      dsp1_a_reg <= a_in_reg(34 downto 17);
      dsp1_b_reg <= '0' & b_in_reg(16 downto 0);
      dsp1_m_reg <= dsp1_a_reg * dsp1_b_reg;
      dsp1_p_reg <=-- ((47 downto 35 => dsp1_m_reg(34)) & dsp1_m_reg(34 downto 0)) 
                     dsp1_m_extend
                  -- + ((47 downto 31 => dsp0_p_reg(47)) & dsp0_p_reg(47 downto 17));  -- >>> 17
                    + dsp0_p_shift; -- >>> 17

      -- DSP 2
      dsp2_a_reg <= a_ls;
      dsp2_b_reg <= b_ms;
      dsp2_m_reg <= dsp2_a_reg * dsp2_b_reg;
      dsp2_p_reg <= --((47 downto 35 => dsp2_m_reg(34)) & dsp2_m_reg(34 downto 0))
                    std_logic_vector(resize(signed(dsp2_m_reg), dsp2_p_reg'length))
                     + dsp1_p_reg;

      -- DSP 3
      dsp3_a_reg <= a_ms;
      dsp3_b_reg <= b_ms;
      dsp3_m_reg <= dsp3_a_reg * dsp3_b_reg;
      dsp3_p_reg <= --((47 downto 35 => dsp3_m_reg(34)) & dsp3_m_reg(34 downto 0)) 
                    std_logic_vector(resize(signed(dsp3_m_reg(34 downto 0)), dsp3_p_reg'length))
                  --+ ((47 downto 31 => dsp2_p_reg(47)) & dsp2_p_reg(47 downto 17)); -- >>> 17
                    + dsp2_p_shift; -- >>> 17

    end if;       
  end process;

end architecture mult35x35_hdl_arch;






