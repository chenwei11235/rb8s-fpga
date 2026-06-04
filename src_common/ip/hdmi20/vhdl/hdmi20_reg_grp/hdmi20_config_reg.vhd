-----------------------------------------------------------------------------------------
-- Description
--hdmi RegGrp offset address:
--mb_version: 0x00
--control GPIO register: 0x04; bit0:SI5324_RST  bit1:tx_ss_rst  bit2:rx_ss_rst  bit3:clear watchdog  bit4:enable watchdog
--tx_state  : 0x10
--rx_state  : 0x20
--ctrl      : 0x40
--iic ctrl  : 0x50
--iic status: 0x60

-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  ligx      2017/09/15  Initial Draft
-- 1.2  ligx      2017/12/13  add oMB_VERSION port
--                            add oSI5324_RST_N 
--                            add oVID_RST 
--  1.3 ligx      2018/02/06  add iic ctrl signal
--	1.4	ligx	  2018/06/05  Add watchdog control reg
--  1.5 ligx      2018/07/12  Add iLM0397_MODE port for hdmi20_sdi4x sub board
-----------------------------------------------------------------------------------------

--^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;
--^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
entity hdmi20_config_reg is
generic(
    gREG_WIDTH          : integer   := 64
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
    iIIC_CTRL           : in    std_logic_vector(31 downto 0); 
    oIIC_BUS_BUSY       : out   std_logic;
    oIIC_BUS_RDATA      : out   std_logic_vector(7 downto 0); 
             
    iHDMI_CTRL          : in    std_logic_vector(31 downto 0);
    iLM0397_MODE        : in    std_logic_vector(7 downto 0);   --1:cd  0:eq
    oMB_VERSION         : out   std_logic_vector(31 downto 0);
    oCLR_WATCHDOG       : out   std_logic;
    oSI5324_RST_N       : out   std_logic;
    oTX_SS_RST          : out   std_logic;
    oRX_SS_RST          : out   std_logic;
    oWATCHDOG_EN        : out   std_logic;
    oHDMI_RX_STATE      : out   std_logic_vector(gREG_WIDTH-1 downto 0);
    oHDMI_TX_STATE      : out   std_logic_vector(gREG_WIDTH-1 downto 0)
);
end hdmi20_config_reg;

architecture RTL of hdmi20_config_reg is
    
    signal reg_rdata        : std_logic_vector(31 downto 0);
    signal m_reg_rdata      : std_logic_vector(31 downto 0);
    signal debug_reg        : std_logic_vector(31 downto 0);
    signal rx_wr_reg        : std_logic;
    signal rx_wr_reg_d1     : std_logic;
    signal tx_wr_reg        : std_logic;
    signal tx_wr_reg_d1     : std_logic;
    
    signal clr_watchdog     : std_logic;
    signal watchdog_en      : std_logic;
    signal si5324_rst_n     : std_logic;
    signal tx_vass_rst      : std_logic;
    signal rx_vass_rst      : std_logic;
    signal ctrl_reg         : std_logic_vector(31 downto 0);
    signal rx_state_reg     : std_logic_vector(gREG_WIDTH-1 downto 0);    
    signal tx_state_reg     : std_logic_vector(gREG_WIDTH-1 downto 0);
  
