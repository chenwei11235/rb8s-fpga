--------------------------------------------------------------------------------
-- Copyright (c) 2007 Xilinx, Inc. 
-- All Rights Reserved 
--------------------------------------------------------------------------------
--   ____  ____ 
--  /   /\/   / 
-- /___/  \  /   Vendor: Xilinx 
-- \   \   \/    Author: Lakshmi Narayanan, Xilinx, Inc.
--  \   \        Filename: $RCSfile: fir_gold_4ch.vhd,v $
--  /   /        Date Last Modified:  $Date: 2011/04/07 08:13:21 $
-- /___/   /\    Date Created: November 27, 2008 
-- \   \  /  \ 
--  \___\/\___\ 
-- 
--
-- Revision History: 
-- $Log: fir_gold_4ch.vhd,v $
-- Revision 1.3  2011/04/07 08:13:21  kzhao
-- move output_samp_a/b/c/d into mclk domain
--
-- Revision 1.2  2010/12/24 03:35:53  jsu01
-- remove tabs
--
-- Revision 1.1  2010/08/02 02:44:00  jsu01
-- asrc_s6 intial version
--
-- Revision 1.0  2010-07-01 16:14:45-06  reedt
-- Changes for S6/V6.  Works in HW.
--
-- Revision 1.0  2007-11-29 12:18:56-07  reedt
-- Initial revision
--
------------------------------------------------------------------------------- 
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

entity fir_gold_4ch is
   
PORT(   
    
        mclk                  :IN std_logic;                         -- high frequency processing clock   
     reset                 :IN std_logic;
     go_fir                :IN std_logic;                         -- start the fir sequence
     cycle                 :IN std_logic_vector(2 downto 0);      -- multiplier cycle
     sub_cycle             :IN std_logic_vector(1 downto 0);      -- multiplier sub-cycle (4 clks/35x35 mult)
     wait_3                :IN std_logic;                         -- indicates that
     coef_fir              :IN std_logic_vector(34 downto 0);     -- filter coefficient S1.33
     isample_a             :IN std_logic_vector(23 downto 0);     -- input samples
          isample_b             :IN std_logic_vector(23 downto 0);
          isample_c             :IN std_logic_vector(23 downto 0);
          isample_d             :IN std_logic_vector(23 downto 0);
          aux_a                 :IN std_logic_vector(22 downto 0);     -- auxiliary inputs to multiplier 1.22
          aux_b                 :IN std_logic_vector(30 downto 0);     -- 9.22
     aux_mult_reset        :IN std_logic;
     aux_sel               :IN std_logic;
     norm_en               :IN std_logic;                     -- enable bit for normalization cycle
     sum_inv               :IN std_logic_vector(23 downto 0); -- inverse (reciprocated) sum of coefficients
     sum_shift             :IN std_logic_vector(1 downto 0);  -- shift value (exponent) used for sum_inv. 
     external_round_en     :IN std_logic;                     -- enable rounding on final output sample
     interp_done           :IN std_logic;                         -- interpolations done for an output sample
 
     fetch_sample          :OUT std_logic;                        -- request for new input samples
     osamp_done            :OUT std_logic;                        -- pulses when osample regs are loaded
          output_samp_a         :OUT std_logic_vector(23 downto 0);    -- completed output samples
          output_samp_b         :OUT std_logic_vector(23 downto 0);    
          output_samp_c         :OUT std_logic_vector(23 downto 0);    
          output_samp_d         :OUT std_logic_vector(23 downto 0);    
     prod_out              :OUT std_logic_vector(69 downto 0)     -- product out
     );   

end entity fir_gold_4ch;

architecture fir_gold_4ch_arch of fir_gold_4ch is

        component mult35x35_hdl
           PORT(
            clk               :IN std_logic;
            rst               :IN std_logic;
            rst_state         :IN std_logic;
            a_in              :IN std_logic_vector(34 downto 0);
            b_in              :IN std_logic_vector(34 downto 0);
            prod_out          :OUT std_logic_vector(69 downto 0)
              );
            end component mult35x35_hdl;


        SIGNAL m_a            :std_logic_vector(34 downto 0);        -- external reg for multiplier A input
        SIGNAL m_b            :std_logic_vector(34 downto 0);        -- external reg for multiplier B input
        SIGNAL inputs_valid   :std_logic;                            -- input coeficient and samples are valid
        SIGNAL accums_valid   :std_logic;                            -- output sample accumulator data is valid
        SIGNAL reset_mult_1   :std_logic;                            -- reset multiplier state machine
        SIGNAL state_bits     :std_logic_vector(11 downto 0);         -- state machine do-it bits
        SIGNAL prod_out_for_accum:std_logic_vector(34 downto 0);     -- prod_out formatted for  accumulators
        SIGNAL normalized_samp: std_logic_vector(25 downto 0);
        SIGNAL clamped_samp   :std_logic_vector(25 downto 0);
        SIGNAL rounded_samp   :std_logic_vector(25 downto 0);
        SIGNAL osamp_accum_a  :std_logic_vector(34 downto 0);    -- output sample accumulators s3.31
             SIGNAL osamp_accum_b  :std_logic_vector(34 downto 0);
             SIGNAL osamp_accum_c  :std_logic_vector(34 downto 0);
             SIGNAL osamp_accum_d  :std_logic_vector(34 downto 0);
  
