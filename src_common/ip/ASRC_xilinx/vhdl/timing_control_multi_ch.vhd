-------------------------------------------------------------------------------- 
-- Copyright (c) 2007 Xilinx, Inc. 
-- All Rights Reserved 
-------------------------------------------------------------------------------- 
--   ____  ____ 
--  /   /\/   / 
-- /___/  \  /   Vendor: Xilinx 
-- \   \   \/    Author: Reed Tidwell, Xilinx, Inc.
--  \   \        Filename: $RCSfile: timing_control_multi_ch.vhd,v $
--  /   /        Date Last Modified:  $Date: 2010/12/24 03:35:54 $
-- /___/   /\    Date Created: November 27, 2007 
-- \   \  /  \ 
--  \___\/\___\ 
-- 
--
-- Revision History: 
-- $Log: timing_control_multi_ch.vhd,v $
-- Revision 1.2  2010/12/24 03:35:54  jsu01
-- remove tabs
--
-- Revision 1.1  2010/08/02 02:44:00  jsu01
-- asrc_s6 intial version
--
-- Revision 1.0  2010-06-29 10:57:31-06  reedt
-- Registered coef_accum_scaled value to improve timing.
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
--
--  This module has the following modification from the original timing_control.v
--     It uses an HDL based, non-pipelined divider (i.e inputs must stay constant
--     until the division is finished)
--     It calculates an inverse of the coefficient sum to be used by the 
--     multiplier in the FIR block, rather than using the divider to scale 
--     the output samples directly.  
--
--  It controls overall timing of the ASRC cycle.   
--------------------------------------------------------------------------------
library IEEE;
library UNISIM;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use UNISIM.VComponents.all;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity timing_control_multi_ch is
    Port ( mclk : in  STD_LOGIC;
           clkout : in  STD_LOGIC;
           reset : in  STD_LOGIC;
           ratio : in  STD_LOGIC_VECTOR (25 downto 0);
           ratio_valid : in  STD_LOGIC;
           osamp_done : in  STD_LOGIC;
           product : in  STD_LOGIC_VECTOR (69 downto 0);
           coef_accum : in  STD_LOGIC_VECTOR (34 downto 0);
           in_period_sync  : in  STD_LOGIC_VECTOR (24 downto 0);
           out_period_sync : in  STD_LOGIC_VECTOR (24 downto 0);
           buffer_reset : in  STD_LOGIC;
           divider_round_en: in  STD_LOGIC;
           manual_ratio_en : in  STD_LOGIC;
           manual_ratio    : in  STD_LOGIC_VECTOR (25 downto 0);
           
           go_fir : out  STD_LOGIC;
           move_start_ptr : out  STD_LOGIC;
           start_ptr_step : out  STD_LOGIC_VECTOR (3 downto 0);
           cf_if : out  STD_LOGIC_VECTOR (29 downto 0);
           first_isample_f : out  STD_LOGIC_VECTOR (30 downto 0);
           aux_a : out  STD_LOGIC_VECTOR (22 downto 0);
           aux_b : out  STD_LOGIC_VECTOR (30 downto 0);
           aux_mult_reset : out  STD_LOGIC;
           aux_sel         : out  STD_LOGIC;
           calc_ratio      : out  STD_LOGIC_VECTOR (25 downto 0);
           take_calc_ratio : out  STD_LOGIC;
           norm_en         : out  STD_LOGIC;
           sum_inv         : out  STD_LOGIC_VECTOR (23 downto 0);
           sum_shift       : out  STD_LOGIC_VECTOR (1 downto 0);
           delta_in_ctr_i  : out  STD_LOGIC_VECTOR (21 downto 0));
end timing_control_multi_ch;

