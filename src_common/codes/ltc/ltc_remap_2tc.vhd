--
-- $Id: ltc_remap_2tc.vhd,v 1.1 2012/04/20 09:06:45 kzhao Exp $
-----------------------------------------------------------------------------------------
--
-- Source: $Source: /cvs/leitch/6800frame/thor/module/MDP6801+/fpga/src/ATC_LTC_Gen/ltc_remap_2tc.vhd,v $
-- Modified: $Date: 2012/04/20 09:06:45 $
-- Modified by: $Author: kzhao $
-- CVS Revision: $Revision: 1.1 $
-- Model:
-- Simulator:
--
-- Target Device:
--
-- Dependencies:
--                     
-- Description:
--
--
-- Limitations:
--
-- Disclaimer: THESE DESIGNS ARE PROVIDED "AS IS" WITH NO WARRANTY
-- WHATSOEVER AND HARRIS SPECIFICALLY DISCLAIMS ANY
-- IMPLIED WARRANTIES OF MERCHANTABILITY, FITNESS FOR
-- A PARTICULAR PURPOSE, OR AGAINST INFRINGEMENT.
--
-- Copyright (c) 2009 Harris Corporation
-- All rights reserved
--
-- Rev  Author          Date            Changes
-- ---- -------------- ---------- ---------------------------------------------------
-- 1.1  Kelvin.Z        2012/04/17      Copy from ATC_Gen
-------------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use IEEE.STD_LOGIC_ARITH.ALL;
use work.ATC_Gen_pkg.all;

entity ltc_remap_2tc is
port (  
    -- LTC Port Input
    iLTC_CLK        : in    std_logic;
    iLTC_IN_VAL     : in    std_logic;
    iLTC_IN_DATA    : in    std_logic_vector(63 downto 0);  -- 64 bits inputs from oLTC_OUT_DATA
    iLTC_IN_FR      : in    std_logic_vector(1 downto 0);   -- ltc frame rate;00:23/24; 01:25; 10:29/30
    -- Remapped Output
    oLTC_OUT_DATA   : out   tTimeCode_Ext                   -- Time Code Struction Output  
    );
end ltc_remap_2tc;

architecture rtl of ltc_remap_2tc is  
    
begin

    oLTC_OUT_DATA.tc.Units_of_frames        <= iLTC_IN_DATA(3 downto 0);  
    oLTC_OUT_DATA.tc.Tenths_of_frames       <= iLTC_IN_DATA(9 downto 8);
    oLTC_OUT_DATA.tc.Units_of_seconds       <= iLTC_IN_DATA(19 downto 16); 
    oLTC_OUT_DATA.tc.Tenths_of_seconds      <= iLTC_IN_DATA(26 downto 24); 
    oLTC_OUT_DATA.tc.Units_of_minutes       <= iLTC_IN_DATA(35 downto 32); 
    oLTC_OUT_DATA.tc.Tenths_of_minutes      <= iLTC_IN_DATA(42 downto 40); 
    oLTC_OUT_DATA.tc.Units_of_hours         <= iLTC_IN_DATA(51 downto 48); 
    oLTC_OUT_DATA.tc.Tenths_of_hours        <= iLTC_IN_DATA(57 downto 56); 

    --bit group

    oLTC_OUT_DATA.tc.First_Binary_Group     <= iLTC_IN_DATA(7 downto 4); 
    oLTC_OUT_DATA.tc.Second_Binary_Group    <= iLTC_IN_DATA(15 downto 12);
    oLTC_OUT_DATA.tc.Third_Binary_Group     <= iLTC_IN_DATA(23 downto 20);
    oLTC_OUT_DATA.tc.Fourth_Binary_Group    <= iLTC_IN_DATA(31 downto 28);
    oLTC_OUT_DATA.tc.Fifth_Binary_Group     <= iLTC_IN_DATA(39 downto 36);
    oLTC_OUT_DATA.tc.Sixth_Binary_Group     <= iLTC_IN_DATA(47 downto 44);
    oLTC_OUT_DATA.tc.Seventh_Binary_Group   <= iLTC_IN_DATA(55 downto 52);
    oLTC_OUT_DATA.tc.Eighth_Binary_Group    <= iLTC_IN_DATA(63 downto 60);

    --Drop frame & Color frame & Polarity correction
    oLTC_OUT_DATA.flag  <=  iLTC_IN_DATA(27) & iLTC_IN_DATA(11) & iLTC_IN_DATA(10)  when iLTC_IN_FR = "10" else 
                            iLTC_IN_DATA(59) & iLTC_IN_DATA(11) & '0'               when iLTC_IN_FR = "01" else 
                            iLTC_IN_DATA(27) & '0' & '0';
                            
    oLTC_OUT_DATA.bgf   <=  iLTC_IN_DATA(43) & iLTC_IN_DATA(58) & iLTC_IN_DATA(27)  when iLTC_IN_FR = "01" else 
                            iLTC_IN_DATA(59) & iLTC_IN_DATA(58) & iLTC_IN_DATA(43);
    
    --oLTC_OUT_DATA.flag                      <= iLTC_IN_DATA(59 downto 58) & iLTC_IN_DATA(43) & iLTC_IN_DATA(27) & iLTC_IN_DATA(11 downto 10);
    oLTC_OUT_DATA.dbb1                      <= (others => '0');
    oLTC_OUT_DATA.dbb2                      <= (others => '0');


end rtl;