--*******************************************************************************************************************
-- Description:
-- 
--      
-- Limitation:
--      Audio Buffer必须在复位之后，积攒一定量的数据后（比如8-16）才可以开始读，这是为音频样点个数不均匀的场景提供
--          一个安全范围。比如在aud_clk时钟域下每帧需要读取1920个数据，但是当前帧存中只有1918个数据。由于起初缓存了
--          8个数据才开始，因此可以弥补这两个音频数据的缺失，以使得在下一帧可以将缺口补上。当然，这样做会对音频数据
--          引入额外的延时，但此延时很小应属于可接受范围。
--      并且Audio Buffer需要有一定的深度（比如32）以保证可在下一个iVID_END来之前就将当前页的音频数据全部读出，即一帧
--          音频数据的读出时间一定会短于iVID_END的周期的。这是为了给aud_clk时钟域下每帧需要读取的数据少于前帧存中数据
--          个数时提供一个安全范围。
--      另外，在外面的优先级请求上，iVID_END之后应优先相应音频的请求（此时视频和辅助数据均不需要立刻输出）。
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/11/02  ZK          Initial version
--  1.2     2017/12/06  ZK          Change ALMOST_FULL_OFFSET=2 as the flag
--  1.3     2018/03/01  ZK          Clear rd_header appropriately
--                                  Clear aud_buff_rst until iVID_END
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity rd_addr_ctrl_aud is
port (
    -- Reset
    iRESET          : in    std_logic;                      -- this reset is necessary every time the buffer state is changed, including controls and video state
    -- Clock & Timing
    iVID_CLK        : in    std_logic;
    iVID_END        : in    std_logic;                      -- active high
    iPAGE_ST_AD     : in    std_logic_vector(27 downto 0); -- page start address
    -- Info
    iAUD_SMPL_NUM   : in    std_logic_vector(11 downto 0);  -- normal audio sample numbers per page, for value checking
    -- Audio Packet Header (in APP Clk)
    iPKT_HEADER_VAL : in    std_logic;                      -- rising edge to indicate the header
    iPKT_HEADER     : in    std_logic_vector(511 downto 0);-- audio packet header
    -- Audio Buffer
    oAUD_BUFF_RST   : out   std_logic;                      -- active high to reset audio buffer
    -- Command Request Buffer
    oREQ_BUFF_EMPTY : out   std_logic;
    iREQ_BUFF_REN   : in    std_logic;
    oREQ_BUFF_DOUT  : out   std_logic_vector(28 downto 0);
    -- Debugs
    oDEBUG          : out   std_logic_vector(7 downto 0)
);
end rd_addr_ctrl_aud;

architecture rtl of rd_addr_ctrl_aud is

    signal aud_smpl_num_min : std_logic_vector(11 downto 0);
    signal aud_smpl_num_max : std_logic_vector(11 downto 0);

    signal pkt_header_val_d1: std_logic;
    signal pkt_header_val_d2: std_logic;
    signal pkt_header_val_d3: std_logic;
    signal pkt_header_val_d4: std_logic;
    signal pkt_header_up    : std_logic;
    signal pkt_header_up_d1 : std_logic;
    
    type tRD_STATE is (IDLE,SEND_PKT_HEADER_AD,SEND_REQUEST);
    signal rd_state         : tRD_STATE;
    signal rd_header        : std_logic;
    signal rd_req           : std_logic;
    signal rd_addr          : std_logic_vector(27 downto 0);
    signal aud_smpl_total_i : std_logic_vector(11 downto 0);
    signal aud_smpl_total   : std_logic_vector(11 downto 0);
    signal aud_smpl_cnt     : std_logic_vector(11 downto 0);
    signal aud_smpl_num_err : std_logic;
    signal rd_state_err     : std_logic;
    signal rd_state_err_q   : std_logic;
    signal aud_buff_rst     : std_logic;
    
    signal fifo_alfull      : std_logic;
    signal fifo_empty       : std_logic;
    
--    attribute mark_debug    : string;
--    attribute mark_debug of iVID_END        : signal is "true";
--    attribute mark_debug of pkt_header_up   : signal is "true";
--    attribute mark_debug of aud_smpl_total_i: signal is "true";
--    attribute mark_debug of rd_header       : signal is "true";
--    attribute mark_debug of rd_state        : signal is "true";
--    attribute mark_debug of rd_req          : signal is "true";
--    attribute mark_debug of aud_smpl_cnt    : signal is "true";
--    attribute mark_debug of rd_state_err    : signal is "true";
--    attribute mark_debug of fifo_alfull     : signal is "true";
--    attribute mark_debug of fifo_empty      : signal is "true";
            
