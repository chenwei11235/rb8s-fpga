
--*******************************************************************************************************************
--  Description:
--      SPI Flash Read/Write
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/01/22  ZK          First draft
--  1.2     2018/01/25  ZK          Remove the ports for SPI flash since they will be connected within the primitive
--  1.3     2018/03/07  ZK          Add module spi_flash_phy
--                                  Add spi flash ports to connect to the STARTUP primitive
--  1.4     2018/04/27  ZK          Add port iDUMMY_CYCLES
--  1.5     2018/5/23   WYK         Add port iSPI_CMD_DONE_CLR
--*******************************************************************************************************************

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

entity spi_flash_rw is
generic(
    gBUFFER_DEPTH   : integer:=10
    );
port (
    iSYS_RESET          : in    std_logic;
    -- register interface
    iREG_CLK            : in    std_logic;                      -- register clock, 250MHz
    -- commands and controls
    iSPI_CMD_DONE_CLR   : in    std_logic;
    iSPI_QUAD_MODE      : in    std_logic;                      -- '1' for quad bus mode; '0': for single bus mode
    iSPI_CMD_TRIG       : in    std_logic;                      -- low-to-high to trigger a spi command
    iSPI_CMD_MODE       : in    std_logic_vector(1 downto 0);   -- 00: read; 01: write; 10:erase
    iSPI_CMD_TYPE       : in    std_logic;                      -- '0' for spi flash register command; '1' for spi data command
    iSPI_CMD_CODE       : in    std_logic_vector(7 downto 0);   -- spi falsh command code
    iSPI_CMD_DLEN       : in    std_logic_vector(7 downto 0);   -- read command or read data length (minus 1)
    iSPI_CMD_ST_ADDR    : in    std_logic_vector(31 downto 0);  -- start address for read/write/erase operation
    oSPI_CMD_DONE       : out   std_logic;                      -- '1' to indicate the command is completed
    iDUMMY_CYCLES       : in    std_logic_vector(3 downto 0);   -- the dummy cycles for SPI flash quad fast read
    iSPI_WRITE_TYPE     : in    std_logic;                      -- '1' for spi data bus 32bit, '0' for 8bit 
    
    -- spi buffer
    iBUFF_RESET         : in    std_logic;                      -- active high to reset the buffer
    iBUFF_WEN           : in    std_logic;
    iBUFF_WDATA         : in    std_logic_vector(7 downto 0);
    iBUFF_FLASH_WDATA   : in    std_logic_vector(31 downto 0);
    
    iBUFF_REN           : in    std_logic;
    oBUFF_RDATA         : out   std_logic_vector(7 downto 0);
    oBUFF_EMPTY         : out   std_logic;
    oBUFF_FULL          : out   std_logic;
    -- spi flash ports (to the startup primitive)
    oSPI_FLASH_CLK      : out   std_logic;                      -- User CCLK input, flash CLK port
    oSPI_FLASH_CSn      : out   std_logic;                      -- FPGA logic signal to external FCS_B configuration pin, flash CS_B port
    oSPI_FLASH_DTS      : out   std_logic_vector(3 downto 0);   -- Three-state control of external D[03:00] pins, '0' enable output; '1' set as Hi-Z and the pin is input
    oSPI_FLASH_MOSI     : out   std_logic_vector(3 downto 0);   -- FPGA logic signals that can be routed to STARTUPE3 to connect to the external D[03:00] configuration pins
    iSPI_FLASH_MISO     : in    std_logic_vector(3 downto 0)    -- External D[03:00] configuration pin inputs that can be routed from STARTUPE3 to FPGA logic
);
end spi_flash_rw;

architecture RTL of spi_flash_rw is

    signal cmd_host_read    : std_logic;
    signal cmd_host_write   : std_logic;
    
    signal buffer_wen       : std_logic;
    signal buffer_wdata     : std_logic_vector(7 downto 0);
    signal buffer_ren       : std_logic;
    signal buffer_rdata     : std_logic_vector(7 downto 0);
    signal buffer_full      : std_logic;
    signal buffer_empty     : std_logic;
    
    signal slv_buff_wen     : std_logic;
    signal slv_buff_wdata   : std_logic_vector(7 downto 0);
    signal slv_buff_ren     : std_logic;    
    signal spi_cmd_done     : std_logic;
    
    signal buffer_wen_reg   : std_logic;
    signal buffer_wdata_reg : std_logic_vector(7 downto 0);    

--    attribute mark_debug    : string;
--    attribute mark_debug of iSPI_WRITE_TYPE   : signal is "true";
--    attribute mark_debug of iBUFF_WEN  : signal is "true";
--    attribute mark_debug of iBUFF_WDATA   : signal is "true";
--    attribute mark_debug of iBUFF_FLASH_WDATA     : signal is "true";
--    attribute mark_debug of buffer_wen_reg      : signal is "true";
--    attribute mark_debug of buffer_wdata_reg    : signal is "true";

