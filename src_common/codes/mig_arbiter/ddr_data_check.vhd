-----------------------------------------------------------------------------------------
-- Description
--  
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  ZK      2018/01/30  Initial version
-----------------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity ddr_data_check is
port (
    iAPP_CLK        : in    std_logic;
    oAPP_WR_REQ     : out   std_logic;
    iAPP_WR_ACK     : in    std_logic;
    oAPP_WR_ADDR    : out   std_logic_vector(27 downto 0);
    oAPP_WR_DATA    : out   std_logic_vector(511 downto 0);
    oAPP_RD_REQ     : out   std_logic;
    iAPP_RD_ACK     : in    std_logic;
    oAPP_RD_ADDR    : out   std_logic_vector(27 downto 0);
    iAPP_RD_DVALID  : in    std_logic;
    iAPP_RD_DATA    : in    std_logic_vector(511 downto 0);
    -- Error
    oRD_DATA_ERR    : out   std_logic
);
end ddr_data_check;

architecture RTL of ddr_data_check is

    signal ddr_wr_addr      : std_logic_vector(27 downto 0);
    signal ddr_wr_data_512b : std_logic_vector(511 downto 0);
    signal wr_fifo_wen      : std_logic;      
    signal wr_fifo_wdata    : std_logic_vector(539 downto 0);
    signal wr_fifo_ren      : std_logic;   
    signal wr_fifo_rdata    : std_logic_vector(539 downto 0);
    signal wr_fifo_alfull   : std_logic;  
    signal wr_fifo_alempty  : std_logic;  
    signal app_wr_req       : std_logic;  
    
    signal rd_fifo_start    : std_logic:='0';
    signal rd_fifo_wen      : std_logic;  
    signal rd_fifo_wdata    : std_logic_vector(27 downto 0);
    signal rd_fifo_ren      : std_logic;      
    signal rd_fifo_rdata    : std_logic_vector(27 downto 0);
    signal rd_fifo_alfull   : std_logic;  
    signal rd_fifo_alempty  : std_logic;  
    signal app_rd_req       : std_logic;  
                   
    type tAPP_RDATA is array (0 to 15) of std_logic_vector(31 downto 0);
    signal app_rdata        : tAPP_RDATA;
    
    signal equal_err        : std_logic_vector(15 downto 1);
    signal msb_err          : std_logic_vector(6 downto 0);
    signal app_rdata_d0     : std_logic_vector(24 downto 0);      
    signal app_rdata_d1     : std_logic_vector(24 downto 0);
    signal inc_err          : std_logic; 
    
    attribute mark_debug    : string;
    attribute mark_debug of app_wr_req      : signal is "true";
    attribute mark_debug of wr_fifo_ren     : signal is "true";
    attribute mark_debug of app_rd_req      : signal is "true";
    attribute mark_debug of rd_fifo_ren     : signal is "true";
    attribute mark_debug of iAPP_RD_DVALID  : signal is "true";
    attribute mark_debug of app_rdata_d0    : signal is "true";
    attribute mark_debug of app_rdata_d1    : signal is "true";
    attribute mark_debug of equal_err       : signal is "true";
    attribute mark_debug of msb_err         : signal is "true";
    attribute mark_debug of inc_err         : signal is "true";
        
