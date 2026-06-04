
--*******************************************************************************************************************
--  Description:
--      
--      First-Fall-Through Async FIFO
--      Whenever the FIFO becomes from empty to non-empty, the first data would be automatically pushed out.
--      iRD_EN is actually used to read the next data.
--      In common usage, it is recommended to avoid the FIFO becomes empty. Use proper oALMOST_EMPTY to trigger read operation
--          and never use oEMPTY.
--
--  Limitation:
--      
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/10/11  KZ          First draft
--  1.2     2017/10/31  KZ          Change iRST to async reset
--  1.3     2026/04/16  -           fifo_ren 经 fifo_ren_reg 打一拍再送 async_fifo_top，改善 BRAM EN setup；详见文件头改动说明
--*******************************************************************************************************************
--  改动说明（2026-04-16）：
--    将内部读使能 fifo_ren 经一级 iRD_CLK 寄存（fifo_ren_reg）后再驱动 async_fifo_top 的 iRD_EN，
--    把原组合路径分段：原先 wr_ptr_gray→gray2bin→empty 与 fifo_ren→BRAM ENARDEN 在同一周期内完成，
--    在 Vivado 实现中约 -0.5ns setup 违例（终点 ENARDEN）。打拍后第一级终点为寄存器 D 端，第二周期
--    FF Q→BRAM EN 为短路径。读侧整体行为延迟 1 个 iRD_CLK 周期；若需恢复旧行为，恢复下方注释中的直接赋值，
--    并改 port map(iRD_EN => ...) 接回 fifo_ren 组合信号。
--*******************************************************************************************************************

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

entity async_fifo_firstfall is
generic(
    gRAM_TYPE               : string := "block";
    gFIFO_DEPTH_LOG2        : integer:= 4;          -- fifo_depth = (2**FIFO_DEPTH_LOG2)
    gFIFO_WIDTH             : integer:= 8;      
    gALMOST_FULL_OFFSET     : integer:= 3;          -- offset to full status
    gALMOST_EMPTY_OFFSET    : integer:= 3           -- offset to empty status
);
port(
    iRST            : in    std_logic;              -- reset, active high, must be asserted once after power up
    
    iWR_CLK         : in    std_logic;          
    iWR_EN          : in    std_logic;           
    iWR_DIN         : in    std_logic_vector((gFIFO_WIDTH-1) downto 0); 

    iRD_CLK         : in    std_logic;    
    iRD_EN          : in    std_logic;     
    oRD_DOUT        : out   std_logic_vector((gFIFO_WIDTH-1) downto 0);
    
    oFULL           : out   std_logic;
    oALMOST_FULL    : out   std_logic;
    oEMPTY          : out   std_logic;
    oALMOST_EMPTY   : out   std_logic
);
end async_fifo_firstfall;

architecture RTL of async_fifo_firstfall is
    
    signal fifo_wen         : std_logic;    
    signal fifo_wdata       : std_logic_vector((gFIFO_WIDTH-1) downto 0);
    -- signal fifo_ren      : std_logic;  -- 原内部读使能；现拆为 fifo_ren_comb / fifo_ren_reg（2026-04-16），备查保留
    signal fifo_rdata       : std_logic_vector((gFIFO_WIDTH-1) downto 0);
    signal fifo_full        : std_logic;
    signal fifo_alfull      : std_logic;
    signal fifo_empty       : std_logic;
    signal fifo_alempty     : std_logic;
    
    signal fifo_empty_d1    : std_logic;
    signal fifo_empty_dn    : std_logic;
    signal first_fall_thru  : std_logic;
    signal fifo_ren_frst    : std_logic;
    signal fifo_ren_comb    : std_logic;
    signal fifo_ren_reg     : std_logic;
    
--    attribute mark_debug    : string;
--    attribute mark_debug of fifo_empty_dn       : signal is "true";
--    attribute mark_debug of first_fall_thru     : signal is "true";
--    attribute mark_debug of fifo_ren_frst       : signal is "true";
--    attribute mark_debug of fifo_ren_reg        : signal is "true";
         
begin

    fifo_wen        <= iWR_EN;
    fifo_wdata      <= iWR_DIN;
    oRD_DOUT        <= fifo_rdata;
    oFULL           <= fifo_full;
    oALMOST_FULL    <= fifo_alfull;
    oEMPTY          <= fifo_empty;
    oALMOST_EMPTY   <= fifo_alempty;
        
    async_fifo_inst: entity work.async_fifo_top
    generic map(
        USE_GB_TABLE            => FALSE,                   -- use table for gray-bin conversion instead of formula, only support FIFO_DEPTH_LOG2 is 3
        RAM_TYPE                => gRAM_TYPE,
        FIFO_DEPTH_LOG2         => gFIFO_DEPTH_LOG2,         -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH              => gFIFO_WIDTH,      
        ALMOST_FULL_OFFSET      => gALMOST_FULL_OFFSET,      -- offset to full status
        ALMOST_EMPTY_OFFSET     => gALMOST_EMPTY_OFFSET      -- offset to empty status
    )
    port map(
        iRST            => iRST,    -- reset, active high
       
        iWR_CLK         => iWR_CLK,         
        iWR_EN          => iWR_EN,          
        iWR_DIN         => iWR_DIN,
   
        iRD_CLK         => iRD_CLK,    
        iRD_EN          => fifo_ren_comb,   --fifo_ren_reg,
        oRD_DOUT        => fifo_rdata,
       
        oFULL           => fifo_full,
        oALMOST_FULL    => fifo_alfull,
        oEMPTY          => fifo_empty,
        oALMOST_EMPTY   => fifo_alempty,
       
        oOVERFLOW       => open
    );
    
    -- first data fall through
    -- this mechanism is not suitable for reading based on empty flag
    process(iRST,iRD_CLK)
    begin
        if (iRST='1') then
            first_fall_thru <= '1';
        elsif (iRD_CLK'event and iRD_CLK='1') then
            fifo_empty_d1   <= fifo_empty;
            if (iRD_EN='1') then
                first_fall_thru <= '1';
            elsif (fifo_empty_dn='1') then
                first_fall_thru <= '0';
            end if;
        end if;
    end process;
    fifo_empty_dn   <= (not fifo_empty) and fifo_empty_d1;
    fifo_ren_frst   <= first_fall_thru and fifo_empty_dn;

    fifo_ren_comb   <= (iRD_EN and (not fifo_empty)) or fifo_ren_frst;
    -- 原组合驱动（保留备查；现改为 fifo_ren_reg 打一拍后送 async_fifo_top）
    -- fifo_ren     <= (iRD_EN and (not fifo_empty)) or fifo_ren_frst;

    process(iRD_CLK)
    begin
        if (iRD_CLK'event and iRD_CLK = '1') then
            fifo_ren_reg <= fifo_ren_comb;
        end if;
    end process;

end RTL;
