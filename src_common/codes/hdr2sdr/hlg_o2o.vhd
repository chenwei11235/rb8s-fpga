--*******************************************************************************************************************
-- Description:
--      
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2021/02/05  WJX         Initial version
--  1.2     2021/02/24  WJX         Add multiplier to Opt timing
--*******************************************************************************************************************
library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;
use IEEE.NUMERIC_STD.ALL;
library UNISIM;
use UNISIM.VComponents.all;

entity hlg_o2o is
port (
    iVID_CLK    : in    std_logic;
    iVID_CE     : in    std_logic;
    iVID_FVH    : in    std_logic_vector(2 downto 0);
    iVID_GBR    : in    std_logic_vector(35 downto 0);
    -- Control
    iBYPASS     : in    std_logic;
    oVID_CE     : out   std_logic;
    oVID_FVH    : out   std_logic_vector(2 downto 0); 
    oVID_HLG_O2O: out   std_logic_vector(35 downto 0)
);
end hlg_o2o;

architecture Behavioral of hlg_o2o is
    
    signal  b_scene     :   std_logic_vector(15 downto 0);
    signal  g_scene     :   std_logic_vector(15 downto 0);
    signal  r_scene     :   std_logic_vector(15 downto 0);
    
    signal  b_scene_d1  :   std_logic_vector(11 downto 0);
    signal  g_scene_d1  :   std_logic_vector(11 downto 0);
    signal  r_scene_d1  :   std_logic_vector(11 downto 0);
    
    signal  b_scene_d2  :   std_logic_vector(11 downto 0);
    signal  g_scene_d2  :   std_logic_vector(11 downto 0);
    signal  r_scene_d2  :   std_logic_vector(11 downto 0);
    
    signal  b_scene_d3  :   std_logic_vector(11 downto 0);
    signal  g_scene_d3  :   std_logic_vector(11 downto 0);
    signal  r_scene_d3  :   std_logic_vector(11 downto 0);
    
    signal  b_scene_d4  :   std_logic_vector(11 downto 0);
    signal  g_scene_d4  :   std_logic_vector(11 downto 0);
    signal  r_scene_d4  :   std_logic_vector(11 downto 0);
    
    signal  s2d_ceof_2627   :   std_logic_vector(15 downto 0);
    signal  s2d_ceof_6880   :   std_logic_vector(15 downto 0);
    signal  s2d_ceof_0593   :   std_logic_vector(15 downto 0);
    
    signal  ceof_multi_rs   :   std_logic_vector(31 downto 0);
    signal  ceof_multi_gs   :   std_logic_vector(31 downto 0);
    signal  ceof_multi_bs   :   std_logic_vector(31 downto 0);

    signal  ceof_multi_gs_d1   	:   std_logic_vector(31 downto 0);
    signal  ceof_multi_bs_rs_d1	:   std_logic_vector(31 downto 0);
	
    signal  sum_y_scene     :   std_logic_vector(31 downto 0);
    signal  sum_y_scene_clip:   std_logic_vector(15 downto 0);
    
    signal  iVID_FVH_d0     :   std_logic_vector(2 downto 0);
    signal  iVID_FVH_d1     :   std_logic_vector(2 downto 0);
    signal  iVID_FVH_d2     :   std_logic_vector(2 downto 0);
    signal  iVID_FVH_d3     :   std_logic_vector(2 downto 0);
    signal  iVID_FVH_d4     :   std_logic_vector(2 downto 0);
	signal  iVID_FVH_d5     :   std_logic_vector(2 downto 0);
    
    signal  iVID_CE_d0      :   std_logic;
    signal  iVID_CE_d1      :   std_logic;
    signal  iVID_CE_d2      :   std_logic;
    signal  iVID_CE_d3      :   std_logic;
    signal  iVID_CE_d4      :   std_logic;
	signal  iVID_CE_d5      :   std_logic;
    
    signal  s2d_o2o_ce      :   std_logic;
    signal  s2d_o2o_fvh     :   std_logic_vector(2 downto 0);
    signal  s2d_o2o_gbr     :   std_logic_vector(35 downto 0);
    
    signal  gbr_scene_clip  :   std_logic_vector(35 downto 0);
    
    COMPONENT mult_16x16
    PORT (
        CLK : IN STD_LOGIC;
        A   : IN STD_LOGIC_VECTOR(15 DOWNTO 0);
        B   : IN STD_LOGIC_VECTOR(15 DOWNTO 0);
        P   : OUT STD_LOGIC_VECTOR(31 DOWNTO 0)
    );
    END COMPONENT;
    
