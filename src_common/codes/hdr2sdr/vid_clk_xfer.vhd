library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity vid_clk_xfer is
generic(
    gBUS_WIDTH  : integer:=33
    );
port (
    iRX_CLK     : in    std_logic;
    iRX_CLK_EN  : in    std_logic;
    iRX_DATA    : in    std_logic_vector(gBUS_WIDTH-1 downto 0);
    iRX_PRES    : in    std_logic;                      -- used for fifo reset
    
    iCLK150M    : in    std_logic;
    oXFER_CLK_EN: out   std_logic;
    oXFER_DATA  : out   std_logic_vector(gBUS_WIDTH-1 downto 0)
);
end vid_clk_xfer;

architecture RTL of vid_clk_xfer is
    
    signal rx_pres_d1   : std_logic;
    signal rx_pres_d2   : std_logic;
    signal rx_pres_d3   : std_logic;
            
    signal fifo_rst     : std_logic;
    signal fifo_rst_cnt : std_logic_vector(5 downto 0);
    signal fifo_wren    : std_logic;    
    signal fifo_wdata   : std_logic_vector(gBUS_WIDTH-1 downto 0);
    signal fifo_rden    : std_logic;    
    signal fifo_rdata   : std_logic_vector(gBUS_WIDTH-1 downto 0);
    signal fifo_full    : std_logic;
    signal fifo_empty   : std_logic;
    signal fifo_rden_d  : std_logic;
    
--    -- keep nets in ISE
--    attribute keep      : string;
--    attribute keep of fifo_full         : signal is "true";
--    attribute keep of fifo_empty        : signal is "true";
    
--    -- add probes in Vivado
--    attribute mark_debug: string;
--    attribute mark_debug of fifo_rden   : signal is "true";
--    attribute mark_debug of fifo_rdata  : signal is "true";
--    attribute mark_debug of fifo_empty  : signal is "true";
--    attribute mark_debug of fifo_wr_rclk: signal is "true";
    
begin
    
    -- fifo reset
    process(iCLK150M)
    begin
        if (iCLK150M'event and iCLK150M='1') then
            rx_pres_d1  <= iRX_PRES;
            rx_pres_d2  <= rx_pres_d1;
            rx_pres_d3  <= rx_pres_d2;
            fifo_rst    <= rx_pres_d2 and (not rx_pres_d3);
        end if;
    end process;
    
    -- write control
    fifo_wren   <= iRX_CLK_EN;
    fifo_wdata  <= iRX_DATA;
        
    -- read control
    fifo_rden   <= (not fifo_empty);
    
--    xfer_fifo:entity work.async_fifo_top
--    generic map(
--        USE_GB_TABLE        => FALSE,
--        RAM_TYPE            => "distributed",
--        FIFO_DEPTH_LOG2     => 3,           -- fifo_depth = (2**FIFO_DEPTH_LOG2)
--        FIFO_WIDTH          => gBUS_WIDTH,      
--        ALMOST_FULL_OFFSET  => 3,           -- offset to full status
--        ALMOST_EMPTY_OFFSET => 3            -- offset to empty status
--    )
--    port map(
--        iRST            => fifo_rst,        -- reset, active high
        
--        iWR_CLK         => iRX_CLK,         
--        iWR_EN          => fifo_wren,          
--        iWR_DIN         => fifo_wdata,

--        iRD_CLK         => iCLK150M,   
--        iRD_EN          => fifo_rden,    
--        oRD_DOUT        => fifo_rdata,
        
--        oFULL           => fifo_full,
--        oALMOST_FULL    => open,
--        oEMPTY          => fifo_empty,
--        oALMOST_EMPTY   => open,
        
--        oOVERFLOW       => open
--    );
    
    xfer_fifo: entity work.async_fifo_s2f
    generic map(
        gFIFO_WIDTH     => gBUS_WIDTH
    )
    port map(
        iRST            => fifo_rst,        -- reset, active high
        
        iWR_CLK         => iRX_CLK,         
        iWR_EN          => fifo_wren,          
        iWR_DIN         => fifo_wdata,
    
        iRD_CLK         => iCLK150M,   
        iRD_EN          => fifo_rden,    
        oRD_DOUT        => fifo_rdata,
        
        oEMPTY          => fifo_empty
    );
    
    process(iCLK150M)
    begin
        if (iCLK150M'event and iCLK150M='1') then
            fifo_rden_d <= fifo_rden;
            if (fifo_rden_d='1') then
                oXFER_CLK_EN    <= '1';
                oXFER_DATA      <= fifo_rdata;
            else
                oXFER_CLK_EN    <= '0';
            end if;
        end if;
    end process;
    
end RTL;




