-----------------------------------------------------------------------------------------
-- Description
--  
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  KZ      2017/08/22  Initial Draft
-----------------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

library work;
use work.mem_end_cap_pkg.all;

entity mem_end_reg is
port (
    iSYS_RESET      : in    std_logic;                      -- active high
    iREG_CLK        : in    std_logic;
    iREG_WADDR      : in    std_logic_vector(7 downto 0);
    iREG_WEN        : in    std_logic;
    iREG_WEN_BE     : in    std_logic_vector(3 downto 0);
    iREG_WDATA      : in    std_logic_vector(31 downto 0);
    iREG_RADDR      : in    std_logic_vector(7 downto 0);
    iREG_REN        : in    std_logic;   
    oREG_RDATA      : out   std_logic_vector(31 downto 0)
);
end mem_end_reg;

architecture RTL of mem_end_reg is
    
    signal reg_ctrl     : tMEM_END_CTRL;
    signal reg_rdata    : std_logic_vector(31 downto 0);
    
begin

    -- !!!! the register space starts from 0x10 because the 0x00~0x0F is occupied by the capability header

    -------------------------------------------------
    -- write access (Parallel, 32 bits)
    -------------------------------------------------
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            if (iREG_WEN='1') then
                case iREG_WADDR is
                
                -- Debug Registers
                when x"10"  => if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.dbg_reg_ctrl1(7 downto 0)      <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.dbg_reg_ctrl1(15 downto 8)     <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.dbg_reg_ctrl1(23 downto 16)    <= iREG_WDATA(23 downto 16);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.dbg_reg_ctrl1(31 downto 24)    <= iREG_WDATA(31 downto 24);
                                end if;                                
                when x"F8"  => if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.dbg_reg_ctrl2(7 downto 0)      <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    reg_ctrl.dbg_reg_ctrl2(15 downto 8)     <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    reg_ctrl.dbg_reg_ctrl2(23 downto 16)    <= iREG_WDATA(23 downto 16);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    reg_ctrl.dbg_reg_ctrl2(31 downto 24)    <= iREG_WDATA(31 downto 24);
                                end if; 
                
                -- Undefined
                when others => null;
                end case;
            end if;
        end if;
    end process;
               
    ------------------------------------------------
    -- read access (Parallel, 32 bits)
    ------------------------------------------------
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            case iREG_RADDR is
            
            -- Debug Registers
            when x"10"  =>  reg_rdata               <= reg_ctrl.dbg_reg_ctrl1;
            when x"14"  =>  reg_rdata               <= x"11223344";
            when x"F8"  =>  reg_rdata               <= reg_ctrl.dbg_reg_ctrl2;
            when x"FC"  =>  reg_rdata               <= x"AABBCCDD";
            -- Undefined
            when others =>  reg_rdata               <= (others=>'0');   
            end case;
        end if;
    end process;
    oREG_RDATA  <= reg_rdata;

end RTL;