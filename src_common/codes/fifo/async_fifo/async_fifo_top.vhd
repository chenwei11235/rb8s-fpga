--*******************************************************************************************************************
--  Description:
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/01/06  ZK          First draft
--  1.2     2017/02/22  ZK          Latch gray code with its own clock again to avoid singal glitch when latching by async clock
--                                  Use simple combinational logic in bin2gray and gray2bin
--  1.3     2017/11/20  ZK          Clear wr_ptr_gray_wclk/fifo_empty by iRST, otherwise it may de-assert oEMPTY flag during reset stage
--                                  if iWR_CLK is slower than iRD_CLK while iRST is only one-clock of iRD_CLK
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

--library work;
--use work.bin_gray_conv_pkg.all;

entity async_fifo_top is
generic(
    USE_GB_TABLE            : boolean:=FALSE;       -- use table for gray-bin conversion instead of formula, only support FIFO_DEPTH_LOG2 is 3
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
    oALMOST_EMPTY   : out   std_logic;
--    oRD_DATA_CNT    : out   std_logic_vector(FIFO_DEPTH_LOG2 downto 0);
    
    oOVERFLOW       : out   std_logic
);
end async_fifo_top;

architecture RTL of async_fifo_top is
        
    signal wr_ptr_bin               : std_logic_vector(FIFO_DEPTH_LOG2 downto 0);
    signal wr_ptr_gray              : std_logic_vector(FIFO_DEPTH_LOG2 downto 0);
    signal wr_ptr_bin_rclk          : std_logic_vector(FIFO_DEPTH_LOG2 downto 0);
    signal wr_ptr_gray_wclk         : std_logic_vector(FIFO_DEPTH_LOG2 downto 0);
    signal wr_ptr_gray_rclk         : std_logic_vector(FIFO_DEPTH_LOG2 downto 0);
    signal wr_ptr_gray_rclk_d1      : std_logic_vector(FIFO_DEPTH_LOG2 downto 0);
    signal wr_ptr_gray_rclk_d2      : std_logic_vector(FIFO_DEPTH_LOG2 downto 0);
    
    signal rd_ptr_bin               : std_logic_vector(FIFO_DEPTH_LOG2 downto 0);
    signal rd_ptr_gray              : std_logic_vector(FIFO_DEPTH_LOG2 downto 0);
    signal rd_ptr_bin_wclk          : std_logic_vector(FIFO_DEPTH_LOG2 downto 0);
    signal rd_ptr_gray_rclk         : std_logic_vector(FIFO_DEPTH_LOG2 downto 0);
    signal rd_ptr_gray_wclk         : std_logic_vector(FIFO_DEPTH_LOG2 downto 0);
    signal rd_ptr_gray_wclk_d1      : std_logic_vector(FIFO_DEPTH_LOG2 downto 0);
    signal rd_ptr_gray_wclk_d2      : std_logic_vector(FIFO_DEPTH_LOG2 downto 0);
    
    signal wr2rd_ptr_offset_wclk    : std_logic_vector(FIFO_DEPTH_LOG2-1 downto 0);
    signal wr2rd_ptr_offset_rclk    : std_logic_vector(FIFO_DEPTH_LOG2-1 downto 0);

    constant cFIFO_DEPTH            : std_logic_vector(FIFO_DEPTH_LOG2-1 downto 0)
                                            :=(others=>'1');       
    constant cALMOST_FULL_OFFSET    : std_logic_vector(FIFO_DEPTH_LOG2-1 downto 0)
                                            :=conv_std_logic_vector(ALMOST_FULL_OFFSET,FIFO_DEPTH_LOG2);
    constant cALMOST_EMPTY_OFFSET   : std_logic_vector(FIFO_DEPTH_LOG2-1 downto 0)
                                            :=conv_std_logic_vector(ALMOST_EMPTY_OFFSET,FIFO_DEPTH_LOG2);

    signal fifo_full                : std_logic;
    signal fifo_almost_full         : std_logic;
    signal fifo_empty               : std_logic;
    signal fifo_almost_empty        : std_logic;
    signal fifo_almost_full_d       : std_logic; 
    signal fifo_almost_empty_d      : std_logic;     
    signal overflow                 : std_logic;  
    
    component bin2gray
    generic (
            SIZE    : integer := 8
            );
    port( 
            din     : in std_logic_vector (SIZE-1 downto 0) := (others => '0');
            dout    : out std_logic_vector (SIZE-1 downto 0) := (others => '0')
    );
    end component;

    component gray2bin
    generic (
            SIZE    : integer := 8
            );
    port( 
            din     : in std_logic_vector (SIZE-1 downto 0) := (others => '0');
            dout    : out std_logic_vector (SIZE-1 downto 0) := (others => '0')
    );
    end component;
    
    type tROM_B2G_16 is array (0 to 15) of std_logic_vector(3 downto 0);
    constant cROM_B2G   : tROM_B2G_16 := ("0000", "0001", "0011", "0010",
                                          "0110", "0111", "0101", "0100",
                                          "1100", "1101", "1111", "1110",
                                          "1010", "1011", "1001", "1000");
    constant cROM_G2B   : tROM_B2G_16 := ("0000", "0001", "0011", "0010",
                                          "0111", "0110", "0100", "0101",
                                          "1111", "1110", "1100", "1101",
                                          "1000", "1001", "1011", "1010");                              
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
    signal ram_wr_addr      : std_logic_vector(FIFO_DEPTH_LOG2-1 downto 0);
    signal ram_rd_addr      : std_logic_vector(FIFO_DEPTH_LOG2-1 downto 0);
    
    attribute keep          : string;
    -- wr clock
    attribute keep of wr_ptr_bin            : signal is "true";
    attribute keep of rd_ptr_bin_wclk       : signal is "true";
    attribute keep of rd_ptr_gray_wclk_d1   : signal is "true";
    -- rd clock
    attribute keep of rd_ptr_bin            : signal is "true";
    attribute keep of wr_ptr_bin_rclk       : signal is "true";
    attribute keep of wr_ptr_gray_rclk_d1   : signal is "true";
    
