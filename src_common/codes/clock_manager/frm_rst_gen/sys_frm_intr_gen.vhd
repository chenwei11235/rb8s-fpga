
--*******************************************************************************************************************
--  Description:

--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2019/07/16  ligx        First draft
--*******************************************************************************************************************

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;


entity sys_frm_intr_gen is
    Port (
        iCLK150M        : in    std_logic;       
        iVID_CE         : in    std_logic_vector(7 downto 0);
        iVID_PPS_IN     : in    std_logic_vector(1 downto 0);
        iVID_FRM_RATE   : in    std_logic_vector(8 downto 0);
        
        oSYS_FRM_INTR_OUT   : out   std_logic    
    );
end sys_frm_intr_gen;

architecture Behavioral of sys_frm_intr_gen is
    signal vid_gen_ce       : std_logic;
    signal vid_std          : std_logic_vector(8 downto 0);
    signal vid_frm_intr_out : std_logic;
begin
    vid_std <= iVID_FRM_RATE;
    vid_ce_mux_inst: entity work.vid_ce_mux
    port map(
        iVID_STD        => vid_std,
        iSD_BUS_20b     => '1',      -- '0' select 27MHz for SD; '1' select 13.5MHz for SD
        iCLK_150M       => iCLK150M,
        iVID_CE_CLK150M => iVID_CE,
        oVID_CE_MUX_OUT => vid_gen_ce
    );
    
    sys_intr_25_gen: entity work.vid_pps2frmrst
    generic map(
        gPHASE_WND  => 4,       -- phase window to tolerate the jitter of iPPS_IN
        gSD_BUS_20b => '1'      -- '1' for 20b SD (iVID_CE is 13.5MHz)
        )
    port map(
        iPPS_IN     => iVID_PPS_IN,     -- b0 for integer rate; b1 for fractional rate
        iVID_CLK    => iCLK150M,
        iVID_CE     => vid_gen_ce,
        iVID_STD    => vid_std,
        oVID_FRST   => vid_frm_intr_out
    );
    
    oSYS_FRM_INTR_OUT   <= vid_frm_intr_out;
end Behavioral;
