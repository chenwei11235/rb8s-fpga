--*******************************************************************************************************************
--  Description:
--      Async FIFO special used for converting from slow clock domain to fast clock domain.
--      It is expected that the FIFO is never full.
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/10/13  ZK          First draft
--  1.2     2018/05/30  ZK          Enlarge the FIFO to 8 depth to make it safer
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity async_fifo_s2f is
generic(
    gFIFO_WIDTH     : integer:= 8
);
port(
    iRST            : in    std_logic;              -- reset, active high
    
    iWR_CLK         : in    std_logic;          
    iWR_EN          : in    std_logic;           
    iWR_DIN         : in    std_logic_vector((gFIFO_WIDTH-1) downto 0); 

    iRD_CLK         : in    std_logic;    
    iRD_EN          : in    std_logic;     
    oRD_DOUT        : out   std_logic_vector((gFIFO_WIDTH-1) downto 0);
    
    oEMPTY          : out   std_logic
);
end async_fifo_s2f;

architecture RTL of async_fifo_s2f is
        
    signal wr_ptr_bin           : std_logic_vector(2 downto 0);
    signal wr_ptr_gray          : std_logic_vector(2 downto 0);
    signal wr_ptr_gray_wclk     : std_logic_vector(2 downto 0);
    signal wr_ptr_gray_rclk     : std_logic_vector(2 downto 0);
    signal wr_ptr_gray_rclk_d1  : std_logic_vector(2 downto 0);
    signal wr_ptr_bin_rclk      : std_logic_vector(2 downto 0);
    signal rd_ptr_bin           : std_logic_vector(2 downto 0);    
    signal fifo_empty           : std_logic;
                             
    signal ram_wr_addr          : std_logic_vector(2 downto 0);
    signal ram_rd_addr          : std_logic_vector(2 downto 0);
    
begin

    ---------------------------------------------------------------------
    -- write side
    ---------------------------------------------------------------------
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
    wr_ptr_bin2gray: entity work.bin2gray
    generic map (
        SIZE    => 3
    )
    port map
    (   
        din     => wr_ptr_bin,
        dout    => wr_ptr_gray
    );
    process(iRST,iWR_CLK)
    begin
        if (iRST='1') then
            wr_ptr_gray_wclk<= (others=>'0');
        elsif (iWR_CLK'event and iWR_CLK='1') then
            wr_ptr_gray_wclk<= wr_ptr_gray;
        end if;
    end process;
    
    ---------------------------------------------------------------------
    -- read side
    ---------------------------------------------------------------------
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
    
    -- latch wr_ptr to rd_clk domain
    process(iRST,iRD_CLK)
    begin
        if (iRST='1') then
            wr_ptr_gray_rclk    <= (others=>'0');
            wr_ptr_gray_rclk_d1 <= (others=>'0');
        elsif (iRD_CLK'event and iRD_CLK='1') then
            wr_ptr_gray_rclk    <= wr_ptr_gray_wclk;
            wr_ptr_gray_rclk_d1 <= wr_ptr_gray_rclk;
        end if;
    end process;
    wr_ptr_gray2bin: entity work.gray2bin
    generic map (
        SIZE    => 3
    )
    port map
    (   
        din     => wr_ptr_gray_rclk_d1,
        dout    => wr_ptr_bin_rclk
    );
                
    -- generate empty flag
    process(rd_ptr_bin,wr_ptr_bin_rclk)
    begin
        if (rd_ptr_bin=wr_ptr_bin_rclk) then
            fifo_empty  <= '1';
        else
            fifo_empty  <= '0';
        end if;
    end process;
    oEMPTY  <= fifo_empty;
    
    ---------------------------------------------------------------------
    -- memory
    ---------------------------------------------------------------------
    ram_wr_addr <= wr_ptr_bin;
    ram_rd_addr <= rd_ptr_bin;
    
    DRAM: entity work.DualRam
    generic map(
        RAM_TYPE    => "distributed",
        DEPTH_LOG2  => 3,
        WIDTH       => gFIFO_WIDTH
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
        
end RTL;