begin
    -----------------latch ctrl register------------
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then            
            ctrl_reg <= iHDMI_CTRL;        
        end if;
    end process;    
    oHDMI_TX_STATE  <= tx_state_reg;
    oHDMI_RX_STATE  <= rx_state_reg;
    oSI5324_RST_N   <= si5324_rst_n;
    oTX_SS_RST      <= tx_vass_rst;
    oRX_SS_RST      <= rx_vass_rst;
    oCLR_WATCHDOG   <= clr_watchdog;
    oWATCHDOG_EN    <= watchdog_en;
    -------------------------------------------------
    -- microblaze write register  (Parallel, 32 bits)
    -------------------------------------------------
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            if (iREG_WEN='1') then
                case iREG_WADDR(7 downto 0) is
                when x"00"  =>
                    if(iREG_WEN_BE(3) = '1') then
                        oMB_VERSION(31 downto 24)    <= iREG_WDATA(31 downto 24) ; 
                    end if;
                    if(iREG_WEN_BE(2) = '1') then
                        oMB_VERSION(23 downto 16)    <= iREG_WDATA(23 downto 16); 
                    end if;
                    if(iREG_WEN_BE(1) = '1') then
                        oMB_VERSION(15 downto 8)     <= iREG_WDATA(15 downto 8); 
                    end if;
                    if(iREG_WEN_BE(0) = '1') then
                        oMB_VERSION(7 downto 0)      <= iREG_WDATA(7 downto 0); 
                    end if; 
                when x"04"  =>  
                    if(iREG_WEN_BE(0) = '1') then
                        si5324_rst_n    <= iREG_WDATA(0);
                        tx_vass_rst     <= iREG_WDATA(1); 
                        rx_vass_rst     <= iREG_WDATA(2);
                        clr_watchdog    <= iREG_WDATA(3);
                        watchdog_en     <= iREG_WDATA(4);
                    end if;                                   
                when x"10"  =>                      --tx state 0
                    if(iREG_WEN_BE(3) = '1') then
                        tx_state_reg(31 downto 24)    <= iREG_WDATA(31 downto 24) ; 
                    end if;
                    if(iREG_WEN_BE(2) = '1') then
                        tx_state_reg(23 downto 16)    <= iREG_WDATA(23 downto 16); 
                    end if;
                    if(iREG_WEN_BE(1) = '1') then
                        tx_state_reg(15 downto 8)     <= iREG_WDATA(15 downto 8); 
                    end if;
                    if(iREG_WEN_BE(0) = '1') then
                        tx_state_reg(7 downto 0)      <= iREG_WDATA(7 downto 0); 
                    end if;                   
                when x"14"  =>                      --tx state 1
                    if(iREG_WEN_BE(3) = '1') then
                        tx_state_reg(63 downto 56)     <= iREG_WDATA(31 downto 24) ; 
                    end if;
                    if(iREG_WEN_BE(2) = '1') then
                        tx_state_reg(55 downto 48)     <= iREG_WDATA(23 downto 16); 
                    end if;
                    if(iREG_WEN_BE(1) = '1') then
                        tx_state_reg(47 downto 40)     <= iREG_WDATA(15 downto 8); 
                    end if;
                    if(iREG_WEN_BE(0) = '1') then
                        tx_state_reg(39 downto 32)     <= iREG_WDATA(7 downto 0); 
                    end if;  
                                     
                when x"20"  =>
                    if(iREG_WEN_BE(0) = '1') then
                        rx_state_reg(7 downto 0)      <= iREG_WDATA(7 downto 0);
                    end if;
                    if(iREG_WEN_BE(1) = '1') then
                        rx_state_reg(15 downto 8)     <= iREG_WDATA(15 downto 8);
                    end if;
                    if(iREG_WEN_BE(2) = '1') then
                        rx_state_reg(23 downto 16)    <= iREG_WDATA(23 downto 16);
                    end if;
                    if(iREG_WEN_BE(3) = '1') then
                        rx_state_reg(31 downto 24)    <= iREG_WDATA(31 downto 24);
                    end if;                    
                when x"24"  =>
                    if(iREG_WEN_BE(0) = '1') then
                        rx_state_reg(39 downto 32)    <= iREG_WDATA(7 downto 0);
                    end if;
                    if(iREG_WEN_BE(1) = '1') then
                        rx_state_reg(47 downto 40)    <= iREG_WDATA(15 downto 8);
                    end if;
                    if(iREG_WEN_BE(2) = '1') then
                        rx_state_reg(55 downto 48)    <= iREG_WDATA(23 downto 16);
                    end if;
                    if(iREG_WEN_BE(3) = '1') then
                        rx_state_reg(63 downto 56)    <= iREG_WDATA(31 downto 24);
                    end if;
                when x"60"  =>
                    if(iREG_WEN_BE(0) = '1') then
                        oIIC_BUS_RDATA    <= iREG_WDATA(7 downto 0);
                    end if; 
                    if(iREG_WEN_BE(1) = '1') then
                        oIIC_BUS_BUSY    <= iREG_WDATA(8);
                    end if; 
                                       
                when x"ff" =>
                    if(iREG_WEN_BE(0) = '1') then
                        debug_reg(7 downto 0)   <=  iREG_WDATA(7 downto 0);  
                    end if;  
                    if(iREG_WEN_BE(1) = '1') then
                        debug_reg(15 downto 8)  <=  iREG_WDATA(15 downto 8);  
                    end if;    
                    if(iREG_WEN_BE(2) = '1') then
                        debug_reg(23 downto 16) <=  iREG_WDATA(23 downto 16);  
                    end if;  
                    if(iREG_WEN_BE(3) = '1') then
                        debug_reg(31 downto 24) <=  iREG_WDATA(31 downto 24);  
                    end if;            
                -- Undefined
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
            if(iREG_REN = '1') then
                case iREG_RADDR(7 downto 0) is
                when x"04"  =>
                    reg_rdata       <= (others=>'0');
                    reg_rdata(0)    <= si5324_rst_n;
                    reg_rdata(1)    <= tx_vass_rst;
                    reg_rdata(2)    <= rx_vass_rst;
                    reg_rdata(3)    <= clr_watchdog;
                    reg_rdata(4)    <= watchdog_en;
                when x"10"  =>
                    reg_rdata   <= tx_state_reg(31 downto 0);
                when x"14"  =>
                    reg_rdata   <= tx_state_reg(63 downto 32);
                when x"20"  =>
                    reg_rdata   <= rx_state_reg(31 downto 0);                    
                when x"24"  =>
                    reg_rdata   <= rx_state_reg(63 downto 32); 
                    
                when x"40"  =>
                    reg_rdata   <= ctrl_reg(31 downto 0); 
                
                when x"50"  =>
                    reg_rdata   <= iIIC_CTRL;  
                when x"70"  =>
                    reg_rdata               <= (others=>'0');
                    reg_rdata(7 downto 0)   <= iLM0397_MODE;                             
                when x"ff"  =>
                    reg_rdata   <= debug_reg;  
                -- Undefined
                when others =>  reg_rdata               <= (others=>'0');   
                end case;
            end if;
        end if;
    end process;

    oREG_RDATA  <= reg_rdata;  
   

end RTL;