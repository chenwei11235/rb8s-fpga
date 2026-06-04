----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 2021/06/02 11:27:10
-- Design Name: 
-- Module Name: p2h_hlg_io2o_lut - Behavioral
-- Project Name: 
-- Target Devices: 
-- Tool Versions: 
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
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;
use IEEE.NUMERIC_STD.ALL;
library UNISIM;
use UNISIM.VComponents.all;

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

entity p2h_hlg_io2o_lut is
port (
    iVID_CLK    : in    std_logic;
    iVID_CE     : in    std_logic;
    iVID_FVH    : in    std_logic_vector(2 downto 0);
    iVID_GBR    : in    std_logic_vector(35 downto 0);
    
    oVID_FVH    : out   std_logic_vector(2 downto 0); 
    oVID_GBR    : out   std_logic_vector(35 downto 0)
);
end p2h_hlg_io2o_lut;

architecture Behavioral of p2h_hlg_io2o_lut is

	signal  g_data      :   std_logic_vector(15 downto 0);
    signal  b_data      :   std_logic_vector(15 downto 0);
    signal  r_data      :   std_logic_vector(15 downto 0);

	signal  g_muliti	:   std_logic_vector(15 downto 0);
    signal  b_muliti    :   std_logic_vector(15 downto 0);
    signal  r_muliti    :   std_logic_vector(15 downto 0);

	signal  g_result	:   std_logic_vector(31 downto 0);
    signal  g_result_d1	:   std_logic_vector(31 downto 0);
    signal  g_result_d2	:   std_logic_vector(31 downto 0);   
	signal  b_result	:   std_logic_vector(31 downto 0);
    signal  b_result_d1	:   std_logic_vector(31 downto 0);  
	signal  r_result	:   std_logic_vector(31 downto 0);
    signal  r_result_d1	:   std_logic_vector(31 downto 0);
	signal  br_result_d2:   std_logic_vector(31 downto 0);
	signal  y_result	:   std_logic_vector(31 downto 0);
    signal  y_result_d1 :   std_logic_vector(11 downto 0);

	signal  lut_out		:   std_logic_vector(15 downto 0);
    signal  lut_out_d1	:   std_logic_vector(15 downto 0);

	signal  g_data_d1   :   std_logic_vector(15 downto 0);
	signal  g_data_d2   :   std_logic_vector(15 downto 0);
	signal  g_data_d3   :   std_logic_vector(15 downto 0);
	signal  g_data_d4   :   std_logic_vector(15 downto 0);
	signal  g_data_d5   :   std_logic_vector(15 downto 0);
	signal  g_data_d6   :   std_logic_vector(15 downto 0);
    signal  g_data_d7   :   std_logic_vector(15 downto 0);
    signal  g_data_d8   :   std_logic_vector(15 downto 0);

	signal  b_data_d1   :   std_logic_vector(15 downto 0);
	signal  b_data_d2   :   std_logic_vector(15 downto 0);
	signal  b_data_d3   :   std_logic_vector(15 downto 0);
	signal  b_data_d4   :   std_logic_vector(15 downto 0);
	signal  b_data_d5   :   std_logic_vector(15 downto 0);
	signal  b_data_d6   :   std_logic_vector(15 downto 0);
    signal  b_data_d7   :   std_logic_vector(15 downto 0);
    signal  b_data_d8   :   std_logic_vector(15 downto 0);

	signal  r_data_d1   :   std_logic_vector(15 downto 0);
	signal  r_data_d2   :   std_logic_vector(15 downto 0);
	signal  r_data_d3   :   std_logic_vector(15 downto 0);
	signal  r_data_d4   :   std_logic_vector(15 downto 0);
	signal  r_data_d5   :   std_logic_vector(15 downto 0);	
	signal  r_data_d6   :   std_logic_vector(15 downto 0);
    signal  r_data_d7   :   std_logic_vector(15 downto 0);
    signal  r_data_d8   :   std_logic_vector(15 downto 0);
	
	signal  g_result_o	:   std_logic_vector(31 downto 0);
	signal  b_result_o	:   std_logic_vector(31 downto 0);
	signal  r_result_o	:   std_logic_vector(31 downto 0);	

	signal  g_result_out    :   std_logic_vector(11 downto 0);
	signal  b_result_out    :   std_logic_vector(11 downto 0);
	signal  r_result_out    :   std_logic_vector(11 downto 0);
	
	signal  vid_fvh_d1	:   std_logic_vector(2 downto 0);
	signal  vid_fvh_d2	:   std_logic_vector(2 downto 0);
	signal  vid_fvh_d3	:   std_logic_vector(2 downto 0);
	signal  vid_fvh_d4	:   std_logic_vector(2 downto 0);
	signal  vid_fvh_d5	:   std_logic_vector(2 downto 0);
	signal  vid_fvh_d6	:   std_logic_vector(2 downto 0);
	signal  vid_fvh_d7	:   std_logic_vector(2 downto 0);
	signal  vid_fvh_d8	:   std_logic_vector(2 downto 0);
    signal  vid_fvh_d9	:   std_logic_vector(2 downto 0);
    signal  vid_fvh_d10	:   std_logic_vector(2 downto 0);
    signal  vid_fvh_d11	:   std_logic_vector(2 downto 0);
    signal  vid_fvh_d12	:   std_logic_vector(2 downto 0);

    COMPONENT mult_16x16_ce
    PORT (
        CLK 	: IN STD_LOGIC;
        A   	: IN STD_LOGIC_VECTOR(15 DOWNTO 0);
        B   	: IN STD_LOGIC_VECTOR(15 DOWNTO 0);
        CE      : IN STD_LOGIC;
        P   	: OUT STD_LOGIC_VECTOR(31 DOWNTO 0)
    );
    END COMPONENT;
	
	COMPONENT hlg1000_io2o_lut
	PORT (
		clka 	: IN STD_LOGIC;
		ena 	: IN STD_LOGIC;
		addra 	: IN STD_LOGIC_VECTOR(11 DOWNTO 0);
		douta 	: OUT STD_LOGIC_VECTOR(15 DOWNTO 0)
	);
	END COMPONENT;

