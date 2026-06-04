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

entity sdr_to_hdr_top is
port (
    iBYPASS     : in    std_logic;
    iSDR2HDR_EN : in    std_logic;	-- Control
    
    iVID_CLK    : in    std_logic;
    iVID_CE     : in    std_logic;
    iVID_FVH    : in    std_logic_vector(2 downto 0);
    iVID_GBR    : in    std_logic_vector(35 downto 0);

    oVID_FVH    : out   std_logic_vector(2 downto 0); 
    oVID_GBR    : out   std_logic_vector(35 downto 0)
);
end sdr_to_hdr_top;

architecture rtl of sdr_to_hdr_top is
    
	signal  sdr_o2e_fvh    	:   std_logic_vector(2 downto 0);
	signal  sdr_o2e_fvh_d1 	:   std_logic_vector(2 downto 0);
	
	signal  sdr_o2e_gbr    	:   std_logic_vector(35 downto 0);
	signal  sdr_o2e_gbr_d1 	:   std_logic_vector(35 downto 0);
	
	signal  s2h_yuv_fvh    	:   std_logic_vector(2 downto 0);
	signal  s2h_yuv_fvh_d1	:   std_logic_vector(2 downto 0);
	signal  s2h_yuv_fvh_d2	:   std_logic_vector(2 downto 0);
	signal  s2h_yuv_fvh_d3	:   std_logic_vector(2 downto 0);
	signal  s2h_yuv_fvh_d4	:   std_logic_vector(2 downto 0);
	signal  s2h_yuv_fvh_d5	:   std_logic_vector(2 downto 0);
	
	signal  s2h_yuv_y		:   std_logic_vector(12 downto 0);
	signal  s2h_yuv_y_d1	:   std_logic_vector(12 downto 0);
	signal  s2h_yuv_y_d2	:   std_logic_vector(12 downto 0);
	signal  s2h_yuv_y_d3	:   std_logic_vector(12 downto 0);
	
	signal  s2h_yuv_cb		:   std_logic_vector(12 downto 0);
	signal  s2h_yuv_cb_d1	:   std_logic_vector(12 downto 0);
	signal  s2h_yuv_cb_d2	:   std_logic_vector(12 downto 0);
	signal  s2h_yuv_cb_d3	:   std_logic_vector(12 downto 0);
	
	signal  s2h_yuv_cr		:   std_logic_vector(12 downto 0);
	signal  s2h_yuv_cr_d1	:   std_logic_vector(12 downto 0);
	signal  s2h_yuv_cr_d2	:   std_logic_vector(12 downto 0);
	signal  s2h_yuv_cr_d3	:   std_logic_vector(12 downto 0);
	
	signal  vid_y_p_hdr		:   std_logic_vector(11 downto 0);
	signal  vid_y_p_hdr_d1	:   std_logic_vector(11 downto 0);
	
	signal  vid_sc			:   std_logic_vector(15 downto 0);
	signal  vid_sc_d1		:   std_logic_vector(15 downto 0);
	
	signal  vid_clamp_y		:   std_logic_vector(11 downto 0);
	signal  vid_clamp_y_d1	:   std_logic_vector(11 downto 0);

	signal  vid_clamp_cb	:   std_logic_vector(11 downto 0);
	signal  vid_clamp_cb_d1	:   std_logic_vector(11 downto 0);	
	
	signal  vid_clamp_cr	:   std_logic_vector(11 downto 0);
	signal  vid_clamp_cr_d1	:   std_logic_vector(11 downto 0);
	
	signal  yuv2rgb_lut_fvh	:   std_logic_vector(2 downto 0);
	signal  yuv2rgb_lut_gbr	:   std_logic_vector(35 downto 0);

    -- signal  g_data          :   std_logic_vector(15 downto 0);
    -- signal  b_data          :   std_logic_vector(15 downto 0);
    -- signal  r_data          :   std_logic_vector(15 downto 0);
    
    -- signal  coef_adj_12bits :   std_logic_vector(11 downto 0);
    -- signal  coef_mult       :   std_logic_vector(15 downto 0);
    
    -- signal  muliti_coef_g   :   std_logic_vector(31 downto 0);
    -- signal  muliti_coef_g_d1:   std_logic_vector(31 downto 0);
    -- signal  muliti_coef_g_d2:   std_logic_vector(11 downto 0);
    
    -- signal  muliti_coef_b   :   std_logic_vector(31 downto 0);
    -- signal  muliti_coef_b_d1:   std_logic_vector(31 downto 0); 
    -- signal  muliti_coef_b_d2:   std_logic_vector(11 downto 0); 
    
    -- signal  muliti_coef_r   :   std_logic_vector(31 downto 0);
    -- signal  muliti_coef_r_d1:   std_logic_vector(31 downto 0);
    -- signal  muliti_coef_r_d2:   std_logic_vector(11 downto 0);
    
    -- signal  yuv2rgb_lut_fvh_d1  :   std_logic_vector(2 downto 0);
	-- signal  yuv2rgb_lut_fvh_d2  :   std_logic_vector(2 downto 0);
    -- signal  yuv2rgb_lut_fvh_d3  :   std_logic_vector(2 downto 0);
    -- signal  yuv2rgb_lut_fvh_d4  :   std_logic_vector(2 downto 0);
    
    -- COMPONENT mult_16x16_ce
    -- PORT (
        -- CLK : IN STD_LOGIC;
        -- A   : IN STD_LOGIC_VECTOR(15 DOWNTO 0);
        -- B   : IN STD_LOGIC_VECTOR(15 DOWNTO 0);
        -- CE  : IN STD_LOGIC;
        -- P   : OUT STD_LOGIC_VECTOR(31 DOWNTO 0)
    -- );
    -- END COMPONENT;

