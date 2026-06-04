--*******************************************************************************************************************
-- Description:
--      
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2021/02/05  WJX         Initial version
--  1.2     2021/02/05  WJX         Add multiplier to Opt timing
--  1.3     2021/02/05  WJX         Align the video timing
--*******************************************************************************************************************
library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;
use IEEE.NUMERIC_STD.ALL;
library UNISIM;
use UNISIM.VComponents.all;

entity hlg_o2o_lut is
port (
    iVID_CLK    : in    std_logic;
    iVID_CE     : in    std_logic;
    iVID_FVH    : in    std_logic_vector(2 downto 0);
    iVID_YS     : in    std_logic_vector(11 downto 0);
    iVID_GBR    : in    std_logic_vector(35 downto 0);
    
    oVID_CE     : out   std_logic;
    oVID_FVH    : out   std_logic_vector(2 downto 0); 
    oVID_HLG_O2O: out   std_logic_vector(35 downto 0)
);
end hlg_o2o_lut;

architecture Behavioral of hlg_o2o_lut is

    signal  lut_ram_raddr  :   std_logic_vector(11 downto 0);
    signal  lut_ram_rdata  :   std_logic_vector(11 downto 0);
    
    signal  gbr_d1         :   std_logic_vector(35 downto 0);
    signal  gbr_d2         :   std_logic_vector(35 downto 0);
    signal  gbr_d3         :   std_logic_vector(35 downto 0);
    
    signal  vid_fvh_d1     :   std_logic_vector(2 downto 0);
    signal  vid_fvh_d2     :   std_logic_vector(2 downto 0);
    signal  vid_fvh_d3     :   std_logic_vector(2 downto 0);

    signal  iBYPASS        :   std_logic:='0';
    
    signal  s2d_ys_lut     :   std_logic_vector(11 downto 0);
    signal  s2d_ys_fvh     :   std_logic_vector(2 downto 0);
    signal  s2d_ys_gbr     :   std_logic_vector(35 downto 0);
    signal  s2d_ys_ce      :   std_logic;
    
    signal  s2d_ys_lut_norm  :   std_logic_vector(15 downto 0);
    signal  s2d_ys_fvh_norm  :   std_logic_vector(2 downto 0);
    signal  s2d_ys_gs_norm   :   std_logic_vector(15 downto 0);
    signal  s2d_ys_bs_norm   :   std_logic_vector(15 downto 0);
    signal  s2d_ys_rs_norm   :   std_logic_vector(15 downto 0);
    signal  s2d_ys_ce_norm   :   std_logic;
    
    signal  iVID_CE_d1       :   std_logic;
    signal  iVID_CE_d2       :   std_logic;
    signal  iVID_CE_d3       :   std_logic;

    signal  ys_multi_gs      :   std_logic_vector(31 downto 0);
    signal  ys_multi_bs      :   std_logic_vector(31 downto 0);
    signal  ys_multi_rs      :   std_logic_vector(31 downto 0);
    
    signal  ys_multi_fvh     :   std_logic_vector(2 downto 0);
    signal  ys_multi_fvh_d1  :   std_logic_vector(2 downto 0);
    signal  ys_multi_fvh_d2  :   std_logic_vector(2 downto 0);
    signal  ys_multi_ce      :   std_logic;
    signal  ys_multi_ce_d1   :   std_logic;
    signal  ys_multi_ce_d2   :   std_logic;
    
    signal  ys_multi_gs_clip :   std_logic_vector(11 downto 0);
    signal  ys_multi_bs_clip :   std_logic_vector(11 downto 0);
    signal  ys_multi_rs_clip :   std_logic_vector(11 downto 0);   
    signal  ys_multi_fvh_clip:   std_logic_vector(2 downto 0);
    signal  ys_multi_ce_clip :   std_logic;
    
    COMPONENT mult_16x16
    PORT (
        CLK : IN STD_LOGIC;
        A   : IN STD_LOGIC_VECTOR(15 DOWNTO 0);
        B   : IN STD_LOGIC_VECTOR(15 DOWNTO 0);
        P   : OUT STD_LOGIC_VECTOR(31 DOWNTO 0)
    );
    END COMPONENT;
    
    COMPONENT hlg1000_o2o_lut
    PORT (
        clka    : IN STD_LOGIC;
        ena     : IN STD_LOGIC;
        addra   : IN STD_LOGIC_VECTOR(11 DOWNTO 0);
        douta   : OUT STD_LOGIC_VECTOR(11 DOWNTO 0)
    );
    END COMPONENT;
    
