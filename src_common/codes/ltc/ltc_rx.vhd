-- ==========================================================================
--
-- Copyright (C) 2006-2007, Harris Corporation, all rights reserved
--
-- $Source: /cvs/leitch/6800frame/thor/module/MDP6801+/fpga/src/ltc/ltc_rx.vhd,v $
--
-- File Name      : $RCSfile: ltc_rx.vhd,v $
--
-- CVS Revision   : $Revision: 1.6 $
-- Modified       : $Date: 2012/04/20 09:03:14 $
-- Modified by    : $Author: kzhao $
--
--
-- ==========================================================================
-------------------------------------------
-- LTC receiver      
--
-- Design :     ltc_rx.vhd
-- Issue :      1.01
-- Date :       22nd January 2003
--  Designer :  Tim May
--              Add ltc_output_val output (2012/04/17 Kelvin Zhao)
-- Description:-
-- 
-- Receives Bi-phase mark encoded LTC code 
-- as defined in SMPTE 12M-1999, will work 
-- with either 525/60, 1126/60, 625/50 or 
-- 24 Frame systems.
-- 
-- ltc_output word is broken up into the
-- following sections
--
-- LTC time address bit postions
--
-- ltc_output(3 downto 0) = Units of frames
-- ltc_output(9 downto 8) = Tenths of frames
-- ltc_output(19 downto 16) = Units of seconds
-- ltc_output(26 downto 24) = Tenths of seconds
-- ltc_output(35 downto 32) = Units of minutes
-- ltc_output(42 downto 40) = Tenths of minutes
-- ltc_output(51 downto 48) = Units of hours
-- ltc_output(57 downto 56) = Tenths of hours
--
-- LTC binary group bit postions
--
-- ltc_output(7 downto 4) = First Binary Group
-- ltc_output(15 downto 12) = Second Binary Group
-- ltc_output(23 downto 20) = Third Binary Group
-- ltc_output(31 downto 28) = Fourth Binary Group
-- ltc_output(39 downto 36) = Fifth Binary Group
-- ltc_output(47 downto 44) = Sixth Binary Group
-- ltc_output(55 downto 52) = Seventh Binary Group
-- ltc_output(63 downto 60) = Eighth Binary Group
-- 
-------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;
use work.smpteHD3g_pkg.all;

entity ltc_rx is
Port ( 
    clk_27m       : in    std_logic;                            -- 27MHz video clock    
    reset           : in    std_logic;        
    ltc_ip          : in    std_logic;                          -- BPE LTC input
    ltc_present     : out   std_logic;                          -- valid ltc present
    ltc_valid       : out   std_logic;                          -- ltc_output_valid
    ltc_output      : out   std_logic_vector(63 downto 0)      -- parallel data
);
end ltc_rx;

architecture Behavioral of ltc_rx is

    signal ltc_ip_d      : std_logic;
    signal ltc_ip1       : std_logic;
    signal ltc_ip2       : std_logic;
    signal ltc_ip3       : std_logic;
    signal ltc_ip4       : std_logic;
    signal ltc_data      : std_logic;
    signal ltc_here      : std_logic;
    signal ltc_trans     : std_logic;
    signal ltc_take      : std_logic;
    signal ltc_take1     : std_logic;
    signal ltc_take2     : std_logic;
    signal ltc_take3     : std_logic;
    signal ltc_now       : std_logic;
    signal ltc_rx        : std_logic;
    signal ltc_rx1       : std_logic;
    signal clock_en      : std_logic;
    signal count_d       : std_logic;
    signal ltc_ok        : std_logic_vector(7 downto 0);
    --signal    count           : std_logic_vector(3 downto 0);
    signal ltc_cnt       : std_logic_vector(13 downto 0);
    signal s_ltc_output  : std_logic_vector(63 downto 0);
    signal ltc_store     : std_logic_vector(79 downto 0);
    signal tb_counter    : std_logic_vector(31 downto 0);
    signal s_tb_output   : std_logic_vector(31 downto 0);
    signal ltc_present_i : std_logic;
    signal s_threhold    : integer range 5000 to 11000  := 8437;