begin
    
    aud_smpl_num_min    <= iAUD_SMPL_NUM - "10000";
    aud_smpl_num_max    <= iAUD_SMPL_NUM + "10000";

    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            pkt_header_val_d1   <= iPKT_HEADER_VAL;
            pkt_header_val_d2   <= pkt_header_val_d1;
            pkt_header_val_d3   <= pkt_header_val_d2;
            pkt_header_val_d4   <= pkt_header_val_d3;
            pkt_header_up       <= pkt_header_val_d3 and (not pkt_header_val_d4);
            pkt_header_up_d1    <= pkt_header_up;
            if (pkt_header_up='1') then
                aud_smpl_total_i<= iPKT_HEADER(11 downto 0);
            end if;
            if (iRESET='1') then
                aud_smpl_total  <= iAUD_SMPL_NUM;
                aud_smpl_num_err<= '0';
            elsif (pkt_header_up_d1='1') then
                if (aud_smpl_total_i<=aud_smpl_num_max and aud_smpl_total_i>=aud_smpl_num_min) then
                    aud_smpl_total  <= aud_smpl_total_i;
                else
                    aud_smpl_total  <= iAUD_SMPL_NUM;
                    aud_smpl_num_err<= '1';
                end if;
            end if;
        end if;
    end process;
            
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iRESET='1') then
                rd_state    <= IDLE;
                rd_header   <= '0';
                rd_req      <= '0';
                aud_smpl_cnt<= (others=>'0');
            else
                case rd_state is
                when IDLE               => if (iVID_END='1') then
                                                rd_state    <= SEND_PKT_HEADER_AD;
                                            end if;
                                            rd_header   <= '0';
                                            rd_req      <= '0';
                when SEND_PKT_HEADER_AD => if (fifo_alfull='0') then
                                                rd_header   <= '1';
                                                rd_req      <= '1';
                                                rd_addr     <= iPAGE_ST_AD;
                                                rd_state    <= SEND_REQUEST;
                                                aud_smpl_cnt<= (others=>'0');
                                            end if;
                when SEND_REQUEST       =>  if (fifo_alfull='0') then
                                                rd_header   <= '0';
                                                rd_req      <= '1';
                                                rd_addr     <= rd_addr + "1000";
                                                aud_smpl_cnt<= aud_smpl_cnt + '1';
                                                if (aud_smpl_cnt=(aud_smpl_total-'1')) then
                                                    rd_state<= IDLE;
                                                end if;
                                            else
                                                rd_req  <= '0';
                                            end if;
                when others             =>
                end case;
            end if;
        end if;
    end process;
        
    -- state error
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iRESET='1' or rd_state=IDLE) then
                rd_state_err    <= '0';
            elsif (iVID_END='1' and rd_state/=IDLE) then
                rd_state_err    <= '1';
            end if;
            
            if (iRESET='1') then
                rd_state_err_q  <= '0';
            elsif (rd_state_err='1') then
                rd_state_err_q  <= '1';
            end if;
        end if;
    end process;
    oDEBUG(0)   <= rd_state_err_q;
    oDEBUG(1)   <= aud_smpl_num_err;
    
    -- audio buffer reset
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iRESET='1' or rd_state_err='1') then
                aud_buff_rst    <= '1';
            elsif (iVID_END='1') then
                aud_buff_rst    <= '0';
            end if;
        end if;
    end process;
    oAUD_BUFF_RST   <= aud_buff_rst;
    
    -- request buffer
    req_buffer:entity work.sync_fifo_top
    generic map(
        RAM_TYPE            => "distributed",
        FIFO_DEPTH_LOG2     => 2,           -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH          => (28+1),     
        ALMOST_FULL_OFFSET  => 2,           -- offset to full status
        ALMOST_EMPTY_OFFSET => 1            -- offset to empty status
    )
    port map(
        iRST            => iRESET,          -- reset, active high
        iCLK            => iVID_CLK,
               
        iWR_EN          => rd_req,      
        iWR_DIN         => (rd_header & rd_addr),
 
        iRD_EN          => iREQ_BUFF_REN,
        oRD_DOUT        => oREQ_BUFF_DOUT,
            
        oFULL           => open,            -- when full flag is asserted, stop to write data into fifo
        oALMOST_FULL    => fifo_alfull,
        oEMPTY          => fifo_empty,      -- when empty flag is asserted, stop to read data from fifo
        oALMOST_EMPTY   => open
    );
    oREQ_BUFF_EMPTY <= fifo_empty;
    
end rtl;