begin
    
    ---------------------------------------------------
    --  SDR-OETF：lut
    ---------------------------------------------------
    s2h_sdr_o2e_lut_i:  entity work.sdr_o2e	--hlg_2446_lut 
    port map(
        iVID_CLK	=> iVID_CLK,
        iVID_CE		=> iVID_CE,
        iVID_FVH	=> iVID_FVH,
        iVID_GBR	=> iVID_GBR,
        
        oVID_FVH	=> sdr_o2e_fvh, 
        oVID_GBR	=> sdr_o2e_gbr
    );

    --  For Timing Stable
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                sdr_o2e_fvh_d1  <= sdr_o2e_fvh;
                sdr_o2e_gbr_d1  <= sdr_o2e_gbr;
            end if;
        end if;    
    end process;
	
    ---------------------------------------------------
    --  GBR-to-YUV：coeff
    ---------------------------------------------------
	s2h_gbr2yuv_i:  entity work.s2h_gbr2yuv
	port map(
		iVID_CLK	=> iVID_CLK,
		iVID_CE		=> iVID_CE,
		iVID_FVH	=> sdr_o2e_fvh_d1,  
		iVID_G		=> sdr_o2e_gbr_d1(35 downto 24),    
		iVID_B		=> sdr_o2e_gbr_d1(23 downto 12),    
		iVID_R		=> sdr_o2e_gbr_d1(11 downto 0),    

		oVID_FVH  	=> s2h_yuv_fvh,
		oVID_Y		=> s2h_yuv_y,
		oVID_Cb		=> s2h_yuv_cb,
		oVID_Cr		=> s2h_yuv_cr
	);

    --  For Timing Stable
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                s2h_yuv_fvh_d1  <= s2h_yuv_fvh;
                s2h_yuv_y_d1	<= s2h_yuv_y;
                s2h_yuv_cb_d1	<= s2h_yuv_cb;
                s2h_yuv_cr_d1	<= s2h_yuv_cr;
            end if;
        end if;    
    end process;

    ---------------------------------------------------
    --  Y'-to-Y'hdr&Sc：lut
    ---------------------------------------------------
    s2h_y_p_hdr_lut_i:  entity work.s2h_y_pie_hdr
    port map(
        iVID_CLK	=> iVID_CLK,   
		iVID_CE     => iVID_CE,
		iVID_FVH    => s2h_yuv_fvh_d1,
		iVID_Y    	=> s2h_yuv_y_d1,
		iVID_Cb    	=> s2h_yuv_cb_d1,
		iVID_Cr    	=> s2h_yuv_cr_d1,
		
		oVID_FVH    => s2h_yuv_fvh_d2,
		oVID_Y    	=> s2h_yuv_y_d2,
		oVID_Cb    	=> s2h_yuv_cb_d2,
		oVID_Cr    	=> s2h_yuv_cr_d2,
		oVID_YpHDR 	=> vid_y_p_hdr,
		oVID_Sc 	=> vid_sc
    );    

    --  For Timing Stable
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                s2h_yuv_fvh_d3  <= s2h_yuv_fvh_d2;
                s2h_yuv_y_d3	<= s2h_yuv_y_d2;
                s2h_yuv_cb_d3	<= s2h_yuv_cb_d2;
                s2h_yuv_cr_d3	<= s2h_yuv_cr_d2;
                
                vid_y_p_hdr_d1	<= vid_y_p_hdr;
                vid_sc_d1		<= vid_sc;
            end if;
        end if;    
    end process;
    
    ---------------------------------------------------
    --  CLAMP：rtl
    ---------------------------------------------------	
	s2h_clamp_i:  entity work.s2h_clamp
	port map(
        iVID_CLK		=> iVID_CLK,   
		iVID_CE     	=> iVID_CE,
		iVID_FVH    	=> s2h_yuv_fvh_d3,
		iVID_Y    		=> s2h_yuv_y_d3,
		iVID_Cb    		=> s2h_yuv_cb_d3,
		iVID_Cr    		=> s2h_yuv_cr_d3,
		iVID_YpHDR 		=> vid_y_p_hdr_d1,
		iVID_Sc 		=> vid_sc_d1,
		
		oVID_FVH    	=> s2h_yuv_fvh_d4,
		oVID_CLAMP_Y 	=> vid_clamp_y,
		oVID_CLAMP_Cb	=> vid_clamp_cb,
		oVID_CLAMP_Cr	=> vid_clamp_cr
    );    
	
    --  For Timing Stable
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                s2h_yuv_fvh_d5  <= s2h_yuv_fvh_d4;
                
                vid_clamp_y_d1	<= vid_clamp_y;
                vid_clamp_cb_d1	<= vid_clamp_cb;
                vid_clamp_cr_d1	<= vid_clamp_cr;
            end if;
        end if;    
    end process;	

    ---------------------------------------------------
    --  YUV-to-RGB：lut
    ---------------------------------------------------		
	s2h_yuv2rgb_lut_i:  entity work.s2h_yuv2rgb
    port map(
        iVID_CLK		=> iVID_CLK,
        iVID_CE			=> iVID_CE,
        iVID_FVH		=> s2h_yuv_fvh_d5,
		iVID_CLAMP_Y 	=> vid_clamp_y_d1,
		iVID_CLAMP_Cb	=> vid_clamp_cb_d1,
		iVID_CLAMP_Cr	=> vid_clamp_cr_d1,        

        oVID_FVH		=> yuv2rgb_lut_fvh, 
        oVID_GBR		=> yuv2rgb_lut_gbr
    );

    ---------------------------------------------------
    --  MULT COEF 
    ---------------------------------------------------		
    -- coef_mult   <= x"0" & x"300";
    -- g_data	    <= x"0" & yuv2rgb_lut_gbr(35 downto 24);
    -- b_data      <= x"0" & yuv2rgb_lut_gbr(23 downto 12);
    -- r_data      <= x"0" & yuv2rgb_lut_gbr(11 downto 0);

    -- mult_coef_g:  mult_16x16_ce
    -- PORT MAP (
        -- CLK     => iVID_CLK,
        -- A       => coef_mult,
        -- B       => g_data,
        -- CE      => iVID_CE,
        -- P       => muliti_coef_g
    -- );
    
    -- mult_coef_b:  mult_16x16_ce
    -- PORT MAP (
        -- CLK     => iVID_CLK,
        -- A       => coef_mult,
        -- B       => b_data,
        -- CE      => iVID_CE,
        -- P       => muliti_coef_b
    -- );

    -- mult_coef_r:  mult_16x16_ce
    -- PORT MAP (
        -- CLK     => iVID_CLK,
        -- A       => coef_mult,
        -- B       => r_data,
        -- CE      => iVID_CE,
        -- P       => muliti_coef_r
    -- );    

    -- --  For Timing Stable
    -- process(iVID_CLK)
    -- begin
        -- if (iVID_CLK'event and iVID_CLK='1') then
            -- if (iVID_CE='1') then
                -- muliti_coef_g_d1    <= muliti_coef_g; 
                -- muliti_coef_b_d1    <= muliti_coef_b;
                -- muliti_coef_r_d1    <= muliti_coef_r;    
            -- end if;
        -- end if;    
    -- end process;	
  
    -- process(iVID_CLK)
    -- begin
        -- if (iVID_CLK'event and iVID_CLK='1') then
            -- if (iVID_CE='1') then
                -- if(muliti_coef_g_d1(31 downto 20) = x"000") then
                    -- muliti_coef_g_d2    <= muliti_coef_g_d1(19 downto 8); 
                -- else
                    -- muliti_coef_g_d2    <= x"FFF";
                -- end if;
                
                -- if(muliti_coef_b_d1(31 downto 20) = x"000") then
                    -- muliti_coef_b_d2    <= muliti_coef_b_d1(19 downto 8);
                -- else
                    -- muliti_coef_b_d2    <= x"FFF";
                -- end if;

                -- if(muliti_coef_r_d1(31 downto 20) = x"000") then
                    -- muliti_coef_r_d2    <= muliti_coef_r_d1(19 downto 8);
                -- else
                    -- muliti_coef_r_d2    <= x"FFF";
                -- end if;
            -- end if;
        -- end if;    
    -- end process;
  
    -- process(iVID_CLK)
    -- begin
        -- if (iVID_CLK'event and iVID_CLK='1') then
            -- if (iVID_CE='1') then
                -- yuv2rgb_lut_fvh_d1	<= yuv2rgb_lut_fvh;
                -- yuv2rgb_lut_fvh_d2	<= yuv2rgb_lut_fvh_d1;
                -- yuv2rgb_lut_fvh_d3	<= yuv2rgb_lut_fvh_d2;
                -- yuv2rgb_lut_fvh_d4	<= yuv2rgb_lut_fvh_d3;
            -- end if;
        -- end if;    
    -- end process;

    ---------------------------------------------------
    --	BYPASS SDR2HDR
    ---------------------------------------------------
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                if(iSDR2HDR_EN = '0' or iBYPASS = '1') then
                    oVID_FVH    <= iVID_FVH;
                    oVID_GBR    <= iVID_GBR;
                else
                    oVID_FVH    <= yuv2rgb_lut_fvh;
                    oVID_GBR    <= yuv2rgb_lut_gbr;
                    --oVID_FVH    <= yuv2rgb_lut_fvh_d4;
                    --oVID_GBR    <= muliti_coef_g_d2 & muliti_coef_b_d2 & muliti_coef_r_d2;
                end if;
            end if;
        end if;    
    end process;

end rtl;
