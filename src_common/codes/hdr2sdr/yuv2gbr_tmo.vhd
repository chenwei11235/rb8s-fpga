--*******************************************************************************************************************
-- Description:
--      YUV 444 to GBR 444 Conversion
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2021/02/09  WJX        Initial version
--*******************************************************************************************************************

library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

entity yuv2gbr_tmo is
port(
    iVID_CLK    : in    std_logic;
    iVID_CE     : in    std_logic;
    iVID_FVH    : in    std_logic_vector(2 downto 0);
    --  1bit sign and 3bit integer and 12 bit fraction
    iVID_Y      : in    std_logic_vector(15 downto 0);
    iVID_CB     : in    std_logic_vector(15 downto 0);
    iVID_CR     : in    std_logic_vector(15 downto 0);

    oVID_CE     : out   std_logic;
    oVID_FVH    : out   std_logic_vector(2 downto 0);
    oVID_GBR    : out   std_logic_vector(35 downto 0)
);
end yuv2gbr_tmo;

architecture rtl of yuv2gbr_tmo is
    
    signal  bt2020_ceof_00      :   std_logic_vector(15 downto 0);
    signal  bt2020_ceof_01      :   std_logic_vector(15 downto 0);
    signal  bt2020_ceof_02      :   std_logic_vector(15 downto 0);
    signal  bt2020_ceof_10      :   std_logic_vector(15 downto 0);
    signal  bt2020_ceof_11      :   std_logic_vector(15 downto 0);
    signal  bt2020_ceof_12      :   std_logic_vector(15 downto 0);
    signal  bt2020_ceof_20      :   std_logic_vector(15 downto 0);
    signal  bt2020_ceof_21      :   std_logic_vector(15 downto 0);
    signal  bt2020_ceof_22      :   std_logic_vector(15 downto 0);
        
    signal  bt2020_y_u          :   std_logic_vector(15 downto 0);
    signal  bt2020_cb_u         :   std_logic_vector(15 downto 0);
    signal  bt2020_cr_u         :   std_logic_vector(15 downto 0);
        
    signal  bt2020_y_p0n1       :   std_logic;
    signal  bt2020_cb_p0n1      :   std_logic;
    signal  bt2020_cr_p0n1      :   std_logic;
    
    signal  iVID_CE_d1          :   std_logic;
    signal  iVID_CE_d2          :   std_logic;
    signal  iVID_CE_d3          :   std_logic;
    signal  iVID_CE_d4          :   std_logic;
    signal  iVID_CE_d5          :   std_logic;
	signal  iVID_CE_d6          :   std_logic;
	
    signal  iVID_FVH_d1         :   std_logic_vector(2 downto 0);
    signal  iVID_FVH_d2         :   std_logic_vector(2 downto 0);
    signal  iVID_FVH_d3         :   std_logic_vector(2 downto 0);
    signal  iVID_FVH_d4         :   std_logic_vector(2 downto 0);
    signal  iVID_FVH_d5         :   std_logic_vector(2 downto 0);
	signal  iVID_FVH_d6         :   std_logic_vector(2 downto 0);
    
    signal  bt2020_sum_00    	:   std_logic_vector(31 downto 0);
    signal  bt2020_sum_01    	:   std_logic_vector(31 downto 0);
    signal  bt2020_sum_02    	:   std_logic_vector(31 downto 0);
    signal  bt2020_sum_00_d1   	:   std_logic_vector(31 downto 0);
    signal  bt2020_sum_01_02_d1 :   std_logic_vector(31 downto 0);
	
    signal  bt2020_sum_10    	:   std_logic_vector(31 downto 0);
    signal  bt2020_sum_11    	:   std_logic_vector(31 downto 0);
    signal  bt2020_sum_12    	:   std_logic_vector(31 downto 0);
    signal  bt2020_sum_10_d1    :   std_logic_vector(31 downto 0);
    signal  bt2020_sum_11_12_d1 :   std_logic_vector(31 downto 0);
	
    signal  bt2020_sum_20    	:   std_logic_vector(31 downto 0);
    signal  bt2020_sum_21    	:   std_logic_vector(31 downto 0);
    signal  bt2020_sum_22    	:   std_logic_vector(31 downto 0);
    signal  bt2020_sum_20_d1    :   std_logic_vector(31 downto 0);
    signal  bt2020_sum_21_22_d1 :   std_logic_vector(31 downto 0);
    
    signal  bt2020_signed_00    :   std_logic;
    signal  bt2020_signed_01    :   std_logic;
    signal  bt2020_signed_02    :   std_logic;
    signal  bt2020_signed_10    :   std_logic;
    signal  bt2020_signed_11    :   std_logic;
    signal  bt2020_signed_12    :   std_logic;
    signal  bt2020_signed_20    :   std_logic;
    signal  bt2020_signed_21    :   std_logic;
    signal  bt2020_signed_22    :   std_logic;
    
    signal  bt2020_signed_00_d1 :   std_logic;
    signal  bt2020_signed_01_d1 :   std_logic;
    signal  bt2020_signed_02_d1 :   std_logic;
    signal  bt2020_signed_10_d1 :   std_logic;
    signal  bt2020_signed_11_d1 :   std_logic;
    signal  bt2020_signed_12_d1 :   std_logic;
    signal  bt2020_signed_20_d1 :   std_logic;
    signal  bt2020_signed_21_d1 :   std_logic;
    signal  bt2020_signed_22_d1 :   std_logic; 

    signal  bt2020_signed_00_d2 :   std_logic;
    signal  bt2020_signed_01_d2 :   std_logic;
    signal  bt2020_signed_02_d2 :   std_logic;
    signal  bt2020_signed_10_d2 :   std_logic;
    signal  bt2020_signed_11_d2 :   std_logic;
    signal  bt2020_signed_12_d2 :   std_logic;
    signal  bt2020_signed_20_d2 :   std_logic;
    signal  bt2020_signed_21_d2 :   std_logic;
    signal  bt2020_signed_22_d2 :   std_logic; 
    
    signal  bt2020_sum_line0    :   std_logic_vector(31 downto 0);
    signal  bt2020_sum_line1    :   std_logic_vector(31 downto 0);
    signal  bt2020_sum_line2    :   std_logic_vector(31 downto 0);
    
    signal  bt2020_sum_line0_d1 :   std_logic_vector(31 downto 0);
    signal  bt2020_sum_line1_d1 :   std_logic_vector(31 downto 0);
    signal  bt2020_sum_line2_d1 :   std_logic_vector(31 downto 0);
    
    signal  bt2020_sum_line0_clip :   std_logic_vector(31 downto 0);
    signal  bt2020_sum_line1_clip :   std_logic_vector(31 downto 0);
    signal  bt2020_sum_line2_clip :   std_logic_vector(31 downto 0);
    
    COMPONENT mult_16x16
    PORT (
        CLK : IN STD_LOGIC;
        A   : IN STD_LOGIC_VECTOR(15 DOWNTO 0);
        B   : IN STD_LOGIC_VECTOR(15 DOWNTO 0);
        P   : OUT STD_LOGIC_VECTOR(31 DOWNTO 0)
    );
    END COMPONENT;
    
