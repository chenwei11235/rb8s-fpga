--*******************************************************************************************************************
-- Description:
--      LUT Conversion (could used for Gamma Correction)
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/03/27  ZK          Initial version
--  1.2     2018/07/15  ZK          Add gCAL_BITS and support 12 bits precision processing
--  1.3     2018/07/29  ZK          Connect iRD_EN of lut_ram to iVID_CE
--*******************************************************************************************************************

library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

entity lut_convert is
generic(
    gCAL_BITS   : integer:=10                           -- calculation precision, 10 or 12 bits
    );
port(
    iBYPASS     : in    std_logic;
    iSDR2HDR_EN : in    std_logic;
    
    iVID_CLK    : in    std_logic;
    iVID_CE     : in    std_logic;
    iVID_FVH    : in    std_logic_vector(2 downto 0);
    iVID_GBR    : in    std_logic_vector(35 downto 0);
    
    oVID_FVH    : out   std_logic_vector(2 downto 0);
    oVID_GBR    : out   std_logic_vector(35 downto 0);
    
    -- LUT Coff
    iLUT_CLK    : in    std_logic;
    iLUT_WEN    : in    std_logic;
    iLUT_WADDR  : in    std_logic_vector(11 downto 0);
    iLUT_WDATA  : in    std_logic_vector(11 downto 0)
);
end lut_convert;

architecture rtl of lut_convert is

    type tD12_x3 is array (0 to 2) of std_logic_vector(11 downto 0);
    signal lut_ram_raddr: tD12_x3;
    signal lut_ram_rdata: tD12_x3;
    
    signal vid_act      : std_logic;
    signal vid_act_d1   : std_logic;
    signal vid_act_d2   : std_logic;
    
    signal vid_gbr_d1   : std_logic_vector(35 downto 0);
    signal vid_gbr_d2   : std_logic_vector(35 downto 0);
    signal vid_gbr_d3   : std_logic_vector(35 downto 0);
    
    signal vid_fvh_d1   : std_logic_vector(2 downto 0);
    signal vid_fvh_d2   : std_logic_vector(2 downto 0);
    signal vid_fvh_d3   : std_logic_vector(2 downto 0);
    
begin
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                lut_ram_raddr(0) <= iVID_GBR(11 downto 0);
                lut_ram_raddr(1) <= iVID_GBR(23 downto 12);
                lut_ram_raddr(2) <= iVID_GBR(35 downto 24);
            end if;
        end if;
    end process;
    
    vid_act <= (not iVID_FVH(1)) and (not iVID_FVH(0));
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                vid_act_d1  <= vid_act;
                vid_act_d2  <= vid_act_d1;

                vid_fvh_d1  <= iVID_FVH;
                vid_fvh_d2  <= vid_fvh_d1;
                vid_fvh_d3  <= vid_fvh_d2;
                
                vid_gbr_d1  <= iVID_GBR;
                vid_gbr_d2  <= vid_gbr_d1;
                
                if (vid_act_d2='1' and iBYPASS='0') then
                    vid_gbr_d3    <= lut_ram_rdata(2) & lut_ram_rdata(1) & lut_ram_rdata(0);
                else
                    vid_gbr_d3    <= vid_gbr_d2;
                end if;
            end if;
        end if;
    end process;          
    
    --LUT RAM    
    lut_grp: for i in 0 to 2 generate
        lut_ram: entity work.DualRam
        generic map(
            RAM_TYPE        => "block",
            DEPTH_LOG2      => gCAL_BITS,
            WIDTH           => gCAL_BITS
            )
        port map(
            iWR_CLK         => iLUT_CLK,
            iWR_EN          => iLUT_WEN,
            iWR_ADDR        => iLUT_WADDR(11 downto (12-gCAL_BITS)),
            iWR_DATA        => iLUT_WDATA(11 downto (12-gCAL_BITS)),
            
            iRD_CLK         => iVID_CLK,
            iRD_EN          => iVID_CE,
            iRD_ADDR        => lut_ram_raddr(i)(11 downto (12-gCAL_BITS)),
            oRD_DATA        => lut_ram_rdata(i)(11 downto (12-gCAL_BITS))
        );
    end generate lut_grp;
    
    ---------------------------------------------------
    --	BYPASS_CTRL
    ---------------------------------------------------
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                if(iSDR2HDR_EN = '1') then
                    oVID_FVH    <= iVID_FVH;
                    oVID_GBR    <= iVID_GBR;
                else
                    oVID_FVH    <= vid_fvh_d3;
                    oVID_GBR    <= vid_gbr_d3;
                end if;
            end if;
        end if;    
    end process;

end rtl;

