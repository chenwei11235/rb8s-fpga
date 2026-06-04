
--*******************************************************************************************************************
--  Description:
--      SPI Flash Read/Write
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/03/06  ZK          First draft
--  1.2     2018/03/12  WYK         Add client spi_flash_data_w
--  1.3     2018/04/27  ZK          Add port iDUMMY_CYCLES
--  1.4     2018/5/23   WYK         Add port iSPI_CMD_DONE_CLR
--*******************************************************************************************************************

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

library work;
use work.array_data_pkg.all;

entity spi_flash_phy is
generic(
    gSPI_CLK_DIV    : integer:=2    -- clock divider, 1/2N of iREG_CLK, range 2-16
    );
port (
    iSYS_RESET          : in    std_logic;
    -- register interface
    iREG_CLK            : in    std_logic;                      -- register clock, 250MHz
    -- commands and controls
    iSPI_CMD_DONE_CLR   : in    std_logic;
    iSPI_QUAD_MODE      : in    std_logic;                      -- '1' for quad bus mode; '0': for single bus mode
    iSPI_CMD_TRIG       : in    std_logic;                      -- low-to-high to trigger a spi command
    iSPI_CMD_MODE       : in    std_logic_vector(1 downto 0);   -- 00: read; 01: write/erase;
    iSPI_CMD_TYPE       : in    std_logic;                      -- '0' for spi flash register command; '1' for spi data command
    iSPI_CMD_CODE       : in    std_logic_vector(7 downto 0);   -- spi falsh command code
    iSPI_CMD_DLEN       : in    std_logic_vector(7 downto 0);   -- read command or read data length (minus 1)
    iSPI_CMD_ST_ADDR    : in    std_logic_vector(31 downto 0);  -- start address for read/write/erase operation
    oSPI_CMD_DONE       : out   std_logic;                      -- '1' to indicate the command is completed
    iDUMMY_CYCLES       : in    std_logic_vector(3 downto 0);   -- the dummy cycles for SPI flash quad fast read
    -- spi buffer
    oBUFF_WEN           : out   std_logic;
    oBUFF_WDATA         : out   std_logic_vector(7 downto 0);
    oBUFF_REN           : out   std_logic;
    iBUFF_RDATA         : in    std_logic_vector(7 downto 0);
    iBUFF_EMPTY         : in    std_logic;
    -- spi flash ports (to the startup primitive)
    oSPI_FLASH_CLK      : out   std_logic;                      -- User CCLK input, flash CLK port
    oSPI_FLASH_CSn      : out   std_logic;                      -- FPGA logic signal to external FCS_B configuration pin, flash CS_B port
    oSPI_FLASH_DTS      : out   std_logic_vector(3 downto 0);   -- Three-state control of external D[03:00] pins, '0' enable output; '1' set as Hi-Z and the pin is input
    oSPI_FLASH_MOSI     : out   std_logic_vector(3 downto 0);   -- FPGA logic signals that can be routed to STARTUPE3 to connect to the external D[03:00] configuration pins
    iSPI_FLASH_MISO     : in    std_logic_vector(3 downto 0)    -- External D[03:00] configuration pin inputs that can be routed from STARTUPE3 to FPGA logic
);
end spi_flash_phy;

architecture RTL of spi_flash_phy is

    signal reg_clk_cnt_top      : std_logic_vector(3 downto 0);
    signal reg_clk_cnt          : std_logic_vector(3 downto 0);
    signal spi_clk              : std_logic;
    signal spi_clk_d1           : std_logic;
    signal spi_clk_d2           : std_logic;
    signal spi_clk_up           : std_logic;
    signal spi_clk_dn           : std_logic;
    signal client_id            : integer range 0 to 3;
    
    signal cmd_trigger_d1       : std_logic;
    signal cmd_trigger_d2       : std_logic;
    signal cmd_trigger_up       : std_logic;
    signal spi_cs_enable        : std_logic:='0';
    signal cmd_req              : tD1_x4;
    signal spi_cmd_done         : tD1_x4;
    signal buff_wen             : tD1_x4;
    signal buff_wdata           : tD8_x4;
    signal buff_ren             : tD1_x4;
    signal spi_flash_cs_n       : tD1_x4;
    signal spi_flash_dts        : tD4_x4;
    signal spi_flash_mosi       : tD4_x4;
    
    -- durmmy cycles of the SPI flash for Quad Fast Read Mode
    -- Note:  The actual dummy clocks are 10 with default value "1111" or "0000" instead of 15.
    --        The actual dummy clocks match the register "Number of dummy clock cycles" if it is set with any other value. 
