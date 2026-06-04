
--*******************************************************************************************************************
--  Description:
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/05/07  ZK          First draft
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity axis_tx_fifo_bridge is
generic(
    gFIFO_DEPTH_LOG2: integer:=8
    );
port (
    iFIFO_RESET     : in    std_logic;
    iFIFO_WCLK      : in    std_logic;
    iFIFO_WEN       : in    std_logic;
    iFIFO_WDATA     : in    std_logic_vector(67 downto 0);  -- last bit + lane keep flag + data
    oFIFO_ALFULL    : out   std_logic;
    iAXIS_CLK       : in    std_logic;
    oAXIS_TX_TVALID : out   std_logic;
    oAXIS_TX_DATA   : out   std_logic_vector(63 downto 0);
    oAXIS_TX_TKEEP  : out   std_logic_vector(7 downto 0);
    oAXIS_TX_TLAST  : out   std_logic;
    iAXIS_TX_TREADY : in    std_logic
);
end axis_tx_fifo_bridge;

architecture RTL of axis_tx_fifo_bridge is

    signal fifo_reset       : std_logic;
    signal fifo_ren         : std_logic;   
    signal fifo_rdata       : std_logic_vector(67 downto 0);
    signal fifo_alfull      : std_logic;
    signal fifo_empty       : std_logic;
    
    signal fifo_rst_aclk    : std_logic;
    signal tready_wait      : std_logic;
    signal axis_tx_tvalid   : std_logic;
    signal axis_tx_tdata    : std_logic_vector(63 downto 0);
    signal axis_tx_tlast    : std_logic;
    signal axis_tx_tkeep_s  : std_logic_vector(2 downto 0);
    signal axis_tx_tkeep    : std_logic_vector(7 downto 0);
        
--    attribute mark_debug    : string;
--    attribute mark_debug of iFIFO_WEN       : signal is "true";
--    attribute mark_debug of iFIFO_WDATA     : signal is "true";
--    attribute mark_debug of fifo_ren        : signal is "true";
--    attribute mark_debug of fifo_alfull     : signal is "true";
--    attribute mark_debug of fifo_empty      : signal is "true";
--    attribute mark_debug of tready_wait     : signal is "true";
--    attribute mark_debug of axis_tx_tvalid  : signal is "true";
--    attribute mark_debug of axis_tx_tdata   : signal is "true";
--    attribute mark_debug of axis_tx_tlast   : signal is "true";
--    attribute mark_debug of axis_tx_tkeep_s : signal is "true";
--    attribute mark_debug of axis_tx_tkeep   : signal is "true";
--    attribute mark_debug of iAXIS_TX_TREADY : signal is "true";
    
begin
    
    fifo_reset  <= iFIFO_RESET;
    
    async_fifo_top_inst: entity work.async_fifo_top
    generic map(
        USE_GB_TABLE            => FALSE,
        RAM_TYPE                => "block",
        FIFO_DEPTH_LOG2         => gFIFO_DEPTH_LOG2,
        FIFO_WIDTH              => 68,    
        ALMOST_FULL_OFFSET      => 8,
        ALMOST_EMPTY_OFFSET     => 4
    )
    port map(
        iRST            => fifo_reset,  -- reset, active high
        
        iWR_CLK         => iFIFO_WCLK,          
        iWR_EN          => iFIFO_WEN,       
        iWR_DIN         => iFIFO_WDATA,
    
        iRD_CLK         => iAXIS_CLK,  
        iRD_EN          => fifo_ren,    
        oRD_DOUT        => fifo_rdata,
        
        oFULL           => open,
        oALMOST_FULL    => fifo_alfull,
        oEMPTY          => fifo_empty,
        oALMOST_EMPTY   => open,
        
        oOVERFLOW       => open
    );
    oFIFO_ALFULL<= fifo_alfull;
    
    fifo_ren    <= (not fifo_empty) and ((not tready_wait) or (tready_wait and iAXIS_TX_TREADY)); 
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            fifo_rst_aclk   <= fifo_reset;
            if (fifo_rst_aclk='1') then
                tready_wait     <= '0';
                axis_tx_tvalid  <= '0';
            else
                if (tready_wait='0' and fifo_empty='0') then    -- same point as fifo_ren='1'   
                    tready_wait     <= '1';
                    axis_tx_tvalid  <= '1';
                else
                    if (fifo_empty='0') then
                        axis_tx_tvalid  <= '1';
                    elsif (fifo_empty='1' and iAXIS_TX_TREADY='1') then
                        tready_wait     <= '0';
                        axis_tx_tvalid  <= '0';
                    end if;
                end if;
            end if;
        end if;
    end process;
    axis_tx_tdata   <= fifo_rdata(63 downto 0);
    axis_tx_tlast   <= fifo_rdata(67);
    axis_tx_tkeep_s <= fifo_rdata(66 downto 64);
    axis_tx_tkeep   <= "00000001" when axis_tx_tkeep_s="000" else
                       "00000011" when axis_tx_tkeep_s="001" else
                       "00000111" when axis_tx_tkeep_s="010" else
                       "00001111" when axis_tx_tkeep_s="011" else
                       "00011111" when axis_tx_tkeep_s="100" else
                       "00111111" when axis_tx_tkeep_s="101" else
                       "01111111" when axis_tx_tkeep_s="110" else
                       "11111111";
                                    
    oAXIS_TX_TVALID <= axis_tx_tvalid;
    oAXIS_TX_DATA   <= axis_tx_tdata;
    oAXIS_TX_TKEEP  <= axis_tx_tkeep;
    oAXIS_TX_TLAST  <= axis_tx_tlast;
                      
end RTL;





