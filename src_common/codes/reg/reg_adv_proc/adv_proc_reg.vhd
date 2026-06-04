-----------------------------------------------------------------------------------------
-- Description
--  
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  ZK      2018/04/03  Initial Draft
-- 1.2  ZK      2018/04/10  Add src_chroma_hdr and dst_chroma_hdr
-- 1.3  ZK      2018/04/23  Modify the general registers and the address of group 2
-- 1.4  ZK      2018/05/22  Remove registers adv1_vid_src/adv2_vid_src
-- 1.5  ZK      2018/07/15  Add gADV_PROC_EN
--                          Remove src_chroma_hdr/dst_chroma_hdr and add out_clip_en
--                          Modify the registers of LUT to 12 bit width
-- 1.6  ZK      2019/01/23  Use BRAM mechanism for reading control registers
-- 1.7  CW      2026/03/11  Add registers for init 3D lut. Add uhd2hd_en bit in register chromaticity_enable for UHD2HD Downscaler 

-----------------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

library work;
use work.adv_proc_pkg.all;

entity adv_proc_reg is
generic(
    -- block enable
    gADV_PROC_EN    : std_logic_vector(1 downto 0):="00"
    );
port (
    iSYS_RESET      : in    std_logic;                      -- active high
    iREG_CLK        : in    std_logic;
    iREG_WADDR      : in    std_logic_vector(11 downto 0);
    iREG_WEN        : in    std_logic;
    iREG_WEN_BE     : in    std_logic_vector(3 downto 0);
    iREG_WDATA      : in    std_logic_vector(31 downto 0);
    iREG_RADDR      : in    std_logic_vector(11 downto 0);
    iREG_REN        : in    std_logic;   
    oREG_RDATA      : out   std_logic_vector(31 downto 0);
        
    -- register in/out
    oREG_CTRL       : out   tADV_PROC_CTRL;
    iREG_STATUS     : in    tADV_PROC_STATUS
);
end adv_proc_reg;

architecture RTL of adv_proc_reg is
    
    signal reg_ctrl     : tADV_PROC_CTRL;
    signal reg_rdata    : std_logic_vector(31 downto 0);

    type tREG_BRAM is array (0 to 255) of std_logic_vector(31 downto 0);
    signal bram_readback    : tREG_BRAM;
    signal bram_wen         : std_logic;
    signal bram_waddr       : std_logic_vector(7 downto 0);
    signal bram_wdata       : std_logic_vector(31 downto 0);
    signal bram_raddr       : std_logic_vector(7 downto 0);
    signal bram_rdata       : std_logic_vector(31 downto 0);
    
    function addr_mapping(
            pcie_addr : std_logic_vector(11 downto 0)
        )
        return std_logic_vector is
            variable bram_addr  : std_logic_vector(7 downto 0);
        begin
            case pcie_addr is
            when x"010" => bram_addr :=x"00";
            when x"020" => bram_addr :=x"01";
            when x"030" => bram_addr :=x"02"; 
            when x"034" => bram_addr :=x"03";                          
            when x"040" => bram_addr :=x"04";  
            when x"044" => bram_addr :=x"05";  
            when x"048" => bram_addr :=x"06";  
            when x"04C" => bram_addr :=x"07"; 
            when x"050" => bram_addr :=x"08"; 
            when x"054" => bram_addr :=x"09"; 
            when x"058" => bram_addr :=x"0A"; 
            when x"05C" => bram_addr :=x"0B"; 
            when x"060" => bram_addr :=x"0C";                   
            when x"064" => bram_addr :=x"0D"; 
            when x"068" => bram_addr :=x"0E"; 
            when x"06C" => bram_addr :=x"0F"; 
            when x"070" => bram_addr :=x"10";              
            when x"074" => bram_addr :=x"11"; 
            when x"078" => bram_addr :=x"12";
--            when x"07C" => bram_addr :=x"13";
            when x"080" => bram_addr :=x"14";
            when x"084" => bram_addr :=x"15";

            when x"210" => bram_addr :=x"40";
            when x"220" => bram_addr :=x"41";
            when x"230" => bram_addr :=x"42"; 
            when x"234" => bram_addr :=x"43";                          
            when x"240" => bram_addr :=x"44";  
            when x"244" => bram_addr :=x"45";  
            when x"248" => bram_addr :=x"46";  
            when x"24C" => bram_addr :=x"47"; 
            when x"250" => bram_addr :=x"48"; 
            when x"254" => bram_addr :=x"49"; 
            when x"258" => bram_addr :=x"4A"; 
            when x"25C" => bram_addr :=x"4B"; 
            when x"260" => bram_addr :=x"4C";                   
            when x"264" => bram_addr :=x"4D"; 
            when x"268" => bram_addr :=x"4E"; 
            when x"26C" => bram_addr :=x"4F"; 
            when x"270" => bram_addr :=x"50";              
            when x"274" => bram_addr :=x"51"; 
            when x"278" => bram_addr :=x"52";
