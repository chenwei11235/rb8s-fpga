--*******************************************************************************************************************
-- Description:
--      
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.0     2021/04/25  CY         	Initial version
--*******************************************************************************************************************
library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;
use IEEE.NUMERIC_STD.ALL;
library UNISIM;
use UNISIM.VComponents.all;

entity s2h_y_pie_hdr is
port (
    iVID_CLK    : in    std_logic;
	iVID_CE     : in    std_logic;
    iVID_FVH    : in    std_logic_vector(2 downto 0);
    iVID_Y    	: in    std_logic_vector(12 downto 0);
	iVID_Cb    	: in    std_logic_vector(12 downto 0);
	iVID_Cr    	: in    std_logic_vector(12 downto 0);
    
    oVID_FVH    : out   std_logic_vector(2 downto 0);
	oVID_Y    	: out   std_logic_vector(12 downto 0);
	oVID_Cb    	: out   std_logic_vector(12 downto 0);
	oVID_Cr    	: out   std_logic_vector(12 downto 0);	
	oVID_YpHDR 	: out   std_logic_vector(11 downto 0);
	oVID_Sc 	: out   std_logic_vector(15 downto 0)
);
end s2h_y_pie_hdr;

architecture Behavioral of s2h_y_pie_hdr is

    --type tD12_x2 is array (0 to 1) of std_logic_vector(11 downto 0);
    
    signal  lut_ram_raddr_0 :   std_logic_vector(10 downto 0);
    signal  lut_ram_raddr_1 :   std_logic_vector(11 downto 0);
    signal  lut_ram_rdata_0 :   std_logic_vector(11 downto 0);
    signal  lut_ram_rdata_1 :   std_logic_vector(15 downto 0);

    signal  vid_fvh_d1     	:   std_logic_vector(2 downto 0);
    signal  vid_fvh_d2     	:   std_logic_vector(2 downto 0);
    signal  vid_fvh_d3     	:   std_logic_vector(2 downto 0);

	signal  vid_y_d1     	:   std_logic_vector(12 downto 0);
	signal  vid_y_d2     	:   std_logic_vector(12 downto 0);
	signal  vid_y_d3     	:   std_logic_vector(12 downto 0);
	
	signal  vid_cb_d1     	:   std_logic_vector(12 downto 0);
	signal  vid_cb_d2     	:   std_logic_vector(12 downto 0);
	signal  vid_cb_d3     	:   std_logic_vector(12 downto 0);
	
	signal  vid_cr_d1     	:   std_logic_vector(12 downto 0);
	signal  vid_cr_d2     	:   std_logic_vector(12 downto 0);
	signal  vid_cr_d3     	:   std_logic_vector(12 downto 0);	
    
    COMPONENT s2h_y_pie_hdr_lut
    PORT (
        clka    : IN STD_LOGIC;
        ena     : IN STD_LOGIC;
        addra   : IN STD_LOGIC_VECTOR(10 DOWNTO 0);
        douta   : OUT STD_LOGIC_VECTOR(11 DOWNTO 0)
    );
    END COMPONENT;

    COMPONENT s2h_sc_lut
    PORT (
        clka    : IN STD_LOGIC;
        ena     : IN STD_LOGIC;
        addra   : IN STD_LOGIC_VECTOR(11 DOWNTO 0);
        douta   : OUT STD_LOGIC_VECTOR(15 DOWNTO 0)
    );
    END COMPONENT;
    
begin

    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                lut_ram_raddr_0	<= iVID_Y(11 DOWNTO 1);
                lut_ram_raddr_1	<= iVID_Y(11 DOWNTO 0);
            end if;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                oVID_YpHDR		<= lut_ram_rdata_0;
                oVID_Sc			<= lut_ram_rdata_1;
            end if;
        end if;   
    end process;

    ----------------------------------------------
    s2h_y_pie_hdr_lut_inst : s2h_y_pie_hdr_lut
    PORT MAP (
        clka    => iVID_CLK,
        ena     => iVID_CE,
        addra   => lut_ram_raddr_0,
        douta   => lut_ram_rdata_0
    );

    s2h_sc_lut_inst : s2h_sc_lut
    PORT MAP (
        clka    => iVID_CLK,
        ena     => iVID_CE,
        addra   => lut_ram_raddr_1,
        douta   => lut_ram_rdata_1
    );
	
	----------------------------------------------
	process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                vid_fvh_d1  <= iVID_FVH;
                vid_fvh_d2  <= vid_fvh_d1;
                vid_fvh_d3  <= vid_fvh_d2;
                oVID_FVH    <= vid_fvh_d3;
                
                vid_y_d1  	<= iVID_Y;
                vid_y_d2  	<= vid_y_d1;
                vid_y_d3  	<= vid_y_d2;
                oVID_Y    	<= vid_y_d3;
                
                vid_cb_d1  	<= iVID_Cb;
                vid_cb_d2  	<= vid_cb_d1;
                vid_cb_d3  	<= vid_cb_d2;
                oVID_Cb    	<= vid_cb_d3;
                
                vid_cr_d1  	<= iVID_Cr;
                vid_cr_d2  	<= vid_cr_d1;
                vid_cr_d3  	<= vid_cr_d2;
                oVID_Cr    	<= vid_cr_d3;
            end if;
        end if;
    end process;

end Behavioral;