begin

    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            iVID_CE_d1  <= iVID_CE;
            iVID_CE_d2  <= iVID_CE_d1;
            iVID_CE_d3  <= iVID_CE_d2;
            s2d_ys_ce   <= iVID_CE_d3;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            lut_ram_raddr <= iVID_YS;
        end if;
    end process;

    ----------------------------------------------
    --  OOTF : hlg1000 convert optical to optical
    ----------------------------------------------
    --  YS
    hlg1000_o2o_lut_g : hlg1000_o2o_lut
    PORT MAP (
        clka    => iVID_CLK,
        ena     => '1',
        addra   => lut_ram_raddr,
        douta   => lut_ram_rdata
    );

    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            gbr_d1      <= iVID_GBR;
            gbr_d2      <= gbr_d1;
            gbr_d3      <= gbr_d2;
            s2d_ys_gbr  <= gbr_d3;
            
            vid_fvh_d1  <= iVID_FVH;
            vid_fvh_d2  <= vid_fvh_d1;
            vid_fvh_d3  <= vid_fvh_d2;
            s2d_ys_fvh  <= vid_fvh_d3;
            
            s2d_ys_lut  <= lut_ram_rdata;
        end if;
    end process;
    
    --  this s2d_ys_xx_norm is align timing
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            s2d_ys_lut_norm <= x"0" & s2d_ys_lut;
            s2d_ys_fvh_norm <= s2d_ys_fvh;
            s2d_ys_gs_norm  <= x"0" & s2d_ys_gbr(35 downto 24);
            s2d_ys_bs_norm  <= x"0" & s2d_ys_gbr(23 downto 12);
            s2d_ys_rs_norm  <= x"0" & s2d_ys_gbr(11 downto 0);
            s2d_ys_ce_norm  <= s2d_ys_ce;
        end if;
    end process;
    
    s2d_ys_g_inst : mult_16x16
    PORT MAP (
        CLK     => iVID_CLK,
        A       => s2d_ys_lut_norm,
        B       => s2d_ys_gs_norm,
        P       => ys_multi_gs
    );
    
    s2d_ys_b_inst : mult_16x16
    PORT MAP (
        CLK     => iVID_CLK,
        A       => s2d_ys_lut_norm,
        B       => s2d_ys_bs_norm,
        P       => ys_multi_bs
    );
    
    s2d_ys_r_inst : mult_16x16
    PORT MAP (
        CLK     => iVID_CLK,
        A       => s2d_ys_lut_norm,
        B       => s2d_ys_rs_norm,
        P       => ys_multi_rs
    );

    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            ys_multi_fvh    <= s2d_ys_fvh_norm;
            ys_multi_fvh_d1 <= ys_multi_fvh;
            ys_multi_fvh_d2 <= ys_multi_fvh_d1;
            
            ys_multi_ce     <= s2d_ys_ce_norm;
            ys_multi_ce_d1  <= ys_multi_ce;
            ys_multi_ce_d2  <= ys_multi_ce_d1;
        end if;
    end process;

    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            ys_multi_gs_clip    <= ys_multi_gs(23 downto 12);
            ys_multi_bs_clip    <= ys_multi_bs(23 downto 12);
            ys_multi_rs_clip    <= ys_multi_rs(23 downto 12);
            
            ys_multi_fvh_clip   <= ys_multi_fvh_d1;
            ys_multi_ce_clip    <= ys_multi_ce_d1;
            
            oVID_CE         <= ys_multi_ce_clip;
            oVID_FVH        <= ys_multi_fvh_clip;
            oVID_HLG_O2O    <= ys_multi_gs_clip & ys_multi_bs_clip & ys_multi_rs_clip;  
        end if;
    end process;


end Behavioral;