--    attribute mark_debug of cmd_host_read   : signal is "true";
--    attribute mark_debug of cmd_host_write  : signal is "true";
--    attribute mark_debug of oSPI_CMD_DONE   : signal is "true";
--    attribute mark_debug of iBUFF_RESET     : signal is "true";
--    attribute mark_debug of buffer_wen      : signal is "true";
--    attribute mark_debug of buffer_wdata    : signal is "true";
--    attribute mark_debug of buffer_ren      : signal is "true";
--    attribute mark_debug of buffer_rdata    : signal is "true";
--    attribute mark_debug of buffer_full     : signal is "true";
--    attribute mark_debug of buffer_empty    : signal is "true";
    
--    attribute mark_debug of oSPI_FLASH_CLK  : signal is "true";
--    attribute mark_debug of oSPI_FLASH_CSn  : signal is "true";
--    attribute mark_debug of oSPI_FLASH_DTS  : signal is "true";
--    attribute mark_debug of oSPI_FLASH_MOSI : signal is "true";
--    attribute mark_debug of iSPI_FLASH_MISO : signal is "true";

begin
    
    cmd_host_read   <= '1' when iSPI_CMD_MODE="00" else '0';
    cmd_host_write  <= '1' when iSPI_CMD_MODE="01" else '0';
    
    --------------------------------------------------
    -- Buffer
    --------------------------------------------------
    bit_width_convert_inst: entity work.bit_width_convert
    port map
    ( 
        iREG_CLK                    => iREG_CLK,
        iSPI_WRITE_TYPE             => iSPI_WRITE_TYPE,

        iBUFF_WEN                   => iBUFF_WEN,
        iBUFF_WDATA                 => iBUFF_WDATA,
        iBUFF_FLASH_WDATA           => iBUFF_FLASH_WDATA,

        oBUFFER_WEN_REG             => buffer_wen_reg,
        oBUFFER_WDATA_REG           => buffer_wdata_reg
    );
    
    buffer_wen      <= buffer_wen_reg when cmd_host_write='1' else slv_buff_wen;
    buffer_wdata    <= buffer_wdata_reg when cmd_host_write='1' else slv_buff_wdata;
    buffer_ren      <= iBUFF_REN when cmd_host_read='1' else slv_buff_ren;
    oBUFF_RDATA     <= buffer_rdata;
    
    spi_flash_buffer: entity work.sync_fifo_top
    generic map(
        RAM_TYPE            => "block",
        FIFO_DEPTH_LOG2     => gBUFFER_DEPTH,   -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH          => 8,     
        ALMOST_FULL_OFFSET  => 1,               -- offset to full status
        ALMOST_EMPTY_OFFSET => 1                -- offset to empty status
    )
    port map(
        iRST                => iBUFF_RESET,
        iCLK                => iREG_CLK,
               
        iWR_EN              => buffer_wen,          
        iWR_DIN             => buffer_wdata, 
 
        iRD_EN              => buffer_ren,    
        oRD_DOUT            => buffer_rdata,
        
        oFULL               => buffer_full,
        oALMOST_FULL        => open,
        oEMPTY              => buffer_empty,
        oALMOST_EMPTY       => open
    );
    oBUFF_EMPTY <= buffer_empty;
    oBUFF_FULL  <= buffer_full;
    
    --------------------------------------------------
    -- SPI PHY
    --------------------------------------------------
    spi_flash_phy_inst:entity work.spi_flash_phy
    generic map(
        gSPI_CLK_DIV    => 2    -- clock divider, 1/2N of iREG_CLK, range 2-16
        )
    port map(
        iSYS_RESET          => iSYS_RESET,
        -- register interface
        iREG_CLK            => iREG_CLK,
        -- commands and controls
        iSPI_CMD_DONE_CLR   => iSPI_CMD_DONE_CLR,
        iSPI_QUAD_MODE      => iSPI_QUAD_MODE,
        iSPI_CMD_TRIG       => iSPI_CMD_TRIG,
        iSPI_CMD_MODE       => iSPI_CMD_MODE,
        iSPI_CMD_TYPE       => iSPI_CMD_TYPE,
        iSPI_CMD_CODE       => iSPI_CMD_CODE,
        iSPI_CMD_DLEN       => iSPI_CMD_DLEN,
        iSPI_CMD_ST_ADDR    => iSPI_CMD_ST_ADDR,
        oSPI_CMD_DONE       => oSPI_CMD_DONE,
        iDUMMY_CYCLES       => iDUMMY_CYCLES,
        
        -- spi buffer
        oBUFF_WEN           => slv_buff_wen,
        oBUFF_WDATA         => slv_buff_wdata,
        oBUFF_REN           => slv_buff_ren,
        iBUFF_RDATA         => buffer_rdata,
        iBUFF_EMPTY         => buffer_empty,
        -- spi flash ports (to the startup primitive)
        oSPI_FLASH_CLK      => oSPI_FLASH_CLK,
        oSPI_FLASH_CSn      => oSPI_FLASH_CSn,
        oSPI_FLASH_DTS      => oSPI_FLASH_DTS,
        oSPI_FLASH_MOSI     => oSPI_FLASH_MOSI,
        iSPI_FLASH_MISO     => iSPI_FLASH_MISO
    );
                          
end RTL;
