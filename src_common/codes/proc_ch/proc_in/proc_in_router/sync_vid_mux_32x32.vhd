-----------------------------------------------------------------------------------------
-- Description
--  
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  ZK      2017/12/26  Initial draft
-----------------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.array_data_pkg.all;

entity sync_vid_mux_32x32 is
generic(
    gRX_CH_EN   : std_logic_vector(31 downto 0):=x"FFFFFFFF";
    gTX_CH_EN   : std_logic_vector(31 downto 0):=x"FFFFFFFF"
);
port (
    iSRC_SEL    : in    tD5_x32;
    iVID_CLK    : in    std_logic;
    iRX_DATA    : in    tD128_x32;
    oTX_DATA    : out   tD128_x32
);
end sync_vid_mux_32x32;

architecture RTL of sync_vid_mux_32x32 is
    
begin

    vid_mux_grp: for i in 0 to 31 generate
    vid_mux_set: if gTX_CH_EN(i)='1' generate
    
        vid_mux_inst: entity work.sync_vid_mux_32x1(mux_32x1)
--        vid_mux_inst: entity work.sync_vid_mux_32x1(mux_8x1) 
--        vid_mux_inst: entity work.sync_vid_mux_32x1(mux_2x1)
        generic map(
            gRX_CH_EN   => gRX_CH_EN
        )
        port map (
            iSRC_SEL    => iSRC_SEL(i),
            iVID_CLK    => iVID_CLK,
            iRX_DATA    => iRX_DATA,
            oTX_DATA    => oTX_DATA(i)
        );
        
    end generate vid_mux_set;
    end generate vid_mux_grp;
    
end RTL;




