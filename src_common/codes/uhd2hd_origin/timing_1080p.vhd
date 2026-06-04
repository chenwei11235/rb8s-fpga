--*******************************************************************************************************************
-- Description:
--      total 5 clocks delay
--      ----------------------------------------------------
--      output timing
--      oVCNT      vcnt - 1 | vcnt ...
--      oVID_DOUT  ...      |3FF | 000 | 000 | EAV | ...
--      oVID_TRS            | L  |  L  |  L  |  H  |  L
--      ----------------------------------------------------
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2019/01/14  ZK          Initial version
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity timing_1080p is
port (
    iVID_CLK    : in    std_logic;
    iVID_CLK_EN : in    std_logic;
    iVID_DIN    : in    std_logic_vector(19 downto 0);
    oVCNT       : out   std_logic_vector(10 downto 0);
    oVID_DOUT   : out   std_logic_vector(19 downto 0);
    oVID_TRS    : out   std_logic
);
end timing_1080p;

architecture RTL of timing_1080p is

    signal all_ones     : std_logic;
    signal all_ones_1d  : std_logic;
    signal all_ones_2d  : std_logic;
    signal all_ones_3d  : std_logic;
    signal all_zeros    : std_logic;
    signal all_zeros_1d : std_logic;
    signal all_zeros_2d : std_logic;
    signal flag_trs:     std_logic;
    signal flag_trs_d   : std_logic;
    signal trs_v        : std_logic;
    signal trs_v_d      : std_logic;
    signal trs_v_dn     : std_logic;
    signal sav0_eav1    : std_logic;
    signal trs_dly      : std_logic_vector(3 downto 0);
    
    signal vcnt         : std_logic_vector(10 downto 0);
    signal vcnt_top     : std_logic;
    type tD5x20 is array (4 downto 0) of std_logic_vector(19 downto 0);
    signal vid_in       : tD5x20;
                
begin

    -----------------------------------------------
    --     get trs_v information
    -----------------------------------------------
    all_ones    <= '1' when iVID_DIN(9 downto 2)="11111111" else '0';
    all_zeros   <= '1' when iVID_DIN(9 downto 2)="00000000" else '0';
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                all_ones_1d <= all_ones;
                all_ones_2d <= all_ones_1d;
                all_ones_3d <= all_ones_2d;
                all_zeros_1d<= all_zeros;
                all_zeros_2d<= all_zeros_1d;
                
                if (flag_trs='1') then
                    trs_v       <= iVID_DIN(7);
                    sav0_eav1   <= iVID_DIN(6);
                end if;
                trs_v_d     <= trs_v;
                flag_trs_d  <= flag_trs;
            end if;
        end if;
    end process;
    flag_trs    <= all_ones_3d and all_zeros_2d and all_zeros_1d;
    trs_v_dn    <= trs_v_d and (not trs_v);
 
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                if (trs_v_dn='1') then
                    vcnt    <= conv_std_logic_vector(42,11);
                elsif (flag_trs_d='1' and sav0_eav1='1') then
                    if (vcnt_top='1') then
                        vcnt    <= conv_std_logic_vector(1,11);
                    else
                        vcnt    <= vcnt + '1';
                    end if;
                end if;
            end if;
        end if;
    end process;
    vcnt_top    <= '1' when vcnt=conv_std_logic_vector(1125,11) else '0';
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                vid_in  <= vid_in(3 downto 0) & iVID_DIN;
                trs_dly <= trs_dly(2 downto 0) & flag_trs_d;
            end if;
        end if;
    end process;
    
    oVCNT       <= vcnt;
    oVID_DOUT   <= vid_in(4); 
    oVID_TRS    <= trs_dly(3);
        
end RTL;




