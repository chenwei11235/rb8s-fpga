-----------------------------------------------------------------------------------------
-- Description
--          get_dna
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  xxx     xxxxxxxxxx  First version
-- 1.2  wyk     2019/09/30  change shift_cntr 96 to 95
-----------------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

---- Uncomment the following library declaration if instantiating
---- any Xilinx primitives in this code.
library UNISIM;
use UNISIM.VComponents.all;

entity get_dna is
port(
	reset_n             : in std_logic;
	clk                 : in std_logic;
	
	dna_data            : out std_logic_vector(95 DOWNTO 0);
	scrambled_dna       : out std_logic_vector(63 downto 0);
	scrambled_dna_vld   : out std_logic
	);
end get_dna;

architecture Behavioral of get_dna is
	TYPE STATE IS (S_IDLE,S_READ,S_SHIFT);
    SIGNAL current_state : STATE;
  
	signal dna_rd              :  std_logic;
	signal dna_dout            :  std_logic;
	signal dna_pdata           :  std_logic_vector(95 downto 0);
	signal get_bool            :  std_logic;
	
	signal shift_cntr          :  std_logic_vector(6 downto 0);
	signal dna_vld             :  std_logic;
	
begin

   DNA_PORTE2_inst : DNA_PORTE2
   generic map (
      SIM_DNA_VALUE => X"000000000000000000000000"  -- Specifies a sample 96-bit DNA value for simulation
   )
   port map (
      DOUT => dna_dout,   -- 1-bit output: DNA output data
      CLK => clk,     -- 1-bit input: Clock input
      DIN => '0',     -- 1-bit input: User data input pin
      READ => dna_rd,   -- 1-bit input: Active-High load DNA, active-Low read input
      SHIFT => '1'  -- 1-bit input: Active-High shift enable input
   );
  	
  process(clk, reset_n)
  begin
  	if clk'event and clk = '1' then
  		if reset_n = '0' then
  			current_state <= S_IDLE;
  			get_bool <= '1';
  			shift_cntr <= (others=>'0');
  			dna_pdata <= (others=>'0'); 
  			dna_rd <= '0';
  	  else
  	  	case current_state is
  	  		when S_IDLE =>
  	  			if get_bool = '1' then
  	  				dna_rd <= '1';
  	  				shift_cntr <= (others=>'0');
  	  				current_state <= S_READ;
  	  			else
  	  				dna_rd <= '0';
  	  				shift_cntr <= (others => '0');
  	  				current_state <= S_IDLE;
  	  			end if;
  	  		when S_READ =>
  	  			dna_rd <= '0';
  	  			shift_cntr <= (others => '0');
  	  			current_state <= S_SHIFT;
  	  		when S_SHIFT =>
  	  			dna_rd <= '0';
  	  			get_bool <= '0';
  	  			shift_cntr <= shift_cntr + '1';
  	  		  dna_pdata <= dna_dout & dna_pdata(95 downto 1);
  	  		  
  	  		  if shift_cntr = conv_std_logic_vector(95,7) then
  	  		  	current_state <= S_IDLE;
  	  		  else
  	  		  	current_state <= S_SHIFT;
  	  		  end if;
  	  		when others =>
  	  		 	current_state <= S_IDLE;
  	  	end case;
  	  end if;
  	end if;
  end process;

  dna_data <= dna_pdata;

  process(clk, reset_n)
  begin
  	if clk'event and clk = '1' then
  		if reset_n = '0' then
  			 dna_vld <= '0';
  	  else 	  		  
  	  		  if shift_cntr = conv_std_logic_vector(95,7) then	
  	  		  	dna_vld <= '1';
  	  		  else
  	  		  	dna_vld <= dna_vld;
  	  		  end if;

  	  end if;
  	end if;
  end process;
----------------------------------------------------------------------------------
-- generate scrambled dna
----------------------------------------------------------------------------------
scrambled_dna(3 downto 0)   <= dna_pdata(26) & dna_pdata(47) & dna_pdata(55) & dna_pdata(23);
scrambled_dna(7 downto 4)   <= dna_pdata(44) & dna_pdata(5) & dna_pdata(17) & dna_pdata(6);
scrambled_dna(11 downto 8)  <= dna_pdata(25) & dna_pdata(19) & dna_pdata(32) & dna_pdata(5);	
scrambled_dna(15 downto 12) <= dna_pdata(36) & dna_pdata(11) & dna_pdata(51) & dna_pdata(30);	
scrambled_dna(19 downto 16) <= dna_pdata(9)  & dna_pdata(40) & dna_pdata(2)  & dna_pdata(18);	
scrambled_dna(23 downto 20) <= dna_pdata(49) & dna_pdata(7)  & dna_pdata(34) & dna_pdata(20);	
scrambled_dna(27 downto 24) <= dna_pdata(43) & dna_pdata(28) & dna_pdata(14) & dna_pdata(3);
scrambled_dna(31 downto 28) <= dna_pdata(1)  & dna_pdata(38) & dna_pdata(53) & dna_pdata(3);	
scrambled_dna(35 downto 32) <= dna_pdata(2) & dna_pdata(22) & dna_pdata(50) & dna_pdata(8);	
scrambled_dna(39 downto 36) <= dna_pdata(16) & dna_pdata(56) & dna_pdata(42) & dna_pdata(0);	
scrambled_dna(43 downto 40) <= dna_pdata(13) & dna_pdata(45) & dna_pdata(31) & dna_pdata(39);	
scrambled_dna(47 downto 44) <= dna_pdata(27) & dna_pdata(48) & dna_pdata(35) & dna_pdata(1);
scrambled_dna(51 downto 48) <= dna_pdata(10) & dna_pdata(37) & dna_pdata(4)  & dna_pdata(6);	
scrambled_dna(55 downto 52) <= dna_pdata(4) & dna_pdata(29) & dna_pdata(15) & dna_pdata(0);	
scrambled_dna(59 downto 56) <= dna_pdata(52) & dna_pdata(21) & dna_pdata(33) & dna_pdata(41);	
scrambled_dna(63 downto 60) <= dna_pdata(46) & dna_pdata(54) & dna_pdata(24) & dna_pdata(12);		

scrambled_dna_vld <= dna_vld;
end Behavioral;
