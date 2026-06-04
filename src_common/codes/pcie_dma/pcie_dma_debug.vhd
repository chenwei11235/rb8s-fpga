-----------------------------------------------------------------------------------------
-- Description
--  
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  KZ      2017/11/20  Initial Draft
-----------------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

entity pcie_dma_debug is
generic(
    gDBG_FIFO_EN    : std_logic:='1'
    );
port (
    iAXI_CLK        : in    std_logic;
    iCLIENT_STATUS  : in    std_logic_vector(7 downto 0);
    iRUN_VALID      : in    std_logic;                          -- active valid
    oSTATUS_CHANGE  : out   std_Logic;                          -- one clock high
    oTIMEOUT        : out   std_logic;
    iDBG_FIFO_RST   : in    std_logic;                          -- active high to reset the fifo
    oDBG_FIFO_DCNT  : out   std_logic_vector(15 downto 0);      -- the number of fifo data written after iDBG_FIFO_RST
    iDBG_FIFO_REN   : in    std_logic;
    oDBG_FIFO_RDATA : out   std_logic_vector(31 downto 0);
    oDBG_FIFO_STATUS: out   std_logic_vector(1 downto 0)
);
end pcie_dma_debug;

architecture RTL of pcie_dma_debug is
    
    signal client_status_d1     : std_logic_vector(7 downto 0);
    signal client_status_d2     : std_logic_vector(7 downto 0);
    signal client_sts_chg       : std_logic;
    signal timeout_cnt          : std_logic_vector(11 downto 0);
    signal timeout              : std_logic;
    
    signal fifo_rst             : std_logic;
    signal fifo_dcnt            : std_logic_vector(15 downto 0);
    signal fifo_dcnt_over       : std_logic;
    signal sts_duration_cnt     : std_logic_vector(15 downto 0);
    signal sts_duration_over    : std_logic;
    signal run_valid_cnt        : std_logic_vector(7 downto 0);
    signal run_valid_over       : std_logic;
    
    signal fifo_wen             : std_logic;
    signal fifo_wdata           : std_logic_vector(31 downto 0);
    signal fifo_ren             : std_logic;
    signal fifo_rdata           : std_logic_vector(31 downto 0);
    signal fifo_full            : std_logic;
    signal fifo_empty           : std_logic;
    
--    attribute mark_debug        : string;
--    attribute mark_debug of fifo_wen    : signal is "true";
--    attribute mark_debug of fifo_wdata  : signal is "true";
--    attribute mark_debug of fifo_ren    : signal is "true";
--    attribute mark_debug of fifo_rdata  : signal is "true";
                    
begin
    
    ----------------------------------------
    -- Status Change Capture 
    ----------------------------------------   
    process(iAXI_CLK)
    begin
        if (iAXI_CLK'event and iAXI_CLK='1') then
            client_status_d1    <= iCLIENT_STATUS;
            client_status_d2    <= client_status_d1;
            if (iCLIENT_STATUS/=client_status_d1) then
                client_sts_chg   <= '1';
            else
                client_sts_chg   <= '0';
            end if;
            if (client_sts_chg='1' or iCLIENT_STATUS(0)='0') then
                timeout_cnt <= (others=>'0');
                timeout     <= '0';
            else
                timeout_cnt <= timeout_cnt + '1';
                if (timeout_cnt=conv_std_logic_vector(3840,12)) then
                    timeout <= '1';
                end if;
            end if;
        end if;
    end process;
    oSTATUS_CHANGE  <= client_sts_chg;
    oTIMEOUT        <= timeout;
    
    ----------------------------------------
    -- Debug FIFO
    ----------------------------------------
    process(iAXI_CLK)
    begin
        if (iAXI_CLK'event and iAXI_CLK='1') then
            fifo_rst    <= iDBG_FIFO_RST;
            if (fifo_rst='1') then
                fifo_dcnt       <= (others=>'0');
                fifo_dcnt_over  <= '0';
            elsif (client_sts_chg='1') then
                fifo_dcnt       <= fifo_dcnt + '1';
                if (fifo_dcnt=x"FFFF") then
                    fifo_dcnt_over  <= '1';
                end if;
            end if;
        end if;
    end process;
    oDBG_FIFO_DCNT  <= x"FFFF" when fifo_dcnt_over='1' else fifo_dcnt;
    
    -- duration capture
    process(iAXI_CLK)
    begin
        if (iAXI_CLK'event and iAXI_CLK='1') then
            if (fifo_rst='1' or client_sts_chg='1') then
                sts_duration_cnt    <= (others=>'0');
            elsif (sts_duration_over='0') then
                sts_duration_cnt    <= sts_duration_cnt + '1';
            end if;
        end if;
    end process;
    sts_duration_over   <= '1' when sts_duration_cnt=x"FFFF" else '0';
    
    -- valid capture
    process(iAXI_CLK)
    begin
        if (iAXI_CLK'event and iAXI_CLK='1') then
            if (fifo_rst='1' or client_sts_chg='1') then
                run_valid_cnt   <= (others=>'0');
            elsif (iRUN_VALID='1' and run_valid_over='0') then
                run_valid_cnt   <= run_valid_cnt + '1';
            end if;
        end if;
    end process;
    run_valid_over  <= '1' when run_valid_cnt=x"FF" else '0';
    
    -- data storage
    fifo_wen    <= (not fifo_rst) and client_sts_chg and (not fifo_full);
    fifo_wdata  <= client_status_d2 & run_valid_cnt & sts_duration_cnt;
    fifo_ren    <= iDBG_FIFO_REN and (not fifo_empty);
    oDBG_FIFO_RDATA <= fifo_rdata;
    
    debug_fifo_generate: if gDBG_FIFO_EN='1' generate
        sync_fifo_top_inst: entity work.sync_fifo_top
        generic map(
            RAM_TYPE            => "block",
            FIFO_DEPTH_LOG2     =>  12,         -- fifo_depth = (2**FIFO_DEPTH_LOG2)
            FIFO_WIDTH          => 32,      
            ALMOST_FULL_OFFSET  => 4,           -- offset to full status
            ALMOST_EMPTY_OFFSET => 4            -- offset to empty status
        )
        port map(
            iRST            => fifo_rst,        -- reset, active high
            iCLK            => iAXI_CLK, 
                   
            iWR_EN          => fifo_wen,          
            iWR_DIN         => fifo_wdata,
     
            iRD_EN          => fifo_ren,     
            oRD_DOUT        => fifo_rdata,
            
            oFULL           => fifo_full,       -- when full flag is asserted, stop to write data into fifo
            oALMOST_FULL    => open,
            oEMPTY          => fifo_empty,      -- when empty flag is asserted, stop to read data from fifo
            oALMOST_EMPTY   => open
        );
    end generate debug_fifo_generate; 
    oDBG_FIFO_STATUS    <= fifo_full & fifo_empty;
          
end RTL;