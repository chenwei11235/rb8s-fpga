--*******************************************************************************************************************
-- Description:
--      
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2021/02/05  WJX         Initial version
--*******************************************************************************************************************
library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;
use IEEE.NUMERIC_STD.ALL;
library UNISIM;
use UNISIM.VComponents.all;

entity hlg_2446 is
port (
    iVID_CLK    : in    std_logic;
    iVID_CE     : in    std_logic;
    iVID_FVH    : in    std_logic_vector(2 downto 0);
    iVID_GBR    : in    std_logic_vector(35 downto 0);
    -- Control
    iBYPASS     : in    std_logic;
    oVID_CE     : out   std_logic;
    oVID_FVH    : out   std_logic_vector(2 downto 0); 
    oVID_HLG_SDR: out   std_logic_vector(35 downto 0)
);
end hlg_2446;

architecture Behavioral of hlg_2446 is
    
    signal  hlg_2446_ce     :   std_logic;
    signal  hlg_2446_ce_d1  :   std_logic;
    signal  hlg_2446_ce_d2  :   std_logic;
    signal  hlg_2446_ce_d3  :   std_logic;
    signal  hlg_2446_ce_d4  :   std_logic;
    signal  hlg_2446_ce_d5  :   std_logic;
    signal  hlg_2446_ce_d6  :   std_logic;
    signal  hlg_2446_ce_d7  :   std_logic;
    signal  hlg_2446_ce_d8  :   std_logic;
	signal  hlg_2446_ce_d9  :   std_logic;
    
    signal  hlg_2446_fvh    :   std_logic_vector(2 downto 0);
    signal  hlg_2446_fvh_d1 :   std_logic_vector(2 downto 0);
    signal  hlg_2446_fvh_d2 :   std_logic_vector(2 downto 0);
    signal  hlg_2446_fvh_d3 :   std_logic_vector(2 downto 0);
    signal  hlg_2446_fvh_d4 :   std_logic_vector(2 downto 0);
    signal  hlg_2446_fvh_d5 :   std_logic_vector(2 downto 0);
    signal  hlg_2446_fvh_d6 :   std_logic_vector(2 downto 0);
    signal  hlg_2446_fvh_d7 :   std_logic_vector(2 downto 0);
    signal  hlg_2446_fvh_d8 :   std_logic_vector(2 downto 0);
	signal  hlg_2446_fvh_d9 :   std_logic_vector(2 downto 0);
    
    signal  hlg_2446_gbr    :   std_logic_vector(35 downto 0);
    signal  hlg_2446_gbr_d1 :   std_logic_vector(35 downto 0);
    signal  hlg_2446_gbr_d2 :   std_logic_vector(35 downto 0);
    signal  hlg_2446_gbr_d3 :   std_logic_vector(35 downto 0);
    signal  hlg_2446_gbr_d4 :   std_logic_vector(35 downto 0);
    signal  hlg_2446_gbr_d5 :   std_logic_vector(35 downto 0);
    signal  hlg_2446_gbr_d6 :   std_logic_vector(35 downto 0);
    signal  hlg_2446_gbr_d7 :   std_logic_vector(35 downto 0);
    signal  hlg_2446_gbr_d8 :   std_logic_vector(35 downto 0);
	signal  hlg_2446_gbr_d9 :   std_logic_vector(35 downto 0);
    
    signal  hlg_2446_y_d4   :   std_logic_vector(11 downto 0);
    signal  hlg_2446_y_d5   :   std_logic_vector(11 downto 0);
    signal  hlg_2446_y_d6   :   std_logic_vector(11 downto 0);
    signal  hlg_2446_y_d7   :   std_logic_vector(11 downto 0);
    
    signal  y_mark          :   std_logic_vector(31 downto 0);
    signal  y_mark_clip     :   std_logic_vector(15 downto 0);
    signal  g_mark          :   std_logic_vector(15 downto 0);
    signal  b_mark          :   std_logic_vector(15 downto 0);
    signal  r_mark          :   std_logic_vector(15 downto 0);
    
    signal  s2d_ceof_2627   :   std_logic_vector(15 downto 0);
    signal  s2d_ceof_6880   :   std_logic_vector(15 downto 0);
    signal  s2d_ceof_0593   :   std_logic_vector(15 downto 0);
    
    signal  ceof_multi_rm   :   std_logic_vector(31 downto 0);
    signal  ceof_multi_gm   :   std_logic_vector(31 downto 0);
    signal  ceof_multi_bm   :   std_logic_vector(31 downto 0);

    signal  ceof_multi_rm_d1   	:   std_logic_vector(31 downto 0);
    signal  ceof_multi_gm_bm_d1	:   std_logic_vector(31 downto 0);
    
    signal  sdr_tone3_ycm   :   std_logic_vector(11 downto 0);
    
    signal  step3_ycm_sdr_mark  :   std_logic_vector(11 downto 0);
    signal  step3_ggg_sdr_mark  :   std_logic_vector(11 downto 0);
    signal  step3_bbb_sdr_mark  :   std_logic_vector(11 downto 0);
    signal  step3_rrr_sdr_mark  :   std_logic_vector(11 downto 0);
    signal  step3_fvh_sdr_mark  :   std_logic_vector(2 downto 0);
    signal  step3_yyy_sdr_mark  :   std_logic_vector(11 downto 0);
    signal  step3_cce_sdr_mark  :   std_logic;
    
    signal  step3_cce_sdr_mark_d1   :   std_logic;
    signal  step3_fvh_sdr_mark_d1   :   std_logic_vector(2 downto 0);
    signal  step3_ggg_sdr_mark_d1   :   std_logic_vector(11 downto 0);
    signal  step3_bbb_sdr_mark_d1   :   std_logic_vector(11 downto 0);
    signal  step3_rrr_sdr_mark_d1   :   std_logic_vector(11 downto 0);
    signal  step3_yyy_sdr_mark_d1   :   std_logic_vector(11 downto 0);
    signal  step3_ycm_sdr_mark_d1   :   std_logic_vector(11 downto 0);
    
    signal  cb_mark_tmo         :   std_logic_vector(11 downto 0);
    signal  cr_mark_tmo         :   std_logic_vector(11 downto 0);
    signal  yy_mark_tmo         :   std_logic_vector(11 downto 0);
    signal  fvh_mark_tmo        :   std_logic_vector(2 downto 0);
    
    signal  sdr_ce_tmo          :   std_logic;
    signal  sdr_fvh_tmo         :   std_logic_vector(2 downto 0);
    signal  sdr_cb_tmo          :   std_logic_vector(15 downto 0);
    signal  sdr_cr_tmo          :   std_logic_vector(15 downto 0);
    signal  sdr_y_tmo           :   std_logic_vector(15 downto 0);
    
    signal  sdr_ce_tmo_d1       :   std_logic;
    signal  sdr_fvh_tmo_d1      :   std_logic_vector(2 downto 0);
    signal  sdr_cb_tmo_d1       :   std_logic_vector(15 downto 0);
    signal  sdr_cr_tmo_d1       :   std_logic_vector(15 downto 0);
    signal  sdr_y_tmo_d1        :   std_logic_vector(15 downto 0);
    
    signal  bt2020_tmo_ce       :   std_logic;
    signal  bt2020_tmo_fvh      :   std_logic_vector(2 downto 0);
    signal  bt2020_tmo_gbr      :   std_logic_vector(35 downto 0);
    
    signal  sdr_yuv_tmo_d1      :   std_logic_vector(47 downto 0);
    
    COMPONENT mult_16x16
    PORT (
        CLK : IN STD_LOGIC;
        A   : IN STD_LOGIC_VECTOR(15 DOWNTO 0);
        B   : IN STD_LOGIC_VECTOR(15 DOWNTO 0);
        P   : OUT STD_LOGIC_VECTOR(31 DOWNTO 0)
    );
    END COMPONENT;
    