-- state machine bits            
        SIGNAL mult_input_sel :std_logic_vector(1 downto 0);
          SIGNAL reset_mult     :std_logic;
          SIGNAL take_accum_a   :std_logic;
          SIGNAL take_accum_b   :std_logic;
          SIGNAL take_accum_c   :std_logic;
          SIGNAL take_accum_d   :std_logic;
          SIGNAL get_isample    :std_logic; 
     SIGNAL take_outsamp_a :std_logic;
     SIGNAL take_outsamp_b :std_logic;
     SIGNAL take_outsamp_c :std_logic;
     SIGNAL take_outsamp_d :std_logic;
      
          SIGNAL temp_cycle     :std_logic_vector(4 downto 0);
    
-- temporary  intermediate signals
     SIGNAL prod_out_mult_holder : std_logic_vector(69 downto 0); -- mult prod out holder
     SIGNAL norm_aux             :std_logic_vector(1 downto 0);
  
begin

     mult_input_sel <= state_bits(11 downto 10);
          reset_mult     <= state_bits(9);
          take_accum_a   <= state_bits(8);
          take_accum_b   <= state_bits(7);
          take_accum_c   <= state_bits(6);
          take_accum_d   <= state_bits(5);
          get_isample    <= state_bits(4);
     take_outsamp_a <= state_bits(3);
     take_outsamp_b <= state_bits(2);
     take_outsamp_c <= state_bits(1);
     take_outsamp_d <= state_bits(0);

prod_out_for_accum <=  (prod_out_mult_holder(68) & prod_out_mult_holder(68) & prod_out_mult_holder(68) & prod_out_mult_holder(67 downto 36));
prod_out <= prod_out_mult_holder;
norm_aux <= norm_en & aux_sel;

  -- shift normalized output and round
