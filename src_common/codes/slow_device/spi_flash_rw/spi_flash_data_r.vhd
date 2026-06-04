
--*******************************************************************************************************************
--  Description:
--      SPI Flash Data Read
--
--      Note: Only support Quad STR Fast Read (cmd code=0Bh) or Single Read (cmd code=03h)
--            Only support 3-byte addressing mode
--            Only support reading up-to 256 bytes at one time
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/03/06  ZK          First draft
--  1.2     2018/03/12  WYK         Modify to support 3-byte address mode
--  1.3     2018/5/23   WYK         Add port iSPI_CMD_DONE_CLR
--*******************************************************************************************************************

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

entity spi_flash_data_r is
port (
    -- register interface
    iREG_CLK            : in    std_logic;                      -- register clock
    iREG_CLK_UP         : in    std_logic;                      -- rising edge
    iREG_CLK_DN         : in    std_logic;                      -- falling edge
    -- commands and controls
    iSPI_CMD_DONE_CLR   : in    std_logic;                      
    iSPI_QUAD_MODE      : in    std_logic;                      -- '1' for quad bus mode; '0': for single bus mode (only quad mode is supported now)
    iSPI_CMD_REQ        : in    std_logic;                      -- one clock high of iREG_CLK to indicate an active command
    iSPI_CMD_CODE       : in    std_logic_vector(7 downto 0);   -- spi flash command code
    iSPI_CMD_DLEN       : in    std_logic_vector(7 downto 0);   -- read data length (minus 1)
    iSPI_CMD_ST_ADDR    : in    std_logic_vector(23 downto 0);  -- start address for read operation
    oSPI_CMD_DONE       : out   std_logic;                      -- '1' to indicate the command is completed
    -- dummy cycles
    iDUMMY_CYCLES       : in    std_logic_vector(3 downto 0);
    -- spi buffer
    oBUFF_WEN           : out   std_logic;
    oBUFF_WDATA         : out   std_logic_vector(7 downto 0);
    -- spi flash ports (to the startup primitive)
    oSPI_FLASH_CSn      : out   std_logic;                      -- FPGA logic signal to external FCS_B configuration pin, flash CS_B port
    oSPI_FLASH_DTS      : out   std_logic_vector(3 downto 0);   -- Three-state control of external D[03:00] pins, '0' enable output; '1' set as Hi-Z and the pin is input
    oSPI_FLASH_MOSI     : out   std_logic_vector(3 downto 0);   -- FPGA logic signals that can be routed to STARTUPE3 to connect to the external D[03:00] configuration pins
    iSPI_FLASH_MISO     : in    std_logic_vector(3 downto 0)    -- External D[03:00] configuration pin inputs that can be routed from STARTUPE3 to FPGA logic
);
end spi_flash_data_r;

architecture RTL of spi_flash_data_r is
    
    signal reg_clk_up_d1    : std_logic;
    signal reg_clk_up_d2    : std_logic;
    
    type tSTATE_CTRL is (IDLE,WAIT_RISING_EDGE,SEND_CMD_CODE,SEND_ADDR_3BYTES,WAIT_FALLING_EDGE,WAIT_DUMMY_CYCLES,RECEIVE_CMD_DATA);
    signal state_ctrl       : tSTATE_CTRL;
    signal state_ctrl_d1    : tSTATE_CTRL;
    signal spi_cmd_done     : std_logic;
    signal spi_dq_byte      : std_logic_vector(7 downto 0);
    signal dummy_cycles     : std_logic_vector(3 downto 0);
    signal cmd_st_addr      : std_logic_vector(23 downto 0);
    
    signal bit_cnt          : std_logic_vector(2 downto 0);
    signal bit_cnt_top      : std_logic_vector(2 downto 0);
    signal byte_cnt         : std_logic_vector(7 downto 0);
    signal spi_cs_n         : std_logic;
    signal spi_dts          : std_logic_vector(3 downto 0);
    signal spi_mosi         : std_logic_vector(3 downto 0);
    signal spi_miso         : std_logic_vector(3 downto 0);
    signal buff_wen         : std_logic;
    signal buff_wdata       : std_logic_vector(7 downto 0);
    
