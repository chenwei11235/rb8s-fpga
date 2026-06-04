-----------------------------------------------------------------------------------------
-- Description
--  
-----------------------------------------------------------------------------------------
-- Rev  Author  Date                Changes
-----------------------------------------------------------------------------------------
-- 1.1  XX      2019/10/31        Initial Draft
-----------------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;
library work;
use work.array_data_pkg.all;

package meta_proc_pkg is

    type tMETA_DMX_CTRL is record
        cust_anc_dmx_field  : std_logic;
        cust_anc_dmx_did    : std_logic_vector(7 downto 0);
        cust_anc_dmx_sdid   : std_logic_vector(7 downto 0);
    end record; 
    
    type tMETA_EMB_CTRL is record
        cust_anc_emb_en     : std_logic;
        cust_anc_emb_field  : std_logic;
        cust_anc_emb_line   : std_logic_vector(5 downto 0);
        cust_anc_emb_did    : std_logic_vector(7 downto 0);
        cust_anc_emb_sdid   : std_logic_vector(7 downto 0);
    end record;    
    
end package;