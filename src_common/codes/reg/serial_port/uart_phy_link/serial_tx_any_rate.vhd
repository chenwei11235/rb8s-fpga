-----------------------------------------------------------------------------  
--    1. Send serial data at any rate
--        1 start + 8 data + 1 stop
--    2. Fo/Fr = M/(2^b+M-P), Fr > Fo * 2,
--        For instance, iCLK_REF=50M, B_FACTOR=15, the recommended values are
--          baud rate   iM_FACTOR   iP_FACTOR
--          4800        3           1521
--          9600        6           1524
--          19200       12          1530
--          38400       24          1542
--          57600       36          1554
--          115200      72          1590
--          230400      144         1662
--          460800      288         1806
--          921600      576         2094
----------------------------------------------------------------------------- 

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_misc.all;


-- =================================================================================
-- --------------------------------- ENTITY ---------------------------------------- 
-- =================================================================================

entity serial_tx_any_rate is
generic
(
    B_FACTOR    : integer := 15
    );
port 
(    
    iRST            : in    std_logic;                      -- System reset
    iCLK_REF        : in    std_logic;                      -- reference clock, like 50M
    iM_FACTOR       : in    std_logic_vector(B_FACTOR downto 0);
    iP_FACTOR       : in    std_logic_vector(B_FACTOR downto 0);

    -- Parallel Input
    iSER_CLK        : in    std_logic;                      -- serial clock
    iSER_DIN        : in    std_logic_vector(7 downto 0);   -- serial data input
    iSER_DVALID     : in    std_logic;                      -- serial data valid

    -- Serial Port Output
    oSER_TX         : out   std_logic;                      -- serial data output
    oSER_BUSY       : out   std_logic                       -- serial line busy
    );
end serial_tx_any_rate;


-- =================================================================================
-- ------------------------------ ARCHITECHTURE ------------------------------------ 
-- =================================================================================
architecture normal_mode of serial_tx_any_rate is

-- ---------------------------------------------------
-- ----------------- Component -----------------------
-- ---------------------------------------------------

    component async_fifo_top
    generic(
        RAM_TYPE                : string := "block";
        FIFO_DEPTH_LOG2         : integer:= 4;          -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH              : integer:= 8;      
        ALMOST_FULL_OFFSET      : integer:= 3;          -- offset to full status
        ALMOST_EMPTY_OFFSET     : integer:= 3           -- offset to empty status
    );
    port(
        iRST            : in    std_logic;              -- reset, active high
        
        iWR_CLK         : in    std_logic;          
        iWR_EN          : in    std_logic;           
        iWR_DIN         : in    std_logic_vector((FIFO_WIDTH-1) downto 0); 

        iRD_CLK         : in    std_logic;    
        iRD_EN          : in    std_logic;     
        oRD_DOUT        : out   std_logic_vector((FIFO_WIDTH-1) downto 0);
        
        oFULL           : out   std_logic;              -- when full flag is asserted, stop to write data into fifo
        oALMOST_FULL    : out   std_logic;
        oEMPTY          : out   std_logic;              -- when empty flag is asserted, stop to read data from fifo
        oALMOST_EMPTY   : out   std_logic
    );
    end component;

    component dto_mbp
    generic (
            B        : integer := 11
    );
    port (
            M               : in    std_logic_vector(B downto 0);
            P               : in    std_logic_vector(B downto 0);
            
            RESET           : in    std_logic;
            
            CLK_REF         : in    std_logic;
            CLK_OUT         : out   std_logic;
            CLK_OUT_EN      : out   std_logic        -- Enable to use CLK_REF as Master clock
    );
    end component;

-- ---------------------------------------------------
-- ------------- Signal Declarations -----------------
-- ---------------------------------------------------
    -- fifo
    signal buffer_wen       : std_logic;
    signal buffer_wdin      : std_logic_vector(7 downto 0);
    signal buffer_rden      : std_logic;
    signal buffer_rden_d    : std_logic;
    signal buffer_rdout     : std_logic_vector(7 downto 0);
    signal buffer_full      : std_logic;
    signal buffer_alfull    : std_logic;
    signal buffer_empty     : std_logic;
    signal wait_cnt         : std_logic_vector(2 downto 0);
    
    -- Input local version 
    signal rst              : std_logic;    
    signal ser_din          : std_logic_vector(7 downto 0);
    signal ser_dvalid       : std_logic;
        
    -- Output local version 
    signal ser_dout         : std_logic;
    signal ser_busy         : std_logic;

    -- DTO 
    signal ser_dto_h        : std_logic;
    signal ser_dto_h_d1     : std_logic;
    signal ser_wr           : std_logic;

    -- SER read control state machine
    type SER_STATE_TYPE is (SER_IDLE,SER_OUT);
    signal ser_st           : SER_STATE_TYPE;

    constant cSER_WR_NUM    : std_logic_vector(3 downto 0) := conv_std_logic_vector(10,4);
    signal ser_wr_cnt       : std_logic_vector(3 downto 0);
    signal ser_data         : std_logic_vector(9 downto 0);
    signal ser_drdy         : std_logic;

    
