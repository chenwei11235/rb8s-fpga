-----------------------------------------------------------------------------------------
-- Description:
--
--          Generate the Active flag in every video line including VANC area
--          Meanwhile, generate Active_End flag for every video line
--              Note: if either the active or hanc area of one line is bigger than 4095,
--                    it is necessary to use wider counters 
--
--          Both oACT_EXT and oACT_END are one-clock delayed to iACT
--
-----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  KZ          2016/09/22  Initial Draft
-- 1.2  ZK          2017/12/27  Correct act_ext_low_cnt overflow problem
-----------------------------------------------------------------------------------------
library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

entity act_extend is
port (
    iCLK        : in    std_logic;
    iCLK_EN     : in    std_logic;
    -- Inputs
    iACT        : in    std_logic;      -- original active flag
    -- Outputs
    oACT        : out   std_logic;      -- one-clock delaeyd
    oACT_EXT    : out   std_logic;      -- extended active flag (generated every video line)
    oACT_END    : out   std_logic       -- end of active flag (one clock high)
);
end act_extend;

architecture rtl of act_extend is

    signal act_d            : std_logic;
    signal act_up           : std_logic;
    signal act_dn           : std_logic;
    
    signal act_high_cnt     : std_logic_vector(11 downto 0);
    signal act_low_cnt      : std_logic_vector(11 downto 0);
    signal act_high_cnt_q   : std_logic_vector(11 downto 0);
    signal act_low_cnt_q    : std_logic_vector(11 downto 0);
    signal act_ext_high_cnt : std_logic_vector(11 downto 0);
    signal act_ext_low_cnt  : std_logic_vector(11 downto 0);
    signal act_flag_ext     : std_logic;  
    signal act_flag_ext_d   : std_logic; 
    signal act_flag_d       : std_logic;
    signal act_flag_end     : std_logic;
                
    attribute keep          : string;
    attribute keep of act_up            : signal is "true";
    attribute keep of act_dn            : signal is "true";
    attribute keep of act_high_cnt_q    : signal is "true";
    attribute keep of act_low_cnt_q     : signal is "true";
    attribute keep of act_ext_high_cnt  : signal is "true";
    attribute keep of act_ext_low_cnt   : signal is "true";
    attribute keep of act_flag_ext      : signal is "true";
    attribute keep of act_flag_d        : signal is "true";
    attribute keep of act_flag_end      : signal is "true";
    
begin
    
    -- edge of active flag
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                act_d   <= iACT;
            end if;
        end if;
    end process;
    act_up  <= iACT and (not act_d);
    act_dn  <= act_d and (not iACT);
    
    -- measure the length of active flag
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (iACT='0') then
                    act_high_cnt    <= (others=>'0');
                else
                    act_high_cnt    <= act_high_cnt + '1';
                end if;
                if (act_dn='1') then
                    act_high_cnt_q  <= act_high_cnt - '1';
                end if;
                
                -- act_low_cnt could be overflow during vertical blanking
                if (iACT='1') then
                    act_low_cnt     <= (others=>'0');
                elsif (act_low_cnt(act_low_cnt'high)='0') then
                    act_low_cnt     <= act_low_cnt + '1';
                end if;
                if (act_up='1' and act_low_cnt(act_low_cnt'high)='0') then
                    act_low_cnt_q   <= act_low_cnt - '1';
                end if;
            end if;
        end if;
    end process;
    
    -- generate act_ext flag for every video line
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (act_up='1') then    -- reset
                    act_ext_high_cnt    <= act_high_cnt_q;
                    act_flag_ext        <= '1';
                elsif (act_flag_ext='1') then
                    act_ext_high_cnt    <= act_ext_high_cnt - '1';
                    if (act_ext_high_cnt="000000000000") then
                        act_ext_low_cnt <= act_low_cnt_q;
                        act_flag_ext    <= '0';
                    end if;
                else    -- act_flag_ext='0'
                    act_ext_low_cnt     <= act_ext_low_cnt - '1';
                    if (act_ext_low_cnt="000000000000") then
                        act_ext_high_cnt<= act_high_cnt_q;
                        act_flag_ext    <= '1';
                    end if;
                end if;
                
                act_flag_d      <= iACT;
                act_flag_ext_d  <= act_flag_ext;
            end if;
        end if;
    end process;
    oACT        <= act_flag_d;
    oACT_EXT    <= act_flag_ext;
    act_flag_end<= (not act_flag_ext) and act_flag_ext_d;
    oACT_END    <= act_flag_end;
    
end rtl;
