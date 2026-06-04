-----------------------------------------------------------------------------  
--    1. Receive serial data at any rate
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

entity serial_rx_any_rate is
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

    -- Serial Port Input 
    iSER_RX         : in    std_logic;                      -- serial data input

    -- Parallel Output 
    iSER_CLK        : in    std_logic;                      -- serial clock, at least 1/4 iCLK_REF
    oSER_DOUT       : out   std_logic_vector(7 downto 0);   -- serial data output
    oSER_DVALID     : out   std_logic;                      -- serial data valid
    oSER_ERR        : out   std_logic;                      -- serial data valid
    oDEBUG          : out   std_logic_vector(3 downto 0)
    );
end serial_rx_any_rate;


-- =================================================================================
-- ------------------------------ ARCHITECHTURE ------------------------------------ 
-- =================================================================================
architecture normal_mode of serial_rx_any_rate is

-- ---------------------------------------------------
-- ----------------- Component -----------------------
-- ---------------------------------------------------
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

    -- Input local version 
    signal rst              : std_logic;    
    signal ser_din_i        : std_logic;
    signal ser_din          : std_logic;
    signal ser_din_d1       : std_logic;
        
    -- Output local version 
    signal ser_dout         : std_logic_vector(7 downto 0);
    signal ser_dvalid       : std_logic;
    signal ser_err          : std_logic;

    -- DTO
    signal ser_dto_rst      : std_logic;
    signal ser_clk          : std_logic;
    signal ser_rd           : std_logic;
    signal ser_rd_27m       : std_logic;
    signal ser_rd_74m       : std_logic;
    signal ser_rd_148m      : std_logic;

    -- SER read control state machine
    type SER_STATE_TYPE is (SER_IDLE,SER_START,SER_DATA,SER_STOP);
    signal ser_st           : SER_STATE_TYPE;

    constant cSER_RD_NUM    : std_logic_vector(3 downto 0) := conv_std_logic_vector(8,4);
    signal ser_rd_cnt       : std_logic_vector(3 downto 0);
    signal ser_rd_data      : std_logic_vector(7 downto 0);
    
    -- clock domain transfer
    signal ser_dvalid_1     : std_logic;
    signal ser_dvalid_2     : std_logic;
    signal ser_dvalid_3     : std_logic;
    signal ser_dvalid_ext   : std_logic;
    signal ser_dvalid_ext_1 : std_logic;
    signal ser_dvalid_ext_2 : std_logic;
    signal ser_dout_1       : std_logic_vector(7 downto 0);

  
-- ---------------------------------------------------------------------------------
-- ------------------------------- THE CODE ----------------------------------------
-- ---------------------------------------------------------------------------------

begin

    -- local version of input
    rst <= iRST;

    -- clock domain transfer
    process(iCLK_REF)
    begin
        if(rising_edge(iCLK_REF)) then
            ser_din_i   <= iSER_RX;
            ser_din     <= ser_din_i;
            ser_din_d1  <= ser_din;
        end if;
    end process;
    ser_dto_rst <= ser_din_i xor ser_din;
    
    ser_clk_dto: dto_mbp
    generic map (
            B   => B_FACTOR
    )
    port map(
            M           => iM_FACTOR,
            P           => iP_FACTOR,
            
            RESET       => ser_dto_rst,
            
            CLK_REF     => iCLK_REF,
            CLK_OUT     => ser_clk,
            CLK_OUT_EN  => ser_rd       -- Enable to use CLK_REF as Master clock
    );

    -- Read data control
    process(iCLK_REF)
    begin
        if(rising_edge(iCLK_REF)) then
            if(rst = '1') then
                ser_st <= SER_IDLE;
            else
                case ser_st is
                    when SER_IDLE =>
                        ser_dvalid <= '0';
                        ser_err    <= '0'; 
                        if(ser_din_d1 = '1' and ser_din = '0') then
                            ser_st <= SER_START;
                        end if;
                    when SER_START =>
                        if(ser_rd = '1') then
                            if(ser_din = '0') then
                                ser_rd_cnt <= cSER_RD_NUM;
                                ser_st <= SER_DATA;
                            else
                                ser_err <= '1';
                                ser_st <= SER_IDLE;
                            end if;
                        end if;
                    when SER_DATA =>
                        if(ser_rd = '1') then
                             ser_rd_data <= ser_din & ser_rd_data(ser_rd_data'high downto 1);
                             ser_rd_cnt  <= ser_rd_cnt - '1';
                        end if;
                        if(ser_rd_cnt = 0) then
                            ser_st <= SER_STOP;
                        end if;
                    when SER_STOP =>
                        if(ser_rd = '1') then
                            ser_dout <= ser_rd_data;
                            if(ser_din = '1') then
                                ser_dvalid <= '1';
                            else
                                ser_err <= '1';
                                ser_dvalid <= '0';
                            end if;

                            ser_st <= SER_IDLE;
                        end if;
                    when others =>
                        null;
                end case;
            end if;

        end if;
    end process;

    -- clock domain transfer
    process(iCLK_REF)
    begin
        if (iCLK_REF'event and iCLK_REF='1') then
            ser_dvalid_1    <= ser_dvalid;
            ser_dvalid_2    <= ser_dvalid_1;
            ser_dvalid_3    <= ser_dvalid_2;
            ser_dvalid_ext  <= ser_dvalid or ser_dvalid_1 or ser_dvalid_2 or ser_dvalid_3;
        end if;
    end process;
    
    process(iSER_CLK)
    begin
        if (iSER_CLK'event and iSER_CLK='1') then
            ser_dvalid_ext_1<= ser_dvalid_ext;
            ser_dvalid_ext_2<= ser_dvalid_ext_1;
            
            ser_dout_1      <= ser_dout;
            
            oSER_DOUT       <= ser_dout_1;
            oSER_DVALID     <= (not ser_dvalid_ext_1) and ser_dvalid_ext_2; -- falling edge
            oSER_ERR        <= ser_err;
        end if;
    end process;
    
    oDEBUG(0)   <= ser_clk;
    oDEBUG(1)   <= ser_rd;

end normal_mode;
