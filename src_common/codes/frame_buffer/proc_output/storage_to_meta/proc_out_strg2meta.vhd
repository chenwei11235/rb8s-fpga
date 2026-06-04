--*******************************************************************************************************************
-- Description:
--      Convert APP Data (128b) to Metadata Stream (8b)
--      two RAM36K are comsumed because of the 128b-width data
--      
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2019/XX/XX  XX          Initial version
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity proc_out_strg2meta is
port (
    -- Interface Between Read Engine
    oMETA_BUFF_READY    : out   std_logic;                          -- under iVID_CLK domain
    iMETA_BUFF_RST      : in    std_logic;                          -- buffer reset asserted every video frame (vid_end), under iVID_CLK domain
    iAPP_CLK            : in    std_logic;                          -- mig clock
    iAPP_META_DVALID    : in    std_logic;
    iAPP_META_DATA      : in    std_logic_vector(127 downto 0);
    iAPP_META_MCNT      : in    std_logic_vector(1 downto 0);
    -- Metadata Outputs
    iVID_CLK            : in    std_logic;                          -- metadata clock
    oMETA_VALID         : out   std_logic;                          -- '1' for active metadata out
    oMETA_DATA          : out   std_logic_vector(7 downto 0);       -- data
    oMETA_DCNT          : out   std_logic_vector(10 downto 0)       -- support max 2048 bytes, 0 for the first metadata
);
end proc_out_strg2meta;

architecture rtl of proc_out_strg2meta is
    
    signal meta_fifo_rst    : std_logic;
    signal meta_fifo_ren    : std_logic;
    signal meta_fifo_rdata  : std_logic_vector(127 downto 0);
    signal meta_fifo_alful  : std_logic;
    signal meta_fifo_empty  : std_logic;
    signal meta_fifo_alful_q: std_logic;
    
    type tRD_STATE is (IDLE,WAIT_DATA,LATCH_DATA,SHIFT_OUT);
    signal rd_state         : tRD_STATE;        
    signal shift_cnt        : std_logic_vector(3 downto 0);
    signal meta_data_128b   : std_logic_vector(127 downto 0);
    signal meta_valid       : std_logic;
    signal meta_data        : std_logic_vector(7 downto 0);
    signal meta_dcnt        : std_logic_vector(10 downto 0);
    
--    attribute mark_debug    : string;
--    attribute mark_debug of oMETA_BUFF_READY: signal is "true";
--    attribute mark_debug of meta_fifo_rst   : signal is "true";
--    attribute mark_debug of meta_fifo_ren   : signal is "true";
--    attribute mark_debug of meta_fifo_empty : signal is "true";
--    attribute mark_debug of rd_state        : signal is "true";
--    attribute mark_debug of shift_cnt       : signal is "true";
--    attribute mark_debug of meta_valid      : signal is "true";
--    attribute mark_debug of meta_data       : signal is "true";
--    attribute mark_debug of meta_dcnt       : signal is "true";
                                              
begin
    
    -- fifo rst: asserted every frame/field
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            meta_fifo_rst   <= iMETA_BUFF_RST;
        end if;
    end process;
    
    -- 2^8 * 128b = 4096 bytes
    app_meta_buffer:entity work.async_fifo_top
    generic map(
        RAM_TYPE            => "block",
        FIFO_DEPTH_LOG2     => 8,           -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH          => 128,     
        ALMOST_FULL_OFFSET  => 8,           -- offset to full status
        ALMOST_EMPTY_OFFSET => 4            -- offset to empty status
    )
    port map(
        iRST            => meta_fifo_rst,        -- reset, active high
        
        iWR_CLK         => iAPP_CLK,
        iWR_EN          => iAPP_META_DVALID,      
        iWR_DIN         => iAPP_META_DATA,
        
        iRD_CLK         => iVID_CLK,
        iRD_EN          => meta_fifo_ren,
        oRD_DOUT        => meta_fifo_rdata,
            
        oFULL           => open,
        oALMOST_FULL    => meta_fifo_alful,
        oEMPTY          => meta_fifo_empty,
        oALMOST_EMPTY   => open,
        oOVERFLOW       => open
    );
    -- latch under fifo wr clk, avoid glitch
    process(iAPP_CLK)
    begin
        if (iAPP_CLK'event and iAPP_CLK='1') then
            meta_fifo_alful_q   <= meta_fifo_alful;
        end if;
    end process;
    -- latch out under iVID_CLK used in proc_out_rd_engine module
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            oMETA_BUFF_READY    <= not meta_fifo_alful_q;
        end if;
    end process;
    
    -- bus convert out
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (meta_fifo_rst='1') then
                rd_state        <= IDLE;
                meta_fifo_ren   <= '0';
                shift_cnt       <= (others=>'0');
                meta_valid      <= '0';
                meta_dcnt       <= (others=>'1');   -- set to all ones so that the first out is zeor
            else
                case rd_state is
                when IDLE   => 
                                if (meta_fifo_empty='0') then
                                    rd_state        <= WAIT_DATA;
                                    meta_fifo_ren   <= '1';
                                    shift_cnt       <= (others=>'0');
                                end if;
                                meta_valid      <= '0';
                when WAIT_DATA  =>
                                rd_state        <= LATCH_DATA;
                                meta_fifo_ren   <= '0';
                when LATCH_DATA =>
                                meta_data_128b  <= meta_fifo_rdata;
                                rd_state        <= SHIFT_OUT;
                when SHIFT_OUT  =>
                                shift_cnt       <= shift_cnt + '1';
                                meta_data_128b  <= x"00" & meta_data_128b(127 downto 8);
                                meta_valid      <= '1';
                                meta_data       <= meta_data_128b(7 downto 0);
                                meta_dcnt       <= meta_dcnt + '1';
                                if (shift_cnt="1111") then  -- the last data out
                                    rd_state    <= IDLE;
                                end if;
                when others     =>
                end case;
            end if;
        end if;
    end process;
    
    -- latch out
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            oMETA_VALID <= meta_valid;
            oMETA_DATA  <= meta_data;
            oMETA_DCNT  <= meta_dcnt;
        end if;
    end process;
                             
end rtl;
