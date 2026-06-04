
--*******************************************************************************************************************
--  Description:
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2019/08/29  ligx        First draft

--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity eth_rd_ctrl is
    Port (    
    iRESET              : in    std_logic;
    iVID_CLK            : in    std_logic;                      --clk150m
    
    -- buffer read timing
    iBUFF_WEN           : in    std_logic;                      --video timing 20bit convert to 64bit timing 
    iSTART_PKT          : in    std_logic;
    -- buffer parameter    
    iBUFF_PAGE_NUM      : in    std_logic_vector(5 downto 0);   -- current read DDR buffer pgae
    iBUFF_PAGE_SIZE     : in    std_logic_vector(21 downto 0);    
    iBURST_NUM_PER_PKT  : in    std_logic_vector(7 downto 0);
    
    oFIFO_WEN           : out   std_logic;
    -- Command Request Buffer
    iAPP_CLK            : in    std_logic;
    oAPP_RD_REQ         : out   std_logic;
    iAPP_RD_ACK         : in    std_logic;
    oAPP_RD_ADDR        : out   std_logic_vector(27 downto 0)
);
end eth_rd_ctrl;

architecture Behavioral of eth_rd_ctrl is
    
    signal start_pkt_d1             : std_logic;
    signal start_pkt_up             : std_logic;
    signal start_pkt_mask           : std_logic;
    
    signal buff_page_num            : std_logic_vector(5 downto 0);
    signal cur_page_start_addr      : std_logic_vector(27 downto 0);
    signal page_offset_addr         : std_logic_vector(23 downto 0);
    signal buff_wr_addr             : std_logic_vector(27 downto 0);
    signal buff_wen_cnt             : std_logic_vector(1 downto 0);
    signal buff_wen                 : std_logic;
    signal ddr_wr_burst_en          : std_logic;
    signal fifo_rst                 : std_logic;
    signal fifo_wen                 : std_logic;
    signal fifo_wen_i               : std_logic;
    signal fifo_wen_ii              : std_logic;
    signal fifo_wdata               : std_logic_vector(27 downto 0);
    signal fifo_ren                 : std_logic;
    signal fifo_rdata               : std_logic_vector(27 downto 0);
    signal fifo_full                : std_logic;
    signal fifo_alfull              : std_logic;
    signal fifo_alfull_d1           : std_logic;
    signal fifo_empty               : std_logic;
    signal fifo_alempty             : std_logic;
    
    signal fifo_rd_cnt              : std_logic_vector(7 downto 0); 
    
    signal app_rd_req               : std_logic;
    signal fifo_alfull_rclk         : std_logic;
    
    attribute mark_debug        : string;
--    attribute mark_debug of iSTART_PKT              : signal is "true";
--    attribute mark_debug of fifo_rst                : signal is "true";
--    attribute mark_debug of fifo_wen                : signal is "true";
--    attribute mark_debug of fifo_wen_i              : signal is "true";
--    attribute mark_debug of fifo_alfull             : signal is "true";
--    attribute mark_debug of fifo_full               : signal is "true";
--    attribute mark_debug of fifo_wdata              : signal is "true";
    
--    attribute mark_debug of start_pkt_up            : signal is "true";  
--    attribute mark_debug of buff_page_num           : signal is "true";   
    
--    attribute mark_debug of page_offset_addr        : signal is "true";
    
--    attribute mark_debug of fifo_alfull_rclk        : signal is "true";
--    attribute mark_debug of last_pkt_dn             : signal is "true";
    
    
--    attribute mark_debug of fifo_ren                : signal is "true";
--    attribute mark_debug of fifo_rd_cnt             : signal is "true";
--    attribute mark_debug of fifo_alempty            : signal is "true";
--    attribute mark_debug of fifo_empty              : signal is "true";
--    attribute mark_debug of app_rd_req              : signal is "true";
    