-- ---------------------------------------------------------------------------------
-- ------------------------------- THE CODE ----------------------------------------
-- ---------------------------------------------------------------------------------

begin

    process(iCLK_REF)
    begin
        if (iCLK_REF'event and iCLK_REF='1') then
            rst <= iRST;
        end if;
    end process;
    
    -- clock domain transfer
    data_buffer:async_fifo_top
    generic map(
        RAM_TYPE            => "distributed",
        FIFO_DEPTH_LOG2     => 3,         -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH          => 8,      
        ALMOST_FULL_OFFSET  => 4,        -- offset to full status
        ALMOST_EMPTY_OFFSET => 4          -- offset to empty status
    )
    port map(
        iRST            => rst,             -- reset, active high
        
        iWR_CLK         => iSER_CLK,     
        iWR_EN          => buffer_wen,           
        iWR_DIN         => buffer_wdin,
        
        iRD_CLK         => iCLK_REF,
        iRD_EN          => buffer_rden,    
        oRD_DOUT        => buffer_rdout,
        
        oFULL           => buffer_full,              -- when full flag is asserted, stop to write data into fifo
        oALMOST_FULL    => buffer_alfull,
        oEMPTY          => buffer_empty,             -- when empty flag is asserted, stop to read data from fifo
        oALMOST_EMPTY   => open
    );

    process(iSER_CLK)
    begin
        if (iSER_CLK'event and iSER_CLK='1') then
            -- protect fifo in case of full
            if (buffer_full='0') then
                buffer_wen  <= iSER_DVALID;
                buffer_wdin <= iSER_DIN;
            else
                buffer_wen  <= '0';
            end if;
        end if;
    end process;
 
    process(iCLK_REF)
    begin
        if (iCLK_REF'event and iCLK_REF='1') then
            if (rst='1') then
                wait_cnt    <= "111";
                buffer_rden <= '0';
            elsif (wait_cnt="111") then
                if (ser_busy='0' and buffer_empty='0') then
                    wait_cnt    <= "000";
                    buffer_rden <= '1';
                else
                    buffer_rden <= '0';
                end if;
            else
                wait_cnt    <= wait_cnt + '1';
                buffer_rden <= '0';
            end if;
            
            buffer_rden_d   <= buffer_rden;
            ser_dvalid      <= buffer_rden_d;
            ser_din         <= buffer_rdout;
        end if;
    end process;
    
    -- Serial Clock
    ser_clk_dto: dto_mbp
    generic map (
            B   => B_FACTOR
    )
    port map(
            M           => iM_FACTOR,
            P           => iP_FACTOR,
            
            RESET       => '0', --ser_dvalid,
            
            CLK_REF     => iCLK_REF,
            CLK_OUT     => open,
            CLK_OUT_EN  => ser_wr       -- Enable to use CLK_REF as Master clock
    );

    -- Read data control
    process(iCLK_REF)
    begin
        if(rising_edge(iCLK_REF)) then
            if(rst = '1') then
                ser_st  <= SER_IDLE;
                ser_dout<= '1';
            else
                case ser_st is
                    when SER_IDLE =>
                        ser_busy <= '0'; 
                        if(ser_dvalid = '1') then
                            ser_data <= '1' & ser_din & '0';    -- stop + data + start
                            ser_busy <= '1';
                            ser_wr_cnt <= cSER_WR_NUM;
                            ser_st   <= SER_OUT;
                        end if;
                    when SER_OUT =>
                        if(ser_wr_cnt = 0) then
                            ser_busy <= '0';
                            ser_st <= SER_IDLE;
                        else
                            if(ser_wr = '1') then
                                ser_dout <= ser_data(0);
                                ser_data <= '1' & ser_data(ser_data'high downto 1);   
                                ser_wr_cnt <= ser_wr_cnt - '1';
                            end if;
                        end if;
                    when others =>
                        null;
                end case;
            end if;

        end if;
    end process;           

    -- Output connection
    process(iCLK_REF)
    begin
        if(rising_edge(iCLK_REF)) then
            oSER_TX <= ser_dout;
        end if;
    end process;
    
    -- Latch Out
    process(iSER_CLK)
    begin
        if (iSER_CLK'event and iSER_CLK='1') then
            oSER_BUSY   <= buffer_alfull;
        end if;
    end process;

end normal_mode;
