
--*******************************************************************************************************************
--  Description:
--      Genlock Detection and Frame Start Pulse Generation
--      Frame Start Pulse (based on the slicer LMH1981)
--          NTSC : L4.5
--          PAL  : L1.5
--          1080i: L1.5
--          1080p: L2
--          720p : L2
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/12/13  ZK          First draft
--*******************************************************************************************************************

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

library work;
use work.smpte_pkg_conv.all;

entity genlock_rx is
port (
    iCLK_27M    : in    std_logic;
    iGL_OE      : in    std_logic;
    iGL_VS      : in    std_logic;
    iGL_HS      : in    std_logic;
    oGL_FRM_ST  : out   std_logic;              -- genlock frame start pulse (one-clock high)
    oGL_PRES    : out   std_logic;              -- genlock presence
    oGL_STD     : out   std_logic_vector(8 downto 0)
);
end genlock_rx;

architecture RTL of genlock_rx is

    signal gl_pres      : std_logic;
    signal gl_std_i     : std_logic_vector(7 downto 0);
    signal gl_std       : std_logic_vector(8 downto 0);
    
    signal gl_vsync     : std_logic_vector(15 downto 0);
    signal gl_oe        : std_logic;
    signal gl_fsync     : std_logic;
    signal gl_fsync_1d  : std_logic;
    signal gl_fsync_2d  : std_logic;
    signal gl_frs       : std_logic;

begin

    -- genlock standard detect
    GLStdDetect: entity work.GLStdDetect3G
    port map(
       iCLK27M      => iCLK_27M,
       iHSYNC       => iGL_HS,
       iVSYNC       => iGL_VS,
       oSYNC_PRES   => gl_pres,   
       oGL_STD      => gl_std_i
    );
    gl_std      <= std_conv_3g_to_4k(gl_std_i);
    oGL_PRES    <= gl_pres;
    oGL_STD     <= gl_std;
    
    -- genlock frame start pulse
    process(iCLK_27M)
    begin
        if (iCLK_27M'event and iCLK_27M='1') then
            gl_vsync    <= gl_vsync(14 downto 0) & iGL_VS;
            gl_oe       <= iGL_OE;
        end if;
    end process;
    gl_fsync    <= (not gl_vsync(15)) and gl_oe;
    
    process(iCLK_27M)
    begin
        if (iCLK_27M'event and iCLK_27M='1') then
            gl_fsync_1d <= gl_fsync;
            gl_fsync_2d <= gl_fsync_1d;
        end if;
    end process;
    gl_frs      <= gl_fsync_1d and (not gl_fsync_2d);
    oGL_FRM_ST  <= gl_frs;
    
end RTL;
