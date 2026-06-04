--*******************************************************************************************************************
-- Description:
--      GBR to YUV Conversion
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.0     2021/04/25  CY        	Initial version
--*******************************************************************************************************************

library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

entity s2h_gbr2yuv is
port(
    iVID_CLK    : in    std_logic;
    iVID_CE     : in    std_logic;
    iVID_FVH    : in    std_logic_vector(2 downto 0);
    iVID_G      : in    std_logic_vector(11 downto 0);
    iVID_B     	: in    std_logic_vector(11 downto 0);
    iVID_R     	: in    std_logic_vector(11 downto 0);

    oVID_FVH    : out   std_logic_vector(2 downto 0);
	oVID_Y		: out   std_logic_vector(12 downto 0);
	oVID_Cb		: out   std_logic_vector(12 downto 0);
	oVID_Cr		: out   std_logic_vector(12 downto 0)
);
end s2h_gbr2yuv;

architecture rtl of s2h_gbr2yuv is

    signal  vid_fvh_d1  :   std_logic_vector(2 downto 0);
	signal  vid_fvh_d2  :   std_logic_vector(2 downto 0);
	signal  vid_fvh_d3  :   std_logic_vector(2 downto 0);
	signal  vid_fvh_d4  :   std_logic_vector(2 downto 0);
    signal  vid_fvh_d5  :   std_logic_vector(2 downto 0);
    signal  vid_fvh_d6  :   std_logic_vector(2 downto 0);
    
    signal  ceof_00		:   std_logic_vector(15 downto 0);
    signal  ceof_01     :   std_logic_vector(15 downto 0);
    signal  ceof_02     :   std_logic_vector(15 downto 0);
    signal  ceof_10     :   std_logic_vector(15 downto 0);
    signal  ceof_11     :   std_logic_vector(15 downto 0);
    signal  ceof_12     :   std_logic_vector(15 downto 0);
    signal  ceof_20     :   std_logic_vector(15 downto 0);
    signal  ceof_21     :   std_logic_vector(15 downto 0);
    signal  ceof_22     :   std_logic_vector(15 downto 0);
        
    signal  g_data      :   std_logic_vector(15 downto 0);
    signal  b_data      :   std_logic_vector(15 downto 0);
    signal  r_data      :   std_logic_vector(15 downto 0);

    signal  muliti_00   :   std_logic_vector(31 downto 0);
    signal  muliti_01   :   std_logic_vector(31 downto 0);
    signal  muliti_02   :   std_logic_vector(31 downto 0);	
    signal  muliti_10   :   std_logic_vector(31 downto 0);
    signal  muliti_11   :   std_logic_vector(31 downto 0);
    signal  muliti_12   :   std_logic_vector(31 downto 0);	
    signal  muliti_20   :   std_logic_vector(31 downto 0);	
    signal  muliti_21   :   std_logic_vector(31 downto 0);
    signal  muliti_22   :   std_logic_vector(31 downto 0);  

    signal  muliti_00_d1    :   std_logic_vector(15 downto 0);
    signal  muliti_01_d1    :   std_logic_vector(15 downto 0);
    signal  muliti_02_d1    :   std_logic_vector(15 downto 0);	
    signal  muliti_10_d1    :   std_logic_vector(15 downto 0);
    signal  muliti_11_d1    :   std_logic_vector(15 downto 0);
    signal  muliti_12_d1    :   std_logic_vector(15 downto 0);	
    signal  muliti_20_d1    :   std_logic_vector(15 downto 0);	
    signal  muliti_21_d1    :   std_logic_vector(15 downto 0);
    signal  muliti_22_d1    :   std_logic_vector(15 downto 0);  
                            
	signal  muliti_00_d2    :   std_logic_vector(15 downto 0);
	signal  muliti_12_d2    :   std_logic_vector(15 downto 0);
	signal  muliti_20_d2    :   std_logic_vector(15 downto 0);

	signal  muliti_01_02    :   std_logic_vector(15 downto 0);
	signal  muliti_10_11    :   std_logic_vector(15 downto 0);
	signal  muliti_21_22    :   std_logic_vector(15 downto 0);
	
    signal  sum_line0       :   std_logic_vector(15 downto 0);
    signal  sum_line1       :   std_logic_vector(15 downto 0);
    signal  sum_line2       :   std_logic_vector(15 downto 0);
	
	signal  sum_line0_signed   :   std_logic;
	signal  sum_line1_signed   :   std_logic;
	signal  sum_line2_signed   :   std_logic;
	
    
    COMPONENT mult_16x16_ce
    PORT (
        CLK : IN STD_LOGIC;
        A   : IN STD_LOGIC_VECTOR(15 DOWNTO 0);
        B   : IN STD_LOGIC_VECTOR(15 DOWNTO 0);
        CE  : IN STD_LOGIC;
        P   : OUT STD_LOGIC_VECTOR(31 DOWNTO 0)
    );
    END COMPONENT;
    