begin

    r_muliti	<= x"0434";  --  +0.2627*4095=1076
    g_muliti	<= x"0AD8";  --  +0.6780*4095=2776
    b_muliti	<= x"00F3";  --  +0.0593*4095=243

  	process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE = '1') then
				g_data	<= x"0" & iVID_GBR(35 downto 24);
                b_data  <= x"0" & iVID_GBR(23 downto 12);
                r_data  <= x"0" & iVID_GBR(11 downto 0);
			end if;
        end if;
    end process;
	
    array_g_inst1 : mult_16x16_ce
    PORT MAP (
        CLK     => iVID_CLK,
        A       => g_muliti,
        B       => g_data,
        CE      => iVID_CE,
        P       => g_result
    );

    array_b_inst1 : mult_16x16_ce
    PORT MAP (
        CLK     => iVID_CLK,
        A       => b_muliti,
        B       => b_data,
        CE      => iVID_CE,
        P       => b_result
    );
	
    array_r_inst1 : mult_16x16_ce
    PORT MAP (
        CLK     => iVID_CLK,
        A       => r_muliti,
        B       => r_data,
        CE      => iVID_CE,
        P       => r_result
    );	
	
    --  For Timing Stable
  	process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE = '1') then
				g_result_d1		<= g_result; 
                b_result_d1		<= b_result;
                r_result_d1		<= r_result;
			end if;
        end if;
    end process;	  

	process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE = '1') then
				g_result_d2		<= g_result_d1;
				br_result_d2 	<= b_result_d1 + r_result_d1;
				y_result		<= g_result_d2 + br_result_d2;
			end if;
        end if;
    end process;	

    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE = '1') then
                if(y_result(31)='1') then   
                    y_result_d1  <= (others=>'0');
                elsif(y_result(24)='1') then
                    y_result_d1  <= x"FFF";
                else
                    y_result_d1  <= y_result(23 downto 12);
                end if;
            end if;
        end if;
    end process;

	hlg1000_io2o_lut_i : hlg1000_io2o_lut
	PORT MAP (
		clka 	=> iVID_CLK,
		ena 	=> iVID_CE,
		addra 	=> y_result_d1,
		douta 	=> lut_out
	);

    --  For Timing Stable
  	process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE = '1') then
                lut_out_d1  <= lut_out;
			end if;
        end if;
    end process;	

	process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE = '1') then
				g_data_d1	<= g_data;
				g_data_d2	<= g_data_d1;
				g_data_d3	<= g_data_d2;
				g_data_d4	<= g_data_d3;
				g_data_d5	<= g_data_d4;
				g_data_d6	<= g_data_d5;
                g_data_d7	<= g_data_d6;
                g_data_d8	<= g_data_d7;
				
				b_data_d1	<= b_data;
				b_data_d2	<= b_data_d1;
				b_data_d3	<= b_data_d2;
				b_data_d4	<= b_data_d3;
				b_data_d5	<= b_data_d4;
				b_data_d6	<= b_data_d5;
                b_data_d7	<= b_data_d6;
                b_data_d8	<= b_data_d7;
				
				r_data_d1	<= r_data;
				r_data_d2	<= r_data_d1;
				r_data_d3	<= r_data_d2;
				r_data_d4	<= r_data_d3;
				r_data_d5	<= r_data_d4;
				r_data_d6	<= r_data_d5;
                r_data_d7	<= r_data_d6;
                r_data_d8	<= r_data_d7;
			end if;
        end if;
    end process;
	
    array_g_inst2 : mult_16x16_ce
    PORT MAP (
        CLK     => iVID_CLK,
        A       => lut_out_d1,
        B       => g_data_d8,
        CE      => iVID_CE,
        P       => g_result_o
    );

    array_b_inst2 : mult_16x16_ce
    PORT MAP (
        CLK     => iVID_CLK,
        A       => lut_out_d1,
        B       => b_data_d8,
        CE      => iVID_CE,
        P       => b_result_o
    );
	
    array_r_inst2 : mult_16x16_ce
    PORT MAP (
        CLK     => iVID_CLK,
        A       => lut_out_d1,
        B       => r_data_d8,
        CE      => iVID_CE,
        P       => r_result_o
    );	
	
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE = '1') then
                if(g_result_o(31)='1') then   
                    g_result_out  <= (others=>'0');
                elsif(g_result_o(24)='1') then
                    g_result_out  <= x"FFF";
                else
                    g_result_out  <= g_result_o(23 downto 12);
                end if;
                -----------------------------------------
                if(b_result_o(31)='1') then   
                    b_result_out  <= (others=>'0');
                elsif(b_result_o(24)='1') then
                    b_result_out  <= x"FFF";
                else
                    b_result_out  <= b_result_o(23 downto 12);
                end if;
                -----------------------------------------
                if(r_result_o(31)='1') then   
                    r_result_out  <= (others=>'0');
                elsif(r_result_o(24)='1') then
                    r_result_out  <= x"FFF";
                else
                    r_result_out  <= r_result_o(23 downto 12);
                end if;              
            end if;
        end if;
    end process;
    
	process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE = '1') then
                oVID_GBR    <= g_result_out & b_result_out & r_result_out;
			end if;
        end if;
    end process;	

	process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE = '1') then
				vid_fvh_d1		<= iVID_FVH;
				vid_fvh_d2		<= vid_fvh_d1;
				vid_fvh_d3		<= vid_fvh_d2;
				vid_fvh_d4		<= vid_fvh_d3;
				vid_fvh_d5		<= vid_fvh_d4;
				vid_fvh_d6		<= vid_fvh_d5;
				vid_fvh_d7		<= vid_fvh_d6;
				vid_fvh_d8		<= vid_fvh_d7;
                vid_fvh_d9		<= vid_fvh_d8;
                vid_fvh_d10		<= vid_fvh_d9;
                vid_fvh_d11		<= vid_fvh_d10;
                vid_fvh_d12		<= vid_fvh_d11;
				oVID_FVH		<= vid_fvh_d12;
			end if;
        end if;
    end process;	

end Behavioral;