architecture timing_control_multi_ch_arch of timing_control_multi_ch is

  constant   RATIO1      :integer:= 1;    -- degenerate for now
  constant   POSITIONS   :integer:= 2;
  constant   INIT_FIR    :integer:= 3;    -- degenerate for now
  constant   FIR         :integer:= 6;
  constant   SCALE       :integer:= 7;
  constant   ATTENUATE   :integer:= 8;    -- degenerate for now
  constant   LOG_NUM_PHASES :integer:= 6;  -- 64 phases.Shift value to get cf_if
  constant   DIVIDER_LATENCY : std_logic_vector(7 downto 0):= x"35";       -- 27 + 26
  constant   RIPPLE_BIAS    :integer:= 8;  -- Shift value for scaling output 
  constant   TEMP_DIV_LATENCY1:integer:=59;
  constant   TEMP_DIV_LATENCY2:integer:=62;
  constant   TEMP_DIV_LATENCY3:integer:=67;
  constant   TEMP_DIV_LATENCY4:integer:=70;
  constant   TEMP_DIV_LATENCY5:integer:=75;
  constant   TEMP_DIV_LATENCY6:integer:=78;
  constant   TEMP_DIV_LATENCY7:integer:=83;
  constant   TEMP_DIV_LATENCY8:integer:=86;
    
  signal    module_reset:std_logic;
  signal    state:std_logic_vector(3 downto 0);      -- state  machine state
  signal    state_count:std_logic_vector(6 downto 0);  -- counter for state machine
  signal    state_dly:std_logic_vector(6 downto 0);  -- counter that allows each state to complete 
  signal    next_state:std_logic_vector(3 downto 0);  -- next_state  combinatorial  variable
  signal    clkout_rising:std_logic;  -- one shot indicates rising edge of outclk
  signal    next_state_dly:std_logic_vector(6 downto 0); --state length assoc. with next next_state
  signal    center_pos_i:std_logic_vector(34 downto 0); -- center position in isample space 13.22 
  signal    in_indexa_i:std_logic_vector(12 downto 0);  -- integer portion of center position
  signal    in_indexa_i_prev:std_logic_vector(12 downto 0); -- first isample from previous FIR
  signal    diff_in_index:std_logic_vector(13 downto 0);   -- raw differnece in isample
 
  signal    ratio_mod:std_logic_vector(25 downto 0);     -- modified ratio 4.22  
  signal    state_count_tc:std_logic;  -- Terminal count for state counter
  signal    change_state:std_logic;   -- State will change at next clock
  signal    dividend:std_logic_vector(26 downto 0);      -- dividend for divider  S26
  signal    divisor:std_logic_vector(26 downto 0);       -- divisor  for divider S26
  signal    quot:std_logic_vector(26 downto 0);          -- integer quotient from divider
  signal    remd:std_logic_vector(24 downto 0);          -- fractional remainder from divider s24
  signal    rfd:std_logic;           -- ready for data flag from divider
  signal    latency_cnt:std_logic_vector(7 downto 0);   -- divider latency counter from rfd
  signal    coef_accum_scaled:std_logic_vector(34 downto 0); -- scaled to avoid output saturation
  signal    norm_sum         :std_logic_vector(26 downto 0);
  signal    clkout_1:std_logic;        -- sync and delay signalisters for clkout
  signal    clkout_2:std_logic;
  signal    clkout_3:std_logic;
  signal    clkout_4:std_logic;
  signal    clkout_5:std_logic;
  signal    clkout_6:std_logic;
  signal    ratio_div_start:  std_logic;
  signal    fir_div_start:    std_logic;
  signal    aud_a_div_start:  std_logic;
  signal    aud_b_div_start:  std_logic;
  signal    aud_c_div_start:  std_logic;
  signal    aud_d_div_start:  std_logic;
  signal    start_div_a:      std_logic;
  signal         get_new_sample:   std_logic;    -- 1 = request to calculate new output sample
  signal         osamp_done_reg:   std_logic;  -- osamp_done signalistered tor state machine use
  signal         state_machine_reset:std_logic; --reset SR for state machine 
  signal    inv_ratio:std_logic_vector(25 downto 0);          --   1 / ratio
  signal    operating_ratio :std_logic_vector(25 downto 0);
  
  signal    temp_next_state:std_logic;
  signal    temp_coef_accum:bit_vector(34 downto 0);
  signal    temp_delta_in_ctr_i  : std_logic_vector(21 downto 0);
  signal    temp_go_fir    : std_logic;
  signal       temp_cf_if      : std_logic_vector(29 downto 0);
  signal    temp_take_calc_ratio : std_logic;
  signal    zero            : std_logic;
  signal    one             : std_logic;
  
