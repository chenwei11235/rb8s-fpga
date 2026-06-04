--*******************************************************************************************************************
-- Description:
--  Input 1 (20b)
--          Y0      Y1      Y8      Y9
--          Cb0     Cr0     Cb8     Cr8
--  Input 2 (20b)
--          Y2      Y3      Y10     Y11
--          Cb2     Cr2     Cb10    Cr10
--  Input 3 (20b)
--          Y4      Y5      Y12     Y13
--          Cb4     Cr4     Cb12    Cr12
--  Input 4 (20b)
--          Y6      Y7      Y14     Y15
--          Cb6     Cr6     Cb14    Cr14
--  Output (96b)
--          Y0      Y4      (MSB)
--          Cb0     Cb4
--          Y1      Y5
--          Cr0     Cr4
--          Y2      Y6   
--          Cb2     Cb6
--          Y3      Y7
--          Cr2     Cr6     (LSB) 
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/04/02  ZK          Initial version
--  1.2     2018/04/06  ZK          Add debug signals  
--  1.3     2019/04/17  ligx        Add alpha port  
--*******************************************************************************************************************

library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

library work;
use work.array_data_pkg.all;

entity bus_4k_merging is
port(
    iVID_CLK    : in    std_logic;
    iVID_CE     : in    std_logic;
    iVID_FVH    : in    std_logic_vector(2 downto 0);
    iVID_DATA   : in    tD20_x4;
    iVID_ALPHA  : in    tD10_x4;
    oMERG_FVH   : out   std_logic_vector(2 downto 0);
    oMERG_DATA  : out   std_logic_vector(95 downto 0);
    oMERG_ALPHA : out   std_logic_vector(47 downto 0)
);
end bus_4k_merging;

architecture rtl of bus_4k_merging is

    signal fvh_d1       : std_logic_vector(2 downto 0);
    signal fvh_d2       : std_logic_vector(2 downto 0);
    signal vid_data_d1  : tD20_x4;
    signal vid_data_d2  : tD20_x4;
    signal vid_alpha_d1 : tD10_x4;
    signal vid_alpha_d2 : tD10_x4;
    signal data_id      : std_logic;
    signal data_id_d1   : std_logic;
    signal merg_data    : std_logic_vector(79 downto 0);
    signal merg_alpha   : std_logic_vector(39 downto 0);
    signal merg_data_64b: std_logic_vector(63 downto 0);
    
--    attribute mark_debug    : string;
--    attribute mark_debug of iVID_CE         : signal is "true";
--    attribute mark_debug of data_id         : signal is "true";
--    attribute mark_debug of data_id_d1      : signal is "true";
--    attribute mark_debug of fvh_d1          : signal is "true";
--    attribute mark_debug of merg_data_64b   : signal is "true";
            
begin

    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                fvh_d1  <= iVID_FVH;
                fvh_d2  <= fvh_d1;
                data_buff: for i in 0 to 3 loop
                    vid_data_d1(i)  <= iVID_DATA(i);
                    vid_data_d2(i)  <= vid_data_d1(i);
                    
                    vid_alpha_d1(i) <= iVID_ALPHA(i);
                    vid_alpha_d2(i) <= vid_alpha_d1(i);
                end loop;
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
                data_id_d1  <= data_id;
            end if;
        end if;
    end process;

    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                if (fvh_d1(0)='0') then
                    if (data_id_d1='0') then
                        merg_data(79 downto 60) <= vid_data_d1(0);  -- Y/Cb
                        merg_data(59 downto 40) <= iVID_DATA(0);    -- Y/Cr
                        merg_data(39 downto 20) <= vid_data_d1(1);  -- Y/Cb
                        merg_data(19 downto 0)  <= iVID_DATA(1);    -- Y/Cr
                        
                        merg_alpha(39 downto 30)<= vid_alpha_d1(0);
                        merg_alpha(29 downto 20)<= iVID_ALPHA(0);
                        merg_alpha(19 downto 10)<= vid_alpha_d1(1);
                        merg_alpha(9 downto 0)  <= iVID_ALPHA(1);
                    else
                        merg_data(79 downto 60) <= vid_data_d2(2);  -- Y/Cb
                        merg_data(59 downto 40) <= vid_data_d1(2);  -- Y/Cr
                        merg_data(39 downto 20) <= vid_data_d2(3);  -- Y/Cb
                        merg_data(19 downto 0)  <= vid_data_d1(3);  -- Y/Cr
                        
                        merg_alpha(39 downto 30)<= vid_alpha_d2(2);
                        merg_alpha(29 downto 20)<= vid_alpha_d1(2);
                        merg_alpha(19 downto 10)<= vid_alpha_d2(3);
                        merg_alpha(9 downto 0)  <= vid_alpha_d1(3);
                    end if;
                else
                    merg_data(79 downto 60) <= "0001000000" & "1000000000";
                    merg_data(59 downto 40) <= "0001000000" & "1000000000";
                    merg_data(39 downto 20) <= "0001000000" & "1000000000";
                    merg_data(19 downto 0)  <= "0001000000" & "1000000000";
                    
                    merg_alpha(39 downto 0) <= (others=>'1');
                end if;
            end if;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then    
                oMERG_FVH   <= fvh_d2;
                oMERG_DATA  <= merg_data(79 downto 70) & "00" & merg_data(69 downto 60) & "00" &
                               merg_data(59 downto 50) & "00" & merg_data(49 downto 40) & "00" &
                               merg_data(39 downto 30) & "00" & merg_data(29 downto 20) & "00" &
                               merg_data(19 downto 10) & "00" & merg_data(9 downto 0) & "00";
                oMERG_ALPHA <= x"00"&merg_alpha; 
            end if;
        end if;
    end process;

    -- debug signals
    merg_data_64b   <= merg_data(79 downto 72) & merg_data(69 downto 62) & merg_data(59 downto 52) & merg_data(49 downto 42) &
                       merg_data(39 downto 32) & merg_data(29 downto 22) & merg_data(19 downto 12) & merg_data(9 downto 2);
        
end rtl;