begin

    --------------------------------------------------------------
    -- Write Side
    --------------------------------------------------------------
    process(iAPP_CLK)
    begin
        if (iAPP_CLK'event and iAPP_CLK='1') then
            if (wr_fifo_alfull='0') then
                wr_fifo_wen <= '1';
                ddr_wr_addr <= ddr_wr_addr + "1000";    -- burst length=8
            else
                wr_fifo_wen <= '0';
            end if;
        end if;
    end process;
    
    ddr_wr_data_assign: for i in 0 to 15 generate
        ddr_wr_data_512b(32*i+24 downto 32*i)   <= ddr_wr_addr(27 downto 3);
        ddr_wr_data_512b(32*i+25)   <= ddr_wr_data_512b(18) xor ddr_wr_data_512b(6);
        ddr_wr_data_512b(32*i+26)   <= ddr_wr_data_512b(19) xor ddr_wr_data_512b(5);
        ddr_wr_data_512b(32*i+27)   <= ddr_wr_data_512b(20) xor ddr_wr_data_512b(4);
        ddr_wr_data_512b(32*i+28)   <= ddr_wr_data_512b(21) xor ddr_wr_data_512b(3);
        ddr_wr_data_512b(32*i+29)   <= ddr_wr_data_512b(22) xor ddr_wr_data_512b(2);
        ddr_wr_data_512b(32*i+30)   <= ddr_wr_data_512b(23) xor ddr_wr_data_512b(1);
        ddr_wr_data_512b(32*i+31)   <= ddr_wr_data_512b(24) xor ddr_wr_data_512b(0);
    end generate ddr_wr_data_assign;
    wr_fifo_wdata   <= ddr_wr_addr & ddr_wr_data_512b;
    
    wr_fifo_inst: entity work.sync_fifo_top
    generic map(
        RAM_TYPE            => "block",
        FIFO_DEPTH_LOG2     => 7,           -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH          => (512+28),     
        ALMOST_FULL_OFFSET  => 16,           -- offset to full status
        ALMOST_EMPTY_OFFSET => 16            -- offset to empty status
    )
    port map(
        iRST                => '0',
        iCLK                => iApp_Clk,
               
        iWR_EN              => wr_fifo_wen,          
        iWR_DIN             => wr_fifo_wdata, 
 
        iRD_EN              => wr_fifo_ren,    
        oRD_DOUT            => wr_fifo_rdata,
        
        oFULL               => open,
        oALMOST_FULL        => wr_fifo_alfull,
        oEMPTY              => open,
        oALMOST_EMPTY       => wr_fifo_alempty
    );  
    process(iApp_Clk)
    begin
        if (iApp_Clk'event and iApp_Clk='1') then
            if (wr_fifo_alempty='1') then
                app_wr_req  <= '0';
            elsif (wr_fifo_alfull='1') then
                app_wr_req  <= '1';
            end if;
        end if;
    end process;
    
    wr_fifo_ren     <= iAPP_WR_ACK;
    oAPP_WR_ADDR    <= wr_fifo_rdata(539 downto 512);
    oAPP_WR_DATA    <= wr_fifo_rdata(511 downto 0);
    oAPP_WR_REQ     <= app_wr_req;    
    
    --------------------------------------------------------------
    -- Read Side
    --------------------------------------------------------------
    process(iApp_Clk)
    begin
        if (iApp_Clk'event and iApp_Clk='1') then
            if (wr_fifo_alfull='1') then
                rd_fifo_start   <= '1';
            end if;
        end if;
    end process;
    
    process(iAPP_CLK)
    begin
        if (iAPP_CLK'event and iAPP_CLK='1') then
            if (rd_fifo_alfull='0' and rd_fifo_start='1') then
                rd_fifo_wen     <= '1';
                rd_fifo_wdata   <= rd_fifo_wdata + "1000";  -- ddr burst = 8
            else
                rd_fifo_wen     <= '0';
            end if;
        end if;
    end process;

    rd_fifo_inst: entity work.sync_fifo_top
    generic map(
        RAM_TYPE            => "block",
        FIFO_DEPTH_LOG2     => 7,           -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH          => 28,     
        ALMOST_FULL_OFFSET  => 16,           -- offset to full status
        ALMOST_EMPTY_OFFSET => 16            -- offset to empty status
    )
    port map(
        iRST                => '0',
        iCLK                => iApp_Clk,
               
        iWR_EN              => rd_fifo_wen,          
        iWR_DIN             => rd_fifo_wdata, 
 
        iRD_EN              => rd_fifo_ren,    
        oRD_DOUT            => rd_fifo_rdata,
        
        oFULL               => open,
        oALMOST_FULL        => rd_fifo_alfull,
        oEMPTY              => open,
        oALMOST_EMPTY       => rd_fifo_alempty
    );
    process(iApp_Clk)
    begin
        if (iApp_Clk'event and iApp_Clk='1') then
            if (rd_fifo_alempty='1') then
                app_rd_req  <= '0';
            elsif (rd_fifo_alfull='1') then
                app_rd_req  <= '1';
            end if;
        end if;
    end process;    
    rd_fifo_ren     <= iAPP_RD_ACK;
    oAPP_RD_REQ     <= app_rd_req;
    oAPP_RD_ADDR    <= rd_fifo_rdata;
                   
    --------------------------------------------------------------
    -- Read Data Check
    --------------------------------------------------------------
    app_rdata_bus: for i in 0 to 15 generate
        app_rdata(i)    <= iAPP_RD_DATA(32*i+31 downto 32*i);
    end generate app_rdata_bus;
    
    -- 32b bus equal check
    equal_check: for i in 1 to 15 generate
        process(iAPP_CLK)
        begin
            if (iAPP_CLK'event and iAPP_CLK='1') then
                if (iAPP_RD_DVALID='1') then
                    if (app_rdata(i)=app_rdata(0)) then
                        equal_err(i)    <= '0';
                    else
                        equal_err(i)    <= '1';
                    end if;
                else
                    equal_err(i)    <= '0';
                end if;
            end if;
        end process;
    end generate equal_check;
    
    -- MSB 7b check
    msb_check: for i in 0 to 6 generate
        process(iAPP_CLK)
        begin
            if (iAPP_CLK'event and iAPP_CLK='1') then
                if (iAPP_RD_DVALID='1') then
                    if (app_rdata(0)(25+i)=(app_rdata(0)(18+i) xor app_rdata(0)(6-i))) then
                        msb_err(i)  <= '0';
                    else
                        msb_err(i)  <= '1';
                    end if;
                else
                    msb_err(i)  <= '0';
                end if;
            end if;
        end process;
    end generate msb_check;
    
    app_rdata_d0    <= app_rdata(0)(24 downto 0);        
    process(iAPP_CLK)
    begin
        if (iAPP_CLK'event and iAPP_CLK='1') then
            if (iAPP_RD_DVALID='1') then
                app_rdata_d1    <= app_rdata_d0;
                if (app_rdata_d0=(app_rdata_d1+'1')) then
                    inc_err <= '0';
                else
                    inc_err <= '1';
                end if;
            else
                inc_err <= '0';
            end if;
        end if;
    end process;
                
end RTL;




