----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 2021/06/01 10:14:47
-- Design Name: 
-- Module Name: p2h_pq_e2o_lut - Behavioral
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

entity p2h_pq_e2o_lut is
port (
    iVID_CLK    : in    std_logic;
    iVID_CE     : in    std_logic;
    iVID_FVH    : in    std_logic_vector(2 downto 0);
    iVID_GBR    : in    std_logic_vector(35 downto 0);
    
    oVID_FVH    : out   std_logic_vector(2 downto 0); 
    oVID_GBR    : out   std_logic_vector(35 downto 0)
);
end p2h_pq_e2o_lut;

architecture Behavioral of p2h_pq_e2o_lut is

    --type tD11_x3 is array (0 to 2) of std_logic_vector(10 downto 0);
	type tD12_x3 is array (0 to 2) of std_logic_vector(11 downto 0);
    signal  lut_ram_raddr  :   tD12_x3;
    signal  lut_ram_rdata  :   tD12_x3;
    
    signal  lut_ram_rdata_2 :   std_logic_vector(11 downto 0);
    signal  lut_ram_rdata_1 :   std_logic_vector(11 downto 0);
    signal  lut_ram_rdata_0 :   std_logic_vector(11 downto 0);
    
    signal  vid_fvh_d1     :   std_logic_vector(2 downto 0);
    signal  vid_fvh_d2     :   std_logic_vector(2 downto 0);
    signal  vid_fvh_d3     :   std_logic_vector(2 downto 0);
    signal  vid_fvh_d4     :   std_logic_vector(2 downto 0);
	
	COMPONENT pq_e2o_lut
	PORT (
		clka : IN STD_LOGIC;
		ena : IN STD_LOGIC;
		addra : IN STD_LOGIC_VECTOR(11 DOWNTO 0);
		douta : OUT STD_LOGIC_VECTOR(11 DOWNTO 0)
	);
	END COMPONENT;

begin
	
	process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE = '1') then
				lut_ram_raddr(0) <= iVID_GBR(11 downto 0);
				lut_ram_raddr(1) <= iVID_GBR(23 downto 12);
				lut_ram_raddr(2) <= iVID_GBR(35 downto 24);
			end if;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
			if (iVID_CE = '1') then
				vid_fvh_d1  <= iVID_FVH;
				vid_fvh_d2  <= vid_fvh_d1;
				vid_fvh_d3  <= vid_fvh_d2;
                vid_fvh_d4  <= vid_fvh_d3;
				oVID_FVH    <= vid_fvh_d4;
			end if;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
			if (iVID_CE = '1') then
                lut_ram_rdata_2 <= lut_ram_rdata(2);
                lut_ram_rdata_1 <= lut_ram_rdata(1);
                lut_ram_rdata_0 <= lut_ram_rdata(0);
                
				oVID_GBR        <= lut_ram_rdata_2 & lut_ram_rdata_1 & lut_ram_rdata_0;
			end if;
        end if;
    end process;
	
    ----------------------------------------------
    --  EOTF : PQ1000 convert elect to optical
    ----------------------------------------------
	pq_e2o_lut_g : pq_e2o_lut
	PORT MAP (
		clka 	=> iVID_CLK,
		ena 	=> iVID_CE,
		addra 	=> lut_ram_raddr(2),
		douta 	=> lut_ram_rdata(2)
	);
	
	pq_e2o_lut_b : pq_e2o_lut
	PORT MAP (
		clka 	=> iVID_CLK,
		ena 	=> iVID_CE,
		addra 	=> lut_ram_raddr(1),
		douta 	=> lut_ram_rdata(1)
	);
	
	pq_e2o_lut_r : pq_e2o_lut
	PORT MAP (
		clka 	=> iVID_CLK,
		ena 	=> iVID_CE,
		addra 	=> lut_ram_raddr(0),
		douta 	=> lut_ram_rdata(0)
	);


end Behavioral;