begin		
	 
    process(clk_27m, reset)
    begin
        if(reset = '1') then            
            ltc_present_i <= '0';
            ltc_ip_d      <= '0';
            ltc_ip1       <= '0';
            ltc_ip2       <= '0';
            ltc_ip3       <= '0';
            ltc_ip4       <= '0';
            ltc_data      <= '0';
            ltc_here      <= '0';
            ltc_trans     <= '0';
            ltc_take      <= '0';
            ltc_take1     <= '0';
            ltc_take2     <= '0';
            ltc_take3     <= '0';
            ltc_now       <= '0';
            ltc_rx        <= '0';
            ltc_rx1       <= '0';
            count_d       <= '0';
            ltc_ok        <= (others => '0'); 
            --count         <= (others => '0'); 
            ltc_cnt       <= (others => '0'); 
            s_ltc_output  <= (others => '0'); 
            ltc_store     <= (others => '0'); 
            tb_counter    <= (others => '0'); 
        
        elsif (clk_27m'event and clk_27m = '1') then
            --update free running counter
                tb_counter <= tb_counter + 1;           
            -- latch last two input values
            ltc_ip_d <= ltc_ip;
            ltc_ip1 <= ltc_ip_d;
            ltc_ip2 <= ltc_ip1;                       --only ltc_ip2 is usable to avoid metastablility

            -- debounce circuitry
            --count <= count + 1;
            
            count_d <= tb_counter(3);
        
            if count_d='0' and tb_counter(3)='1' then -- +ve edge
               ltc_ip3 <= ltc_ip2;                    -- sample every 8 clks
               ltc_ip4 <= ltc_ip3;
               ltc_now <= ltc_ip4;
            end if;
            if (ltc_ip1 = ltc_ip2 and ltc_ip2 = ltc_ip3 and ltc_ip3 = ltc_ip4) then
                ltc_rx <= ltc_now;
            end if;
            -- latch last generated value
                                                      
            ltc_rx1 <= ltc_rx;

            -- detect bi phase encoded ltc signal                            
            if(ltc_rx1 /= ltc_rx) and ltc_cnt >= s_threhold then  -- detect a zero
                ltc_data <= '0';
                ltc_trans <= '0';
                ltc_cnt <= (others => '0');
                ltc_take <= '1';
            elsif(ltc_rx1 /= ltc_rx) and ltc_cnt < s_threhold and ltc_trans = '1' then -- detect a one
                ltc_data <= '1';
                ltc_trans <= '0';
                ltc_cnt <= (others => '0');
                ltc_take <= '1';
            elsif(ltc_rx1 /= ltc_rx) and ltc_cnt < s_threhold then    -- transition at mid point mark as a one
                ltc_data <= ltc_data;
                ltc_trans <= '1';
                ltc_cnt <= (others => '0');
                ltc_take <= '0';
            else-- otherwise count
                ltc_data <= ltc_data;
                ltc_trans <= ltc_trans;
                ltc_cnt <= ltc_cnt + 1;
                ltc_take <= '0';
            end if;
            
            ltc_take1 <= ltc_take;
            ltc_take2 <= ltc_take1;
            ltc_take3 <= ltc_take2;
            -- move data through shift register 
         
            if ltc_take = '1' then
                ltc_store(79) <= ltc_data;
                ltc_store(78 downto 0) <= ltc_store(79 downto 1);
            end if;

            -- detect presence of sync bit to detect valid input

            if ltc_store(79 downto 64) = "1011111111111100" and ltc_take1 = '1' then
                ltc_ok <= (others => '1');
            elsif   ltc_cnt = 1 and ltc_ok /= "00000000" then
                ltc_ok <= ltc_ok - 1;   
            end if;
         
            ltc_present_i <= (ltc_ok(7) or ltc_ok(6)); 
                                --if ltc_ok drops below "01000000" consider ltc not present
            
            -- when sync bit is detected latch the time code data

            if  (ltc_present_i = '0') then
                s_ltc_output <= (others => '0');
                s_tb_output <= (others => '0');
            elsif ltc_store(79 downto 64) = "1011111111111100" and ltc_take3 = '1' then
                s_ltc_output <= ltc_store(63 downto 0);             
                s_tb_output <= (others => '0');
            else
                s_tb_output <= s_tb_output + 1;
            end if;
            
            -- test point to detect a data latch

            if  ltc_store(79 downto 64) = "1011111111111100" and ltc_take3 = '1' then
                ltc_here <= not ltc_here;
            end if;
            
        end if;
        
    end process;

    -- Latch the output into the video domain.
    process(clk_27m, reset)
    begin
       if(reset = '1') then
        ltc_valid <= '0';
        ltc_output <= (others => '0');
        clock_en    <= '0';
       elsif clk_27m'event and clk_27m='1' then
        -- Trying to keep the latching of the data out in the PPC clock domain
        -- away from the latching of the video domain
           if ltc_store(79 downto 64) /= "1011111111111100" then    
            clock_en <= '1';
           else 
            clock_en <= '0';
          end if;
          if clock_en='1' then
               ltc_output <= s_ltc_output;
          end if;
          ltc_valid    <= clock_en;
        
       end if;
    end process;
    ltc_present <= ltc_present_i;    
	 
end Behavioral;
