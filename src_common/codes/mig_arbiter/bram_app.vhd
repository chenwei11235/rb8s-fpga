-----------------------------------------------------------------------------------------
--
-----------------------------------------------------------------------------------------
-- Rev  Author          Date            Changes
-- ---- -------------- ---------- ---------------------------------------------------
-- 1.1  KZ              2017/10/12      Initial version
-- 1.2  KZ              2017/12/06      Align mem_raddr to mem_rdata
-- 1.3  ligx            2019/11/06      Add generic gAPP_ADDR_WIDTH and gAPP_DATA_WIDTH
-----------------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.ddr_intf_pkg.all;

entity bram_app is
generic(
    gBRAM_DEPTH         : integer:=10;
    gAPP_ADDR_WIDTH     : integer:=28;
    gAPP_DATA_WIDTH     : integer:=256
    );
port (
    -- Clock
    iApp_Clk            : in    std_logic;          -- APP Clock of DDR Controller

    -- APP Ports
    oApp_rdy            : out   std_logic;
    iApp_en             : in    std_logic;
    iApp_addr           : in    std_logic_vector(gAPP_ADDR_WIDTH-1 downto 0);
    iApp_cmd            : in    std_logic_vector(2 downto 0);
    oApp_wdf_rdy        : out   std_logic;
    iApp_wdf_wren       : in    std_logic;
    iApp_wdf_data       : in    std_logic_vector(gAPP_DATA_WIDTH-1 downto 0);
    iApp_wdf_end        : in    std_logic;
    oApp_rd_data_valid  : out   std_logic;
    oApp_rd_data        : out   std_logic_vector(gAPP_DATA_WIDTH-1 downto 0)
);
end bram_app;

architecture rtl of bram_app is

    constant cAPP_WR_CMD    : std_logic_vector(2 downto 0):= "000";
    constant cAPP_RD_CMD    : std_logic_vector(2 downto 0):= "001";
    
    component DualRam
    generic(
        RAM_TYPE        : string;
        DEPTH_LOG2      : integer;
        WIDTH           : integer
        );
    port (
        iWR_CLK         : in    std_logic;
        iWR_EN          : in    std_logic;
        iWR_ADDR        : in    std_logic_vector((DEPTH_LOG2-1) downto 0);
        iWR_DATA        : in    std_logic_vector((WIDTH-1) downto 0);
        
        iRD_CLK         : in    std_logic;
        iRD_EN          : in    std_logic;
        iRD_ADDR        : in    std_logic_vector((DEPTH_LOG2-1) downto 0);
        oRD_DATA        : out   std_logic_vector((WIDTH-1) downto 0)
    );
    end component;
    
    signal mem_waddr        : std_logic_vector(gBRAM_DEPTH-1 downto 0);
    signal mem_wen          : std_logic;
    signal mem_wdata        : std_logic_vector(gAPP_DATA_WIDTH-1 downto 0);
    signal mem_raddr        : std_logic_vector(gBRAM_DEPTH-1 downto 0);
    signal mem_raddr_i      : std_logic_vector(gBRAM_DEPTH-1 downto 0);
    signal mem_rdata        : std_logic_vector(gAPP_DATA_WIDTH-1 downto 0);
    signal mem_raddr_valid  : std_logic;
    signal app_rdata_valid  : std_logic;
    
--    attribute mark_debug    : string;
--    attribute mark_debug of mem_wen         : signal is "true";
--    attribute mark_debug of mem_waddr       : signal is "true";
--    attribute mark_debug of mem_wdata       : signal is "true";
--    attribute mark_debug of app_rdata_valid : signal is "true";
--    attribute mark_debug of mem_raddr       : signal is "true";
--    attribute mark_debug of mem_rdata       : signal is "true";                             
                            
begin
    
    oApp_rdy            <= '1';
    oApp_wdf_rdy        <= '1';
    oApp_rd_data_valid  <= app_rdata_valid;
    oApp_rd_data        <= mem_rdata;
    
    process(iApp_Clk)
    begin
        if (iApp_Clk'event and iApp_Clk='1') then
            if (iApp_en='1' and iApp_cmd=cAPP_WR_CMD) then
                mem_waddr   <= iApp_addr(gBRAM_DEPTH-1+3 downto 3);
            end if;
            if (iApp_en='1' and iApp_wdf_wren='1') then
                mem_wen     <= '1';
                mem_wdata   <= iApp_wdf_data;
            else
                mem_wen     <= '0';
            end if;
        end if;
    end process;
    
    process(iApp_Clk)
    begin
        if (iApp_Clk'event and iApp_Clk='1') then    
            if (iApp_en='1' and iApp_cmd=cAPP_RD_CMD) then
                mem_raddr_i     <= iApp_addr(gBRAM_DEPTH-1+3 downto 3);
                mem_raddr_valid <= '1';
            else
                mem_raddr_valid <= '0';
            end if;
            app_rdata_valid <= mem_raddr_valid;
            mem_raddr       <= mem_raddr_i;
        end if;
    end process;
    
    -- block ram
    block_ram_inst: DualRam
    generic map(
        RAM_TYPE        => "block",
        DEPTH_LOG2      => gBRAM_DEPTH,
        WIDTH           => gAPP_DATA_WIDTH
        )
    port map(
        iWR_CLK         => iApp_Clk,
        iWR_EN          => mem_wen,
        iWR_ADDR        => mem_waddr,
        iWR_DATA        => mem_wdata,
        
        iRD_CLK         => iApp_Clk,
        iRD_EN          => '1',
        iRD_ADDR        => mem_raddr_i,
        oRD_DATA        => mem_rdata
    );
    
end rtl;
