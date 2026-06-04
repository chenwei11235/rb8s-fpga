-----------------------------------------------------------------------------------------
-- Description
--      get timing information for both SD and HD
--
--      oCb0Cr1 and oCb0Cr1 are aligned with iVid_din
--
--      oDL_Ch: 
--              3FF 3FF 0 0 0 0 XYZ XYZ 
--              0   1   0 1 0 1  0   1      
-----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  KZ          2016/08/17  Initial Draft
-- 1.2  KZ          2017/03/28  Fix sTRS_SL_Flag is mistakenly asserted at SD
-- 1.3  CW          2025/06/11   Add input port iVID_FVH and iproc_source_sel

-----------------------------------------------------------------------------------------

library IEEE;
use IEEE.std_logic_1164.all;
use ieee.std_logic_unsigned.all;


entity timing_slicer_20b_fvh is
port (
    iVid_Clk        : in    std_logic;
    iVid_din_en     : in    std_logic;                      -- 13.5MHz/74MHz/148MHz
    iVid_din        : in    std_logic_vector(19 downto 0);  -- Y@19..10; C@9..0
    iVID_FVH        : in    std_logic_vector(2 downto 0);
    iproc_source_sel    : in    std_logic_vector(4 downto 0);
    oCb0Cr1         : out   std_logic;
    oTRS_F          : out   std_logic;
    oTRS_V          : out   std_logic;
    oTRS_H          : out   std_logic;
    oDL_Ch          : out   std_logic   -- aligned with input, '0':Link_B; '1':Link_A
);
end timing_slicer_20b_fvh;


architecture RTL of timing_slicer_20b_fvh is
        
    signal sXYZ_AllOnes     : std_logic_vector(6 downto 0);
    signal sXYZ_AllZeros    : std_logic_vector(4 downto 0);
    signal sXYZ_AllZeros_hi : std_logic_vector(1 downto 0);
    
    signal sTRS_SL_Flag     : std_logic;
    signal sTRS_SD20_Flag   : std_logic;
    signal sTRS_F           : std_logic;
    signal sTRS_V           : std_logic;
    signal sTRS_H           : std_logic;
    signal sCb0Cr1          : std_logic;

    signal sTRS_DL_Flag     : std_logic;
    signal sDL_Ch           : std_logic;
    
--    attribute keep          : string;
--    attribute keep of sTRS_SL_Flag      : signal is "true";
--    attribute keep of sTRS_DL_Flag      : signal is "true";
--    attribute keep of sTRS_SD20_Flag    : signal is "true";
--    
--    attribute mark_debug    : string;
--    attribute mark_debug of sTRS_SL_Flag    : signal is "true";
--    attribute mark_debug of sTRS_DL_Flag    : signal is "true";
--    attribute mark_debug of sTRS_SD20_Flag  : signal is "true";

         
    
begin

    sXYZ_AllOnes(0)     <= '1' when iVid_din(9 downto 2)=x"FF" else '0';
    sXYZ_AllZeros(0)    <= '1' when iVid_din(9 downto 2)=x"00" else '0';  
    sXYZ_AllZeros_hi(0) <= '1' when iVid_din(19 downto 12)=x"00" else '0';

    process(iVid_Clk)
    begin
        if( iVid_Clk'event and iVid_Clk = '1' )then
            if (iVid_din_en='1') then
                sXYZ_AllOnes(6 downto 1)    <= sXYZ_AllOnes(5 downto 1) & sXYZ_AllOnes(0);
                sXYZ_AllZeros(4 downto 1)   <= sXYZ_AllZeros(3 downto 1) & sXYZ_AllZeros(0);
                sXYZ_AllZeros_hi(1)         <= sXYZ_AllZeros_hi(0);
            end if;
        end if;
    end process;

    -- get single-link trs position
    -- in SD (20b), sTRS_SL_Flag could be asserted as well at EAV if audio packet is appended,
    -- (Y & C) 0x000, 0x3FF, EAV, 0x000, 0x3FF, 0x000, AUD, 0x3FF
    --                 --           ---          ---      
    sTRS_SL_Flag    <= sXYZ_AllOnes(3) and sXYZ_AllZeros(2) and (sXYZ_AllZeros(1) and sXYZ_AllZeros_hi(1)) and iVid_din(9);
                                                               -- both low 10b and  high 10b should be zeros 
    sTRS_SD20_Flag  <= sXYZ_AllOnes(1) and sXYZ_AllZeros_hi(1) and sXYZ_AllZeros(0) and iVid_din(19);

    -- get dual-link trs position
    sTRS_DL_Flag    <= sXYZ_AllOnes(6) and sXYZ_AllOnes(5) and sXYZ_AllZeros(4) and sXYZ_AllZeros(3) and sXYZ_AllZeros(2) and sXYZ_AllZeros(1);

    -- TRS
    -- TRS_F:0 during field 1; 1 during field 2
    -- TRS_V:0 elsewhere; 1 during field blanking
    -- TRS_H:0 in SAV; 1 in EAV
    -- assuming link-A and link-B have the same TRS
    process(iVid_Clk)
    begin
        if( iVid_Clk'event and iVid_Clk = '1' )then
            if (iVid_din_en='1') then
                -- SD 20b bus
                if (sTRS_SD20_Flag='1') then
                    sTRS_F  <= iVid_din(18);
                    sTRS_V  <= iVid_din(17);
                    sTRS_H  <= iVid_din(16);
                elsif (sTRS_SL_Flag ='1' or sTRS_DL_Flag='1') then
                    sTRS_F  <= iVid_din(8);
                    sTRS_V  <= iVid_din(7);
                    sTRS_H  <= iVid_din(6);
                end if;
            end if;
        end if;
    end process;
--    oTRS_F  <= sTRS_F;
--    oTRS_V  <= sTRS_V;
--    oTRS_H  <= sTRS_H; 
    oTRS_F  <= iVID_FVH(2) when ((iproc_source_sel = "01010") or (iproc_source_sel = "01011")) else sTRS_F;
    oTRS_V  <= iVID_FVH(1) when ((iproc_source_sel = "01010") or (iproc_source_sel = "01011")) else sTRS_V;
    oTRS_H  <= iVID_FVH(0) when ((iproc_source_sel = "01010") or (iproc_source_sel = "01011")) else sTRS_H; 

    -- Y/C timing for SD standard only
    process(iVid_Clk)
    begin
        if( iVid_Clk'event and iVid_Clk = '1' )then
            if (iVid_din_en='1') then
                if (sTRS_SL_Flag ='1' or sTRS_SD20_FLAG='1') then
                    sCb0Cr1 <= '0';        -- next value is C
                else
                    sCb0Cr1 <= (not sCb0Cr1);
                end if;
            end if;
        end if;
    end process;   
    oCb0Cr1 <= sCb0Cr1;

    -- sDL_Ch timing for dual-link standard only
    process(iVid_Clk)
    begin
        if( iVid_Clk'event and iVid_Clk = '1' )then
            if (iVid_din_en='1') then
                if (sTRS_DL_Flag='1') then
                    sDL_Ch  <= '1';
                else
                    sDL_Ch  <= not sDL_Ch;
                end if;
            end if;
        end if;
    end process;
    oDL_Ch  <= sDL_Ch;

        
end RTL;