--    attribute mark_debug    : string;
--    attribute mark_debug of wr_ptr_gray_rclk_d2 : signal is "true";
--    attribute mark_debug of wr_ptr_bin_rclk     : signal is "true";
--    attribute mark_debug of rd_ptr_bin          : signal is "true";
    
begin

    -- MSB of wr_ptr_bin and rd_ptr_bin are only used to judge full or empty

    ---------------------------------------------------------------------
    -- write side
    ---------------------------------------------------------------------
    -- wr_ptr counter
    process(iRST,iWR_CLK)
    begin
        if (iRST='1') then
            wr_ptr_bin      <= (others=>'0');
        elsif (iWR_CLK'event and iWR_CLK='1') then
            if (iWR_EN='1') then
                wr_ptr_bin  <= wr_ptr_bin + '1';
            end if;
        end if;
    end process;
    
    -- since rd_ptr_gray is combinational logic from rd_ptr_bin, 
    -- we need to latch again with iRD_CLK to avoid glitch when latched by iWR_CLK
    process(iRST,iRD_CLK)
    begin
        if (iRST='1') then
            rd_ptr_gray_rclk<= (others=>'0');
        elsif (iRD_CLK'event and iRD_CLK='1') then
            rd_ptr_gray_rclk<= rd_ptr_gray;
        end if;
    end process;
    -- latch rd_ptr to wr_clk domain
    process(iRST,iWR_CLK)
    begin
        if (iRST='1') then
            rd_ptr_gray_wclk    <= (others=>'0');
            rd_ptr_gray_wclk_d1 <= (others=>'0');
            rd_ptr_gray_wclk_d2 <= (others=>'0');
        elsif (iWR_CLK'event and iWR_CLK='1') then
            rd_ptr_gray_wclk    <= rd_ptr_gray_rclk;
            rd_ptr_gray_wclk_d1 <= rd_ptr_gray_wclk;
            rd_ptr_gray_wclk_d2 <= rd_ptr_gray_wclk_d1;
        end if;
    end process;
    
    -- generate full flag
    process(iRST,wr_ptr_bin,rd_ptr_bin_wclk)
    begin
        if (iRST='1') then
            fifo_full   <= '0';
        elsif ((wr_ptr_bin(wr_ptr_bin'high) = not rd_ptr_bin_wclk(rd_ptr_bin_wclk'high)) and
            (wr_ptr_bin(wr_ptr_bin'high-1 downto 0) = rd_ptr_bin_wclk(rd_ptr_bin_wclk'high-1 downto 0))) then
            fifo_full   <= '1';
        else
            fifo_full   <= '0';
        end if;
    end process;
    oFULL           <= fifo_full;    
    
    -- generate almost full flag
    -- Notes: 
    --      (1) when fifo_full='1',wr2rd_ptr_offset_wclk is 0, therefore it is necessary to assert fifo_almost_full by fifo_full
    --      (2) it is found that there may be one-clock glitch of fifo_almost_full due to incorrect value of rd_ptr_bin_wclk,
    --          therefore we mask oALMOST_FULL flag with two clocks.
    wr2rd_ptr_offset_wclk   <= wr_ptr_bin(wr_ptr_bin'high-1 downto 0) - rd_ptr_bin_wclk(rd_ptr_bin_wclk'high-1 downto 0);
    fifo_almost_full        <= '1' when (wr2rd_ptr_offset_wclk >= (cFIFO_DEPTH - cALMOST_FULL_OFFSET)) or 
                                         fifo_full='1' else 
                               '0'; 
    process(iRST,iWR_CLK)
    begin
        if (iRST='1')then
            fifo_almost_full_d  <= '1';
        elsif (iWR_CLK'event and iWR_CLK='1') then
            fifo_almost_full_d  <= fifo_almost_full;
        end if;
    end process;
    oALMOST_FULL    <= fifo_almost_full and fifo_almost_full_d;
    
    ---------------------------------------------------------------------
    -- read side
    ---------------------------------------------------------------------
    -- rd_ptr counter
    process(iRST,iRD_CLK)
    begin
        if (iRST='1') then
            rd_ptr_bin      <= (others=>'0');
        elsif (iRD_CLK'event and iRD_CLK='1') then
            if (iRD_EN='1') then
                rd_ptr_bin  <= rd_ptr_bin + '1';
            end if;
        end if;
    end process; 
    
    -- since wr_ptr_gray is combinational logic from wr_ptr_bin, 
    -- we need to latch again with iWR_CLK to avoid glitch when latched by iRD_CLK
    process(iRST,iWR_CLK)
    begin
        if (iRST='1') then
            wr_ptr_gray_wclk<= (others=>'0');
        elsif (iWR_CLK'event and iWR_CLK='1') then
            wr_ptr_gray_wclk<= wr_ptr_gray;
        end if;
    end process;
    -- latch wr_ptr to rd_clk domain
    process(iRST,iRD_CLK)
    begin
        if (iRST='1') then
            wr_ptr_gray_rclk    <= (others=>'0');
            wr_ptr_gray_rclk_d1 <= (others=>'0');
            wr_ptr_gray_rclk_d2 <= (others=>'0');
        elsif (iRD_CLK'event and iRD_CLK='1') then
            wr_ptr_gray_rclk    <= wr_ptr_gray_wclk;
            wr_ptr_gray_rclk_d1 <= wr_ptr_gray_rclk;
            wr_ptr_gray_rclk_d2 <= wr_ptr_gray_rclk_d1;
        end if;
    end process;

    -- generate empty flag
    process(iRST,rd_ptr_bin,wr_ptr_bin_rclk)
    begin
        if (iRST='1') then
            fifo_empty  <= '1';
        elsif (rd_ptr_bin=wr_ptr_bin_rclk) then
            fifo_empty  <= '1';
        else
            fifo_empty  <= '0';
        end if;
    end process;
    oEMPTY          <= fifo_empty;
    
    -- generate almost empty flag
    -- Notes: 
    --      (1) when fifo_full='1',wr2rd_ptr_offset_rclk is 0, therefore it is necessary to mask this condition.
    --      (2) it is found that there may be one-clock glitch of fifo_almost_empty due to incorrect value of wr_ptr_bin_rclk,
    --          therefore we mask oALMOST_EMPTY flag with two clocks.
    wr2rd_ptr_offset_rclk   <= wr_ptr_bin_rclk(wr_ptr_bin_rclk'high-1 downto 0) - rd_ptr_bin(rd_ptr_bin'high-1 downto 0);
    fifo_almost_empty       <= '1' when (wr2rd_ptr_offset_rclk <= cALMOST_EMPTY_OFFSET and wr2rd_ptr_offset_rclk/= 0) or
                                         fifo_empty='1' else 
                               '0';    
    process(iRST,iRD_CLK)
    begin
        if (iRST='1')then
            fifo_almost_empty_d <= '1';
        elsif (iRD_CLK'event and iRD_CLK='1') then
            fifo_almost_empty_d <= fifo_almost_empty;
        end if;
    end process;
    oALMOST_EMPTY   <= fifo_almost_empty and fifo_almost_empty_d;

--    process(iRST,fifo_empty,iRD_CLK)
--    begin
--        if (iRST='1' or fifo_empty='1')then
--            oRD_DATA_CNT    <= (others=>'0');
--        elsif (iRD_CLK'event and iRD_CLK='1') then
--            if (wr2rd_ptr_offset_rclk/=0) then
--                oRD_DATA_CNT<= '0' & wr2rd_ptr_offset_rclk;
--            end if;
--        end if;
--    end process;
    
    ---------------------------------------------------------------------
    -- gray <-> bin conversion
    ---------------------------------------------------------------------
--    wr_ptr_gray     <= func_bin2gray(wr_ptr_bin);
--    rd_ptr_gray     <= func_bin2gray(rd_ptr_bin);
--    wr_ptr_bin_rclk <= func_gray2bin(wr_ptr_gray_rclk_d2);
--    rd_ptr_bin_wclk <= func_gray2bin(rd_ptr_gray_wclk_d2);
    
    bg_conversion_formula: if (USE_GB_TABLE=FALSE or FIFO_DEPTH_LOG2/=3) generate
        wr_ptr_bin2gray: bin2gray
        generic map (
            SIZE    => (FIFO_DEPTH_LOG2+1)
        )
        port map
        (   
            din     => wr_ptr_bin,
            dout    => wr_ptr_gray
        );
        
        
        rd_ptr_bin2gray: bin2gray
        generic map (
            SIZE    => (FIFO_DEPTH_LOG2+1)
        )
        port map
        (   
            din     => rd_ptr_bin,
            dout    => rd_ptr_gray
        );
        
        wr_ptr_gray2bin: gray2bin
        generic map (
            SIZE    => (FIFO_DEPTH_LOG2+1)
        )
        port map
        (   
            din     => wr_ptr_gray_rclk_d2,
            dout    => wr_ptr_bin_rclk
        );

        rd_ptr_gray2bin: gray2bin
        generic map (
            SIZE    => (FIFO_DEPTH_LOG2+1)
        )
        port map
        (   
            din     => rd_ptr_gray_wclk_d2,
            dout    => rd_ptr_bin_wclk
        );
    end generate bg_conversion_formula;
    
    --only support FIFO_DEPTH_LOG2 is 3
    bg_conversion_table:if (USE_GB_TABLE=TRUE and FIFO_DEPTH_LOG2=3) generate
        
        wr_ptr_gray     <= cROM_B2G(conv_integer(wr_ptr_bin));
        rd_ptr_gray     <= cROM_B2G(conv_integer(rd_ptr_bin));
        wr_ptr_bin_rclk <= cROM_G2B(conv_integer(wr_ptr_gray_rclk_d2));
        rd_ptr_bin_wclk <= cROM_G2B(conv_integer(rd_ptr_gray_wclk_d2));
    
    end generate bg_conversion_table;
    
    ---------------------------------------------------------------------
    -- memory
    ---------------------------------------------------------------------
    ram_wr_addr <= wr_ptr_bin(wr_ptr_bin'high-1 downto 0);
    ram_rd_addr <= rd_ptr_bin(rd_ptr_bin'high-1 downto 0);
    
    DRAM: DualRam
    generic map(
        RAM_TYPE    => RAM_TYPE,
        DEPTH_LOG2  => FIFO_DEPTH_LOG2,
        WIDTH       => FIFO_WIDTH
    )
    port map (
        iWR_CLK     => iWR_CLK,
        iWR_EN      => iWR_EN,
        iWR_ADDR    => ram_wr_addr,
        iWR_DATA    => iWR_DIN,
        
        iRD_CLK     => iRD_CLK,
        iRD_EN      => iRD_EN,
        iRD_ADDR    => ram_rd_addr,
        oRD_DATA    => oRD_DOUT     
    );
        
    ---------------------------------------------------------------------
    -- Overflow Detection
    ---------------------------------------------------------------------
    process(wr_ptr_bin,rd_ptr_bin_wclk)
    begin
        if (wr_ptr_bin(wr_ptr_bin'high)=rd_ptr_bin_wclk(rd_ptr_bin_wclk'high)) then
            -- when the polarity bit is equal, write pointer should always be bigger than read pointer.
            if (wr_ptr_bin(wr_ptr_bin'high-1 downto 0)>=rd_ptr_bin_wclk(rd_ptr_bin_wclk'high-1 downto 0)) then
                overflow    <= '0';
            else
                overflow    <= '1';
            end if;
        else
            -- when the polarity bit is opposite, write pointer should always be smaller than read pointer.
            if (wr_ptr_bin(wr_ptr_bin'high-1 downto 0)<=rd_ptr_bin_wclk(rd_ptr_bin_wclk'high-1 downto 0)) then
                overflow    <= '0';
            else
                overflow    <= '1';
            end if;
        end if;
    end process;
--    oOVERFLOW   <= overflow;
    oOVERFLOW   <= '0';
        
    ---------------------------------------------------------------------
    -- assert some alarms
    ---------------------------------------------------------------------
    -- fifo depth must be larger than 2^3=8
    assert (FIFO_DEPTH_LOG2 > 2)
    report "FIFO_DEPTH_LOG2 must be larger than 2"
    severity ERROR;
    
    -- fifo data width must be larger than 0
    assert (FIFO_WIDTH > 0)
    report "FIFO_WIDTH must be larger than 0"
    severity ERROR;        

    -- narrow range for ALMOST_FULL_OFFSET
    assert (ALMOST_FULL_OFFSET < (2**FIFO_DEPTH_LOG2-1) and ALMOST_FULL_OFFSET>1)
    report "ALMOST_FULL_OFFSET must be between 1 and (2**FIFO_DEPTH_LOG2-1)"
    severity ERROR;

    -- narrow range for ALMOST_EMPTY_OFFSET
    assert (ALMOST_EMPTY_OFFSET < (2**FIFO_DEPTH_LOG2-1) and ALMOST_EMPTY_OFFSET>1)
    report "ALMOST_EMPTY_OFFSET must be between 1 and (2**FIFO_DEPTH_LOG2-1)"
    severity ERROR;   

        
end RTL;

