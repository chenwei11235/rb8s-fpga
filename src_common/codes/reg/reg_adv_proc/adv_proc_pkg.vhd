library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

library work;
use work.chromaticity_pkg.all;

package adv_proc_pkg is
        
    type tADV_PROC_CTRL is record
        adv1_proc_en        : std_logic;
        adv1_hdr2sdr_en     : std_logic;
        adv1_sdr2hdr_en     : std_logic;
        adv1_pq2hlg_en      : std_logic;
        adv1_chroma_ctrl    : tCHROMA_PROC_CTRL;
        adv2_proc_en        : std_logic;
        adv2_hdr2sdr_en     : std_logic;
        adv2_sdr2hdr_en     : std_logic;
        adv2_pq2hlg_en      : std_logic;
        adv2_chroma_ctrl    : tCHROMA_PROC_CTRL;
    end record;

    type tADV_PROC_STATUS is record
        adv1_chroma_status  : tCHROMA_PROC_STATUS;
        adv2_chroma_status  : tCHROMA_PROC_STATUS;
    end record;
        
end adv_proc_pkg;

