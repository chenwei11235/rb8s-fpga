----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 2021/05/25 16:06:49
-- Design Name: 
-- Module Name: PQ_to_HLG_top - Behavioral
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

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

entity PQ_to_HLG_top is
port (
    iBYPASS     : in    std_logic;	-- Control
    iPQ2HLG_EN 	: in    std_logic;	-- Control
    
	iVID_CLK    : in    std_logic;
    iVID_CE     : in    std_logic;
    iVID_FVH    : in    std_logic_vector(2 downto 0);
    iVID_GBR    : in    std_logic_vector(35 downto 0);
    
    oVID_FVH    : out   std_logic_vector(2 downto 0); 
    oVID_GBR    : out   std_logic_vector(35 downto 0)
);
end PQ_to_HLG_top;

architecture Behavioral of PQ_to_HLG_top is

	signal	pq_e2o_fvh		:   std_logic_vector(2 downto 0);
	signal  pq_e2o_gbr		:   std_logic_vector(35 downto 0);

	signal	pq_e2o_fvh_d1	:   std_logic_vector(2 downto 0);
	signal  pq_e2o_gbr_d1	:   std_logic_vector(35 downto 0);
    
	signal	hlg_io2o_fvh	:   std_logic_vector(2 downto 0);
	signal	hlg_io2o_gbr	:   std_logic_vector(35 downto 0);

	signal	hlg_io2o_fvh_d1	:   std_logic_vector(2 downto 0);
	signal	hlg_io2o_gbr_d1	:   std_logic_vector(35 downto 0);

	signal	hlg_o2e_fvh	    :   std_logic_vector(2 downto 0);
	signal	hlg_o2e_gbr	    :   std_logic_vector(35 downto 0);

begin 
     
	---------------------------------------------------
    --  PQ1000-OETF：lut
    ---------------------------------------------------
    p2h_pq_e2o :  entity work.p2h_pq_e2o_lut
    port map(
        iVID_CLK	=> iVID_CLK,
        iVID_CE		=> iVID_CE,
        iVID_FVH	=> iVID_FVH,
        iVID_GBR	=> iVID_GBR,
        
        oVID_FVH	=> pq_e2o_fvh, 
        oVID_GBR	=> pq_e2o_gbr
    );
	
    --  For Timing Stable
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                pq_e2o_fvh_d1   <= pq_e2o_fvh;
                pq_e2o_gbr_d1   <= pq_e2o_gbr;
            end if;
        end if;    
    end process;
    
	---------------------------------------------------
    --  The inverse of HLG OOTF ：lut
    ---------------------------------------------------	
	p2h_hlg_io2o :  entity work.p2h_hlg_io2o_lut
	port map(
        iVID_CLK	=> iVID_CLK,
        iVID_CE		=> iVID_CE,
        iVID_FVH	=> pq_e2o_fvh_d1,
        iVID_GBR	=> pq_e2o_gbr_d1,
        
        oVID_FVH	=> hlg_io2o_fvh, 
        oVID_GBR	=> hlg_io2o_gbr
    );

    --  For Timing Stable
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                hlg_io2o_fvh_d1   <= hlg_io2o_fvh;
                hlg_io2o_gbr_d1   <= hlg_io2o_gbr;
            end if;
        end if;    
    end process;

	----------------------------------------------------------------------------------
    -- R'G'B' to RGB (gamma correction)
    ----------------------------------------------------------------------------------
	p2h_hlg_o2e: entity work.hlg_o2e_2048
	port map(
		iBYPASS     => '0',
        iSDR2HDR_EN => '1',
        
        iVID_CLK	=> iVID_CLK,
		iVID_CE     => iVID_CE,
		iVID_FVH    => hlg_io2o_fvh_d1,
		iVID_GBR    => hlg_io2o_gbr_d1,
        
		oVID_FVH    => hlg_o2e_fvh,
		oVID_GBR	=> hlg_o2e_gbr
	);

	--  For Timing Stable
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE = '1') then
				if(iPQ2HLG_EN = '0' or iBYPASS = '1') then
					oVID_FVH	<= iVID_FVH;
					oVID_GBR	<= iVID_GBR;
				else
                    oVID_FVH	<= hlg_o2e_fvh; 
					oVID_GBR	<= hlg_o2e_gbr;
				end if;
			end if;
        end if;
    end process;
	

end Behavioral;
