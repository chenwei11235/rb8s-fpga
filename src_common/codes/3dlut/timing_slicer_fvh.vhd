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
-- 1.2  CW          2025/06/11   Add input port iVID_FVH and iproc_source_sel

-----------------------------------------------------------------------------------------

library IEEE;
use IEEE.std_logic_1164.all;
use ieee.std_logic_unsigned.all;


entity timing_slicer_fvh is
port (
    iVid_Clk        : in    std_logic;
    iVid_din_en     : in    std_logic;                      -- 27M/74M/148M
    iVid_din        : in    std_logic_vector (9 downto 0);  -- Y/C for HD
    iVID_FVH        : in    std_logic_vector(2 downto 0);
    iproc_source_sel    : in    std_logic_vector(4 downto 0);
    oY1C0           : out   std_logic;
    oCb0Cr1         : out   std_logic;
    oTRS_F          : out   std_logic;
    oTRS_V          : out   std_logic;
    oTRS_H          : out   std_logic;
    oDL_Ch          : out   std_logic   -- aligned with input, '0':Link_B; '1':Link_A
);
end timing_slicer_fvh;


architecture RTL of timing_slicer_fvh is
        
    signal sXYZ_AllOnes     : std_logic_vector(6 downto 0);
    signal sXYZ_AllZeros    : std_logic_vector(4 downto 0);
    
    signal sTRS_SL_Flag     : std_logic;
    signal sTRS_F           : std_logic;
    signal sTRS_V           : std_logic;
    signal sTRS_H           : std_logic;
    signal sY1C0            : std_logic;
    signal sCb0Cr1          : std_logic;
    
    signal sTRS_DL_Flag     : std_logic;
    signal sDL_Ch           : std_logic;

begin

    sXYZ_AllOnes(0)    <= '1' when iVid_din(9 downto 2)=x"FF" else '0';
    sXYZ_AllZeros(0)   <= '1' when iVid_din(9 downto 2)=x"00" else '0';  
    
    process(iVid_Clk)
    begin
        if( iVid_Clk'event and iVid_Clk = '1' )then
            if (iVid_din_en='1') then
                sXYZ_AllOnes(6 downto 1)    <= sXYZ_AllOnes(5 downto 1) & sXYZ_AllOnes(0);
                sXYZ_AllZeros(4 downto 1)   <= sXYZ_AllZeros(3 downto 1) & sXYZ_AllZeros(0);        
            end if;
        end if;
    end process;
    
    -- get single-link trs position
    sTRS_SL_Flag    <= sXYZ_AllOnes(3) and sXYZ_AllZeros(2) and sXYZ_AllZeros(1) and iVid_din(9);
    
    -- get dual-link trs position
    sTRS_DL_Flag    <= sXYZ_AllOnes(6) and sXYZ_AllOnes(5) 
                            and sXYZ_AllZeros(4) and sXYZ_AllZeros(3) 
                            and sXYZ_AllZeros(2) and sXYZ_AllZeros(1);
            
    -- TRS
    -- TRS_F:0 during field 1; 1 during field 2
    -- TRS_V:0 elsewhere; 1 during field blanking
    -- TRS_H:0 in SAV; 1 in EAV
    -- assuming link-A and link-B have the same TRS
    process(iVid_Clk)
    begin
        if( iVid_Clk'event and iVid_Clk = '1' )then
            if (iVid_din_en='1') then
                if (sTRS_SL_Flag ='1' or sTRS_DL_Flag='1') then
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
                if (sTRS_SL_Flag ='1') then
                    sY1C0   <= '0';        -- next value is C
                    sCb0Cr1 <= '0';
                else
                    sY1C0   <= (not sY1C0);
                    if (sY1C0 = '1') then
                        sCb0Cr1 <= (not sCb0Cr1);
                    end if;
                end if;
            end if;
        end if;
    end process;   
    oY1C0   <= sY1C0;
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




