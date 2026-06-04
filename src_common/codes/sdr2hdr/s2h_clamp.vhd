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

entity s2h_clamp is
port (
    iVID_CLK    	: in    std_logic;
	iVID_CE     	: in    std_logic;
    iVID_FVH    	: in    std_logic_vector(2 downto 0);
    iVID_Y    		: in    std_logic_vector(12 downto 0);
	iVID_Cb    		: in    std_logic_vector(12 downto 0);
	iVID_Cr    		: in    std_logic_vector(12 downto 0);
	iVID_YpHDR 		: in   	std_logic_vector(11 downto 0);
	iVID_Sc 		: in   	std_logic_vector(15 downto 0);	

    oVID_FVH    	: out   std_logic_vector(2 downto 0);
	oVID_CLAMP_Y  	: out   std_logic_vector(11 downto 0);
	oVID_CLAMP_Cb  	: out   std_logic_vector(11 downto 0);
	oVID_CLAMP_Cr  	: out   std_logic_vector(11 downto 0)
);
end s2h_clamp;

architecture Behavioral of s2h_clamp is

	signal  y_pie_hdr			:   std_logic_vector(15 downto 0);
	signal  y_pie_hdr_d1		:   std_logic_vector(15 downto 0);
	signal  y_pie_hdr_d2		:   std_logic_vector(15 downto 0);
	signal  y_pie_hdr_d3		:   std_logic_vector(15 downto 0);
	signal  y_pie_hdr_d4		:   std_logic_vector(15 downto 0);
    signal  y_pie_hdr_d5		:   std_logic_vector(15 downto 0);
	
	signal  sc					:   std_logic_vector(15 downto 0);
    signal  cb_pie				:   std_logic_vector(15 downto 0);
	signal  cr_pie				:   std_logic_vector(15 downto 0);
	signal  cb_pie_hdr			:   std_logic_vector(31 downto 0);
	signal  cr_pie_hdr			:   std_logic_vector(31 downto 0);
	
	signal  cb_pie_signed		:   std_logic;
	signal  cb_pie_signed_d1	:   std_logic;
	signal  cb_pie_signed_d2	:   std_logic;
	signal  cb_pie_signed_d3	:   std_logic;
	signal  cb_pie_signed_d4	:   std_logic;
    signal  cb_pie_signed_d5	:   std_logic;
	
	signal  cr_pie_signed		:   std_logic;
	signal  cr_pie_signed_d1	:   std_logic;
	signal  cr_pie_signed_d2	:   std_logic;
	signal  cr_pie_signed_d3	:   std_logic;
	signal  cr_pie_signed_d4	:   std_logic;
    signal  cr_pie_signed_d5	:   std_logic;
	
	signal  hex_1_4746 			:   std_logic_vector(15 downto 0);
	signal  hex_0_16455			:   std_logic_vector(15 downto 0);
	signal  hex_0_57135			:   std_logic_vector(15 downto 0);
	signal  hex_1_8814 			:   std_logic_vector(15 downto 0);
	
	signal  cr_pie_hdr_1_4746	:   std_logic_vector(31 downto 0);
	signal  cb_pie_hdr_0_16455	:   std_logic_vector(31 downto 0);
	signal  cr_pie_hdr_0_57135	:   std_logic_vector(31 downto 0);
	signal  cb_pie_hdr_1_8814	:   std_logic_vector(31 downto 0);

	signal  cr_pie_hdr_1_4746_d1	:   std_logic_vector(15 downto 0);
	signal  cb_pie_hdr_0_16455_d1	:   std_logic_vector(15 downto 0);
	signal  cr_pie_hdr_0_57135_d1	:   std_logic_vector(15 downto 0);
	signal  cb_pie_hdr_1_8814_d1	:   std_logic_vector(15 downto 0);
	
	signal  clamp_y_count		:   std_logic_vector(15 downto 0);
	signal  clamp_cb_count		:   std_logic_vector(15 downto 0);
	signal  clamp_cr_count		:   std_logic_vector(15 downto 0);
	
	signal	vid_fvh_d1			:   std_logic_vector(2 downto 0);
	signal	vid_fvh_d2			:   std_logic_vector(2 downto 0);
	signal	vid_fvh_d3			:   std_logic_vector(2 downto 0);
	signal	vid_fvh_d4			:   std_logic_vector(2 downto 0);
	signal	vid_fvh_d5			:   std_logic_vector(2 downto 0);
    signal	vid_fvh_d6			:   std_logic_vector(2 downto 0);
	
	COMPONENT mult_16x16_ce
    PORT (
        CLK : IN STD_LOGIC;
        A   : IN STD_LOGIC_VECTOR(15 DOWNTO 0);
        B   : IN STD_LOGIC_VECTOR(15 DOWNTO 0);
        CE  : IN STD_LOGIC;
        P   : OUT STD_LOGIC_VECTOR(31 DOWNTO 0)
    );
    END COMPONENT;
	
	COMPONENT divider_16v16
	PORT (
		aclk : IN STD_LOGIC;
		s_axis_divisor_tvalid : IN STD_LOGIC;
		s_axis_divisor_tdata : IN STD_LOGIC_VECTOR(15 DOWNTO 0);
		s_axis_dividend_tvalid : IN STD_LOGIC;
		s_axis_dividend_tdata : IN STD_LOGIC_VECTOR(15 DOWNTO 0);
		m_axis_dout_tvalid : OUT STD_LOGIC;
		m_axis_dout_tdata : OUT STD_LOGIC_VECTOR(31 DOWNTO 0)
	  );
	END COMPONENT;
	