begin

    --  4bit integer and 12bit fraction
    bt2020_ceof_00 <= x"0FFF";  --  +1.0
    bt2020_ceof_01 <= x"0000";  --   0.0
    bt2020_ceof_02 <= x"1796";  --  +1.4746
    
    bt2020_ceof_10 <= x"0FFF";  --  +1.0
    bt2020_ceof_11 <= x"02A2";  --  -0.164553   --  is negetive
    bt2020_ceof_12 <= x"0924";  --  -571353     --  is negetive
    
    bt2020_ceof_20 <= x"0FFF";  --  +1.0
    bt2020_ceof_21 <= x"1E18";  --  +1.8814 
    bt2020_ceof_22 <= x"0000";  --   0.0
    
    --  data value split sign to unsign
    bt2020_y_u     <= "0" & iVID_Y(14 downto 0);
    bt2020_cb_u    <= "0" & iVID_CB(14 downto 0);
    bt2020_cr_u    <= "0" & iVID_CR(14 downto 0);
    
    --  split signed
    bt2020_y_p0n1  <= iVID_Y(15);   --  always '0' is positive
    bt2020_cb_p0n1 <= iVID_CB(15);
    bt2020_cr_p0n1 <= iVID_CR(15);
    
    ---------------------------------------------
    -- array 00 01 02
    ---------------------------------------------
    array_00_inst : mult_16x16
    PORT MAP (
        CLK     => iVID_CLK,
        A       => bt2020_ceof_00,
        B       => bt2020_y_u,
        P       => bt2020_sum_00
    );
    
    array_01_inst : mult_16x16
    PORT MAP (
        CLK     => iVID_CLK,
        A       => bt2020_ceof_01,
        B       => bt2020_cb_u,
        P       => bt2020_sum_01
    );
    
    array_02_inst : mult_16x16
    PORT MAP (
        CLK     => iVID_CLK,
        A       => bt2020_ceof_02,
        B       => bt2020_cr_u,
        P       => bt2020_sum_02
    );
    ---------------------------------------------
    -- array 10 11 12
    ---------------------------------------------
    array_10_inst : mult_16x16
    PORT MAP (
        CLK     => iVID_CLK,
        A       => bt2020_ceof_10,
        B       => bt2020_y_u,
        P       => bt2020_sum_10
    );
    
    array_11_inst : mult_16x16
    PORT MAP (
        CLK     => iVID_CLK,
        A       => bt2020_ceof_11,
        B       => bt2020_cb_u,
        P       => bt2020_sum_11
    );
    
    array_12_inst : mult_16x16
    PORT MAP (
        CLK     => iVID_CLK,
        A       => bt2020_ceof_12,
        B       => bt2020_cr_u,
        P       => bt2020_sum_12
    );
    ---------------------------------------------
    -- array 20 21 22
    ---------------------------------------------
    array_20_inst : mult_16x16
    PORT MAP (
        CLK     => iVID_CLK,
        A       => bt2020_ceof_20,
        B       => bt2020_y_u,
        P       => bt2020_sum_20
    );
    
    array_21_inst : mult_16x16
    PORT MAP (
        CLK     => iVID_CLK,
        A       => bt2020_ceof_21,
        B       => bt2020_cb_u,
        P       => bt2020_sum_21
    );
    
    array_22_inst : mult_16x16
    PORT MAP (
        CLK     => iVID_CLK,
        A       => bt2020_ceof_22,
        B       => bt2020_cr_u,
        P       => bt2020_sum_22
    );

    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            --  confirm the multi signed
            bt2020_signed_00    <= bt2020_y_p0n1;  --  always '0'
            bt2020_signed_01    <= bt2020_cb_p0n1;
            bt2020_signed_02    <= bt2020_cr_p0n1;
            bt2020_signed_10    <= bt2020_y_p0n1;  --  always '0'
            bt2020_signed_11    <= not bt2020_cb_p0n1; -- coef is negetive
            bt2020_signed_12    <= not bt2020_cr_p0n1; -- coef is negetive
            bt2020_signed_20    <= bt2020_y_p0n1;  --  always '0'
            bt2020_signed_21    <= bt2020_cb_p0n1;
            bt2020_signed_22    <= bt2020_cr_p0n1;
            
            bt2020_signed_00_d1 <= bt2020_signed_00;
            bt2020_signed_01_d1 <= bt2020_signed_01;
            bt2020_signed_02_d1 <= bt2020_signed_02;
            bt2020_signed_10_d1 <= bt2020_signed_10;
            bt2020_signed_11_d1 <= bt2020_signed_11;
            bt2020_signed_12_d1 <= bt2020_signed_12;
            bt2020_signed_20_d1 <= bt2020_signed_20;
            bt2020_signed_21_d1 <= bt2020_signed_21;
            bt2020_signed_22_d1 <= bt2020_signed_22;

            bt2020_signed_00_d2 <= bt2020_signed_00_d1;
            bt2020_signed_01_d2 <= bt2020_signed_01_d1;
            bt2020_signed_02_d2 <= bt2020_signed_02_d1;
            bt2020_signed_10_d2 <= bt2020_signed_10_d1;
            bt2020_signed_11_d2 <= bt2020_signed_11_d1;
            bt2020_signed_12_d2 <= bt2020_signed_12_d1;
            bt2020_signed_20_d2 <= bt2020_signed_20_d1;
            bt2020_signed_21_d2 <= bt2020_signed_21_d1;
            bt2020_signed_22_d2 <= bt2020_signed_22_d1;
            
            iVID_CE_d1          <= iVID_CE;
            iVID_CE_d2          <= iVID_CE_d1;
            
            iVID_FVH_d1         <= iVID_FVH;
            iVID_FVH_d2         <= iVID_FVH_d1;
        end if;
    end process;
    
    --------------------------------------------------------------------------
    --  need adjust signed
    --------------------------------------------------------------------------
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if(bt2020_signed_01_d1='0' and bt2020_signed_02_d1='0') then
                bt2020_sum_00_d1	<= bt2020_sum_00;
				bt2020_sum_01_02_d1	<= bt2020_sum_01 + bt2020_sum_02;
            elsif(bt2020_signed_01_d1='0' and bt2020_signed_02_d1='1') then
                bt2020_sum_00_d1	<= bt2020_sum_00;
				bt2020_sum_01_02_d1	<= bt2020_sum_01 - bt2020_sum_02;
			elsif(bt2020_signed_01_d1='1' and bt2020_signed_02_d1='0') then
                bt2020_sum_00_d1	<= bt2020_sum_00;
				bt2020_sum_01_02_d1	<= bt2020_sum_02 - bt2020_sum_01;
			else
                bt2020_sum_00_d1	<= bt2020_sum_00;
				bt2020_sum_01_02_d1	<= bt2020_sum_01 + bt2020_sum_02;
            end if;
        end if;
    end process;

    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if(bt2020_signed_01_d2='0' and bt2020_signed_02_d2='0') then
				bt2020_sum_line0 	<= bt2020_sum_00_d1 + bt2020_sum_01_02_d1;
            elsif(bt2020_signed_01_d2='0' and bt2020_signed_02_d2='1') then
				bt2020_sum_line0 	<= bt2020_sum_00_d1 + bt2020_sum_01_02_d1;
			elsif(bt2020_signed_01_d2='1' and bt2020_signed_02_d2='0') then
				bt2020_sum_line0 	<= bt2020_sum_00_d1 + bt2020_sum_01_02_d1;
			else
				bt2020_sum_line0 	<= bt2020_sum_00_d1 - bt2020_sum_01_02_d1;
            end if;
        end if;
    end process;
    
	--------------------------------------------------------------------------
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if(bt2020_signed_11_d1='0' and bt2020_signed_12_d1='0') then
                bt2020_sum_10_d1	<= bt2020_sum_10;
				bt2020_sum_11_12_d1	<= bt2020_sum_11 + bt2020_sum_12;
            elsif(bt2020_signed_11_d1='0' and bt2020_signed_12_d1='1') then
                bt2020_sum_10_d1	<= bt2020_sum_10;
				bt2020_sum_11_12_d1	<= bt2020_sum_11 - bt2020_sum_12;
            elsif(bt2020_signed_11_d1='1' and bt2020_signed_12_d1='0') then
                bt2020_sum_10_d1	<= bt2020_sum_10;
				bt2020_sum_11_12_d1	<= bt2020_sum_12 - bt2020_sum_11;
            else
                bt2020_sum_10_d1	<= bt2020_sum_10;
				bt2020_sum_11_12_d1	<= bt2020_sum_11 + bt2020_sum_12;
            end if;
        end if;
    end process;

    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if(bt2020_signed_11_d2='0' and bt2020_signed_12_d2='0') then
				bt2020_sum_line1 	<= bt2020_sum_10_d1 + bt2020_sum_11_12_d1;
            elsif(bt2020_signed_11_d2='0' and bt2020_signed_12_d2='1') then
				bt2020_sum_line1 	<= bt2020_sum_10_d1 + bt2020_sum_11_12_d1;
            elsif(bt2020_signed_11_d2='1' and bt2020_signed_12_d2='0') then
				bt2020_sum_line1 	<= bt2020_sum_10_d1 + bt2020_sum_11_12_d1;
            else
				bt2020_sum_line1 	<= bt2020_sum_10_d1 - bt2020_sum_11_12_d1;
            end if;
        end if;
    end process;
    
	--------------------------------------------------------------------------
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if(bt2020_signed_21_d1='0' and bt2020_signed_22_d1='0') then
                bt2020_sum_20_d1	<= bt2020_sum_20;
				bt2020_sum_21_22_d1	<= bt2020_sum_21 + bt2020_sum_22;
            elsif(bt2020_signed_21_d1='0' and bt2020_signed_22_d1='1') then
                bt2020_sum_20_d1	<= bt2020_sum_20;
				bt2020_sum_21_22_d1	<= bt2020_sum_21 - bt2020_sum_22;
            elsif(bt2020_signed_21_d1='1' and bt2020_signed_22_d1='0') then
                bt2020_sum_20_d1	<= bt2020_sum_20;
				bt2020_sum_21_22_d1	<= bt2020_sum_22 - bt2020_sum_21;
            else
                bt2020_sum_20_d1	<= bt2020_sum_20;
				bt2020_sum_21_22_d1	<= bt2020_sum_21 + bt2020_sum_22;				
            end if;
        end if;
    end process;

    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if(bt2020_signed_21_d2='0' and bt2020_signed_22_d2='0') then
				bt2020_sum_line2 	<= bt2020_sum_20_d1 + bt2020_sum_21_22_d1;
            elsif(bt2020_signed_21_d2='0' and bt2020_signed_22_d2='1') then
				bt2020_sum_line2 	<= bt2020_sum_20_d1 + bt2020_sum_21_22_d1;
            elsif(bt2020_signed_21_d2='1' and bt2020_signed_22_d2='0') then
				bt2020_sum_line2 	<= bt2020_sum_20_d1 + bt2020_sum_21_22_d1;
            else
				bt2020_sum_line2 	<= bt2020_sum_20_d1 - bt2020_sum_21_22_d1;
            end if;
        end if;
    end process;
    
	--------------------------------------------------------------------------
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            iVID_CE_d3          <= iVID_CE_d2;
			iVID_CE_d4          <= iVID_CE_d3;
			
            iVID_FVH_d3         <= iVID_FVH_d2;
			iVID_FVH_d4         <= iVID_FVH_d3;
			
            bt2020_sum_line0_d1 <= bt2020_sum_line0;
            bt2020_sum_line1_d1 <= bt2020_sum_line1;
            bt2020_sum_line2_d1 <= bt2020_sum_line2;		
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            iVID_CE_d5          <= iVID_CE_d4;
            iVID_CE_d6          <= iVID_CE_d5;
			
            iVID_FVH_d5         <= iVID_FVH_d4;
            iVID_FVH_d6         <= iVID_FVH_d5;
            
            if(bt2020_sum_line0_d1(31)='1') then    --  is a negetive number
                bt2020_sum_line0_clip <= (others=>'0');
            elsif(bt2020_sum_line0_d1(24)='1') then
                bt2020_sum_line0_clip <= x"00FFFFFF";
            else
                bt2020_sum_line0_clip <= bt2020_sum_line0_d1;
            end if;
            
            if(bt2020_sum_line1_d1(31)='1') then    --  is a negetive number
                bt2020_sum_line1_clip <= (others=>'0');
            elsif(bt2020_sum_line1_d1(24)='1') then
                bt2020_sum_line1_clip <= x"00FFFFFF";
            else
                bt2020_sum_line1_clip <= bt2020_sum_line1_d1;
            end if;
            
            if(bt2020_sum_line2_d1(31)='1') then    --  is a negetive number
                bt2020_sum_line2_clip <= (others=>'0');
            elsif(bt2020_sum_line2_d1(24)='1') then
                bt2020_sum_line2_clip <= x"00FFFFFF";
            else
                bt2020_sum_line2_clip <= bt2020_sum_line2_d1;
            end if;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            oVID_GBR(35 downto 24) <= bt2020_sum_line1_clip(23 downto 12);
            oVID_GBR(23 downto 12) <= bt2020_sum_line2_clip(23 downto 12);
            oVID_GBR(11 downto 0)  <= bt2020_sum_line0_clip(23 downto 12);
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            oVID_CE     <= iVID_CE_d6;
            oVID_FVH    <= iVID_FVH_d6;
        end if;
    end process;

end rtl;