begin     
    
    start_pkt_up <= iSTART_PKT and (not start_pkt_d1);
    process(iVID_CLK)
    begin
        if(iVID_CLK'event and iVID_CLK='1') then            
            start_pkt_d1 <= iSTART_PKT; 
            if(iRESET='1') then
                start_pkt_mask  <= '0';
            elsif(start_pkt_up = '1') then
                start_pkt_mask      <= '1';                
            end if;  
        end if;
    end process;       
    
    process(iVID_CLK)
    begin
        if(iVID_CLK'event and iVID_CLK='1') then            
            if(iRESET='1') then
                buff_page_num  <= (others=>'0');
            elsif(start_pkt_up = '1') then                
                buff_page_num       <= iBUFF_PAGE_NUM;
                cur_page_start_addr <= buff_page_num*iBUFF_PAGE_SIZE;  
            end if;      
        end if;
    end process;
    
    -- DDR32 data width 32bit,one burst 256bit    
    process(iVID_CLK)
    begin
        if(iVID_CLK'event and iVID_CLK='1') then
            buff_wen    <= iBUFF_WEN;
            fifo_wen_i  <= buff_wen and start_pkt_mask;          
            if(iRESET='1' or start_pkt_up = '1') then
                page_offset_addr    <= (others=>'0');                   
            elsif(fifo_wen_i = '1') and (fifo_full = '0') then             
                page_offset_addr    <= page_offset_addr + "1000";  --                                      
            end if;            
            fifo_wen_ii     <= fifo_wen_i;
            fifo_wen        <= fifo_wen_ii;
            buff_wr_addr    <= cur_page_start_addr + page_offset_addr;
            fifo_wdata      <= buff_wr_addr;                       
        end if;
    end process;
    --fifo_wen    <= fifo_wen_ii and (not fifo_full);         
    fifo_rst    <= iRESET or (not start_pkt_mask);
    fifo_ren    <= iAPP_RD_ACK;   
    oFIFO_WEN   <= fifo_wen; 
    
    ddr_rd_addr_fifo_inst: entity work.async_fifo_firstfall
    generic map(
        gRAM_TYPE               => "block",
        gFIFO_DEPTH_LOG2        => 8,       -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        gFIFO_WIDTH             => 28,      
--        gALMOST_FULL_OFFSET     => (2**5-12),-- offset to full status
        gALMOST_FULL_OFFSET     => (2**8-43),       -- offset to full status 64-4-17=43
        gALMOST_EMPTY_OFFSET    => 6        -- offset to empty status
    )
    port map(
        iRST            => fifo_rst,    -- reset, active high, must be asserted once after power up
        
        iWR_CLK         => iVID_CLK,         
        iWR_EN          => fifo_wen,          
        iWR_DIN         => fifo_wdata,
    
        iRD_CLK         => iAPP_CLK,   
        iRD_EN          => fifo_ren,    
        oRD_DOUT        => fifo_rdata,
        
        oFULL           => fifo_full,              -- when full flag is asserted, stop to write data into fifo
        oALMOST_FULL    => fifo_alfull,
        oEMPTY          => fifo_empty,              -- when empty flag is asserted, stop to read data from fifo
        oALMOST_EMPTY   => fifo_alempty
    );
    
    -- Read Request    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            fifo_alfull_d1  <= fifo_alfull;
        end if;
    end process;
    
    
    process(iAPP_CLK)
    begin
        if (iAPP_CLK'event and iAPP_CLK='1') then
            fifo_alfull_rclk    <= fifo_alfull_d1;
            if(iRESET = '1') or (fifo_rd_cnt = iBURST_NUM_PER_PKT) then--one eth packet£¨1376 byte£© = 172burst / 8 = 43 
                fifo_rd_cnt <= (others=>'0');            
            elsif(fifo_ren = '1') then                
                fifo_rd_cnt <= fifo_rd_cnt + '1';            
            end if;           
            
            if (iRESET = '1') or (fifo_alempty='1') or (fifo_rd_cnt = iBURST_NUM_PER_PKT) then
                app_rd_req  <= '0';
            elsif (fifo_alfull_rclk='1') then
                app_rd_req  <= '1';
            end if;
        end if;
    end process;   
    
    oAPP_RD_REQ     <= app_rd_req;
    oAPP_RD_ADDR    <= fifo_rdata(27 downto 0);
end Behavioral;
