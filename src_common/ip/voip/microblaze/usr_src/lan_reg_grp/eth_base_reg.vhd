------------------------------------------------------------------------------------
-- Description:
--  base control and status register:
--  offset      name        description
--  0x00        mc_version  microblaze software version. yymmddxx
--  0x04        Intr_src    interrupt source register
--                          bit0:   eth0_recv_valid  
--                          bit1:   eth0_recv_error  
--                          bit2:   eth0_send_error 
--                          bit3:   rsvd
--                          bit0:   eth1_recv_valid  
--                          bit1:   eth1_recv_error  
--                          bit2:   eth1_send_error 
--                          bit3:   rsvd
-- ---- -------------- ---------- ---------------------------------------------------
-- Rev  Author          Date            Changes
-- 1.0  ligx            2018/06/22      Initial draft
-- 1.1	ligx			2018/07/10		expand address space from 8bits to 12bits
-- 1.2	ligx			2018/07/27		Add oMB_REG_RD_ACK
-------------------------------------------------------------------------------------

--^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;
--^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
entity eth_base_reg is
generic(
    gBASE_ADDR          : std_logic_vector(15 downto 0)   := x"0000"
    );
port (
    iSYS_RESET          : in    std_logic;                      -- active high
    iREG_CLK            : in    std_logic;
    -----------  from microblaze axi reg_grp -------------
    iREG_WADDR          : in    std_logic_vector(31 downto 0);
    iREG_WEN            : in    std_logic;
    iREG_WEN_BE         : in    std_logic_vector(3 downto 0);
    iREG_WDATA          : in    std_logic_vector(31 downto 0);
    iREG_RADDR          : in    std_logic_vector(31 downto 0);
    iREG_REN            : in    std_logic;   
    oREG_RDATA          : out   std_logic_vector(31 downto 0);
    
    -----------  connect with register bus ---------------  
    oMB_REG_RD_ACK      : out   std_logic; 
    oMB_VERSION         : out   std_logic_vector(31 downto 0);
    iINTR_SRC           : in    std_logic_vector(31 downto 0)
);
end eth_base_reg;

architecture RTL of eth_base_reg is
    
    signal reg_rdata        : std_logic_vector(31 downto 0);
    signal debug_reg        : std_logic_vector(31 downto 0);  
    signal  reg_rd_sel      : std_logic;
    signal  reg_wr_sel      : std_logic;
    signal  reg_rd_en       : std_logic;
    signal  reg_wr_en       : std_logic; 
  
begin   
    reg_rd_sel      <= '1' when iREG_RADDR(15 downto 12) = gBASE_ADDR(15 downto 12) else '0';
    reg_rd_en       <= reg_rd_sel and iREG_REN;
    
    reg_wr_sel      <= '1' when iREG_WADDR(15 downto 12) = gBASE_ADDR(15 downto 12) else '0';
    reg_wr_en       <= reg_wr_sel and iREG_WEN;       
    
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            if (reg_wr_en='1') then
                case iREG_WADDR(11 downto 0) is 
                when x"00" =>
                    if(iREG_WEN_BE(0) = '1') then
                        oMB_VERSION(7 downto 0)     <= iREG_WDATA(7 downto 0);
                    end if; 
                    if(iREG_WEN_BE(1) = '1') then
                        oMB_VERSION(15 downto 8)    <= iREG_WDATA(15 downto 8);
                    end if;  
                    if(iREG_WEN_BE(2) = '1') then
                        oMB_VERSION(23 downto 16)   <= iREG_WDATA(23 downto 16);
                    end if;   
                    if(iREG_WEN_BE(3) = '1') then
                        oMB_VERSION(31 downto 24)    <= iREG_WDATA(31 downto 24);
                    end if;
                when x"04" =>
                    if(iREG_WEN_BE(0) = '1') then
                        oMB_REG_RD_ACK     <= iREG_WDATA(0);
                    end if;           
                when others => null;
                end case;
            end if;
        end if;
    end process;
    ------------------------------------------------
    --microblaze read register from external(Parallel, 32 bits)
    ------------------------------------------------
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            if(reg_rd_sel = '1') then
                case iREG_RADDR(11 downto 0) is
                when x"008" =>
                    reg_rdata   <= iINTR_SRC;        
                when others =>  reg_rdata               <= (others=>'0');   
                end case;
            else
                reg_rdata               <= (others=>'0');   
            end if;
        end if;
    end process;
    
    oREG_RDATA  <= reg_rdata;   

end RTL;