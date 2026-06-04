
--*******************************************************************************************************************
--  Description:
--      SPI Flash Data Write and Erase
--
--      Note: Only support Program:PAGE PROGRAM QUAD(cmd code=02h)
--                 support Erase:SUBSECTOR ERASE QUAD(cmd code=20h)           
--            Only support 3-byte addressing mode
--            Only support writing up-to 256 bytes at one time 
--            Only support erasing up-to 4K  bytes at one time
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/03/12  WYK         First draft
--  1.2     2018/5/23   WYK         Add port iSPI_CMD_DONE_CLR
--*******************************************************************************************************************

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

entity spi_flash_data_w is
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
    iSPI_CMD_DLEN       : in    std_logic_vector(7 downto 0);   -- write data length (minus 1)
    iSPI_CMD_ST_ADDR    : in    std_logic_vector(23 downto 0);  -- start address for read operation
    oSPI_CMD_DONE       : out   std_logic;                      -- '1' to indicate the command is completed
    -- spi buffer
    oBUFF_REN           : out   std_logic;
    iBUFF_RDATA         : in    std_logic_vector(7 downto 0);
    iBUFF_EMPTY         : in    std_logic;
    -- spi flash ports (to the startup primitive)
    oSPI_FLASH_CSn      : out   std_logic;                      -- FPGA logic signal to external FCS_B configuration pin, flash CS_B port
    oSPI_FLASH_DTS      : out   std_logic_vector(3 downto 0);   -- Three-state control of external D[03:00] pins, '0' enable output; '1' set as Hi-Z and the pin is input
    oSPI_FLASH_MOSI     : out   std_logic_vector(3 downto 0);   -- FPGA logic signals that can be routed to STARTUPE3 to connect to the external D[03:00] configuration pins
    iSPI_FLASH_MISO     : in    std_logic_vector(3 downto 0)    -- External D[03:00] configuration pin inputs that can be routed from STARTUPE3 to FPGA logic
);
end spi_flash_data_w;

architecture RTL of spi_flash_data_w is

    type tSTATE_CTRL is (IDLE,WAIT_RISING_EDGE,SEND_CMD_CODE,SEND_ADDR_3BYTES,SEND_CMD_DATA,WAIT_FALLING_EDGE);
    signal state_ctrl       : tSTATE_CTRL;
    signal state_ctrl_d1    : tSTATE_CTRL;
    signal spi_cmd_done     : std_logic;
    signal spi_dq_byte      : std_logic_vector(7 downto 0);
    signal cmd_st_addr      : std_logic_vector(23 downto 0);

    signal bit_cnt          : std_logic_vector(2 downto 0);
    signal bit_cnt_top      : std_logic_vector(2 downto 0);
    signal byte_cnt         : std_logic_vector(7 downto 0);
    signal spi_cs_n         : std_logic;
    signal spi_dts          : std_logic_vector(3 downto 0);
    signal spi_mosi         : std_logic_vector(3 downto 0);
    signal spi_miso         : std_logic_vector(3 downto 0);
    signal buff_ren         : std_logic;
    signal buff_rdata       : std_logic_vector(7 downto 0);
    signal data_valid       : std_logic;

begin

    -- single bus mode: DQ0 is output; DQ1 is input
    oSPI_FLASH_DTS  <=  "1110" when iSPI_QUAD_MODE='0' else "0000";     
    oSPI_FLASH_MOSI <= spi_mosi;
    oSPI_FLASH_CSn  <= spi_cs_n;   
    oSPI_CMD_DONE   <= spi_cmd_done;
    oBUFF_REN       <= buff_ren; 
    bit_cnt_top     <= "111" when iSPI_QUAD_MODE='0' else "001";   
        
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            state_ctrl_d1   <= state_ctrl;
            if (iSPI_CMD_REQ='1' or iSPI_CMD_DONE_CLR='1') then
                spi_cmd_done    <= '0';
            elsif (state_ctrl_d1=WAIT_FALLING_EDGE and state_ctrl=IDLE) then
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
                cmd_st_addr <= iSPI_CMD_ST_ADDR;
            else
                case state_ctrl is 
                when IDLE               =>  spi_cs_n        <= '1';
                when WAIT_RISING_EDGE   =>  if (iREG_CLK_UP='1') then
                                                spi_cs_n    <= '0';
                                                state_ctrl  <= SEND_CMD_CODE;
                                                bit_cnt     <= (others=>'0');
                                                data_valid  <= '0';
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
                                                        if (data_valid='1') then    -- this is valid data for this command
                                                            state_ctrl  <= SEND_CMD_DATA;
                                                            spi_dq_byte <= iBUFF_RDATA;
                                                        else    -- no valid data for this command, like "WRITE ENABLE" command
                                                            state_ctrl  <= WAIT_FALLING_EDGE;
                                                        end if;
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
                                                 -- data buffer control (read next data in advance, and assert the valid flag)
                                                if (bit_cnt="000" and byte_cnt=x"02" and iBUFF_EMPTY='0') then
                                                    buff_ren    <= '1';
                                                    data_valid  <= '1';
                                                elsif (bit_cnt=bit_cnt_top) then
                                                    data_valid  <= '0';
                                                end if;
                                            else
                                                buff_ren    <= '0';                                                
                                            end if; 
                                          
                when SEND_CMD_DATA      =>  if (iREG_CLK_DN='1') then
                                                if (iSPI_QUAD_MODE='1') then
                                                    spi_mosi    <= spi_dq_byte(7 downto 4);
                                                    spi_dq_byte <= spi_dq_byte(3 downto 0) & "0000";
                                                else
                                                    spi_mosi    <= (others=>'1');
                                                    spi_mosi(0) <= spi_dq_byte(7);
                                                    spi_dq_byte <= spi_dq_byte(6 downto 0) & '0';
                                                end if;
                                                if (bit_cnt=bit_cnt_top) then
                                                    bit_cnt     <= (others=>'0');
                                                    spi_dq_byte <= iBUFF_RDATA; -- latch in the next byte
                                                    if (data_valid='0') then    -- no any valid data, complete this transmission
                                                        state_ctrl  <= WAIT_FALLING_EDGE;
                                                    end if;
                                                else
                                                    bit_cnt     <= bit_cnt + '1';
                                                end if;
                                                -- data buffer control (read next data in advance, and assert the valid flag)
                                                if (bit_cnt="000" and iBUFF_EMPTY='0') then
                                                    buff_ren    <= '1';
                                                    data_valid  <= '1';
                                                elsif (bit_cnt=bit_cnt_top) then
                                                    data_valid  <= '0';
                                                end if;
                                            else
                                                buff_ren    <= '0';
                                            end if;
                when WAIT_FALLING_EDGE  =>  if (iREG_CLK_DN='1') then
                                                state_ctrl  <= IDLE;
                                            end if;
                when others             =>
                end case;
            end if;
        end if;
    end process;


end RTL;
