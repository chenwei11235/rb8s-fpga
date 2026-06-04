--------------------------------------------------------------------------------
-- Monitor the host operations
--------------------------------------------------------------------------------
-- Totally,there are six fields to display on line. All the numbers are shown in HEX format.
-- 
-- <W/R>  <command counter>  <timestamp second> <timestamp millisecond> <register address> <register data>
--
-- <W/R>: Display character "W" or "R" to indicate this is a host-write command or host-read command
-- <command counter>: This is a consecutive counter from 0-7. If it is discontinued, then definitely certain commands are missed
--                    to be displayed (like the UART is not fast enough).
-- <timestamp second>: This is a timestamp in second, 0x0000-0xFFFF(0-65535).
-- <timestamp millisecond>: This is a timestamp in millisecond, 0x0000-0xFFFF(0-65535).
-- <register address>: The register address, from 0x0000-0xFFFF.
-- <register data>: The register write or read data value.
--------------------------------------------------------------------------------
-- Monitor Mode
--
-- Support 4 modes to display the host's command. 
-- The mode could be swapped by type the key character "Tab" (HEX value=0x09).
--
-- M0: Display Host's write commands
-- M1: Display Host's read commands
-- M2: Display Host's both write and read commands
-- M3: Display nothing.
--------------------------------------------------------------------------------
-- Timestamp Mode
--
-- Support 4 modes to display the timestamp value for reducing the bandwidth. 
-- The mode could be swapped by type the key character "Ctrl" (HEX value=0x11).
--
-- 0: Display both second and millisecond timestamp
-- 1: Display millisecond timestamp only
-- 2: Display second timestamp only
-- 3: Display no timestamp
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_misc.all;

--library work;
--use work.ascii_hex_conv_pkg.all;

entity uart_processor_mon is
generic(
    gBUFF_DEPTH     : integer:=8
    );
port 
(    
    iRST            : in    std_logic;                      -- System reset
    iCLK            : in    std_logic;
    
    -- Serial Parallel Input 
    iSER_RX_VAL     : in    std_logic;
    iSER_RX_DATA    : in    std_logic_vector(7 downto 0);
    
    -- Serial Parallel Output
    iSER_TX_BUSY    : in    std_logic;
    oSER_TX_VAL     : out   std_logic;
    oSER_TX_DATA    : out   std_logic_vector(7 downto 0);
    
    -- Reg Bus
    iHOST_ADDR      : in    std_logic_vector(15 downto 0);
    iHOST_WEN       : in    std_logic;
    iHOST_WDATA     : in    std_logic_vector(31 downto 0);
    iHOST_REN       : in    std_logic;
    iHOST_RDATA     : in    std_logic_vector(31 downto 0);
        
    -- Timestamps
    iGL_TS_MS       : in    std_logic_vector(15 downto 0);  -- timestamp in ms, should be counted under iCLK
    iGL_TS_S        : in    std_logic_vector(15 downto 0);  -- timestamp in s, should be counted under iCLK
    
    -- Status
    oBUFF_OVER      : out   std_logic;                      -- high to indicate buffer overflow
    oMON_STOP       : out   std_logic;                      -- high to indicate the monitor is stopped
    
    -- Debug
    oDEBUG_OUT      : out   std_logic_vector(31 downto 0)
    );
end uart_processor_mon;


architecture rtl of uart_processor_mon is

    attribute keep          : string;
    
    signal ser_rx_val           : std_logic;
    signal ser_rx_data          : std_logic_vector(7 downto 0);
    
    signal slf_rst_cnt          : std_logic_vector(3 downto 0);
    signal slf_rst              : std_logic;
     
    signal key_tab              : std_logic;
    signal mon_mode             : std_logic_vector(1 downto 0);
    signal mon_stop             : std_logic;
    signal cmd_fifo_clr         : std_logic;
    signal cmd_fifo_clr_d1      : std_logic;
    signal cmd_fifo_clr_dn      : std_logic;
    signal cmd_data_mask        : std_logic_vector(2 downto 0);
    signal cmd_key_word         : std_logic;
    signal timerS_b0            : std_logic;
    signal timer_1s             : std_logic;
            
    signal cmd_seq_cnt          : std_logic_vector(2 downto 0);
    signal cmd_fifo_rst         : std_logic;
    signal cmd_fifo_wen_i       : std_logic;
    signal cmd_fifo_wen         : std_logic;
    signal cmd_fifo_wdata       : std_logic_vector(87 downto 0);
    signal cmd_fifo_ren         : std_logic;   
    signal cmd_fifo_rdata       : std_logic_vector(87 downto 0);
    signal cmd_fifo_full        : std_logic;
    signal cmd_fifo_empty       : std_logic;
    
    signal st_mode              : std_logic_vector(1 downto 0);
    signal tx_byte_cnt          : std_logic_vector(2 downto 0);
    signal tx_data_32b          : std_logic_vector(31 downto 0);
    signal tx_data_4b           : std_logic_vector(3 downto 0);
    signal tx_data_ascii        : std_logic_vector(7 downto 0);

    type tUART_STATE is (IDLE,WAIT_FIFO_DATA,GET_FIFO_DATA,
                         START_MODE_DATA,SEND_MODE_DATA,
                         START_CMD_DATA,SEND_CMD_DATA,
                         SEND_SPACE,TX_ENTER,TX_LF);
    signal uart_state           : tUART_STATE;  
    signal cmd_data             : std_logic_vector(87 downto 0);
    signal cmd_filed            : std_logic_vector(2 downto 0);
    signal rt_mode_data         : std_logic;
    
    signal ser_tx_val           : std_logic;
    signal ser_tx_data          : std_logic_vector(7 downto 0);
    
    ----------------------------------------------------------------
    -- Debug
    ----------------------------------------------------------------      