--    constant cDUMMY_CYCLES      : std_logic_vector(3 downto 0):=x"9";
    signal dummy_cycles         : std_logic_vector(3 downto 0);
    
--    attribute mark_debug        : string;
--    attribute mark_debug of spi_clk_up          : signal is "true";
--    attribute mark_debug of spi_clk_dn          : signal is "true";
--    attribute mark_debug of client_id           : signal is "true";
--    attribute mark_debug of cmd_trigger_up      : signal is "true";
--    attribute mark_debug of cmd_req             : signal is "true";
    
begin
    
    dummy_cycles    <= "1001" when iDUMMY_CYCLES="0000" else (iDUMMY_CYCLES-'1');
    
    -- spi clock
    reg_clk_cnt_top <= conv_std_logic_vector(gSPI_CLK_DIV-1,4);
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            if (reg_clk_cnt=reg_clk_cnt_top) then
                reg_clk_cnt <= (others=>'0');
                spi_clk     <= not spi_clk;
            else
                reg_clk_cnt <= reg_clk_cnt + '1';
            end if;
        end if;
    end process;
    
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            spi_clk_d1  <= spi_clk;
            spi_clk_d2  <= spi_clk_d1;
            spi_clk_up  <= spi_clk and (not spi_clk_d1);
            spi_clk_dn  <= spi_clk_d1 and (not spi_clk);
        end if;
    end process;
    
    -- client id
    -- 0: register read
    -- 1: register write
    -- 2: data read
    -- 3: data write/erase
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then    
            if (iSPI_CMD_TYPE='0' and iSPI_CMD_MODE="00") then
                client_id   <= 0;
            elsif (iSPI_CMD_TYPE='0' and iSPI_CMD_MODE="01") then
                client_id   <= 1;
            elsif (iSPI_CMD_TYPE='1' and iSPI_CMD_MODE="00") then
                client_id   <= 2;
            elsif (iSPI_CMD_TYPE='1' and iSPI_CMD_MODE="01") then
                client_id   <= 3;
            end if;
        end if;
    end process;
                     
    -- command request flag
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            cmd_trigger_d1  <= iSPI_CMD_TRIG;
            cmd_trigger_d2  <= cmd_trigger_d1;
            cmd_trigger_up  <= cmd_trigger_d1 and (not cmd_trigger_d2);
            if (cmd_trigger_up='1') then
                cmd_req_assert: for i in 0 to 3 loop
                    if (client_id=i) then
                        cmd_req(client_id)  <= '1';
                    end if;
                end loop;
            else
                cmd_req <= (others=>'0');
            end if;
        end if;
    end process;
    
    -- cs enable: only enable by receiving an active command after power up
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            if (iSYS_RESET='1') then
                spi_cs_enable   <= '0';
            elsif (cmd_trigger_up='1') then
                spi_cs_enable   <= '1';
            end if;
        end if;
    end process;
        
    -- bus multiplexing
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            oBUFF_WEN       <= buff_wen(client_id);
            oBUFF_WDATA     <= buff_wdata(client_id);
            oBUFF_REN       <= buff_ren(client_id);
            
            oSPI_CMD_DONE   <= spi_cmd_done(client_id);
            oSPI_FLASH_CLK  <= spi_clk_d2;  -- spi_clk_up/dn is aligned to spi_clk_d1 
            oSPI_FLASH_CSn  <= spi_flash_cs_n(client_id) or (not spi_cs_enable);
            oSPI_FLASH_DTS  <= spi_flash_dts(client_id);
            oSPI_FLASH_MOSI <= spi_flash_mosi(client_id);
        end if;
    end process;
    
    -- client modules 
    spi_flash_client0: entity work.spi_flash_reg_r
    port map(
        -- register interface
        iREG_CLK            => iREG_CLK,            -- register clock
        iREG_CLK_UP         => spi_clk_up,          -- rising edge
        iREG_CLK_DN         => spi_clk_dn,          -- falling edge
        -- commands and controls
        iSPI_CMD_DONE_CLR   => iSPI_CMD_DONE_CLR,
        iSPI_QUAD_MODE      => iSPI_QUAD_MODE,      -- '1' for quad bus mode; '0': for single bus mode
        iSPI_CMD_REQ        => cmd_req(0),          -- one clock high of iREG_CLK to indicate an active command
        iSPI_CMD_CODE       => iSPI_CMD_CODE,       -- spi falsh command code
        iSPI_CMD_DLEN       => iSPI_CMD_DLEN,       -- read command length (minus 1)
        oSPI_CMD_DONE       => spi_cmd_done(0),     -- '1' to indicate the command is completed
        -- spi buffer
        oBUFF_WEN           => buff_wen(0),
        oBUFF_WDATA         => buff_wdata(0),
        -- spi flash ports (to the startup primitive)
        oSPI_FLASH_CSn      => spi_flash_cs_n(0),   -- FPGA logic signal to external FCS_B configuration pin, flash CS_B port
        oSPI_FLASH_DTS      => spi_flash_dts(0),    -- Three-state control of external D[03:00] pins, '0' enable output; '1' set as Hi-Z and the pin is input
        oSPI_FLASH_MOSI     => spi_flash_mosi(0),   -- FPGA logic signals that can be routed to STARTUPE3 to connect to the external D[03:00] configuration pins
        iSPI_FLASH_MISO     => iSPI_FLASH_MISO      -- External D[03:00] configuration pin inputs that can be routed from STARTUPE3 to FPGA logic
    );
    
    spi_flash_client1: entity work.spi_flash_reg_w
    port map (
        -- register interface
        iREG_CLK            => iREG_CLK,            -- register clock
        iREG_CLK_UP         => spi_clk_up,          -- rising edge
        iREG_CLK_DN         => spi_clk_dn,          -- falling edge
        -- commands and controls
        iSPI_CMD_DONE_CLR   => iSPI_CMD_DONE_CLR,
        iSPI_QUAD_MODE      => iSPI_QUAD_MODE,      -- '1' for quad bus mode; '0': for single bus mode
        iSPI_CMD_REQ        => cmd_req(1),          -- one clock high of iREG_CLK to indicate an active command
        iSPI_CMD_CODE       => iSPI_CMD_CODE,       -- spi falsh command code
        oSPI_CMD_DONE       => spi_cmd_done(1),     -- '1' to indicate the command is completed
        -- spi buffer
        oBUFF_REN           => buff_ren(1),
        iBUFF_RDATA         => iBUFF_RDATA,
        iBUFF_EMPTY         => iBUFF_EMPTY,
        -- spi flash ports (to the startup primitive)
        oSPI_FLASH_CSn      => spi_flash_cs_n(1),   -- FPGA logic signal to external FCS_B configuration pin, flash CS_B port
        oSPI_FLASH_DTS      => spi_flash_dts(1),    -- Three-state control of external D[03:00] pins, '0' enable output; '1' set as Hi-Z and the pin is input
        oSPI_FLASH_MOSI     => spi_flash_mosi(1),   -- FPGA logic signals that can be routed to STARTUPE3 to connect to the external D[03:00] configuration pins
        iSPI_FLASH_MISO     => iSPI_FLASH_MISO      -- External D[03:00] configuration pin inputs that can be routed from STARTUPE3 to FPGA logic
    );
    
    spi_flash_client2: entity work.spi_flash_data_r
    port map(
        -- register interface
        iREG_CLK            => iREG_CLK,            -- register clock
        iREG_CLK_UP         => spi_clk_up,          -- rising edge
        iREG_CLK_DN         => spi_clk_dn,          -- falling edge
        -- commands and controls
        iSPI_CMD_DONE_CLR   => iSPI_CMD_DONE_CLR,
        iSPI_QUAD_MODE      => iSPI_QUAD_MODE,      -- '1' for quad bus mode; '0': for single bus mode
        iSPI_CMD_REQ        => cmd_req(2),          -- one clock high of iREG_CLK to indicate an active command
        iSPI_CMD_CODE       => iSPI_CMD_CODE,       -- spi falsh command code
        iSPI_CMD_DLEN       => iSPI_CMD_DLEN,       -- read data length (minus 1)
        iSPI_CMD_ST_ADDR    => iSPI_CMD_ST_ADDR(23 downto 0),    -- start address for read/write/erase operation
        oSPI_CMD_DONE       => spi_cmd_done(2),     -- '1' to indicate the command is completed
        -- dummy cycles
        iDUMMY_CYCLES       => dummy_cycles,
        -- spi buffer
        oBUFF_WEN           => buff_wen(2),
        oBUFF_WDATA         => buff_wdata(2),
        -- spi flash ports (to the startup primitive)
        oSPI_FLASH_CSn      => spi_flash_cs_n(2),   -- FPGA logic signal to external FCS_B configuration pin, flash CS_B port
        oSPI_FLASH_DTS      => spi_flash_dts(2),    -- Three-state control of external D[03:00] pins, '0' enable output; '1' set as Hi-Z and the pin is input
        oSPI_FLASH_MOSI     => spi_flash_mosi(2),   -- FPGA logic signals that can be routed to STARTUPE3 to connect to the external D[03:00] configuration pins
        iSPI_FLASH_MISO     => iSPI_FLASH_MISO      -- External D[03:00] configuration pin inputs that can be routed from STARTUPE3 to FPGA logic
    );
    
    --include write and erase operation
    spi_flash_client3: entity work.spi_flash_data_w
    port map (
        -- register interface
        iREG_CLK            => iREG_CLK,            -- register clock
        iREG_CLK_UP         => spi_clk_up,          -- rising edge
        iREG_CLK_DN         => spi_clk_dn,          -- falling edge
        -- commands and controls
        iSPI_CMD_DONE_CLR   => iSPI_CMD_DONE_CLR,
        iSPI_QUAD_MODE      => iSPI_QUAD_MODE,      -- '1' for quad bus mode; '0': for single bus mode
        iSPI_CMD_REQ        => cmd_req(3),          -- one clock high of iREG_CLK to indicate an active command
        iSPI_CMD_CODE       => iSPI_CMD_CODE,       -- spi falsh command code
        iSPI_CMD_DLEN       => iSPI_CMD_DLEN,   -- write data length (minus 1)
        iSPI_CMD_ST_ADDR    => iSPI_CMD_ST_ADDR(23 downto 0),  -- start address for read operation
        oSPI_CMD_DONE       => spi_cmd_done(3),     -- '1' to indicate the command is completed
        -- spi buffer
        oBUFF_REN           => buff_ren(3),
        iBUFF_RDATA         => iBUFF_RDATA,
        iBUFF_EMPTY         => iBUFF_EMPTY,
        -- spi flash ports (to the startup primitive)
        oSPI_FLASH_CSn      => spi_flash_cs_n(3),   -- FPGA logic signal to external FCS_B configuration pin, flash CS_B port
        oSPI_FLASH_DTS      => spi_flash_dts(3),    -- Three-state control of external D[03:00] pins, '0' enable output; '1' set as Hi-Z and the pin is input
        oSPI_FLASH_MOSI     => spi_flash_mosi(3),   -- FPGA logic signals that can be routed to STARTUPE3 to connect to the external D[03:00] configuration pins
        iSPI_FLASH_MISO     => iSPI_FLASH_MISO      -- External D[03:00] configuration pin inputs that can be routed from STARTUPE3 to FPGA logic
    );
    
end RTL;