begin
    
    s2d_ceof_2627   <= x"0434"; --  1076
    s2d_ceof_6880   <= x"0AD8"; --  2776
    s2d_ceof_0593   <= x"00F3"; --  243
 
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            b_scene <= x"0" & iVID_GBR(23 downto 12);
            g_scene <= x"0" & iVID_GBR(35 downto 24);
            r_scene <= x"0" & iVID_GBR(11 downto 0);   

            iVID_FVH_d0 <= iVID_FVH;
            iVID_CE_d0  <= iVID_CE;
        end if;
    end process;
    
    
    s2d_ceof_g_inst : mult_16x16
    PORT MAP (
        CLK     => iVID_CLK,
        A       => s2d_ceof_6880,
        B       => g_scene,
        P       => ceof_multi_gs
    );
    
    s2d_ceof_b_inst : mult_16x16
    PORT MAP (
        CLK     => iVID_CLK,
        A       => s2d_ceof_0593,
        B       => b_scene,
        P       => ceof_multi_bs
    );
    
    s2d_ceof_r_inst : mult_16x16
    PORT MAP (
        CLK     => iVID_CLK,
        A       => s2d_ceof_2627,
        B       => r_scene,
        P       => ceof_multi_rs
    );

    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            iVID_FVH_d1     <= iVID_FVH_d0;
            iVID_FVH_d2     <= iVID_FVH_d1;
            
            iVID_CE_d1      <= iVID_CE_d0;
            iVID_CE_d2      <= iVID_CE_d1;
            
            r_scene_d1      <= r_scene(11 downto 0);
            g_scene_d1      <= g_scene(11 downto 0);
            b_scene_d1      <= b_scene(11 downto 0);
            r_scene_d2      <= r_scene_d1;
            g_scene_d2      <= g_scene_d1;
            b_scene_d2      <= b_scene_d1;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            ceof_multi_gs_d1	<= ceof_multi_gs;
			ceof_multi_bs_rs_d1	<= ceof_multi_bs + ceof_multi_rs;
			sum_y_scene 		<= ceof_multi_gs_d1 + ceof_multi_bs_rs_d1;
			
            iVID_CE_d3  	<= iVID_CE_d2;
			iVID_CE_d4  	<= iVID_CE_d3;
			
            iVID_FVH_d3 	<= iVID_FVH_d2;
			iVID_FVH_d4 	<= iVID_FVH_d3;
			
            r_scene_d3  	<= r_scene_d2;
			g_scene_d3  	<= g_scene_d2;
			b_scene_d3  	<= b_scene_d2;	
			r_scene_d4      <= r_scene_d3;	
			g_scene_d4      <= g_scene_d3;			
			b_scene_d4      <= b_scene_d3;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            sum_y_scene_clip <= sum_y_scene(27 downto 12);
            
            iVID_CE_d5      <= iVID_CE_d4;
            iVID_FVH_d5     <= iVID_FVH_d4;
            
            gbr_scene_clip  <= g_scene_d4 & b_scene_d4 & r_scene_d4;
        end if;
    end process;
    
    hlg_o2o_lut_inst : entity work.hlg_o2o_lut
    PORT MAP (
        iVID_CLK     => iVID_CLK,
        iVID_CE      => iVID_CE_d5,
        iVID_FVH     => iVID_FVH_d5,
        iVID_YS      => sum_y_scene_clip(11 downto 0),
        iVID_GBR     => gbr_scene_clip,
        
        oVID_CE      => s2d_o2o_ce,
        oVID_FVH     => s2d_o2o_fvh,
        oVID_HLG_O2O => s2d_o2o_gbr
    );
    
    ------------------------------------------------
    --      BYPASS OOTF
    ------------------------------------------------
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if(iBYPASS='1') then
                oVID_CE      <= iVID_CE;
                oVID_FVH     <= iVID_FVH;
                oVID_HLG_O2O <= iVID_GBR;
            else
                oVID_CE      <= s2d_o2o_ce;
                oVID_FVH     <= s2d_o2o_fvh;
                oVID_HLG_O2O <= s2d_o2o_gbr; 
            end if;
        end if;
    end process;


end Behavioral;