component divide_sign_fract
PORT(
  clk_i:       in  std_logic;               
  reset_i:     in  std_logic;               
  load_i:      in  std_logic;               
  round_i:     in  std_logic;               
  divisor_i:   in  std_logic_vector (26 downto 0); 
  dividend_i:  in  std_logic_vector (26 downto 0); 
  quotient_o:  out std_logic_vector (26 downto 0); 
  remainder_o: out std_logic_vector (24 downto 0); 
  done_o:       out std_logic            
);
end component divide_sign_fract;

begin
  zero <= '0';
  one  <= '1';

DIV_A: divide_sign_fract  
port map(       
    
clk_i        => mclk,                         
reset_i      => reset,                              
load_i       => start_div_a,                                   
round_i      => divider_round_en,               
dividend_i   => dividend,                                           
divisor_i    => divisor, 
quotient_o   => quot, 
remainder_o  => remd,

done_o       => OPEN
    ); 
    
module_reset<= reset or buffer_reset;
temp_next_state <= '1' when next_state/=state else '0';
temp_coef_accum <=(To_bitvector(coef_accum) srl RIPPLE_BIAS);

change_state <= state_count_tc and temp_next_state;     
in_indexa_i    <= center_pos_i(34 downto 22);
temp_delta_in_ctr_i <= center_pos_i(21 downto 0);
operating_ratio <=  manual_ratio when manual_ratio_en = '1' else ratio;
PROCESS (mclk)
begin
  if(mclk'event and mclk='1') then   -- posedge mclk
     coef_accum_scaled <= coef_accum + To_stdlogicvector(temp_coef_accum);
  end if; 
end process;
-- calculate shift logic
PROCESS (coef_accum_scaled)
begin
   if (coef_accum_scaled(33)= '1') then   
     sum_shift <= "11";
     norm_sum <= coef_accum_scaled(34 downto 8);
   elsif (coef_accum_scaled(32)= '1') then
     sum_shift <= "10";
     norm_sum <= coef_accum_scaled(33 downto 7);
   elsif (coef_accum_scaled(31) = '1') then
     sum_shift <= "01";
     norm_sum <= coef_accum_scaled(32 downto 6);
   else 
     sum_shift <= "00";
     norm_sum <= coef_accum_scaled(31 downto 5);
   end if;
end  process;
  
 -- ***************************** Next State Logic  **************************  
PROCESS(mclk)  
begin
if(mclk'event and mclk='1') then   -- posedge mclk
  if(state_count = state_dly) then
    state_count_tc <='1';
  else
    state_count_tc <='0';
  end if;  
  if (state_machine_reset ='1') then    -- start  no_reset on clkout_rising
    next_state <= CONV_STD_LOGIC_VECTOR(RATIO1,4);
    next_state_dly <= "0001111";
  else  -- regular operation                      
    case state is
      when "0001"=>
        if   (ratio_valid ='1' and  get_new_sample='1') then
          next_state <= CONV_STD_LOGIC_VECTOR(POSITIONS,4);
          next_state_dly <= "0001110";
        else 
          next_state <= CONV_STD_LOGIC_VECTOR(RATIO1,4);
          next_state_dly <= "0000011";
          end if;
      when "0010" =>
        next_state <= CONV_STD_LOGIC_VECTOR(FIR,4);
        next_state_dly <= "0000011";
      when "0110" =>
         if (osamp_done_reg='1')  then
          next_state <= CONV_STD_LOGIC_VECTOR(SCALE,4);
          next_state_dly <= "1011111";    -- 95, divider latency + Normalize multiplies
         else
          next_state <= CONV_STD_LOGIC_VECTOR(FIR,4);
          next_state_dly <= "0000011";
         end if;
      when "0111" =>
        next_state <= CONV_STD_LOGIC_VECTOR(ATTENUATE,4);
        next_state_dly <= "0000011";
      when "1000" => 
        next_state <= CONV_STD_LOGIC_VECTOR(RATIO1,4);
        next_state_dly <= "0000011";
      when others =>
        next_state <= CONV_STD_LOGIC_VECTOR(RATIO1,4);
        next_state_dly <= "0000011";
    end case;
  end if;        -- regular operation
end if;  -- if posedge mclk
end PROCESS;

-- ******************************** state change logic ************************
PROCESS(mclk ,module_reset) 
begin
  if (module_reset='1') then  -- reset
    state <= "0000";
    state_dly <= "0000000";
    state_count <= "0000000";
  elsif(mclk'event and mclk='1') then  -- not reset
    if (state_count_tc='1')then
      state <= next_state ;
      state_dly <= next_state_dly;
      state_count <= "0000000";
    else
      state_count <= state_count +1;
    end if;  -- not reset
  end if;
     
end process;

-- ***************************** state variable Logic **********************
PROCESS(mclk,module_reset)  
begin
  if (module_reset='1') then
    aux_sel <= '0';
    aux_mult_reset <= '0';
    calc_ratio <= "00010000000000000000000000";
  elsif(mclk'event and mclk='1') then
    if (change_state='1') then
      case next_state is
  -- *************************** calculate new ratio  ***********************
        when "0001" =>
          aux_sel <= '0';
          temp_take_calc_ratio <= '1';
  --*********************** calculate new positions *************************
        when "0010"=>
          aux_sel <= '1';
          move_start_ptr <= '1';
  --*********************** FIR filter  *************************************
        when "0011"=>
          aux_sel <='0';
-- *********** (FIR loop) Multiply and accum. coef. * input value *******
        when "0110"=>
          if (state /= FIR) then
            temp_go_fir  <= '1';    
            aux_sel <='0';
          end if;
  -- ************** Divide result of FIR by Sum of Coefficients *************
        when "0111"=> null;
  -- ************** Multiply  result by scale factor ************************
        when "1000"=> null;
        when others =>null;
      end case;
    else   -- if (! state_count_tc)
    
    temp_go_fir <= '0' ;   -- fir_go pulses at the start of the FIR state only
    temp_take_calc_ratio <= '0'; --  take pulses at the start of the SCALE state only
    move_start_ptr <= '0';  -- putlses at start of POSITIONS state
    
    -- ******************* perform function of each state 
      case state is
  -- *************************** calculate new ratio  
        when "0001"=> 
           norm_en <= '0';
        -- calculate inverse ratio
           dividend <= "000010000000000000000000000" ; -- 1
           divisor  <= ('0' & operating_ratio); 
           inv_ratio <= (quot(3 downto 0)& remd(23 downto 2));

  --*********************** calculate new positions 
        when "0010"=>
          case state_count is
            when "0000000"=>
                aux_a <=   ('0'& temp_delta_in_ctr_i) ;
                aux_b <=   ('0'& temp_cf_if) ;
                aux_mult_reset <= '0';
            when "0000001"=> 
              aux_mult_reset <= '1';
            when "0000010"=>
              aux_mult_reset <= '0';
            when "0001100"=>                  -- allow 9 states -resets to output + 1 extra
              first_isample_f <=  product (68 downto 38);
            when others => null;       
          end case;
  --*********************** FIR filter  
        when "0011"=> null;
   
    -- *********** (FIR loop) Multiply and accum. coef. * input value 
        when "0110"=>
          if (state_count = "000000") then   -- hold divider inputs through the state
            dividend <= "00"&in_period_sync;--in period count s 
            divisor  <= "00"&out_period_sync;-- latest out period  count
          end if;
          calc_ratio <=  (quot(3 downto 0)& remd(23 downto 2));  -- output  new calc_ratio

  -- ************** Divide result of FIR by Sum of Coefficients 
        when "0111"=>                              -- scale
          dividend <= b"010_0000_0000_0000_0000_0000_0000";
          divisor <= norm_sum;
          if (state_count = b"000_0000")  then
            latency_cnt <= x"00";
            aud_a_div_start <= '1';
          else 
            latency_cnt <= latency_cnt + '1';
            aud_a_div_start <= '0';
            case (latency_cnt) is
              when (DIVIDER_LATENCY + "100") => 
                -- check for overflow (denominator <= numerator i.e. quotient /= 0)
                if (quot(0) = '0') then
                  sum_inv <= remd(23 downto 0);  -- Get Result, all fractional
                else 
                  sum_inv <= x"FFFFFF";  -- clamp to maximum value
                end if;
                norm_en <= '1';
              when others => 
                     end case;
         end if;

  -- ************** Multiply  result by scale factor 
        when "1000"=> null;
        when others => null;
      end case;
    end  if;         -- if ( ! state_count_tc)
     end if;

end PROCESS;-- always
delta_in_ctr_i <=temp_delta_in_ctr_i;
go_fir         <=temp_go_fir;

--  other calculations
PROCESS( mclk ,module_reset)
begin
  if (module_reset='1') then
    center_pos_i  <= "00000000000000000000000000000000000";
    get_new_sample <= '0';
    clkout_rising <= '0';
    clkout_1 <= '0';
    clkout_2 <= '0';
    clkout_3 <= '0';
       osamp_done_reg <= '0';
    start_ptr_step <= "0000";
    in_indexa_i_prev <= "0000000000000";
     
  elsif(mclk'event and mclk='1') then
    -- detect rising edge of output clock and assert get_new_sample
    clkout_1 <= clkout;
    clkout_2 <= clkout_1;     -- sample output clock in mclk domain
    clkout_3 <= clkout_2;
    clkout_4 <= clkout_3;
    clkout_5 <= clkout_4;
    clkout_6 <= clkout_5;
    clkout_rising <= (clkout_1 and clkout_2 and not clkout_5 and not clkout_6 and (clkout_3 xor clkout_4)); -- rising edge detect
--    clkout_rising <= (clkout_2 && !clkout_3);
    
    if (clkout_rising='1') then 
      get_new_sample <= '1';
    else 
      if (state = POSITIONS)then
      get_new_sample <= '0';
      end if;
       end if;
     -- hold osamp_done until state change
       if (osamp_done='1')then
          osamp_done_reg <= '1';
       else 
         if (state /= FIR)then
              osamp_done_reg <= '0';
            end if;
       end if;
    -- hold state_machine reset until state machine goes to Ratio state
    if (module_reset='1' or clkout_rising='1')then
         state_machine_reset <= '1';
    else 
      if (state = RATIO1)then
           state_machine_reset <= '0';
      end if;
       end if;
    -- modify ratio if necessary
    if (ratio <  "00010000000000000000000000") then  -- ratio  < 1   (4.22)
        ratio_mod <= operating_ratio;
    else
        ratio_mod <= "00010000000000000000000000";
       end if;
    -- Conversion factors
       temp_cf_if<= (ratio_mod(23 downto 0) & "000000");-- shift by LOG_NUM_PHASES
    -- Center position relative to input samples
    if (temp_go_fir='1') then
      center_pos_i <= center_pos_i + inv_ratio;
      in_indexa_i_prev <= in_indexa_i;
    end if;
    diff_in_index(12 downto 0) <= in_indexa_i - in_indexa_i_prev ;
    start_ptr_step <= diff_in_index(3 downto 0);

  end if;
end  PROCESS;-- always

-- Divider start pulse
process (mclk)
begin
  if mclk'event and mclk = '1' then
      if(reset= '1') then
        start_div_a     <= '0';
        ratio_div_start <= '0';
        fir_div_start   <= '0';
      else 
        ratio_div_start <= temp_take_calc_ratio;
        fir_div_start   <= temp_go_fir;
        start_div_a     <= ratio_div_start or fir_div_start or aud_a_div_start or aud_b_div_start; 
      end if;
  end if;
end process;
cf_if <= temp_cf_if;
take_calc_ratio <= temp_take_calc_ratio;
end architecture timing_control_multi_ch_arch;