--    attribute keep of ser_rx_val        : signal is "true";     -- trigger
--    attribute keep of ser_rx_data       : signal is "true";     -- trigger
--                   
--    attribute keep of key_tab           : signal is "true";
--    attribute keep of mon_mode          : signal is "true";
--    attribute keep of cmd_fifo_clr_dn   : signal is "true";     -- trigger
--    attribute keep of cmd_key_word      : signal is "true";
--            
--    attribute keep of cmd_seq_cnt       : signal is "true";
--    attribute keep of cmd_fifo_rst      : signal is "true";
--    attribute keep of cmd_fifo_wen_i    : signal is "true";
--    attribute keep of cmd_fifo_wen      : signal is "true";     -- trigger
--    attribute keep of cmd_fifo_wdata    : signal is "true";
--    attribute keep of cmd_fifo_ren      : signal is "true";     -- trigger
--    attribute keep of cmd_fifo_rdata    : signal is "true";
--    attribute keep of cmd_fifo_full     : signal is "true";     -- trigger
--    attribute keep of cmd_fifo_empty    : signal is "true";     -- trigger
--    
--    attribute keep of tx_byte_cnt       : signal is "true";
--    attribute keep of tx_data_4b        : signal is "true";
--    attribute keep of tx_data_ascii     : signal is "true";
--    
--    attribute keep of uart_state        : signal is "true";     -- trigger
--    attribute keep of cmd_filed         : signal is "true";     -- trigger
--      
--    attribute keep of ser_tx_val        : signal is "true";     -- trigger
--    attribute keep of ser_tx_data       : signal is "true";
    
    ----------------------------------------------------------------
    -- Component
    ----------------------------------------------------------------
    component sync_fifo_top is
    generic(
        RAM_TYPE                : string := "block";
        FIFO_DEPTH_LOG2         : integer:= 4;          -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH              : integer:= 8;      
        ALMOST_FULL_OFFSET      : integer:= 3;          -- offset to full status
        ALMOST_EMPTY_OFFSET     : integer:= 3           -- offset to empty status
    );
    port(
        iRST            : in    std_logic;              -- reset, active high
        iCLK            : in    std_logic; 
               
        iWR_EN          : in    std_logic;           
        iWR_DIN         : in    std_logic_vector((FIFO_WIDTH-1) downto 0); 
 
        iRD_EN          : in    std_logic;     
        oRD_DOUT        : out   std_logic_vector((FIFO_WIDTH-1) downto 0);
        
        oFULL           : out   std_logic;              -- when full flag is asserted, stop to write data into fifo
        oALMOST_FULL    : out   std_logic;
        oEMPTY          : out   std_logic;              -- when empty flag is asserted, stop to read data from fifo
        oALMOST_EMPTY   : out   std_logic
        );
    end component;

    ----------------------------------------------------------------
    -- ASCII CODE
    ----------------------------------------------------------------
    constant cASCII_TAB     : std_logic_vector(7 downto 0):=x"09";  -- Tab
    constant cASCII_LF      : std_logic_vector(7 downto 0):=x"0A";  -- new line
    constant cASCII_CR      : std_logic_vector(7 downto 0):=x"0D";  -- carriage reture (Enter)
    constant cASCII_CTRL    : std_logic_vector(7 downto 0):=x"11";  -- Control
    constant cASCII_SPACE   : std_logic_vector(7 downto 0):=x"20";  -- Space
    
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
    
    constant cASCII_M       : std_logic_vector(7 downto 0):=x"4D";
    constant cASCII_R       : std_logic_vector(7 downto 0):=x"52";
    constant cASCII_W       : std_logic_vector(7 downto 0):=x"57";
    
