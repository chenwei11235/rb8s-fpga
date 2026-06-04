--*******************************************************************************************************************
-- Description:
--  Input (96b)
--          Y0      Y4      (MSB)
--          Cb0     Cb4
--          Y1      Y5
--          Cr0     Cr4
--          Y2      Y6   
--          Cb2     Cb6
--          Y3      Y7
--          Cr2     Cr6     (LSB)
--  Output 1 (20b)
--          Y0      Y1      Y8      Y9
--          Cb0     Cr0     Cb8     Cr8
--  Output 2 (20b)
--          Y2      Y3      Y10     Y11
--          Cb2     Cr2     Cb10    Cr10
--  Output 3 (20b)
--          Y4      Y5      Y12     Y13
--          Cb4     Cr4     Cb12    Cr12
--  Output 4 (20b)
--          Y6      Y7      Y14     Y15
--          Cb6     Cr6     Cb14    Cr14
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/03/27  ZK          Initial version
--  1.2     2018/04/06  ZK          Correct bus oder and add debug signals   
--  1.3     2010/03/12  ligx        Add alpha port
--*******************************************************************************************************************

library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

library work;
use work.array_data_pkg.all;

entity bus_4k_spliting is
port(
    iVID_CLK    : in    std_logic;
    iVID_CE     : in    std_logic;
    iVID_DATA   : in    std_logic_vector(95 downto 0);
    iVID_ALPHA  : in    std_logic_vector(47 downto 0);
    iVID_FVH    : in    std_logic_vector(2 downto 0);
    oSPLT_FVH   : out   std_logic_vector(2 downto 0);
    oSPLT_DATA  : out   tD24_x4;
    oSPLT_ALPHA : out   tD10_x4
);
end bus_4k_spliting;

architecture rtl of bus_4k_spliting is

    signal fvh_d1           : std_logic_vector(2 downto 0);
    signal fvh_d2           : std_logic_vector(2 downto 0);
    signal data_id          : std_logic;
    signal splt_data        : tD24_x4;
    signal splt_data_d1     : tD24_x4;
    signal splt_data_t      : tD24_x4;
    
    signal splt_alpha_in    : tD10_x4;
    signal splt_alpha       : tD10_x4;
    signal splt_alpha_d1    : tD10_x4;
    signal splt_alpha_t     : tD10_x4;
    
    signal vid_data_64b     : std_logic_vector(63 downto 0);
    signal splt_data_16b_0  : std_logic_vector(15 downto 0);
    signal splt_data_16b_1  : std_logic_vector(15 downto 0);
    signal splt_data_16b_2  : std_logic_vector(15 downto 0);
    signal splt_data_16b_3  : std_logic_vector(15 downto 0);
    
--    attribute mark_debug    : string;
--    attribute mark_debug of iVID_CE         : signal is "true";
--    attribute mark_debug of iVID_FVH        : signal is "true";
--    attribute mark_debug of vid_data_64b    : signal is "true";
--    attribute mark_debug of data_id         : signal is "true";
--    attribute mark_debug of fvh_d2          : signal is "true";
--    attribute mark_debug of splt_data_16b_0 : signal is "true";
--    attribute mark_debug of splt_data_16b_1 : signal is "true";
--    attribute mark_debug of splt_data_16b_2 : signal is "true";
--    attribute mark_debug of splt_data_16b_3 : signal is "true";
            
