--------------------------------------------------------------------------------
-- wr command: fw 12345678 ABCDEF00(+Enter)
-- key word: fw(+space)
-- address : at most 8 hex (32b), shift in cycle, ended by the SPACE key word
-- wdata   : at most 8 hex (32b), shift in cycle, ended by the ENTER key word
--------------------------------------------------------------------------------
-- rd command: fr 12345678(+Enter)
-- key word: fr(+space)
-- address : at most 8 hex (32b), shift in cycle, ended by the ENTER key word
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_misc.all;

--library work;
--use work.ascii_hex_conv_pkg.all;

entity uart_processor_ctrl is
port 
(    
    iRST            : in    std_logic;                      -- System reset
    iCLK            : in    std_logic;                      -- reference clock, like 50M

    -- Serial Parallel Input 
    iSER_RX_VAL     : in    std_logic;
    iSER_RX_DATA    : in    std_logic_vector(7 downto 0);
    
    -- Serial Parallel Output
    iSER_TX_BUSY    : in    std_logic;
    oSER_TX_VAL     : out   std_logic;
    oSER_TX_DATA    : out   std_logic_vector(7 downto 0);
    
    -- Serial Control Flag
    oCMD_FLAG       : out   std_logic;

    -- Reg Bus
    oADDR           : out   std_logic_vector(31 downto 0);
    oWEN            : out   std_logic;
    oWDATA          : out   std_logic_vector(31 downto 0);
    iRDATA          : in    std_logic_vector(31 downto 0)
    );
end uart_processor_ctrl;


architecture rtl of uart_processor_ctrl is

    attribute keep          : string;
    
    signal ser_rx_data_hex  : std_logic_vector(3 downto 0);
    signal rdata_hex        : std_logic_vector(3 downto 0);
    signal rdata_ascii      : std_logic_vector(7 downto 0);
                       
    signal ser_rx_val       : std_logic;
    signal ser_rx_data      : std_logic_vector(7 downto 0);
    signal ser_rx_data_d1   : std_logic_vector(7 downto 0);
    signal ser_rx_data_d2   : std_logic_vector(7 downto 0);
    signal wr_cmd           : std_logic;
    signal rd_cmd           : std_logic;
    signal cmd_flag         : std_logic;
    
    type tUART_STATE is (IDLE,RX_ADDR,RX_WDATA,WAIT_NULL,TX_RDATA,TX_ENTER,TX_LF);
    signal uart_state       : tUART_STATE;
    signal byte_cnt         : std_logic_vector(2 downto 0);
    signal rt2idle          : std_logic;
    signal addr             : std_logic_vector(31 downto 0);
    signal wdata            : std_logic_vector(31 downto 0);
    signal rdata            : std_logic_vector(31 downto 0);
    
    signal ser_tx_val       : std_logic;
    signal ser_tx_data      : std_logic_vector(7 downto 0);
                                        
--    attribute keep of ser_rx_val    : signal is "true";
--    attribute keep of ser_rx_data   : signal is "true";
--    attribute keep of wr_cmd        : signal is "true";
--    attribute keep of rd_cmd        : signal is "true";
--    attribute keep of uart_state    : signal is "true";
--    attribute keep of byte_cnt      : signal is "true";
--    attribute keep of addr          : signal is "true";
--    attribute keep of wdata         : signal is "true";
--    attribute keep of rdata         : signal is "true";
--    attribute keep of ser_tx_val    : signal is "true";
--    attribute keep of ser_tx_data   : signal is "true";

    ----------------------------------------------------------------
    -- ASCII CODE
    ----------------------------------------------------------------
    constant cASCII_LF      : std_logic_vector(7 downto 0):=x"0A";  -- new line
    constant cASCII_CR      : std_logic_vector(7 downto 0):=x"0D";  -- carriage reture (Enter)
    constant cASCII_SPACE   : std_logic_vector(7 downto 0):=x"20";
    
    constant cASCII_0       : std_logic_vector(7 downto 0):=x"30";
    constant cASCII_1       : std_logic_vector(7 downto 0):=x"31";
    constant cASCII_2       : std_logic_vector(7 downto 0):=x"32";
    constant cASCII_3       : std_logic_vector(7 downto 0):=x"33";
    constant cASCII_4       : std_logic_vector(7 downto 0):=x"34";
    constant cASCII_5       : std_logic_vector(7 downto 0):=x"35";
    constant cASCII_6       : std_logic_vector(7 downto 0):=x"36";
    constant cASCII_7       : std_logic_vector(7 downto 0):=x"37";
    constant cASCII_8       : std_logic_vector(7 downto 0):=x"38";
    constant cASCII_9       : std_logic_vector(7 downto 0):=x"39";
    constant cASCII_A       : std_logic_vector(7 downto 0):=x"41";
    constant cASCII_B       : std_logic_vector(7 downto 0):=x"42";
    constant cASCII_C       : std_logic_vector(7 downto 0):=x"43";
    constant cASCII_D       : std_logic_vector(7 downto 0):=x"44";
    constant cASCII_E       : std_logic_vector(7 downto 0):=x"45";
    constant cASCII_F       : std_logic_vector(7 downto 0):=x"46";
    
    constant cASCII_ff      : std_logic_vector(7 downto 0):=x"66";
    constant cASCII_rr      : std_logic_vector(7 downto 0):=x"72";
    constant cASCII_ww      : std_logic_vector(7 downto 0):=x"77";
    
