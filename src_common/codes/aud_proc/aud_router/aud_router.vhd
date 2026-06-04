
--*******************************************************************************************************************
-- Description:
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/02/27  ligx          Initial version                      
--*******************************************************************************************************************

library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.std_logic_arith.all;
use IEEE.std_logic_unsigned.all;

library work;
use work.array_data_pkg.all;

entity aud_router is 
generic(
    gAUD_CH_LOG2    : integer:=4;   -- 2^gAUD_CH_LOG2 channels
    gPAGE_SIZE      : integer:=3    -- 2^gPAGE_SIZE pages
    );
port (
    iAUD_CLK            : in    std_logic;
    -- Audio Input
    iAUD_VALID          : in    std_logic;                                           -- one iAUD_CLK high
    iAUD_CHAN           : in    std_logic_vector(gAUD_CH_LOG2-1 downto 0);          
    iAUD_DATA           : in    std_logic_vector(27 downto 0);                        
    
    iAUD_OUT_CHAN_SEL   : in    std_logic_vector(gAUD_CH_LOG2-1 downto 0);          --align with iAUD_VALID;output channel selection
    
    -- Audio Outputs
    oAUD_VALID          : out   std_logic;                                          -- one iAUD_CLK high
    oAUD_CHAN           : out   std_logic_vector(gAUD_CH_LOG2-1 downto 0);         -- oAUD_CHAN(oAUD_CHAN'high) is L/R flag
    oAUD_DATA           : out   std_logic_vector(27 downto 0)                      --cuvz & aud_data
);
end aud_router;

architecture rtl of aud_router is
    signal  aud_src_sel     : std_logic_vector(1 downto 0);
    signal  aud_valid_out   : std_logic;                      
    signal  aud_chan_out    : std_logic_vector(gAUD_CH_LOG2-1 downto 0);   
    signal  aud_data_out    : std_logic_vector(27 downto 0);
    signal  aud_pres_out    : std_logic_vector(15 downto 0);
    
    signal  aud_chan_sel_d1 : std_logic_vector(gAUD_CH_LOG2-1 downto 0);
    
    signal lrclk_in             : std_logic;
    signal lrclk_in_d           : std_logic;

    signal wr_page_cnt_inc      : std_logic;
    signal wr_page_cnt0         : std_logic;
    signal rd_page_cnt0         : std_logic;
    signal rd_page_cnt0_d1      : std_logic;
    signal rd_page_cnt0_d2      : std_logic;
    signal page_cnt_overlap     : std_logic;
    signal page_cnt_overlap_d   : std_logic;
    signal page_cnt_overlap_up  : std_logic;
    signal wr_page_cnt          : std_logic_vector((gPAGE_SIZE-1) downto 0);
    signal rd_page_cnt          : std_logic_vector((gPAGE_SIZE-1) downto 0);
        
    signal valid_in             : std_logic;
    signal chan_in              : std_logic_vector(gAUD_CH_LOG2-1 downto 0);   
    signal chan_in_d1           : std_logic_vector(gAUD_CH_LOG2-1 downto 0); 
    signal chan_in_d2            : std_logic_vector(gAUD_CH_LOG2-1 downto 0);        
    signal data_in              : std_logic_vector(27 downto 0);
    
    signal mem_wr_en    : std_logic;
    signal mem_wr_addr  : std_logic_vector((gPAGE_SIZE+gAUD_CH_LOG2-1) downto 0);
    signal mem_wr_data  : std_logic_vector(27 downto 0);
    signal mem_rd_en    : std_logic;
    signal mem_rd_en_d  : std_logic;
    signal mem_rd_addr  : std_logic_vector((gPAGE_SIZE+gAUD_CH_LOG2-1) downto 0);
    signal mem_rd_data  : std_logic_vector(27 downto 0);
    
--    attribute mark_debug    : string;
--    attribute mark_debug of mem_wr_addr     : signal is "true";
--    attribute mark_debug of mem_wr_en       : signal is "true";
--    attribute mark_debug of mem_rd_addr     : signal is "true";
--    attribute mark_debug of mem_rd_en       : signal is "true";
    
begin    
    -----------------------------------------------
    --write buff
    -----------------------------------------------
    -- we use the "page" to avoid audio phase shift
    lrclk_in        <= iAUD_CHAN(iAUD_CHAN'high);
    wr_page_cnt_inc <= lrclk_in_d and (not lrclk_in);
    wr_page_cnt0    <= '1' when wr_page_cnt=0 else '0';
    process(iAUD_CLK)
    begin
        if (iAUD_CLK'event and iAUD_CLK='1') then
            lrclk_in_d          <= lrclk_in;
            rd_page_cnt0_d1     <= rd_page_cnt0;
            rd_page_cnt0_d2     <= rd_page_cnt0_d1;
            page_cnt_overlap    <= wr_page_cnt0 and rd_page_cnt0_d2;    -- assert when both cnts are 0
            page_cnt_overlap_d  <= page_cnt_overlap;
            page_cnt_overlap_up <= page_cnt_overlap and (not page_cnt_overlap_d);
            if (page_cnt_overlap_up='1') then
                wr_page_cnt(wr_page_cnt'high)               <= '1';
                wr_page_cnt(wr_page_cnt'high-1 downto 0)    <= (others=>'0');
            elsif (wr_page_cnt_inc='1') then
                wr_page_cnt <= wr_page_cnt + '1';
            end if;
        end if;
    end process;
    
    -- input data latch (also to match timing)
    process(iAUD_CLK)
    begin
        if (iAUD_CLK'event and iAUD_CLK='1') then
            valid_in    <= iAUD_VALID;
            chan_in     <= iAUD_CHAN;
            data_in     <= iAUD_DATA;
            
            chan_in_d1  <= chan_in;
            chan_in_d2  <= chan_in_d1;
        end if;
    end process;
    mem_wr_en   <= valid_in;    
    mem_wr_addr <= wr_page_cnt & chan_in;
    mem_wr_data <= data_in;
    
    -----------------------------------------------
    --read buff
    -----------------------------------------------
    process(iAUD_CLK)
    begin
        if (iAUD_CLK'event and iAUD_CLK='1') then
            if(iAUD_VALID = '1' and iAUD_CHAN = "0000000") then
                rd_page_cnt <= rd_page_cnt + '1';
            end if;
        end if;
    end process;
    
    process(iAUD_CLK)
    begin
        if (iAUD_CLK'event and iAUD_CLK='1') then
            aud_chan_sel_d1 <= iAUD_OUT_CHAN_SEL;
        end if;
    end process;
    
    process(iAUD_CLK)
    begin
        if (iAUD_CLK'event and iAUD_CLK='1') then        
            mem_rd_en       <= valid_in;
            mem_rd_addr     <= rd_page_cnt & aud_chan_sel_d1;            
            mem_rd_en_d     <= mem_rd_en;
            
            if (mem_rd_en_d='1') then
                oAUD_VALID  <= '1';
                oAUD_CHAN   <= chan_in_d2;
                oAUD_DATA   <= mem_rd_data(27 downto 0);
            else
                oAUD_VALID  <= '0';
            end if;
        end if;
    end process;     
    
    -----------------------------------------------
    --      memory
    -----------------------------------------------
    aud_memeory:entity work.DualRam 
    generic map(
        RAM_TYPE    => "block",
        DEPTH_LOG2  => (gPAGE_SIZE+gAUD_CH_LOG2),   --
        WIDTH       => 28
        )
    port map(
        iWR_CLK     => iAUD_CLK,
        iWR_EN      => mem_wr_en,
        iWR_ADDR    => mem_wr_addr,
        iWR_DATA    => mem_wr_data,
        
        iRD_CLK     => iAUD_CLK,
        iRD_EN      => mem_rd_en,
        iRD_ADDR    => mem_rd_addr,
        oRD_DATA    => mem_rd_data            
    ); 
    
end rtl;