begin

    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                fvh_d1  <= iVID_FVH;
                fvh_d2  <= fvh_d1;
            end if;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                if (iVID_FVH(0)='1') then
                    data_id <= '0';
                else
                    data_id <= not data_id;
                end if;
            end if;
        end if;
    end process;
    
    splt_alpha_in(0)    <= iVID_ALPHA(39 downto 30);
    splt_alpha_in(1)    <= iVID_ALPHA(29 downto 20);
    splt_alpha_in(2)    <= iVID_ALPHA(19 downto 10);
    splt_alpha_in(3)    <= iVID_ALPHA(9 downto 0);
    
    -- split bus
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                if (iVID_FVH(0)='0') then
                    if (data_id='0') then
                        splt_data(0)    <= iVID_DATA(95 downto 72);
                        splt_data_t(0)  <= iVID_DATA(71 downto 48);
                        splt_alpha(0)   <= splt_alpha_in(0);
                        splt_alpha_t(0) <= splt_alpha_in(1);
                    else
                        splt_data(0)    <= splt_data_t(0);
                        splt_alpha(0)   <= splt_alpha_t(0);
                    end if;
                else
                    splt_data(0)    <= "000100000000" & "100000000000"; 
                    splt_alpha(0)   <= (others=>'1');
                end if;
            end if;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                if (iVID_FVH(0)='0') then
                    if (data_id='0') then
                        splt_data(1)    <= iVID_DATA(47 downto 24);
                        splt_data_t(1)  <= iVID_DATA(23 downto 0);
                        splt_alpha(1)   <= splt_alpha_in(2);
                        splt_alpha_t(1) <= splt_alpha_in(3);
                    else
                        splt_data(1)    <= splt_data_t(1);
                        splt_alpha(1)   <= splt_alpha_t(1);
                    end if;
                else
                    splt_data(1)    <= "000100000000" & "100000000000"; 
                    splt_alpha(1)   <= (others=>'1');
                end if;
            end if;
        end if;
    end process;

    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                if (fvh_d1(0)='0') then
                    if (data_id='1') then
                        splt_data(2)    <= iVID_DATA(95 downto 72);
                        splt_data_t(2)  <= iVID_DATA(71 downto 48);
                        splt_alpha(2)   <= splt_alpha_in(0);
                        splt_alpha_t(2) <= splt_alpha_in(1);
                    else
                        splt_data(2)    <= splt_data_t(2);
                        splt_alpha(2)   <= splt_alpha_t(2);
                    end if;
                else
                    splt_data(2)    <= "000100000000" & "100000000000"; 
                    splt_alpha(2)   <= (others=>'1');
                end if;
            end if;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                if (fvh_d1(0)='0') then
                    if (data_id='1') then
                        splt_data(3)    <= iVID_DATA(47 downto 24);
                        splt_data_t(3)  <= iVID_DATA(23 downto 0);
                        splt_alpha(3)   <= splt_alpha_in(2);
                        splt_alpha_t(3) <= splt_alpha_in(3);
                    else
                        splt_data(3)    <= splt_data_t(3);
                        splt_alpha(3)   <= splt_alpha_t(3);
                    end if;
                else
                    splt_data(3)    <= "000100000000" & "100000000000"; 
                    splt_alpha(3)   <= (others=>'1');
                end if;
            end if;
        end if;
    end process;
    
    -- output alignemnt
    oSPLT_FVH       <= fvh_d2;
    oSPLT_DATA(0)   <= splt_data_d1(0);
    oSPLT_DATA(1)   <= splt_data_d1(1);
    oSPLT_DATA(2)   <= splt_data(2);
    oSPLT_DATA(3)   <= splt_data(3);
    
    oSPLT_ALPHA(0)   <= splt_alpha_d1(0);
    oSPLT_ALPHA(1)   <= splt_alpha_d1(1);
    oSPLT_ALPHA(2)   <= splt_alpha(2);
    oSPLT_ALPHA(3)   <= splt_alpha(3);
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                splt_data_d1(0) <= splt_data(0);
                splt_data_d1(1) <= splt_data(1);
                
                splt_alpha_d1(0) <= splt_alpha(0);
                splt_alpha_d1(1) <= splt_alpha(1);
            end if;
        end if;
    end process;
    
    -- debug signals
    vid_data_64b    <= iVID_DATA(95 downto 88) & iVID_DATA(83 downto 76) & iVID_DATA(71 downto 64) & iVID_DATA(59 downto 52) & 
                       iVID_DATA(47 downto 40) & iVID_DATA(35 downto 28) & iVID_DATA(23 downto 16) & iVID_DATA(11 downto 4);
    splt_data_16b_0 <= splt_data_d1(0)(23 downto 16) & splt_data_d1(0)(11 downto 4);
    splt_data_16b_1 <= splt_data_d1(1)(23 downto 16) & splt_data_d1(1)(11 downto 4);
    splt_data_16b_2 <= splt_data(2)(23 downto 16) & splt_data(2)(11 downto 4);
    splt_data_16b_3 <= splt_data(3)(23 downto 16) & splt_data(3)(11 downto 4);
                       
end rtl;

