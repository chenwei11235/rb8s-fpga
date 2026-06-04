--*******************************************************************************************************************
-- Description:
-- 
--      
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/11/02  ZK          Initial version
--  1.2     2017/12/06  ZK          Change ALMOST_FULL_OFFSET=2 as the flag
--  1.3     2018/02/05  ZK          Support Quad Link SQ mode
--  1.4     2018/03/27  ZK          Fix the calculation for interleave mode
--  1.5     2018/07/02  ZK          Correct the reset value of burst_cnt at buff_half_top point for interleave mode
--  1.6     2019/03/12  ZK          Modify address control mechanism for SQD mode (use one 4K proc channel same as 2SI)          
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity rd_addr_ctrl_vid is
port (
    -- Reset
    iRESET          : in    std_logic;                      -- this reset is necessary every time the buffer state is changed, including controls and video state
    -- Clock & Timing
    iVID_CLK        : in    std_logic;
    iVID_END        : in    std_logic;                      -- active high
    iPAGE_ST_AD     : in    std_logic_vector(27 downto 0);  --  page start address
    -- Info
    iVID_PAGE_SIZE  : in    std_logic_vector(23 downto 0);
    iVID_LINE_SIZE  : in    std_logic_vector(11 downto 0);
    iVID_LINE_NUM   : in    std_logic_vector(10 downto 0);
    iBUFF_I_MODE    : in    std_logic_vector(1 downto 0);
    iBUFF_QUAD_SQ   : in    std_logic;                      -- '1' quad link SQ format  
    iVID_STD_I      : in    std_logic;
    -- Video Buffer
    oVID_BUFF_RST   : out   std_logic;                      -- active high to reset buffer
    -- Command Request Buffer
    oREQ_BUFF_EMPTY : out   std_logic;
    iREQ_BUFF_REN   : in    std_logic;
    oREQ_BUFF_DOUT  : out   std_logic_vector(27 downto 0);
    -- Debugs
    oDEBUG          : out   std_logic_vector(31 downto 0)
);
end rd_addr_ctrl_vid;

architecture rtl of rd_addr_ctrl_vid is

    signal vid_end_d1       : std_logic;
    signal field1_end_addr  : std_logic_vector(22 downto 0);
    signal buff_half_top    : std_logic_vector(27 downto 0);
    signal line_size_t      : std_logic_vector(8 downto 0);
    signal rd_req           : std_logic;
    signal rd_addr          : std_logic_vector(27 downto 0);
    signal burst_cnt        : std_logic_vector(8 downto 0);
    signal fifo_alfull      : std_logic;
    signal fifo_empty       : std_logic;
    signal field_end        : std_logic;
    signal line_end         : std_logic;
    
    signal sq_addr_odd      : std_logic_vector(27 downto 0);
    signal sq_addr_even     : std_logic_vector(27 downto 0);
    signal sq_line_id       : std_logic;
--    attribute mark_debug    : string;
--    attribute mark_debug of buff_half_top   : signal is "true";
--    attribute mark_debug of line_size_t     : signal is "true";
--    attribute mark_debug of iVID_END        : signal is "true";
--    attribute mark_debug of vid_end_d1      : signal is "true";
--    attribute mark_debug of rd_req          : signal is "true";
--    attribute mark_debug of rd_addr         : signal is "true";
--    attribute mark_debug of burst_cnt       : signal is "true";
--    attribute mark_debug of fifo_alfull     : signal is "true";
--    attribute mark_debug of fifo_empty      : signal is "true";   
--    attribute mark_debug of field_end       : signal is "true";
--    attribute mark_debug of line_end        : signal is "true";  
                                 