begin

    ------------------------------------------------
    --  HLG1000 O2E Gamma = 2.4 2446 Standard O2E
    ------------------------------------------------
    hlg_2446_lut_inst:  entity work.hlg_2446_lut
    port map(
        iVID_CLK     => iVID_CLK,
        iVID_CE      => iVID_CE,
        iVID_FVH     => iVID_FVH,
        iVID_GBR     => iVID_GBR,
        
        oVID_CE      => hlg_2446_ce,
        oVID_FVH     => hlg_2446_fvh, 
        oVID_GBR     => hlg_2446_gbr
    );
    
    --  12bit fraction and 4bit integer
    s2d_ceof_2627   <= x"0" & x"434"; --  1076
    s2d_ceof_6880   <= x"0" & x"AD8"; --  2776
    s2d_ceof_0593   <= x"0" & x"0F3"; --  243
	
    --  split and 12bit fraction and 4bit integer
    g_mark <= x"0" & hlg_2446_gbr(35 downto 24);
    b_mark <= x"0" & hlg_2446_gbr(23 downto 12);
    r_mark <= x"0" & hlg_2446_gbr(11 downto 0);
    
    
    hlg_2446_g_inst : mult_16x16
    PORT MAP (
        CLK     => iVID_CLK,
        A       => s2d_ceof_6880,
        B       => g_mark,
        P       => ceof_multi_gm
    );
    
    hlg_2446_b_inst : mult_16x16
    PORT MAP (
        CLK     => iVID_CLK,
        A       => s2d_ceof_0593,
        B       => b_mark,
        P       => ceof_multi_bm
    );
    
    hlg_2446_r_inst : mult_16x16
    PORT MAP (
        CLK     => iVID_CLK,
        A       => s2d_ceof_2627,
        B       => r_mark,
        P       => ceof_multi_rm
    );

    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            hlg_2446_ce_d1  <= hlg_2446_ce;
            hlg_2446_ce_d2  <= hlg_2446_ce_d1;
            
            hlg_2446_fvh_d1 <= hlg_2446_fvh;
            hlg_2446_fvh_d2 <= hlg_2446_fvh_d1;
            
            hlg_2446_gbr_d1 <= hlg_2446_gbr;
            hlg_2446_gbr_d2 <= hlg_2446_gbr_d1;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            ceof_multi_rm_d1	<= ceof_multi_rm;
			ceof_multi_gm_bm_d1	<= ceof_multi_bm + ceof_multi_gm;
			y_mark          	<= ceof_multi_rm_d1 + ceof_multi_gm_bm_d1;
			y_mark_clip     	<= y_mark(27 downto 12);
			
			hlg_2446_ce_d3  <= hlg_2446_ce_d2;
			hlg_2446_ce_d4  <= hlg_2446_ce_d3;
			hlg_2446_ce_d5  <= hlg_2446_ce_d4;
			
            hlg_2446_fvh_d3 <= hlg_2446_fvh_d2;
			hlg_2446_fvh_d4 <= hlg_2446_fvh_d3;
			hlg_2446_fvh_d5 <= hlg_2446_fvh_d4;
			
            hlg_2446_gbr_d3 <= hlg_2446_gbr_d2;
			hlg_2446_gbr_d4 <= hlg_2446_gbr_d3;
			hlg_2446_gbr_d5 <= hlg_2446_gbr_d4;
        end if;
    end process;
    
    ------------------------------------------------
    --  SDR Gamma = 2.4 2446  tone map123
    ------------------------------------------------
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            hlg_2446_y_d4   <= y_mark_clip(11 downto 0);
            hlg_2446_y_d5   <= hlg_2446_y_d4;
            hlg_2446_y_d6   <= hlg_2446_y_d5;
            hlg_2446_y_d7   <= hlg_2446_y_d6;
            
            hlg_2446_fvh_d6 <= hlg_2446_fvh_d5;
            hlg_2446_fvh_d7 <= hlg_2446_fvh_d6;
            hlg_2446_fvh_d8 <= hlg_2446_fvh_d7;
            hlg_2446_fvh_d9 <= hlg_2446_fvh_d8;
            
            hlg_2446_gbr_d6 <= hlg_2446_gbr_d5;
            hlg_2446_gbr_d7 <= hlg_2446_gbr_d6;
            hlg_2446_gbr_d8 <= hlg_2446_gbr_d7;
            hlg_2446_gbr_d9 <= hlg_2446_gbr_d8;
            
            hlg_2446_ce_d6  <= hlg_2446_ce_d5;
            hlg_2446_ce_d7  <= hlg_2446_ce_d6;
            hlg_2446_ce_d8  <= hlg_2446_ce_d7;
            hlg_2446_ce_d9  <= hlg_2446_ce_d8;
        end if;
    end process;
    
    tone_map123_lut_inst:  entity work.tone_map123_lut
    port map(
        iVID_CLK     => iVID_CLK,
        iVID_CE      => hlg_2446_ce_d5,
        iVID_FVH     => hlg_2446_fvh_d5,
        iVID_YM      => y_mark_clip(11 downto 0),
        
        oVID_YCM     => sdr_tone3_ycm
    );
    
    step3_ycm_sdr_mark  <= sdr_tone3_ycm;                     --  Y'SDR
    step3_ggg_sdr_mark  <= hlg_2446_gbr_d9(35 downto 24);     --  G'
    step3_bbb_sdr_mark  <= hlg_2446_gbr_d9(23 downto 12);     --  B'
    step3_rrr_sdr_mark  <= hlg_2446_gbr_d9(11 downto 0);      --  R'
    step3_yyy_sdr_mark  <= hlg_2446_y_d7;                     --  Y'
    step3_fvh_sdr_mark  <= hlg_2446_fvh_d9;                   --  FVH
    step3_cce_sdr_mark  <= hlg_2446_ce_d9;                    --  CE
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            step3_ycm_sdr_mark_d1   <= step3_ycm_sdr_mark;
            step3_ggg_sdr_mark_d1   <= step3_ggg_sdr_mark;
            step3_bbb_sdr_mark_d1   <= step3_bbb_sdr_mark;
            step3_rrr_sdr_mark_d1   <= step3_rrr_sdr_mark;
            step3_yyy_sdr_mark_d1   <= step3_yyy_sdr_mark;
            step3_fvh_sdr_mark_d1   <= step3_fvh_sdr_mark;
            step3_cce_sdr_mark_d1   <= step3_cce_sdr_mark;
        end if;
    end process;

    ----------------------------------------------------------------
    --  quotient = numerator / (1.1 * denominator)
    --  quotient = step3_ycm_sdr_mark / (1.1 * step3_yyy_sdr_mark)
    ----------------------------------------------------------------
    color_diff_cal_inst:  entity work.color_diff_cal
    port map(
        iVID_CLK        => iVID_CLK,
        iVID_CE         => step3_cce_sdr_mark_d1,
        iVID_FVH_MARK   => step3_fvh_sdr_mark_d1,
        iVID_G_MARK     => step3_ggg_sdr_mark_d1,
        iVID_B_MARK     => step3_bbb_sdr_mark_d1,
        iVID_R_MARK     => step3_rrr_sdr_mark_d1,
        iVID_Y_MARK     => step3_yyy_sdr_mark_d1,
        iVID_YSDR_MARK  => step3_ycm_sdr_mark_d1,

        oVID_CE         => sdr_ce_tmo,
        oVID_FVH_TMO    => sdr_fvh_tmo, 
        oVID_CB_TMO     => sdr_cb_tmo,
        oVID_CR_TMO     => sdr_cr_tmo,
        oVID_Y_TMO      => sdr_y_tmo
    );

    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            sdr_ce_tmo_d1   <= sdr_ce_tmo;
            sdr_fvh_tmo_d1  <= sdr_fvh_tmo;
            sdr_y_tmo_d1    <= sdr_y_tmo;
            sdr_cb_tmo_d1   <= sdr_cb_tmo;
            sdr_cr_tmo_d1   <= sdr_cr_tmo;
        end if;
    end process;
    
    ------------------------------------------------
    --      YUV2RGB
    ------------------------------------------------
    yuv2gbr_tmo_inst:  entity work.yuv2gbr_tmo
    port map(
        iVID_CLK    => iVID_CLK,
        iVID_CE     => sdr_ce_tmo_d1,
        iVID_FVH    => sdr_fvh_tmo_d1,
        iVID_Y      => sdr_y_tmo_d1,
        iVID_CB     => sdr_cb_tmo_d1,
        iVID_CR     => sdr_cr_tmo_d1,
        
        oVID_CE     => bt2020_tmo_ce,
        oVID_FVH    => bt2020_tmo_fvh,
        oVID_GBR    => bt2020_tmo_gbr
    );

    ------------------------------------------------
    --      BYPASS 2446
    ------------------------------------------------
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if(iBYPASS='1') then
                oVID_CE      <= iVID_CE;
                oVID_FVH     <= iVID_FVH;
                oVID_HLG_SDR <= iVID_GBR;
            else
                oVID_CE      <= bt2020_tmo_ce;
                oVID_FVH     <= bt2020_tmo_fvh;
                oVID_HLG_SDR <= bt2020_tmo_gbr;
            end if;
        end if;
    end process;


end Behavioral;
