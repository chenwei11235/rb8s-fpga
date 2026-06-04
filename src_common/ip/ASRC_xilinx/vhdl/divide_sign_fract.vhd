-------------------------------------------------------------------------------- 
-- Copyright (c) 2007 Xilinx, Inc. 
-- All Rights Reserved 
-------------------------------------------------------------------------------- 
--   ____  ____ 
--  /   /\/   / 
-- /___/  \  /   Vendor: Xilinx 
-- \   \   \/    Author: Reed Tidwell, Advanced Product Division, Xilinx, Inc.
--  \   \        Filename: $RCSfile: divide_sign_fract.vhd,v $
--  /   /        Date Last Modified:  $Date: 2010/12/24 03:35:52 $
-- /___/   /\    Date Created: November 7, 2007 
-- \   \  /  \ 
--  \___\/\___\ 
-- 
--
-- Revision History: 
-- $Log: divide_sign_fract.vhd,v $
-- Revision 1.2  2010/12/24 03:35:52  jsu01
-- remove tabs
--
-- Revision 1.1  2010/08/02 02:43:59  jsu01
-- asrc_s6 intial version
--
-- Revision 1.1  2007-11-08 14:41:26-07  reedt
-- Initial Release.  Version 2.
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

entity  divide_sign_fract is 
  port(
  clk_i:       in  std_logic;               -- IN  clock
  reset_i:     in  std_logic;               -- IN  1 = reset
  load_i:      in  std_logic;               -- IN  1 clock pulse to start a new divide
  round_i:     in  std_logic;               -- IN  1 = round remainder: 0 = no rounding
  divisor_i:   in  std_logic_vector (26 downto 0); -- IN  Number to be divided
  dividend_i:  in  std_logic_vector (26 downto 0); -- IN  Number to divide by
  quotient_o:  out std_logic_vector (26 downto 0); -- OUT integer quotient
  remainder_o: out std_logic_vector (24 downto 0); -- OUT fractional remainder
  done_o:       out std_logic            -- OUT 1 = results ready
  );
  
end entity divide_sign_fract;

architecture divide_sign_fract_arch of divide_sign_fract is

constant  Q_COUNT_MAX: std_logic_vector(5 downto 0) := b"01_1011"; -- d27  number of counts for valid Quotient result
constant  R_COUNT_MAX: std_logic_vector(5 downto 0) := b"11_0100"; -- d52, number of counts for valid Remainder result
constant  zero_27:      std_logic_vector(26 downto 0) 
            := b"000_0000_0000_0000_0000_0000_0000"; 
constant  zero_26:      std_logic_vector(25 downto 0) 
            := b"00_0000_0000_0000_0000_0000_0000"; 
constant  zero_25:      std_logic_vector(24 downto 0) 
            := b"0_0000_0000_0000_0000_0000_0000"; 
constant  zero_6:      std_logic_vector(5 downto 0) 
            := b"00_0000"; 


  signal    a:            std_logic_vector(26 downto 0); 
  signal    b:            std_logic_vector(26 downto 0); 
  signal    acc:          std_logic_vector(26 downto 0); 
  signal    add_op:       std_logic;       
  signal    a_neg:        std_logic;       
  signal    b_neg:        std_logic;       
  signal    q_bits:       std_logic;       
  signal    r_bits:       std_logic;       
  signal    load_d1:      std_logic;       
  signal    result_neg:   std_logic;       
  signal    sum:          std_logic_vector(26 downto 0); 
  signal    count:        std_logic_vector(5 downto 0);  
  signal    result:       std_logic_vector(26 downto 0);
  signal    add_op_rep:   std_logic_vector(26 downto 0);
  signal    case_var:     std_logic_vector(1 downto 0);