begin

    -- reset the external buffer every frame
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            vid_end_d1  <= iVID_END;
        end if;
    end process;
    oVID_BUFF_RST   <= vid_end_d1;
    
    field1_end_addr <= iVID_LINE_SIZE*iVID_LINE_NUM - iVID_LINE_SIZE - "1000";
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_END='1') then      -- this flag is asserted at 2 lines later of V
                rd_req      <= '0';
                field_end   <= '0';
                line_end    <= '0';
            elsif (fifo_alfull='0') then
                rd_req  <= '1';
                if (vid_end_d1='1') then
                    buff_half_top   <= iPAGE_ST_AD + field1_end_addr;
                    line_size_t     <= iVID_LINE_SIZE(11 downto 3);  -- iVID_LINE_SIZE is counted in DDR data, which is 8x of ddr burst
                    rd_addr         <= iPAGE_ST_AD;
                    burst_cnt       <= (others=>'0');
                    burst_cnt(0)    <= '1';
                    -- for SQD
                    sq_addr_odd     <= iPAGE_ST_AD;
                    sq_addr_even    <= iPAGE_ST_AD + iVID_LINE_SIZE * conv_std_logic_vector(1080,11);
                    sq_line_id      <= '0';
                else
                    if (iBUFF_QUAD_SQ='1') then
                        if (burst_cnt=line_size_t) then -- end of line
                            sq_line_id  <= not sq_line_id;
                            burst_cnt   <= (others=>'0');
                            burst_cnt(0)<= '1';
                            if (sq_line_id='0') then    -- end of odd line, calculate the next odd line address, load the address for even line
                                sq_addr_odd <= sq_addr_odd + iVID_LINE_SIZE;
                                rd_addr     <= sq_addr_even;
                            else                        -- end of even line, calculate the next even line address, load the address for odd line
                                sq_addr_even<= sq_addr_even + iVID_LINE_SIZE;
                                rd_addr     <= sq_addr_odd;
                            end if;
                        else
                            burst_cnt   <= burst_cnt + '1';
                            rd_addr     <= rd_addr + "1000";
                        end if;
                    elsif (iVID_STD_I='1' and iBUFF_I_MODE="00") then  -- interleave mode
                        if (rd_addr=buff_half_top) then         -- end of field (also should be end of line)
                            rd_addr     <= iPAGE_ST_AD + iVID_LINE_SIZE;
                            burst_cnt   <= (others=>'0');
                            burst_cnt(0)<= '1';
                            field_end   <= '1';
                        elsif (burst_cnt=line_size_t) then      -- end of line
                            rd_addr     <= rd_addr + iVID_LINE_SIZE + "1000";
                            line_end    <= '1';
                            burst_cnt   <= (others=>'0');
                            burst_cnt(0)<= '1';
                        else
                            rd_addr     <= rd_addr + "1000";
                            burst_cnt   <= burst_cnt + '1';
                            field_end   <= '0';
                            line_end    <= '0';
                        end if;
                    else
                        rd_addr     <= rd_addr + "1000";
                    end if;
                end if;
            else
                rd_req  <= '0';
            end if;
        end if;
    end process;

    -- request buffer
    req_buffer:entity work.sync_fifo_top
    generic map(
        RAM_TYPE            => "distributed",
        FIFO_DEPTH_LOG2     => 2,           -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH          => 28,     
        ALMOST_FULL_OFFSET  => 2,           -- offset to full status
        ALMOST_EMPTY_OFFSET => 1            -- offset to empty status
    )
    port map(
        iRST            => iVID_END,        -- reset, active high
        iCLK            => iVID_CLK,
               
        iWR_EN          => rd_req,      
        iWR_DIN         => rd_addr,
 
        iRD_EN          => iREQ_BUFF_REN,
        oRD_DOUT        => oREQ_BUFF_DOUT,
            
        oFULL           => open,            -- when full flag is asserted, stop to write data into fifo
        oALMOST_FULL    => fifo_alfull,
        oEMPTY          => fifo_empty,      -- when empty flag is asserted, stop to read data from fifo
        oALMOST_EMPTY   => open
    );
    oREQ_BUFF_EMPTY <= fifo_empty;
    
    
end rtl;