begin

	y_pie_hdr	<= x"0" & iVID_YpHDR; 
	sc 			<= iVID_Sc;
	cb_pie		<= x"0" & iVID_Cb(11 downto 0);
	cr_pie		<= x"0" & iVID_Cr(11 downto 0);

	cb_pie_signed	<= iVID_Cb(12);
	cr_pie_signed	<= iVID_Cr(12);

	--------------------------------------------------------
    -- chroma mapping
    --------------------------------------------------------

	cb_pie_hdr_inst : mult_16x16_ce
    PORT MAP (
        CLK     => iVID_CLK,
        A       => sc,
        B       => cb_pie,
        CE      => iVID_CE,
        P       => cb_pie_hdr
    );
	
	cr_pie_hdr_inst : mult_16x16_ce
    PORT MAP (
        CLK     => iVID_CLK,
        A       => sc,
        B       => cr_pie,
        CE      => iVID_CE,
        P       => cr_pie_hdr
    );
	
	process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                cb_pie_signed_d1	<= cb_pie_signed;
                cb_pie_signed_d2	<= cb_pie_signed_d1;
                
                cr_pie_signed_d1	<= cr_pie_signed;
                cr_pie_signed_d2	<= cr_pie_signed_d1;
                
                y_pie_hdr_d1		<= y_pie_hdr;
                y_pie_hdr_d2		<= y_pie_hdr_d1;
            end if;
        end if;    
    end process;
	
	--------------------------------------------------------
    -- clamp_count
    --------------------------------------------------------
	hex_1_4746 	<= x"1796";  --  +1.4746 * 4095
	hex_0_16455	<= x"02A2";  --  -0.16455 * 4095
	hex_0_57135 <= x"0924";  --  -0.57135 * 4095
	hex_1_8814 	<= x"1E18";  --  +1.8814 * 4095
	
	hex_1_4746_inst : mult_16x16_ce
    PORT MAP (
        CLK     => iVID_CLK,
        A       => hex_1_4746,
        B       => cr_pie_hdr(27 downto 12),
        CE      => iVID_CE,
        P       => cr_pie_hdr_1_4746
    );
	
	hex_0_16455_inst : mult_16x16_ce
    PORT MAP (
        CLK     => iVID_CLK,
        A       => hex_0_16455,
        B       => cb_pie_hdr(27 downto 12),
        CE      => iVID_CE,
        P       => cb_pie_hdr_0_16455
    );
	
	hex_0_57135_inst : mult_16x16_ce
    PORT MAP (
        CLK     => iVID_CLK,
        A       => hex_0_57135,
        B       => cr_pie_hdr(27 downto 12),
        CE      => iVID_CE,
        P       => cr_pie_hdr_0_57135
    );

	hex_1_8814_inst : mult_16x16_ce
    PORT MAP (
        CLK     => iVID_CLK,
        A       => hex_1_8814,
        B       => cb_pie_hdr(27 downto 12),
        CE      => iVID_CE,
        P       => cb_pie_hdr_1_8814
    );

	process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                cb_pie_signed_d3	<= cb_pie_signed_d2;
                cb_pie_signed_d4	<= cb_pie_signed_d3;
                cb_pie_signed_d5	<= cb_pie_signed_d4;
                
                cr_pie_signed_d3	<= cr_pie_signed_d2;
                cr_pie_signed_d4	<= cr_pie_signed_d3;
                cr_pie_signed_d5	<= cr_pie_signed_d4;
                
                y_pie_hdr_d3		<= y_pie_hdr_d2;
                y_pie_hdr_d4		<= y_pie_hdr_d3;
                y_pie_hdr_d5		<= y_pie_hdr_d4;
            end if;
        end if;    
    end process;

	process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                cr_pie_hdr_1_4746_d1    <= cr_pie_hdr_1_4746(27 downto 12);
                cb_pie_hdr_0_16455_d1   <= cb_pie_hdr_0_16455(27 downto 12);
                cr_pie_hdr_0_57135_d1   <= cr_pie_hdr_0_57135(27 downto 12);
                cb_pie_hdr_1_8814_d1    <= cb_pie_hdr_1_8814(27 downto 12);
            end if;
        end if;    
    end process;

	process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                if (cr_pie_signed_d5 = '1') then
                    clamp_y_count	<= y_pie_hdr_d5 - cr_pie_hdr_1_4746_d1;
                else
                    clamp_y_count	<= y_pie_hdr_d5 + cr_pie_hdr_1_4746_d1;
                end if;
                
                --------------------------------------
                if (cb_pie_signed_d5 = '1' and cr_pie_signed_d5 = '0') then
                    clamp_cb_count	<= y_pie_hdr_d5 + cb_pie_hdr_0_16455_d1 - cr_pie_hdr_0_57135_d1;
                elsif (cb_pie_signed_d5 = '0' and cr_pie_signed_d5 = '1') then
                    clamp_cb_count	<= y_pie_hdr_d5 - cb_pie_hdr_0_16455_d1 + cr_pie_hdr_0_57135_d1;
                elsif (cb_pie_signed_d5 = '1' and cr_pie_signed_d5 = '1') then
                    clamp_cb_count	<= y_pie_hdr_d5 + cb_pie_hdr_0_16455_d1 + cr_pie_hdr_0_57135_d1;
                else
                    clamp_cb_count	<= y_pie_hdr_d5 - cb_pie_hdr_0_16455_d1 - cr_pie_hdr_0_57135_d1;
                end if;
                
                --------------------------------------
                if (cb_pie_signed_d5 = '1') then
                    clamp_cr_count	<= y_pie_hdr_d5 - cb_pie_hdr_1_8814_d1;
                else
                    clamp_cr_count	<= y_pie_hdr_d5 + cb_pie_hdr_1_8814_d1;
                end if;
            end if;
        end if;    
    end process;
	
	process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                if (clamp_y_count(15) = '1') then
                    oVID_CLAMP_Y	<= (others=>'0');
                elsif (clamp_y_count(11 downto 0) > x"FA0") then 
                    oVID_CLAMP_Y	<= x"FA0";
                else 
                    oVID_CLAMP_Y	<= clamp_y_count(11 downto 0);
                end if;
                
                --------------------------------------
                if (clamp_cb_count(15) = '1') then
                    oVID_CLAMP_Cb	<= (others=>'0');
                elsif (clamp_cb_count(11 downto 0) > x"FA0") then 
                    oVID_CLAMP_Cb	<= x"FA0";
                else 
                    oVID_CLAMP_Cb	<= clamp_cb_count(11 downto 0);
                end if;
                
                --------------------------------------
                if (clamp_cr_count(15) = '1') then
                    oVID_CLAMP_Cr	<= (others=>'0');
                elsif (clamp_cr_count(11 downto 0) > x"FA0") then 
                    oVID_CLAMP_Cr	<= x"FA0";
                else 
                    oVID_CLAMP_Cr	<= clamp_cr_count(11 downto 0);
                end if;		
            end if;
	    end if;
    end process;
	
	process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
			if (iVID_CE='1') then
                vid_fvh_d1	<= iVID_FVH;
                vid_fvh_d2	<= vid_fvh_d1;
                vid_fvh_d3	<= vid_fvh_d2;
                vid_fvh_d4	<= vid_fvh_d3;
                vid_fvh_d5	<= vid_fvh_d4;
                vid_fvh_d6	<= vid_fvh_d5;
                oVID_FVH	<= vid_fvh_d6;
            end if;
        end if;    
    end process;

end Behavioral;