begin
   case_var <= (result_neg & result(0));
  -- determine if the output should be 2's compliment
   result_neg <= a_neg XOR b_neg;
   
  -- generate replicated add_op vector
  g1 : for i in 0 to 26 generate
    add_op_rep(i) <= NOT add_op;
  end generate;
  
  -- add or subtract values.
   sum(26 downto 0) <= acc(26 downto 0) + (a(26 downto 0) XOR add_op_rep) + NOT add_op;

  -- register the divisor_i into storage register a.
  process (clk_i)
  begin
    if clk_i'event and clk_i = '1' then
      if (reset_i = '1') then
        a <= zero_27;
        a_neg <= '0';
      elsif (load_i = '1') then
        if(divisor_i(25 downto 0) = zero_26) then
          a_neg <= '0';
          a <= b"011_1111_1111_1111_1111_1111_1111";            -- divide by zero error so divide by max        
        elsif(divisor_i(26) = '1') then
          a_neg <= '1';
          a <= ('0' & (( NOT divisor_i(25 downto 0)) + '1'));   -- -ve number convert to positive
        else 
          a_neg <= '0';
          a <=  divisor_i(26 downto 0);
        end if;
      end if;
    end if;
  end process;

  -- load b with the dividend, but shift by one for the first subtraction.

  process (clk_i)
  begin
    if clk_i'event and clk_i = '1' then
      if (reset_i = '1') then
          b <= zero_27;
          b_neg <= '0';
      elsif (load_i = '1') then
        if(dividend_i(25 downto 0) = zero_26) then
          b_neg <= '0';
          b <= zero_27;                                     -- condition where dividend_i is 0
        elsif(dividend_i(26) = '1') then
          b_neg <= '1';
          b <=  (((NOT dividend_i(25 downto 0)) + '1')& '0');  -- -ve number convert to positive and shift
        else 
          b_neg <= '0';
          b <=  (dividend_i(25 downto 0) & '0');              -- shift first time
        end if;
      else
        b <=  (b(25 downto 0) & '0');                        -- shift each time 
      end if;
    end if;
  end process;

  -- load the bits of the dividend into the accumulator and shift through the dividend.

  process (clk_i)
  begin
    if clk_i'event and clk_i = '1' then
      if (reset_i = '1') then
        acc <= zero_27;
      elsif (load_i = '1') then
        acc <= zero_27;
      else
        acc <=  (sum(25 downto 0)& b(26));
      end if;
    end if;
  end process;

  -- first operation is always a subtraction ( assumes positive values ).

  process (clk_i)
  begin
    if clk_i'event and clk_i = '1' then
      if (reset_i = '1') then
        add_op <= '0';
      elsif (load_i = '1')then
        add_op <=  '0';
      else
        add_op <= sum(26);
      end if;
    end if;
  end process;

  -- delay line of one for capturing the result bits.

  process (clk_i)
  begin
    if clk_i'event and clk_i = '1' then
      load_d1 <= load_i;
    end if;
  end process;


  -- counter for timing the storage of the results. not needed if done externally.

  process (clk_i)
  begin
    if clk_i'event and clk_i = '1' then
      if ((load_i or reset_i) = '1') then
        count <= zero_6;
      elsif (count /= b"11_1111") then 
        count <= count + '1';
      else
        count <= count;
      end if;     
    end if;
  end process;

  -- capture each bit as it is generated.

  process (clk_i)
  begin
    if clk_i'event and clk_i = '1' then
      if ((load_d1 or reset_i) = '1') then
        result <=  zero_27;
      else
        result <=  (result(25 downto 0) &  NOT sum(26));
      end if;
    end if;
  end process;

  -- look for a zero result serialy as each bit as it is generated.

  process (clk_i)
  begin
    if clk_i'event and clk_i = '1' then
      if ((load_d1 and reset_i) = '1') then
        q_bits <= '0';
        r_bits <= '0';
      elsif (count <= Q_COUNT_MAX) then
        r_bits <= '0';  
        q_bits <=  q_bits or result(0);
      elsif (count <= R_COUNT_MAX) then 
        r_bits <=  r_bits or result(0);
      else 
        q_bits <=  q_bits;
        r_bits <=  r_bits;
      end if;
    end if;
  end process;

  -- capture the integer and fraction bits when they are alligned in the result register.

  process (clk_i)
  begin
    if clk_i'event and clk_i = '1' then
      if (reset_i = '1') then
        quotient_o  <= zero_27;
        remainder_o <= zero_25;
      elsif (count = Q_COUNT_MAX) then
        if ((q_bits or result(0)) = '0') then
            quotient_o <= zero_27;    
        elsif(result_neg = '1') then
          quotient_o <=  ('1' & ((NOT result(25 downto 0)) + '1'));
        else
          quotient_o <=  ('0' & result(25 downto 0));        -- fix sign bit to +ve
        end if;
      elsif (count = R_COUNT_MAX) then
        if(round_i = '1') then                   -- rounding using 1 LSB
          if ((r_bits or result(0)) = '0') then
            remainder_o <= zero_25; 
          else   
            case (case_var) is
              when b"00" => remainder_o <=  ('0' & result(24 downto 1));             -- +ve remainder no round 
              when b"01" => remainder_o <=  ('0' & result(24 downto 1) + '1');      -- +ve remainder with round up   
              when b"10" => remainder_o <=  ('1' & (( NOT result(24 downto 1)) + '1')); -- -ve remainder no round 
              when b"11" => remainder_o <=  ('1' & NOT result(24 downto 1));            -- -ve remainder with round up 
              when others  => remainder_o <=  ('0' & result(24 downto 1));          -- +ve remainder no round 
            end case;
          end if;
        else                          --no rounding
          if (r_bits = '0') then
            remainder_o <= zero_25;    
          elsif(result_neg = '1') then
            remainder_o <=  ('1' & (( NOT result(24 downto 1)) + '1'));
          else 
            remainder_o <=  ('0'& result(24 downto 1));
          end if;
        end if;
      end if;
    end if;
  end process;

  process (clk_i)
  begin
    if clk_i'event and clk_i = '1' then
      if ((reset_i or load_i) = '1') then
        done_o <= '0';
      elsif (count = R_COUNT_MAX) then
        done_o <=  '1';
      end if;
    end if;
  end process;


end architecture divide_sign_fract_arch;     
   