begin

    ser_rx_val  <= iSER_RX_VAL;
    ser_rx_data <= iSER_RX_DATA;
    
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (slf_rst='1') then
                slf_rst_cnt <= slf_rst_cnt + '1';
            end if;
        end if;
    end process;
    slf_rst <= '1' when slf_rst_cnt/="1010" else '0';
    
    -- timer
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            timerS_b0   <= iGL_TS_S(0);
            timer_1s    <= iGL_TS_S(0) xor timerS_b0;
        end if;
    end process;
    
    -- capture the key words and swap the monitoring mode
    -- "00": show write commands only; "01": show read commands only
    -- "10": show all commands; "11": show nothing
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (slf_rst='1') then
                mon_mode<= "10";
            elsif (ser_rx_val='1' and ser_rx_data=cASCII_TAB) then
                key_tab <= '1';
                mon_mode<= mon_mode + '1';
            else
                key_tab <= '0';
            end if;
            
            -- when receive a key word "tab" character, we will clear the fifo and mask all the data 
            -- written into the fifo until the key word is shown 3 seconds.
            if (key_tab='1') then
                cmd_fifo_clr    <= '1';
                cmd_data_mask   <= "111";
            elsif (timer_1s='1') then
                cmd_fifo_clr    <= '0';
                if (cmd_data_mask(2)='1') then
                    cmd_data_mask <= cmd_data_mask - '1';
                end if;
            end if;
            cmd_fifo_clr_d1 <= cmd_fifo_clr;
            cmd_fifo_clr_dn <= (not cmd_fifo_clr) and cmd_fifo_clr_d1;
            cmd_key_word    <= cmd_fifo_clr_dn;
        end if;
    end process;
    mon_stop    <= '1' when mon_mode="11" else '0';         
    oMON_STOP   <= mon_stop;
    
    -- store the commands in fifo
    -- content_type
    -- [87:86]: content type: "00": normal command(b67:b0 are active); "01": show mon_mode (b69:68) are active
    -- [85:84]: mon_mode     
    -- [83]   : W or R
    -- [82:80]: command counter
    -- [79:64]: timestamp_s
    -- [63:48]: timestamp_ms
    -- [47:32]: address
    -- [31:0] : data
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (cmd_fifo_clr_dn='1') then
                cmd_fifo_wen_i  <= '1';
                cmd_fifo_wdata(87 downto 86)    <= "01";
                cmd_fifo_wdata(85 downto 84)    <= mon_mode;
            elsif (mon_mode="00") then  -- show write commands only
                if (iHOST_WEN='1') then
                    cmd_seq_cnt     <= cmd_seq_cnt + '1';
                    cmd_fifo_wen_i  <= '1';
                    cmd_fifo_wdata(87 downto 86)    <= "00";
                    cmd_fifo_wdata(83)              <= '0';
                    cmd_fifo_wdata(82 downto 80)    <= cmd_seq_cnt;
                    cmd_fifo_wdata(79 downto 64)    <= iGL_TS_S;
                    cmd_fifo_wdata(63 downto 48)    <= iGL_TS_MS;
                    cmd_fifo_wdata(47 downto 32)    <= iHOST_ADDR;
                    cmd_fifo_wdata(31 downto 0)     <= iHOST_WDATA;
                else
                    cmd_fifo_wen_i  <= '0';
                end if;
            elsif (mon_mode="01") then  -- show read commands only
                if (iHOST_REN='1') then
                    cmd_seq_cnt     <= cmd_seq_cnt + '1';
                    cmd_fifo_wen_i  <= '1';
                    cmd_fifo_wdata(87 downto 86)    <= "00";
                    cmd_fifo_wdata(83)              <= '1';
                    cmd_fifo_wdata(82 downto 80)    <= cmd_seq_cnt;
                    cmd_fifo_wdata(79 downto 64)    <= iGL_TS_S;
                    cmd_fifo_wdata(63 downto 48)    <= iGL_TS_MS;
                    cmd_fifo_wdata(47 downto 32)    <= iHOST_ADDR;
                    cmd_fifo_wdata(31 downto 0)     <= iHOST_RDATA;
                else
                    cmd_fifo_wen_i  <= '0';
                end if;
            elsif (mon_mode="10") then  -- show all commands
                if (iHOST_WEN='1' or iHOST_REN='1') then
                    cmd_seq_cnt     <= cmd_seq_cnt + '1';
                    cmd_fifo_wen_i  <= '1';
                    cmd_fifo_wdata(87 downto 86)    <= "00";
                    cmd_fifo_wdata(83)              <= (not iHOST_WEN) or iHOST_REN;
                    cmd_fifo_wdata(82 downto 80)    <= cmd_seq_cnt;
                    cmd_fifo_wdata(79 downto 64)    <= iGL_TS_S;
                    cmd_fifo_wdata(63 downto 48)    <= iGL_TS_MS;
                    cmd_fifo_wdata(47 downto 32)    <= iHOST_ADDR;
                    if (iHOST_WEN='1') then
                        cmd_fifo_wdata(31 downto 0) <= iHOST_WDATA;
                    else
                        cmd_fifo_wdata(31 downto 0) <= iHOST_RDATA;
                    end if;
                else
                    cmd_fifo_wen_i  <= '0';
                end if;
            else
                cmd_fifo_wen_i  <= '0';
            end if;
        end if;
    end process;
    cmd_fifo_wen    <= cmd_fifo_wen_i and (not cmd_fifo_full) and ((not cmd_data_mask(2)) or cmd_key_word);
    
    -- FIFO
    cmd_fifo_inst: sync_fifo_top
    generic map(
        RAM_TYPE            => "block",
        FIFO_DEPTH_LOG2     => gBUFF_DEPTH,          -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH          => 88,      
        ALMOST_FULL_OFFSET  => 4,         -- offset to full status
        ALMOST_EMPTY_OFFSET => 4           -- offset to empty status
    )
    port map(
        iRST            => cmd_fifo_rst,              -- reset, active high
        iCLK            => iCLK, 
               
        iWR_EN          => cmd_fifo_wen,         
        iWR_DIN         => cmd_fifo_wdata,
 
        iRD_EN          => cmd_fifo_ren,    
        oRD_DOUT        => cmd_fifo_rdata,
        
        oFULL           => cmd_fifo_full,           -- when full flag is asserted, stop to write data into fifo
        oALMOST_FULL    => open,
        oEMPTY          => cmd_fifo_empty,          -- when empty flag is asserted, stop to read data from fifo
        oALMOST_EMPTY   => open
    );
    cmd_fifo_rst    <= iRST or cmd_fifo_clr;
    oBUFF_OVER      <= cmd_fifo_full;
    
    -- timestamp mode
    -- "00": show both; "01": show ms only
    -- "10": show s only; "11": show nothing
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (slf_rst='1') then
                st_mode <= "00";
            elsif (ser_rx_val='1' and ser_rx_data=cASCII_CTRL) then
                st_mode <= st_mode + '1';
            end if;
        end if;
    end process;
    
    -- HEX to ASCII Conversion
    tx_data_4b      <= tx_data_32b(4*conv_integer(tx_byte_cnt)+3 downto 4*conv_integer(tx_byte_cnt));
    tx_data_ascii   <= (x"3" & tx_data_4b) when tx_data_4b<=x"9" else
                       (x"4" & (tx_data_4b - "1001"));
    
    -- state machine
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (cmd_fifo_rst='1') then
                uart_state      <= IDLE;
                cmd_fifo_ren    <= '0';
                ser_tx_val      <= '0';
            else
                case uart_state is 
                when IDLE           =>  -- idle
                                        if (cmd_fifo_empty='0') then
                                            cmd_fifo_ren    <= '1';
                                            uart_state      <= WAIT_FIFO_DATA;
                                        else
                                            cmd_fifo_ren    <= '0';
                                        end if;
                                        ser_tx_val  <= '0';
                when WAIT_FIFO_DATA =>  -- wait one clock
                                        cmd_fifo_ren    <= '0';
                                        uart_state      <= GET_FIFO_DATA;
                when GET_FIFO_DATA  =>  -- latch data
                                        cmd_data        <= cmd_fifo_rdata;
                                        if (cmd_fifo_rdata(87 downto 86)="00") then
                                            uart_state  <= START_CMD_DATA;
                                        elsif (cmd_fifo_rdata(87 downto 86)="01") then
                                            uart_state  <= TX_ENTER;
                                            rt_mode_data<= '1';
                                        else
                                            uart_state  <= IDLE;
                                        end if;
                when START_MODE_DATA=>  -- send character "M"
                                        if (iSER_TX_BUSY='0') then
                                            ser_tx_val  <= '1';
                                            ser_tx_data <= cASCII_M;
                                            uart_state  <= SEND_MODE_DATA;
                                        else
                                            ser_tx_val  <= '0';
                                        end if;
                                        tx_data_32b <= x"0000000" & "00" & cmd_data(85 downto 84);
                                        tx_byte_cnt <= "000";
                                        rt_mode_data<= '0';
                when SEND_MODE_DATA =>  -- send mon_mode value
                                        if (iSER_TX_BUSY='0') then
                                            ser_tx_val  <= '1';
                                            ser_tx_data <= tx_data_ascii;
                                            uart_state  <= TX_ENTER;
                                        else
                                            ser_tx_val  <= '0';
                                        end if;
                when START_CMD_DATA =>  -- send character W or R
                                        if (iSER_TX_BUSY='0') then
                                            ser_tx_val  <= '1';
                                            if (cmd_data(83)='0') then
                                                ser_tx_data <= cASCII_W;
                                            else
                                                ser_tx_data <= cASCII_R;
                                            end if;
                                            cmd_filed       <= "101";
                                            uart_state      <= SEND_SPACE;
                                        else
                                            ser_tx_val  <= '0';
                                        end if;               
                when SEND_CMD_DATA  =>  -- send command data
                                        if (iSER_TX_BUSY='0') then
                                            ser_tx_val  <= '1';
                                            ser_tx_data <= tx_data_ascii;
                                            tx_byte_cnt    <= tx_byte_cnt - '1';
                                            if (tx_byte_cnt="000") then
                                                uart_state  <= SEND_SPACE;
                                                if (st_mode="00") then      -- show both
                                                    cmd_filed       <= cmd_filed - '1';
                                                elsif (st_mode="01") then   -- show ms only
                                                    if (cmd_filed="101") then
                                                        cmd_filed   <= "011";
                                                    else
                                                        cmd_filed   <= cmd_filed - '1';
                                                    end if;
                                                elsif (st_mode="10") then  -- show s only
                                                    if (cmd_filed="100") then
                                                        cmd_filed   <= "010";
                                                    else
                                                        cmd_filed   <= cmd_filed - '1';
                                                    end if;
                                                elsif (st_mode="11") then  -- show no timestamp
                                                    if (cmd_filed="101") then
                                                        cmd_filed   <= "010";
                                                    else
                                                        cmd_filed   <= cmd_filed - '1';
                                                    end if;
                                                end if; 
                                            end if;
                                        else
                                            ser_tx_val  <= '0';
                                        end if;
                when SEND_SPACE     =>  -- send space, load proper data and return to the proper state
                                        if (iSER_TX_BUSY='0') then
                                            ser_tx_val  <= '1';
                                            ser_tx_data <= cASCII_SPACE;
                                            if (cmd_filed="101") then
                                                tx_data_32b <= x"0000000" & '0' & cmd_data(82 downto 80);
                                                tx_byte_cnt <= "000";
                                                uart_state  <= SEND_CMD_DATA;
                                            elsif (cmd_filed="100") then
                                                tx_data_32b <= x"0000" & cmd_data(79 downto 64);
                                                tx_byte_cnt <= "011";
                                                uart_state  <= SEND_CMD_DATA;
                                            elsif (cmd_filed="011") then
                                                tx_data_32b <= x"0000" & cmd_data(63 downto 48);
                                                tx_byte_cnt <= "011";
                                                uart_state  <= SEND_CMD_DATA;
                                            elsif (cmd_filed="010") then
                                                tx_data_32b <= x"0000" & cmd_data(47 downto 32);
                                                tx_byte_cnt <= "011";
                                                uart_state  <= SEND_CMD_DATA;
                                            elsif (cmd_filed="001") then
                                                tx_data_32b <= cmd_data(31 downto 0);
                                                tx_byte_cnt <= "111";
                                                uart_state  <= SEND_CMD_DATA;
                                            else    -- end or unexpected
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
                                    else
                                        ser_tx_val  <= '0';
                                    end if;
                when TX_LF      =>  -- send "a New Line" key
                                    if (iSER_TX_BUSY='0') then
                                        ser_tx_val  <= '1';
                                        ser_tx_data <= cASCII_LF;
                                        if (rt_mode_data='1') then
                                            uart_state  <= START_MODE_DATA;
                                        else
                                            uart_state  <= IDLE;
                                        end if;
                                    else
                                        ser_tx_val  <= '0';
                                    end if;
                when others     =>
                end case;
            end if;
        end if;
    end process;
    
    oSER_TX_VAL     <= ser_tx_val;
    oSER_TX_DATA    <= ser_tx_data;
        
end rtl;
