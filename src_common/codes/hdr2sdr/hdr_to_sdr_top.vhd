--*******************************************************************************************************************
-- Description:
--      
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2021/01/04  WJX         Initial version
--*******************************************************************************************************************
library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

entity hdr_to_sdr_top is
port (
    iBYPASS     : in    std_logic;	-- Control
    iHDR2SDR_EN : in    std_logic;
    
    iVID_CLK    : in    std_logic;
    iVID_CE     : in    std_logic;
    iVID_FVH    : in    std_logic_vector(2 downto 0);
    iVID_GBR    : in    std_logic_vector(35 downto 0);
    
    oVID_CE     : out   std_logic;
    oVID_FVH    : out   std_logic_vector(2 downto 0); 
    oVID_GBR    : out   std_logic_vector(35 downto 0)
);
end hdr_to_sdr_top;

architecture rtl of hdr_to_sdr_top is
    
    signal      hlg_e2o_ce      :   std_logic;
    signal      hlg_e2o_fvh     :   std_logic_vector(2 downto 0);
    signal      hlg_e2o_gbr     :   std_logic_vector(35 downto 0);
    
    signal      hlg_e2o_ce_d1   :   std_logic;
    signal      hlg_e2o_fvh_d1  :   std_logic_vector(2 downto 0);
    signal      hlg_e2o_gbr_d1  :   std_logic_vector(35 downto 0);
    
    signal      hlg_o2o_ce      :   std_logic;
    signal      hlg_o2o_fvh     :   std_logic_vector(2 downto 0);
    signal      hlg_o2o_gbr     :   std_logic_vector(35 downto 0);
    
    signal      hlg_o2o_ce_d1   :   std_logic;
    signal      hlg_o2o_fvh_d1  :   std_logic_vector(2 downto 0);
    signal      hlg_o2o_gbr_d1  :   std_logic_vector(35 downto 0);
    
    signal      hlg_sdr_ce      :   std_logic;
    signal      hlg_sdr_fvh     :   std_logic_vector(2 downto 0);
    signal      hlg_sdr_gbr     :   std_logic_vector(35 downto 0);

begin

    ---------------------------------------------------
    --  iVID_GBR  EOTF  12bit   Normalize
    ---------------------------------------------------
    h2s_hlg_e2o : entity work.hlg_e2o
    PORT MAP (
        iVID_CLK     => iVID_CLK,
        iVID_CE      => iVID_CE,
        iVID_FVH     => iVID_FVH,
        iVID_GBR     => iVID_GBR,
        oVID_CE      => hlg_e2o_ce,
        oVID_FVH     => hlg_e2o_fvh,
        oVID_HLG_E2O => hlg_e2o_gbr
    );
    
    --  For Timing Stable
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            hlg_e2o_ce_d1   <= hlg_e2o_ce;
            hlg_e2o_fvh_d1  <= hlg_e2o_fvh;
            hlg_e2o_gbr_d1  <= hlg_e2o_gbr;
        end if;
    end process;
    
    ---------------------------------------------------
    --  iVID_GBR  EOTF  12bit   Normalize
    ---------------------------------------------------
    h2s_hlg_o2o : entity work.hlg_o2o
    PORT MAP (
        iVID_CLK     => iVID_CLK,
        --  EOTF
        iVID_CE      => hlg_e2o_ce_d1,
        iVID_FVH     => hlg_e2o_fvh_d1,
        iVID_GBR     => hlg_e2o_gbr_d1,
        iBYPASS      => '0',
        --  OOTF
        oVID_CE      => hlg_o2o_ce,
        oVID_FVH     => hlg_o2o_fvh,
        oVID_HLG_O2O => hlg_o2o_gbr
    );

    --  For Timing Stable
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            hlg_o2o_ce_d1   <= hlg_o2o_ce;
            hlg_o2o_fvh_d1  <= hlg_o2o_fvh;
            hlg_o2o_gbr_d1  <= hlg_o2o_gbr;
        end if;
    end process;
    
    ---------------------------------------------------
    --  iVID_GBR  2446  12bit   Normalize
    ---------------------------------------------------
    h2s_hlg_2446 : entity work.hlg_2446
    PORT MAP (
        iVID_CLK     => iVID_CLK,
        --  EOTF
        iVID_CE      => hlg_o2o_ce_d1,
        iVID_FVH     => hlg_o2o_fvh_d1,
        iVID_GBR     => hlg_o2o_gbr_d1,
        iBYPASS      => '0',
        --  OOTF
        oVID_CE      => hlg_sdr_ce,
        oVID_FVH     => hlg_sdr_fvh,
        oVID_HLG_SDR => hlg_sdr_gbr
    );
    
    ------------------------------------------------
    --      BYPASS HDR2SDR
    ------------------------------------------------
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if(iHDR2SDR_EN='0' or iBYPASS = '1') then
                oVID_CE     <= iVID_CE;
                oVID_FVH    <= iVID_FVH;
                oVID_GBR    <= iVID_GBR;
            else
                oVID_CE     <= hlg_sdr_ce;
                oVID_FVH    <= hlg_sdr_fvh;
                oVID_GBR    <= hlg_sdr_gbr;
            end if;
        end if;
    end process;

end rtl;