begin

    -- 4bit integer and 12bit fraction
    ceof_00 <= x"0434";  --  +0.2627
    ceof_01 <= x"0AD8";  --  +0.6780
    ceof_02 <= x"00F3";  --  +0.0593
    
    ceof_10 <= x"023C";  --  -0.1396
    ceof_11 <= x"05C4";  --  -0.3604
    ceof_12 <= x"0800";  --  +0.5000
    
    ceof_20 <= x"0800";  --  +0.5000
    ceof_21 <= x"075B";  --  -0.4598 
    ceof_22 <= x"00A5";  --  -0.0402

	process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                g_data	<= x"0" & iVID_G(11 downto 0);
                b_data  <= x"0" & iVID_B(11 downto 0);
                r_data  <= x"0" & iVID_R(11 downto 0);
            end if;
        end if;    
    end process;

    ---------------------------------------------
    -- array 00 01 02
    ---------------------------------------------
    array_00_inst : mult_16x16_ce
    PORT MAP (
        CLK     => iVID_CLK,
        A       => ceof_00,
        B       => r_data,
        CE      => iVID_CE,
        P       => muliti_00
    );
    
    array_01_inst : mult_16x16_ce
    PORT MAP (
        CLK     => iVID_CLK,
        A       => ceof_01,
        B       => g_data,
        CE      => iVID_CE,
        P       => muliti_01
    );
    
    array_02_inst : mult_16x16_ce
    PORT MAP (
        CLK     => iVID_CLK,
        A       => ceof_02,
        B       => b_data,
        CE      => iVID_CE,
        P       => muliti_02
    );
	
    ---------------------------------------------
    -- array 10 11 12
    ---------------------------------------------
    array_10_inst : mult_16x16_ce
    PORT MAP (
        CLK     => iVID_CLK,
        A       => ceof_10,
        B       => r_data,
        CE      => iVID_CE,
        P       => muliti_10
    );
    
    array_11_inst : mult_16x16_ce
    PORT MAP (
        CLK     => iVID_CLK,
        A       => ceof_11,
        B       => g_data,
        CE      => iVID_CE,
        P       => muliti_11
    );
    
    array_12_inst : mult_16x16_ce
    PORT MAP (
        CLK     => iVID_CLK,
        A       => ceof_12,
        B       => b_data,
        CE      => iVID_CE,
        P       => muliti_12
    );
	
    ---------------------------------------------
    -- array 20 21 22
    ---------------------------------------------
    array_20_inst : mult_16x16_ce
    PORT MAP (
        CLK     => iVID_CLK,
        A       => ceof_20,
        B       => r_data,
        CE      => iVID_CE,
        P       => muliti_20
    );
    
    array_21_inst : mult_16x16_ce
    PORT MAP (
        CLK     => iVID_CLK,
        A       => ceof_21,
        B       => g_data,
        CE      => iVID_CE,
        P       => muliti_21
    );
    
    array_22_inst : mult_16x16_ce
    PORT MAP (
        CLK     => iVID_CLK,
        A       => ceof_22,
        B       => b_data,
        CE      => iVID_CE,
        P       => muliti_22
    );

	process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                muliti_00_d1    <= muliti_00(27 downto 12);
                muliti_01_d1    <= muliti_01(27 downto 12);
                muliti_02_d1    <= muliti_02(27 downto 12);
                muliti_10_d1    <= muliti_10(27 downto 12);
                muliti_11_d1    <= muliti_11(27 downto 12);
                muliti_12_d1    <= muliti_12(27 downto 12);
                muliti_20_d1    <= muliti_20(27 downto 12);
                muliti_21_d1    <= muliti_21(27 downto 12);
                muliti_22_d1    <= muliti_22(27 downto 12);
            end if;
        end if;    
    end process;

    -------------------------------------
    --  adjust signed
    -------------------------------------
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                muliti_00_d2		<= muliti_00_d1;
                muliti_01_02 	    <= muliti_01_d1 + muliti_02_d1;
                
                sum_line0			<= muliti_00_d2 + muliti_01_02;
                sum_line0_signed	<= '0';
                
                ---------------------------------------------------
                muliti_12_d2		<= muliti_12_d1;
                muliti_10_11		<= muliti_10_d1 + muliti_11_d1;
                
                if(muliti_12_d2 < muliti_10_11) then
                    sum_line1 			<= muliti_10_11 - muliti_12_d2;
                    sum_line1_signed	<= '1';
                else
                    sum_line1 			<= muliti_12_d2 - muliti_10_11;
                    sum_line1_signed	<= '0';
                end if;
                
                ---------------------------------------------------
                muliti_20_d2		<= muliti_20_d1;
                muliti_21_22		<= muliti_21_d1 + muliti_22_d1;
                
                if(muliti_20_d2 < muliti_21_22) then
                    sum_line2 			<= muliti_21_22 - muliti_20_d2;
                    sum_line2_signed	<= '1';
                else
                    sum_line2 			<= muliti_20_d2 - muliti_21_22;
                    sum_line2_signed	<= '0';
                end if;
            end if;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                oVID_Y(11 downto 0)		<= sum_line0(11 downto 0);
                oVID_Cb(11 downto 0)	<= sum_line1(11 downto 0);
                oVID_Cr(11 downto 0)	<= sum_line2(11 downto 0);
                
                oVID_Y(12)	<= sum_line0_signed;
                oVID_Cb(12)	<= sum_line1_signed;
                oVID_Cr(12)	<= sum_line2_signed;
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
                oVID_FVH    <= vid_fvh_d6;
            end if;
        end if;    
    end process;

end rtl;