--            when x"27C" => bram_addr :=x"53";
            when x"280" => bram_addr :=x"54";
            when x"284" => bram_addr :=x"55";

            when others  => bram_addr :=x"FF";
            end case;
            return bram_addr;
    end addr_mapping;
                    
begin

    -- !!!! the register space starts from 0x10 because the 0x00~0x0F is occupied by the capability header

    -------------------------------------------------
    -- write access (Parallel, 32 bits)
    -------------------------------------------------
    adv1_register: if (gADV_PROC_EN(0)='1') generate
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            reg_ctrl.adv1_chroma_ctrl.lut_gbrS_wen  <= '0';
            reg_ctrl.adv1_chroma_ctrl.lut_gbrD_wen  <= '0';
            reg_ctrl.adv1_chroma_ctrl.lut_3d_wen    <= '0';-- 2026/03/11  Add  for init 3D lut
            if (iREG_WEN='1') then
                case iREG_WADDR is
                -- general
                when x"010" => 
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv1_proc_en                   <= iREG_WDATA(0);
                                end if;
                -- chroma
                when x"020" => 
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.proc_bypass   <= iREG_WDATA(0);
                                    reg_ctrl.adv1_chroma_ctrl.out_clip_en   <= iREG_WDATA(1);
                                    reg_ctrl.adv1_chroma_ctrl.lut_gbrS_en   <= iREG_WDATA(4);
                                    reg_ctrl.adv1_chroma_ctrl.lut_gbrD_en   <= iREG_WDATA(5);
                                    reg_ctrl.adv1_chroma_ctrl.gbr_S2D_en    <= iREG_WDATA(6);
                                    reg_ctrl.adv1_chroma_ctrl.lut_3d_en     <= iREG_WDATA(7);-- 2026/03/11  Add  for init 3D lut
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.uhd2hd_en     <= iREG_WDATA(8);-- 2026/03/11  Add  for enable UHD2HD downscaler
                                    reg_ctrl.adv1_chroma_ctrl.clip_down     <= iREG_WDATA(9);-- 2026/03/11  Add  for enable clip down adv input
                                    reg_ctrl.adv1_chroma_ctrl.clip_up       <= iREG_WDATA(10);-- 2026/03/11  Add  for enable clip up adv input
                               end if;
                when x"030" =>  
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.lut_gbrS_wdata(7 downto 0)    <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.lut_gbrS_wdata(11 downto 8)   <= iREG_WDATA(11 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.lut_gbrS_waddr(7 downto 0)    <= iREG_WDATA(23 downto 16);
                                end if;  
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.lut_gbrS_waddr(11 downto 8)   <= iREG_WDATA(27 downto 24);
                                end if;                                
                                reg_ctrl.adv1_chroma_ctrl.lut_gbrS_wen   <= '1';
                when x"034" =>  
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.lut_gbrD_wdata(7 downto 0)    <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.lut_gbrD_wdata(11 downto 8)   <= iREG_WDATA(11 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.lut_gbrD_waddr(7 downto 0)    <= iREG_WDATA(23 downto 16);
                                end if;  
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.lut_gbrD_waddr(11 downto 8)   <= iREG_WDATA(27 downto 24);
                                end if;                                
                                reg_ctrl.adv1_chroma_ctrl.lut_gbrD_wen   <= '1';
                -- coeff_yc2gbr
                when x"040" =>  
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_yc2gbr(0)(7 downto 0)   <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_yc2gbr(0)(15 downto 8)  <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_yc2gbr(1)(7 downto 0)   <= iREG_WDATA(23 downto 16);
                                end if;  
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_yc2gbr(1)(15 downto 8)  <= iREG_WDATA(31 downto 24);
                                end if;      
                when x"044" =>  
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_yc2gbr(2)(7 downto 0)   <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_yc2gbr(2)(15 downto 8)  <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_yc2gbr(3)(7 downto 0)   <= iREG_WDATA(23 downto 16);
                                end if;  
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_yc2gbr(3)(15 downto 8)  <= iREG_WDATA(31 downto 24);
                                end if;
                when x"048" =>  
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_yc2gbr(4)(7 downto 0)   <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_yc2gbr(4)(15 downto 8)  <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_yc2gbr(5)(7 downto 0)   <= iREG_WDATA(23 downto 16);
                                end if;  
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_yc2gbr(5)(15 downto 8)  <= iREG_WDATA(31 downto 24);
                                end if;
                when x"04C" =>  
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_yc2gbr(6)(7 downto 0)   <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_yc2gbr(6)(15 downto 8)  <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_yc2gbr(7)(7 downto 0)   <= iREG_WDATA(23 downto 16);
                                end if;  
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_yc2gbr(7)(15 downto 8)  <= iREG_WDATA(31 downto 24);
                                end if;
                when x"050" =>  
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_yc2gbr(8)(7 downto 0)   <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_yc2gbr(8)(15 downto 8)  <= iREG_WDATA(15 downto 8);
                                end if;
                -- coeff_S2D
                when x"054" =>  
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_S2D(0)(7 downto 0)      <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_S2D(0)(15 downto 8)     <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_S2D(1)(7 downto 0)      <= iREG_WDATA(23 downto 16);
                                end if;  
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_S2D(1)(15 downto 8)     <= iREG_WDATA(31 downto 24);
                                end if;      
                when x"058" =>  
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_S2D(2)(7 downto 0)      <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_S2D(2)(15 downto 8)     <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_S2D(3)(7 downto 0)      <= iREG_WDATA(23 downto 16);
                                end if;  
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_S2D(3)(15 downto 8)     <= iREG_WDATA(31 downto 24);
                                end if;
                when x"05C" =>  
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_S2D(4)(7 downto 0)      <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_S2D(4)(15 downto 8)     <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_S2D(5)(7 downto 0)      <= iREG_WDATA(23 downto 16);
                                end if;  
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_S2D(5)(15 downto 8)     <= iREG_WDATA(31 downto 24);
                                end if;
                when x"060" =>  
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_S2D(6)(7 downto 0)      <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_S2D(6)(15 downto 8)     <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_S2D(7)(7 downto 0)      <= iREG_WDATA(23 downto 16);
                                end if;  
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_S2D(7)(15 downto 8)     <= iREG_WDATA(31 downto 24);
                                end if;
                when x"064" =>  
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_S2D(8)(7 downto 0)      <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_S2D(8)(15 downto 8)     <= iREG_WDATA(15 downto 8);
                                end if;
                -- coeff_gbr2yc
                when x"068" =>  
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_gbr2yc(0)(7 downto 0)   <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_gbr2yc(0)(15 downto 8)  <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_gbr2yc(1)(7 downto 0)   <= iREG_WDATA(23 downto 16);
                                end if;  
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_gbr2yc(1)(15 downto 8)  <= iREG_WDATA(31 downto 24);
                                end if;      
                when x"06C" =>  
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_gbr2yc(2)(7 downto 0)   <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_gbr2yc(2)(15 downto 8)  <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_gbr2yc(3)(7 downto 0)   <= iREG_WDATA(23 downto 16);
                                end if;  
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_gbr2yc(3)(15 downto 8)  <= iREG_WDATA(31 downto 24);
                                end if;
                when x"070" =>  
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_gbr2yc(4)(7 downto 0)   <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_gbr2yc(4)(15 downto 8)  <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_gbr2yc(5)(7 downto 0)   <= iREG_WDATA(23 downto 16);
                                end if;  
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_gbr2yc(5)(15 downto 8)  <= iREG_WDATA(31 downto 24);
                                end if;
                when x"074" =>  
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_gbr2yc(6)(7 downto 0)   <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_gbr2yc(6)(15 downto 8)  <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_gbr2yc(7)(7 downto 0)   <= iREG_WDATA(23 downto 16);
                                end if;  
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_gbr2yc(7)(15 downto 8)  <= iREG_WDATA(31 downto 24);
                                end if;
                when x"078" =>  
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_gbr2yc(8)(7 downto 0)   <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.coeff_gbr2yc(8)(15 downto 8)  <= iREG_WDATA(15 downto 8);
                                end if;
                when x"07c" =>  
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv1_hdr2sdr_en    <= iREG_WDATA(0);
                                    reg_ctrl.adv1_sdr2hdr_en    <= iREG_WDATA(1);
                                    reg_ctrl.adv1_pq2hlg_en     <= iREG_WDATA(2);
                                end if;
-- 2026/03/11  Add awrite ddress register for init 3D lut
                when x"080" =>  
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.lut_3d_waddr(7 downto 0)      <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.lut_3d_waddr(15 downto 8)     <= iREG_WDATA(15 downto 8);
                                end if;
-- 2026/03/11  Add write data register for init 3D lut
                when x"084" =>  
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.lut_3d_wdata(7 downto 0)     <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.lut_3d_wdata(15 downto 8)    <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.lut_3d_wdata(23 downto 16)   <= iREG_WDATA(23 downto 16);
                                end if;  
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.adv1_chroma_ctrl.lut_3d_wdata(29 downto 24)   <= iREG_WDATA(29 downto 24);
                                end if;                                
                                reg_ctrl.adv1_chroma_ctrl.lut_3d_wen   <= '1';
                -- Undefined
                when others => null;
                end case;
            end if;
        end if;
    end process;
    end generate adv1_register;

    adv2_register: if (gADV_PROC_EN(1)='1') generate
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            reg_ctrl.adv2_chroma_ctrl.lut_gbrS_wen  <= '0';
            reg_ctrl.adv2_chroma_ctrl.lut_gbrD_wen  <= '0';
            reg_ctrl.adv2_chroma_ctrl.lut_3d_wen    <= '0'; -- 2026/03/11  Add  for init 3D lut
            if (iREG_WEN='1') then
                case iREG_WADDR is
                -- general
                when x"210" => 
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv2_proc_en                   <= iREG_WDATA(0);
                                end if;
                -- chroma
                when x"220" => 
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.proc_bypass   <= iREG_WDATA(0);
                                    reg_ctrl.adv2_chroma_ctrl.out_clip_en   <= iREG_WDATA(1);                      
                                    reg_ctrl.adv2_chroma_ctrl.lut_gbrS_en   <= iREG_WDATA(4);
                                    reg_ctrl.adv2_chroma_ctrl.lut_gbrD_en   <= iREG_WDATA(5);
                                    reg_ctrl.adv2_chroma_ctrl.gbr_S2D_en    <= iREG_WDATA(6);
                                    reg_ctrl.adv2_chroma_ctrl.lut_3d_en     <= iREG_WDATA(7);-- 2026/03/11  Add  for init 3D lut
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.uhd2hd_en     <= iREG_WDATA(8);-- 2026/03/11  Add  for enable UHD2HD downscaler
                                    reg_ctrl.adv2_chroma_ctrl.clip_down     <= iREG_WDATA(9);-- 2026/03/11  Add  for enable clip down adv input
                                    reg_ctrl.adv2_chroma_ctrl.clip_up       <= iREG_WDATA(10);-- 2026/03/11  Add  for enable clip up adv input
                                end if;
                when x"230" =>  
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.lut_gbrS_wdata(7 downto 0)    <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.lut_gbrS_wdata(11 downto 8)   <= iREG_WDATA(11 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.lut_gbrS_waddr(7 downto 0)    <= iREG_WDATA(23 downto 16);
                                end if;  
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.lut_gbrS_waddr(11 downto 8)   <= iREG_WDATA(27 downto 24);
                                end if;                                
                                reg_ctrl.adv2_chroma_ctrl.lut_gbrS_wen   <= '1';
                when x"234" =>  
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.lut_gbrD_wdata(7 downto 0)    <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.lut_gbrD_wdata(11 downto 8)   <= iREG_WDATA(11 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.lut_gbrD_waddr(7 downto 0)    <= iREG_WDATA(23 downto 16);
                                end if;  
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.lut_gbrD_waddr(11 downto 8)   <= iREG_WDATA(27 downto 24);
                                end if;                                
                                reg_ctrl.adv2_chroma_ctrl.lut_gbrD_wen   <= '1';
                -- coeff_yc2gbr
                when x"240" =>  
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_yc2gbr(0)(7 downto 0)   <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_yc2gbr(0)(15 downto 8)  <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_yc2gbr(1)(7 downto 0)   <= iREG_WDATA(23 downto 16);
                                end if;  
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_yc2gbr(1)(15 downto 8)  <= iREG_WDATA(31 downto 24);
                                end if;      
                when x"244" =>  
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_yc2gbr(2)(7 downto 0)   <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_yc2gbr(2)(15 downto 8)  <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_yc2gbr(3)(7 downto 0)   <= iREG_WDATA(23 downto 16);
                                end if;  
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_yc2gbr(3)(15 downto 8)  <= iREG_WDATA(31 downto 24);
                                end if;
                when x"248" =>  
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_yc2gbr(4)(7 downto 0)   <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_yc2gbr(4)(15 downto 8)  <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_yc2gbr(5)(7 downto 0)   <= iREG_WDATA(23 downto 16);
                                end if;  
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_yc2gbr(5)(15 downto 8)  <= iREG_WDATA(31 downto 24);
                                end if;
                when x"24C" =>  
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_yc2gbr(6)(7 downto 0)   <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_yc2gbr(6)(15 downto 8)  <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_yc2gbr(7)(7 downto 0)   <= iREG_WDATA(23 downto 16);
                                end if;  
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_yc2gbr(7)(15 downto 8)  <= iREG_WDATA(31 downto 24);
                                end if;
                when x"250" =>  
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_yc2gbr(8)(7 downto 0)   <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_yc2gbr(8)(15 downto 8)  <= iREG_WDATA(15 downto 8);
                                end if;
                -- coeff_S2D
                when x"254" =>  
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_S2D(0)(7 downto 0)      <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_S2D(0)(15 downto 8)     <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_S2D(1)(7 downto 0)      <= iREG_WDATA(23 downto 16);
                                end if;  
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_S2D(1)(15 downto 8)     <= iREG_WDATA(31 downto 24);
                                end if;      
                when x"258" =>  
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_S2D(2)(7 downto 0)      <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_S2D(2)(15 downto 8)     <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_S2D(3)(7 downto 0)      <= iREG_WDATA(23 downto 16);
                                end if;  
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_S2D(3)(15 downto 8)     <= iREG_WDATA(31 downto 24);
                                end if;
                when x"25C" =>  
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_S2D(4)(7 downto 0)      <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_S2D(4)(15 downto 8)     <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_S2D(5)(7 downto 0)      <= iREG_WDATA(23 downto 16);
                                end if;  
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_S2D(5)(15 downto 8)     <= iREG_WDATA(31 downto 24);
                                end if;
                when x"260" =>  
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_S2D(6)(7 downto 0)      <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_S2D(6)(15 downto 8)     <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_S2D(7)(7 downto 0)      <= iREG_WDATA(23 downto 16);
                                end if;  
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_S2D(7)(15 downto 8)     <= iREG_WDATA(31 downto 24);
                                end if;
                when x"264" =>  
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_S2D(8)(7 downto 0)      <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_S2D(8)(15 downto 8)     <= iREG_WDATA(15 downto 8);
                                end if;
                -- coeff_gbr2yc
                when x"268" =>  
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_gbr2yc(0)(7 downto 0)   <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_gbr2yc(0)(15 downto 8)  <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_gbr2yc(1)(7 downto 0)   <= iREG_WDATA(23 downto 16);
                                end if;  
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_gbr2yc(1)(15 downto 8)  <= iREG_WDATA(31 downto 24);
                                end if;      
                when x"26C" =>  
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_gbr2yc(2)(7 downto 0)   <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_gbr2yc(2)(15 downto 8)  <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_gbr2yc(3)(7 downto 0)   <= iREG_WDATA(23 downto 16);
                                end if;  
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_gbr2yc(3)(15 downto 8)  <= iREG_WDATA(31 downto 24);
                                end if;
                when x"270" =>  
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_gbr2yc(4)(7 downto 0)   <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_gbr2yc(4)(15 downto 8)  <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_gbr2yc(5)(7 downto 0)   <= iREG_WDATA(23 downto 16);
                                end if;  
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_gbr2yc(5)(15 downto 8)  <= iREG_WDATA(31 downto 24);
                                end if;
                when x"274" =>  
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_gbr2yc(6)(7 downto 0)   <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_gbr2yc(6)(15 downto 8)  <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_gbr2yc(7)(7 downto 0)   <= iREG_WDATA(23 downto 16);
                                end if;  
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_gbr2yc(7)(15 downto 8)  <= iREG_WDATA(31 downto 24);
                                end if;
                when x"278" =>  
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_gbr2yc(8)(7 downto 0)   <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.coeff_gbr2yc(8)(15 downto 8)  <= iREG_WDATA(15 downto 8);
                                end if;      
                when x"27c" =>  
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv2_hdr2sdr_en    <= iREG_WDATA(0);
                                    reg_ctrl.adv2_sdr2hdr_en    <= iREG_WDATA(1);
                                    reg_ctrl.adv2_pq2hlg_en     <= iREG_WDATA(2);
                                end if;          
-- 2026/03/11 Add awrite ddress register for init 3D lut
                when x"280" =>  
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.lut_3d_waddr(7 downto 0)      <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.lut_3d_waddr(15 downto 8)     <= iREG_WDATA(15 downto 8);
                                end if;
-- 2026/03/11  Add write data register for init 3D lut
                when x"284" =>  
                                if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.lut_3d_wdata(7 downto 0)     <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.lut_3d_wdata(15 downto 8)    <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.lut_3d_wdata(23 downto 16)   <= iREG_WDATA(23 downto 16);
                                end if;  
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.adv2_chroma_ctrl.lut_3d_wdata(29 downto 24)   <= iREG_WDATA(29 downto 24);
                                end if;                                
                                reg_ctrl.adv2_chroma_ctrl.lut_3d_wen   <= '1';                
                -- Undefined
                when others => null;
                end case;
            end if;
        end if;
    end process;
    end generate adv2_register;
    
    -- register outputs    
    oREG_CTRL   <= reg_ctrl;
               
    ------------------------------------------------
    -- read access (Parallel, 32 bits)
    ------------------------------------------------ 
    bram_wen    <= iREG_WEN and (iREG_WEN_BE(0) or iREG_WEN_BE(1) or iREG_WEN_BE(2) or iREG_WEN_BE(3));
    bram_wdata  <= iREG_WDATA;
    bram_waddr  <= addr_mapping(iREG_WADDR);
    bram_raddr  <= addr_mapping(iREG_RADDR);
                      
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            if (bram_wen='1') then
                bram_readback(conv_integer(bram_waddr)) <= bram_wdata;
            end if;
        end if;
    end process;
    
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            bram_rdata   <= bram_readback(conv_integer(bram_raddr));
        end if;
    end process;

    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            reg_rdata   <= bram_rdata;
        end if;
    end process;
    oREG_RDATA  <= reg_rdata;
        
--    process(iREG_CLK)
--    begin
--        if (iREG_CLK'event and iREG_CLK='1') then
--            case iREG_RADDR is
--            -----------------------------------------------
--            -- Group 1
--            -----------------------------------------------
--            -- general
--            when x"010" =>  reg_rdata               <= (others=>'0');
--                            reg_rdata(0)            <= reg_ctrl.adv1_proc_en;
--            -- chroma
--            when x"020" =>  reg_rdata               <= (others=>'0');
--                            reg_rdata(0)            <= reg_ctrl.adv1_chroma_ctrl.proc_bypass;
--                            reg_rdata(1)            <= reg_ctrl.adv1_chroma_ctrl.out_clip_en;
--                            reg_rdata(4)            <= reg_ctrl.adv1_chroma_ctrl.lut_gbrS_en;
--                            reg_rdata(5)            <= reg_ctrl.adv1_chroma_ctrl.lut_gbrD_en;
--                            reg_rdata(6)            <= reg_ctrl.adv1_chroma_ctrl.gbr_S2D_en;
--            when x"030" =>  reg_rdata               <= (others=>'0');
--                            reg_rdata(11 downto 0)  <= reg_ctrl.adv1_chroma_ctrl.lut_gbrS_wdata;
--                            reg_rdata(27 downto 16) <= reg_ctrl.adv1_chroma_ctrl.lut_gbrS_waddr;
--            when x"034" =>  reg_rdata               <= (others=>'0');
--                            reg_rdata(11 downto 0)  <= reg_ctrl.adv1_chroma_ctrl.lut_gbrD_wdata;
--                            reg_rdata(27 downto 16) <= reg_ctrl.adv1_chroma_ctrl.lut_gbrD_waddr; 
--            -- coeff_yc2gbr
--            when x"040" =>  reg_rdata               <= (others=>'0');
--                            reg_rdata(15 downto 0)  <= reg_ctrl.adv1_chroma_ctrl.coeff_yc2gbr(0);
--                            reg_rdata(31 downto 16) <= reg_ctrl.adv1_chroma_ctrl.coeff_yc2gbr(1);  
--            when x"044" =>  reg_rdata               <= (others=>'0');
--                            reg_rdata(15 downto 0)  <= reg_ctrl.adv1_chroma_ctrl.coeff_yc2gbr(2);
--                            reg_rdata(31 downto 16) <= reg_ctrl.adv1_chroma_ctrl.coeff_yc2gbr(3);
--            when x"048" =>  reg_rdata               <= (others=>'0');
--                            reg_rdata(15 downto 0)  <= reg_ctrl.adv1_chroma_ctrl.coeff_yc2gbr(4);
--                            reg_rdata(31 downto 16) <= reg_ctrl.adv1_chroma_ctrl.coeff_yc2gbr(5);
--            when x"04C" =>  reg_rdata               <= (others=>'0');
--                            reg_rdata(15 downto 0)  <= reg_ctrl.adv1_chroma_ctrl.coeff_yc2gbr(6);
--                            reg_rdata(31 downto 16) <= reg_ctrl.adv1_chroma_ctrl.coeff_yc2gbr(7);
--            when x"050" =>  reg_rdata               <= (others=>'0');
--                            reg_rdata(15 downto 0)  <= reg_ctrl.adv1_chroma_ctrl.coeff_yc2gbr(8);
--            -- coeff_S2D
--            when x"054" =>  reg_rdata               <= (others=>'0');
--                            reg_rdata(15 downto 0)  <= reg_ctrl.adv1_chroma_ctrl.coeff_S2D(0);
--                            reg_rdata(31 downto 16) <= reg_ctrl.adv1_chroma_ctrl.coeff_S2D(1);  
--            when x"058" =>  reg_rdata               <= (others=>'0');
--                            reg_rdata(15 downto 0)  <= reg_ctrl.adv1_chroma_ctrl.coeff_S2D(2);
--                            reg_rdata(31 downto 16) <= reg_ctrl.adv1_chroma_ctrl.coeff_S2D(3);
--            when x"05C" =>  reg_rdata               <= (others=>'0');
--                            reg_rdata(15 downto 0)  <= reg_ctrl.adv1_chroma_ctrl.coeff_S2D(4);
--                            reg_rdata(31 downto 16) <= reg_ctrl.adv1_chroma_ctrl.coeff_S2D(5);
--            when x"060" =>  reg_rdata               <= (others=>'0');
--                            reg_rdata(15 downto 0)  <= reg_ctrl.adv1_chroma_ctrl.coeff_S2D(6);
--                            reg_rdata(31 downto 16) <= reg_ctrl.adv1_chroma_ctrl.coeff_S2D(7);
--            when x"064" =>  reg_rdata               <= (others=>'0');
--                            reg_rdata(15 downto 0)  <= reg_ctrl.adv1_chroma_ctrl.coeff_S2D(8);
--            -- coeff_gbr2yc
--            when x"068" =>  reg_rdata               <= (others=>'0');
--                            reg_rdata(15 downto 0)  <= reg_ctrl.adv1_chroma_ctrl.coeff_gbr2yc(0);
--                            reg_rdata(31 downto 16) <= reg_ctrl.adv1_chroma_ctrl.coeff_gbr2yc(1);  
--            when x"06C" =>  reg_rdata               <= (others=>'0');
--                            reg_rdata(15 downto 0)  <= reg_ctrl.adv1_chroma_ctrl.coeff_gbr2yc(2);
--                            reg_rdata(31 downto 16) <= reg_ctrl.adv1_chroma_ctrl.coeff_gbr2yc(3);
--            when x"070" =>  reg_rdata               <= (others=>'0');
--                            reg_rdata(15 downto 0)  <= reg_ctrl.adv1_chroma_ctrl.coeff_gbr2yc(4);
--                            reg_rdata(31 downto 16) <= reg_ctrl.adv1_chroma_ctrl.coeff_gbr2yc(5);
--            when x"074" =>  reg_rdata               <= (others=>'0');
--                            reg_rdata(15 downto 0)  <= reg_ctrl.adv1_chroma_ctrl.coeff_gbr2yc(6);
--                            reg_rdata(31 downto 16) <= reg_ctrl.adv1_chroma_ctrl.coeff_gbr2yc(7);
--            when x"078" =>  reg_rdata               <= (others=>'0');
--                            reg_rdata(15 downto 0)  <= reg_ctrl.adv1_chroma_ctrl.coeff_gbr2yc(8);  
--            -----------------------------------------------
--            -- Group 2
--            -----------------------------------------------
--            -- general
--            when x"210" =>  reg_rdata               <= (others=>'0');
--                            reg_rdata(0)            <= reg_ctrl.adv2_proc_en;
--            -- chroma
--            when x"220" =>  reg_rdata               <= (others=>'0');
--                            reg_rdata(0)            <= reg_ctrl.adv2_chroma_ctrl.proc_bypass;
--                            reg_rdata(1)            <= reg_ctrl.adv2_chroma_ctrl.out_clip_en;
--                            reg_rdata(4)            <= reg_ctrl.adv2_chroma_ctrl.lut_gbrS_en;
--                            reg_rdata(5)            <= reg_ctrl.adv2_chroma_ctrl.lut_gbrD_en;
--                            reg_rdata(6)            <= reg_ctrl.adv2_chroma_ctrl.gbr_S2D_en;
--            when x"230" =>  reg_rdata               <= (others=>'0');
--                            reg_rdata(11 downto 0)  <= reg_ctrl.adv2_chroma_ctrl.lut_gbrS_wdata;
--                            reg_rdata(27 downto 16) <= reg_ctrl.adv2_chroma_ctrl.lut_gbrS_waddr;
--            when x"234" =>  reg_rdata               <= (others=>'0');
--                            reg_rdata(11 downto 0)  <= reg_ctrl.adv2_chroma_ctrl.lut_gbrD_wdata;
--                            reg_rdata(27 downto 16) <= reg_ctrl.adv2_chroma_ctrl.lut_gbrD_waddr; 
--            -- coeff_yc2gbr
--            when x"240" =>  reg_rdata               <= (others=>'0');
--                            reg_rdata(15 downto 0)  <= reg_ctrl.adv2_chroma_ctrl.coeff_yc2gbr(0);
--                            reg_rdata(31 downto 16) <= reg_ctrl.adv2_chroma_ctrl.coeff_yc2gbr(1);  
--            when x"244" =>  reg_rdata               <= (others=>'0');
--                            reg_rdata(15 downto 0)  <= reg_ctrl.adv2_chroma_ctrl.coeff_yc2gbr(2);
--                            reg_rdata(31 downto 16) <= reg_ctrl.adv2_chroma_ctrl.coeff_yc2gbr(3);
--            when x"248" =>  reg_rdata               <= (others=>'0');
--                            reg_rdata(15 downto 0)  <= reg_ctrl.adv2_chroma_ctrl.coeff_yc2gbr(4);
--                            reg_rdata(31 downto 16) <= reg_ctrl.adv2_chroma_ctrl.coeff_yc2gbr(5);
--            when x"24C" =>  reg_rdata               <= (others=>'0');
--                            reg_rdata(15 downto 0)  <= reg_ctrl.adv2_chroma_ctrl.coeff_yc2gbr(6);
--                            reg_rdata(31 downto 16) <= reg_ctrl.adv2_chroma_ctrl.coeff_yc2gbr(7);
--            when x"250" =>  reg_rdata               <= (others=>'0');
--                            reg_rdata(15 downto 0)  <= reg_ctrl.adv2_chroma_ctrl.coeff_yc2gbr(8);
--            -- coeff_S2D
--            when x"254" =>  reg_rdata               <= (others=>'0');
--                            reg_rdata(15 downto 0)  <= reg_ctrl.adv2_chroma_ctrl.coeff_S2D(0);
--                            reg_rdata(31 downto 16) <= reg_ctrl.adv2_chroma_ctrl.coeff_S2D(1);  
--            when x"258" =>  reg_rdata               <= (others=>'0');
--                            reg_rdata(15 downto 0)  <= reg_ctrl.adv2_chroma_ctrl.coeff_S2D(2);
--                            reg_rdata(31 downto 16) <= reg_ctrl.adv2_chroma_ctrl.coeff_S2D(3);
--            when x"25C" =>  reg_rdata               <= (others=>'0');
--                            reg_rdata(15 downto 0)  <= reg_ctrl.adv2_chroma_ctrl.coeff_S2D(4);
--                            reg_rdata(31 downto 16) <= reg_ctrl.adv2_chroma_ctrl.coeff_S2D(5);
--            when x"260" =>  reg_rdata               <= (others=>'0');
--                            reg_rdata(15 downto 0)  <= reg_ctrl.adv2_chroma_ctrl.coeff_S2D(6);
--                            reg_rdata(31 downto 16) <= reg_ctrl.adv2_chroma_ctrl.coeff_S2D(7);
--            when x"264" =>  reg_rdata               <= (others=>'0');
--                            reg_rdata(15 downto 0)  <= reg_ctrl.adv2_chroma_ctrl.coeff_S2D(8);
--            -- coeff_gbr2yc
--            when x"268" =>  reg_rdata               <= (others=>'0');
--                            reg_rdata(15 downto 0)  <= reg_ctrl.adv2_chroma_ctrl.coeff_gbr2yc(0);
--                            reg_rdata(31 downto 16) <= reg_ctrl.adv2_chroma_ctrl.coeff_gbr2yc(1);  
--            when x"26C" =>  reg_rdata               <= (others=>'0');
--                            reg_rdata(15 downto 0)  <= reg_ctrl.adv2_chroma_ctrl.coeff_gbr2yc(2);
--                            reg_rdata(31 downto 16) <= reg_ctrl.adv2_chroma_ctrl.coeff_gbr2yc(3);
--            when x"270" =>  reg_rdata               <= (others=>'0');
--                            reg_rdata(15 downto 0)  <= reg_ctrl.adv2_chroma_ctrl.coeff_gbr2yc(4);
--                            reg_rdata(31 downto 16) <= reg_ctrl.adv2_chroma_ctrl.coeff_gbr2yc(5);
--            when x"274" =>  reg_rdata               <= (others=>'0');
--                            reg_rdata(15 downto 0)  <= reg_ctrl.adv2_chroma_ctrl.coeff_gbr2yc(6);
--                            reg_rdata(31 downto 16) <= reg_ctrl.adv2_chroma_ctrl.coeff_gbr2yc(7);
--            when x"278" =>  reg_rdata               <= (others=>'0');
--                            reg_rdata(15 downto 0)  <= reg_ctrl.adv2_chroma_ctrl.coeff_gbr2yc(8);  
            
--            -- Undefined
--            when others =>  reg_rdata               <= (others=>'0');   
--            end case;
--        end if;
--    end process;
--    oREG_RDATA  <= reg_rdata;

end RTL;