process (mclk)
begin
  if (mclk'event and mclk = '1') then
    case (sum_shift) is
      when  "00"=>  normalized_samp <= prod_out_mult_holder(65 downto 40);    
      when  "01"=>  normalized_samp <= prod_out_mult_holder(66 downto 41);
      when  "10"=>  normalized_samp <= prod_out_mult_holder(67 downto 42);
      when others=> normalized_samp <= prod_out_mult_holder(68 downto 43);
    end case;
  end if;
end process;
    
  process (normalized_samp, external_round_en, rounded_samp)
  begin
    if (external_round_en = '1') then
      if (normalized_samp(25) = '1') then
        rounded_samp <= normalized_samp + b"11_1111_1111_1111_1111_1111_1111"; -- -1 
      else                                 
        rounded_samp <= normalized_samp + b"00_0000_0000_0000_0000_0000_0001";  -- +1 
      end if;
    else 
      rounded_samp <= normalized_samp;
    end if; 
    
    if (rounded_samp(25 downto 24) = "10") then
       clamped_samp <=  "01" & x"000000";            --clamp to large neg
     elsif (rounded_samp(25 downto 24) = "01") then
       clamped_samp <=  "00" & x"ffffff";            --clamp to large pos
    else 
       clamped_samp <=  rounded_samp ;
    end if;         
  end process; 


-- ********************* instance multipliers ******************************
        multiplier: mult35x35_hdl 
          port map(
          clk                 => mclk,
          rst                 => reset,
          rst_state           => reset_mult_1,
          a_in                => m_a,
          b_in                => m_b,
          prod_out            => prod_out_mult_holder
        );

PROCESS(mclk,reset)
BEGIN
    if (reset ='1')then  -- reset
    elsif(mclk'event and mclk='1') then                                -- not reset
      -- Mux reset_mult bits.  Don't reset during active convolution
   case (norm_aux) is
     when "01" =>      reset_mult_1 <=  aux_mult_reset;      --aux
     when "10" =>      reset_mult_1 <=  '0';                   -- norm_en
     when others=>  reset_mult_1 <= reset_mult and not inputs_valid; -- convolution
   end case;

      --  Begin and End sequence bits
      if (go_fir ='1') then
        inputs_valid <= '0';
        accums_valid <= '0';
        osamp_done <= '0';
      else
        osamp_done <= ( not inputs_valid ) AND accums_valid AND take_accum_a;
        if (cycle = "011" AND sub_cycle = "011") then                    -- last state of cycle
          if ((wait_3 AND not interp_done) ='1') then
            inputs_valid <= '1';
          else 
            inputs_valid <= '0';
          end if; 
          accums_valid <= inputs_valid;
        end if; 
      end if;
      temp_cycle<=cycle&sub_cycle;
--  assign state bits 
      case (temp_cycle) is
        -- ms to ls
        -- take_accum_b
        when "01111"          => state_bits <= "000001000000"; -- 0 0
             when "00000"          => state_bits <= "000000000010"; -- 0 1
             when "00001"          => state_bits <= "000000000000"; -- 0 2
             when "00010"          => state_bits <= "010000000000"; -- 0 3
          
             when "00011"          => state_bits <= "010000100000"; -- 1 0
             when "00100"          => state_bits <= "010000000001"; -- 1 1
        when "00101"          => state_bits <= "010000000000"; -- 1 2
        when "00110"          => state_bits <= "100000000000"; -- 1 3

        when "00111"          => state_bits <= "100100000000"; -- 2 0
        when "01000"          => state_bits <= "100000001000"; -- 2 1
        when "01001"          => state_bits <= "100000000000"; -- 2 2
        when "01010"          => state_bits <= "110000010000"; -- 2 3
        
             when "01011"          => state_bits <= "110010000000"; -- 3 0
        when "01100"          => state_bits <= "110000000100"; -- 3 1
        when "01101"          => state_bits <= "111000000000"; -- 3 2
        when "01110"          => state_bits <= "000000000000"; -- 3 3


        when others           => state_bits <= "111111111111";     
      end case;
        
-- fetch input sample logic
        fetch_sample <= get_isample AND inputs_valid;

         -- Multiplier input registers
      case (norm_aux) is
        when "00" => m_a <= coef_fir;
        when "01" => m_a <= (aux_a & x"000");
        when "10" => m_a <= ('0' & sum_inv & b"00_0000_0000");
        when others =>  m_a <= coef_fir;
      end case;
      case(norm_aux) is          
      when "01" => 
         m_b <= (aux_b & x"0");
      when "10" =>  
         case (mult_input_sel) is
         when "00" => m_b <= osamp_accum_a; 
         when "01" => m_b <= osamp_accum_b;
         when "10" => m_b <= osamp_accum_c;
         when others=> m_b <= osamp_accum_d;
         end case;
      when others =>              -- cases 0,3
        case (mult_input_sel) is
          when "00" => m_b <= (isample_a & b"000_0000_0000");
          when "01" => m_b <= (isample_b & b"000_0000_0000"); 
          when "10" => m_b <= (isample_c & b"000_0000_0000");
          when others =>  m_b <= (isample_d& b"000_0000_0000");
        end case;
      
      end case; 

-- Multiplier output registers 
         if (take_accum_a ='1') then
           if (not wait_3 ='1')then
             osamp_accum_a <= "00000000000000000000000000000000000";
             osamp_accum_b <= "00000000000000000000000000000000000";
             osamp_accum_c <= "00000000000000000000000000000000000";
             osamp_accum_d <= "00000000000000000000000000000000000";
           else if (inputs_valid ='1') then    
               osamp_accum_a <= osamp_accum_a + prod_out_for_accum;
              end if;
              end if;
            else
              if (take_accum_b='1' AND inputs_valid ='1')then
               osamp_accum_b <= osamp_accum_b + prod_out_for_accum;
              end if;
              if (take_accum_c='1' AND accums_valid ='1')then
               osamp_accum_c <= osamp_accum_c + prod_out_for_accum;
              end if;
              if (take_accum_d='1' AND accums_valid ='1')then
               osamp_accum_d <= osamp_accum_d + prod_out_for_accum;
              end if;        
            end if;
--end if;   -- to move the following signals into mclk, by Kelvin 2011/04/02
                 
-- Final output registers 
if (take_outsamp_a = '1' and norm_en = '1') then
  output_samp_a <= clamped_samp(24 downto 1);
end if;
if (take_outsamp_b = '1' and norm_en = '1') then
  output_samp_b <= clamped_samp(24 downto 1);
end if;
if (take_outsamp_c = '1' and norm_en = '1') then
  output_samp_c <= clamped_samp(24 downto 1);
end if;
if (take_outsamp_d = '1' and norm_en = '1') then
  output_samp_d <= clamped_samp(24 downto 1);
end if;

end if;

end PROCESS;
  

end fir_gold_4ch_arch;