--    attribute mark_debug    : string;
--    attribute mark_debug of state_ctrl  : signal is "true";
--    attribute mark_debug of spi_dq_byte : signal is "true";
--    attribute mark_debug of bit_cnt     : signal is "true";
--    attribute mark_debug of byte_cnt    : signal is "true";
        
begin
    
    -- single bus mode: DQ0 is output; DQ1 is input
    oSPI_FLASH_DTS  <= spi_dts;  
    oSPI_FLASH_MOSI <= spi_mosi;
    oSPI_FLASH_CSn  <= spi_cs_n;
    spi_miso        <= iSPI_FLASH_MISO;
    
    oSPI_CMD_DONE   <= spi_cmd_done;
    oBUFF_WEN       <= buff_wen;
    oBUFF_WDATA     <= buff_wdata;
    
    -- In the spi_flash_phy module, oSPI_FLASH_CLK is two clocks delayed to spi_clk_up/dn,
    -- which leads to the iSPI_FLASH_MISO bus are two clocks delayed as well. 
    -- Therefore, we should use reg_clk_up_d2 to latch in the data instead of using iREG_CLK_UP
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then    
            reg_clk_up_d1   <= iREG_CLK_UP;
            reg_clk_up_d2   <= reg_clk_up_d1;
        end if;
    end process;
    
    bit_cnt_top     <= "111" when iSPI_QUAD_MODE='0' else "001";
    
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            state_ctrl_d1   <= state_ctrl;
            if (iSPI_CMD_REQ='1' or iSPI_CMD_DONE_CLR='1') then
                spi_cmd_done    <= '0';
            elsif (state_ctrl_d1=RECEIVE_CMD_DATA and state_ctrl=IDLE) then
                spi_cmd_done    <= '1';
            end if;
        end if;
    end process;
    
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            if (iSPI_CMD_REQ='1') then
                state_ctrl  <= WAIT_RISING_EDGE;
                spi_dq_byte <= iSPI_CMD_CODE;
                dummy_cycles<= iDUMMY_CYCLES;
                cmd_st_addr <= iSPI_CMD_ST_ADDR;
            else
                case state_ctrl is 
                when IDLE               =>  spi_cs_n        <= '1';
                                            buff_wen        <= '0';
                when WAIT_RISING_EDGE   =>  if (iREG_CLK_UP='1') then
                                                spi_cs_n    <= '0';
                                                state_ctrl  <= SEND_CMD_CODE;
                                                bit_cnt     <= (others=>'0');
                                                if (iSPI_QUAD_MODE='1') then
                                                    spi_dts <= "0000";  -- set the pins as outputs
                                                else
                                                    spi_dts <= "1110";  -- DQ0 as output, DQ1 as input
                                                end if;
                                            end if;
                when SEND_CMD_CODE      =>  if (iREG_CLK_DN='1') then
                                                if (iSPI_QUAD_MODE='1') then
                                                    spi_mosi    <= spi_dq_byte(7 downto 4);
                                                else
                                                    spi_mosi    <= (others=>'1');
                                                    spi_mosi(0) <= spi_dq_byte(7);
                                                end if;
                                                if (bit_cnt=bit_cnt_top) then
                                                    bit_cnt     <= (others=>'0');
                                                    byte_cnt    <= (others=>'0');
                                                    spi_dq_byte <= cmd_st_addr(23 downto 16);
                                                    cmd_st_addr <= cmd_st_addr(15 downto 0) & x"00";
                                                    state_ctrl  <= SEND_ADDR_3BYTES;
                                                else
                                                    bit_cnt     <= bit_cnt + '1';
                                                    if (iSPI_QUAD_MODE='1') then
                                                        spi_dq_byte <= spi_dq_byte(3 downto 0) & "0000";
                                                    else
                                                        spi_dq_byte <= spi_dq_byte(6 downto 0) & '0';
                                                    end if;
                                                end if;
                                            end if;
                when SEND_ADDR_3BYTES   =>  if (iREG_CLK_DN='1') then
                                                if (iSPI_QUAD_MODE='1') then
                                                    spi_mosi    <= spi_dq_byte(7 downto 4);
                                                else
                                                    spi_mosi    <= (others=>'1');
                                                    spi_mosi(0) <= spi_dq_byte(7);
                                                end if;
                                                if (bit_cnt=bit_cnt_top) then
                                                    bit_cnt     <= (others=>'0');
                                                    if (byte_cnt=x"02") then    -- all three bytes are sent out
                                                        byte_cnt    <= (others=>'0');
                                                        spi_dq_byte <= (others=>'0');
                                                        state_ctrl  <= WAIT_FALLING_EDGE;
                                                    else
                                                        byte_cnt    <= byte_cnt + '1';
                                                        spi_dq_byte <= cmd_st_addr(23 downto 16);
                                                        cmd_st_addr <= cmd_st_addr(15 downto 0) & x"00";
                                                    end if;
                                                else
                                                    bit_cnt     <= bit_cnt + '1';
                                                    if (iSPI_QUAD_MODE='1') then
                                                        spi_dq_byte <= spi_dq_byte(3 downto 0) & "0000";
                                                    else
                                                        spi_dq_byte <= spi_dq_byte(6 downto 0) & '0';
                                                    end if;
                                                end if;
                                            end if;
                when WAIT_FALLING_EDGE  =>  if (iREG_CLK_DN='1') then
                                                byte_cnt    <= (others=>'0');
                                                if (iSPI_QUAD_MODE='1') then
                                                    spi_dts     <= "1111";  -- set the pins as inputs
                                                    state_ctrl  <= WAIT_DUMMY_CYCLES;
                                                else
                                                    state_ctrl  <= RECEIVE_CMD_DATA;
                                                end if;
                                            end if;
                when WAIT_DUMMY_CYCLES  =>  if (iREG_CLK_DN='1') then
                                                -- just use byte_cnt to count dummy cycles
                                                if (byte_cnt(3 downto 0)=dummy_cycles) then
                                                    byte_cnt    <= (others=>'0');
                                                    state_ctrl  <= RECEIVE_CMD_DATA;
                                                else
                                                    byte_cnt    <= byte_cnt + '1';
                                                end if;
                                            end if;
                when RECEIVE_CMD_DATA   =>  if (reg_clk_up_d2='1') then
                                                if (iSPI_QUAD_MODE='1') then
                                                    spi_dq_byte <= spi_dq_byte(3 downto 0) & spi_miso;
                                                else
                                                    spi_dq_byte <= spi_dq_byte(6 downto 0) & spi_miso(1);
                                                end if;
                                                if (bit_cnt=bit_cnt_top) then
                                                    bit_cnt     <= (others=>'0');
                                                    byte_cnt    <= byte_cnt + '1';
                                                    buff_wen    <= '1';
                                                    if (iSPI_QUAD_MODE='1') then
                                                        buff_wdata  <= spi_dq_byte(3 downto 0) & spi_miso;
                                                    else
                                                        buff_wdata  <= spi_dq_byte(6 downto 0) & spi_miso(1);
                                                    end if;
                                                    if (byte_cnt=iSPI_CMD_DLEN) then    -- receive the expected number of the data
                                                        state_ctrl  <= IDLE;
                                                    end if;
                                                else
                                                    buff_wen    <= '0';
                                                    bit_cnt     <= bit_cnt + '1';
                                                end if;
                                            else
                                                buff_wen    <= '0';
                                            end if;
                when others             =>
                end case;
            end if;
        end if;
    end process;
                                
end RTL;