begin

    ser_rx_val  <= iSER_RX_VAL;
    ser_rx_data <= iSER_RX_DATA;
    
    -- ASCII to HEX Conversion
    ser_rx_data_hex <= ser_rx_data(3 downto 0) when ser_rx_data(7 downto 4)=x"3" else
                       ser_rx_data(3 downto 0) + "1001";
    -- HEX to ASCII Conversion
    rdata_hex       <= rdata(4*conv_integer(byte_cnt)+3 downto 4*conv_integer(byte_cnt));
    rdata_ascii     <= (x"3" & rdata_hex) when rdata_hex<=x"9" else
                       (x"4" & (rdata_hex - "1001"));
                   
    -- capture the key words
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (ser_rx_val='1') then
                ser_rx_data_d1  <= ser_rx_data;
                ser_rx_data_d2  <= ser_rx_data_d1;
                if (ser_rx_data_d2=cASCII_ff and ser_rx_data_d1=cASCII_ww and ser_rx_data=cASCII_SPACE) then
                    wr_cmd  <= '1';
                end if;
                if (ser_rx_data_d2=cASCII_ff and ser_rx_data_d1=cASCII_rr and ser_rx_data=cASCII_SPACE) then
                    rd_cmd  <= '1';
                end if;
            else
                wr_cmd  <= '0';
                rd_cmd  <= '0';
            end if;
        end if;
    end process;
    
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (wr_cmd='1' or rd_cmd='1') then
                oCMD_FLAG   <= '1';
            elsif (uart_state=IDLE) then
                oCMD_FLAG   <= '0';
            end if;
        end if;
    end process;
                
    -- state machine
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (wr_cmd='1' or rd_cmd='1') then
                uart_state  <= RX_ADDR;
                addr        <= (others=>'0');
                wdata       <= (others=>'0');
                cmd_flag    <= wr_cmd;  -- w='1'/r='0';
                byte_cnt    <= "111";
                ser_tx_val  <= '0';
            else
                case uart_state is 
                when IDLE       =>  -- idle
                                    cmd_flag    <= '0';
                                    rt2idle     <= '1';
                                    if (ser_rx_val='1') then
                                        if (ser_rx_data=cASCII_CR) then -- when receive Enter key, we send it back plus a LF key
                                            uart_state  <= TX_LF;
                                        end if;
                                    end if;
                                    ser_tx_val  <= ser_rx_val;
                                    ser_tx_data <= ser_rx_data;
                when RX_ADDR    =>  -- receive hex address
                                    if (cmd_flag='0') then  -- read command, wait for the Carriage Return (Enter) key
                                        if (ser_rx_val='1' and ser_rx_data=cASCII_CR) then
                                            uart_state  <= TX_LF;
                                            rt2idle     <= '0';
                                        elsif (ser_rx_val='1') then
                                            addr        <= addr(27 downto 0) & ser_rx_data_hex;
                                        end if;
                                    else                    -- write command, wait for the Space Key
                                        if (ser_rx_val='1' and ser_rx_data=cASCII_SPACE) then
                                            uart_state  <= RX_WDATA;
                                        elsif (ser_rx_val='1') then
                                            addr        <= addr(27 downto 0) & ser_rx_data_hex;
                                        end if;
                                    end if;
                                    ser_tx_val  <= ser_rx_val;
                                    ser_tx_data <= ser_rx_data;
                when RX_WDATA   =>  -- receive hex wdata
                                    if (ser_rx_val='1' and ser_rx_data=cASCII_CR) then  -- end of write command
                                        uart_state  <= TX_LF;
                                        rt2idle     <= '0';
                                        oWEN        <= '1';
                                    elsif (ser_rx_val='1') then
                                        wdata       <= wdata(27 downto 0) & ser_rx_data_hex;
                                    end if;
                                    ser_tx_val  <= ser_rx_val;
                                    ser_tx_data <= ser_rx_data;
                when WAIT_NULL  =>  -- null state, wait for rdata is ready
                                    ser_tx_val  <= '0';
                                    byte_cnt    <= byte_cnt - '1';
                                    if (byte_cnt="000") then
                                        uart_state  <= TX_RDATA;
                                    end if;
                when TX_RDATA   =>  -- send out data
                                    if (iSER_TX_BUSY='0') then
                                        ser_tx_val  <= '1';
                                        ser_tx_data <= rdata_ascii;
                                        byte_cnt    <= byte_cnt - '1';
                                        if (byte_cnt="000") then
                                            uart_state  <= TX_ENTER;
                                        end if;
                                    else
                                        ser_tx_val  <= '0';
                                    end if;
                when TX_ENTER   =>  -- send a "Enter" key
                                    if (iSER_TX_BUSY='0') then
                                        ser_tx_val  <= '1';
                                        ser_tx_data <= cASCII_CR;
                                        uart_state  <= TX_LF;
                                        rt2idle     <= '1';
                                    else
                                        ser_tx_val  <= '0';
                                    end if;
                when TX_LF      =>  -- send "a New Line" key
                                    oWEN    <= '0';
                                    if (iSER_TX_BUSY='0') then
                                        ser_tx_val  <= '1';
                                        ser_tx_data <= cASCII_LF;
                                        if (rt2idle='1') then
                                            uart_state  <= IDLE;
                                        else
                                            uart_state  <= WAIT_NULL;
                                        end if;
                                    else
                                        ser_tx_val  <= '0';
                                    end if;
                when others     =>
                end case;
            end if;
        end if;
    end process;
    oADDR           <= addr;
    oWDATA          <= wdata;
    rdata           <= iRDATA;
   
    oSER_TX_VAL     <= ser_tx_val;
    oSER_TX_DATA    <= ser_tx_data;
        
end rtl;
