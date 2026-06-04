--*******************************************************************************************************************
-- Description:
--      metadata读请求控制，每帧/场读burst的个数由gRD_BURST_NUM设置
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2019/11/12  ligx        Initial version           
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity rd_addr_ctrl_meta is
generic(
    gRD_BURST_NUM   : integer:=5    -- specify the number of burst (512b) to read out, range from 1 to 32 (up-to 2048 bytes)
    );
port (
    -- Reset
    iRESET          : in    std_logic;                      -- this reset is necessary every time the buffer state is changed, including controls and video state
    -- Clock & Timing
    iVID_CLK        : in    std_logic;                      -- video clock
    iVID_END        : in    std_logic;                      -- video end flag, active high
    iPAGE_ST_AD     : in    std_logic_vector(27 downto 0); -- page start address
    -- Metadata Buffer
    oMETA_BUFF_RST  : out   std_logic;                      -- active high to reset buffer
    -- Command Request Buffer
    oREQ_BUFF_EMPTY : out   std_logic;                      -- buffer status
    iREQ_BUFF_REN   : in    std_logic;                      -- buffer read enable
    oREQ_BUFF_DOUT  : out   std_logic_vector(27 downto 0)  -- buffer data out (app read address)  
);
end rd_addr_ctrl_meta;

architecture rtl of rd_addr_ctrl_meta is
      
    signal meta_buff_rst    : std_logic;
    signal rd_cnt           : integer range 0 to gRD_BURST_NUM;
    signal rd_addr          : std_logic_vector(27 downto 0);
    signal fifo_empty       : std_logic;
    signal fifo_dout        : std_logic_vector(27 downto 0);
    type tRD_STATE is (IDLE,WAIT_READ,REQ_NEXT);
    signal ctrl_state       : tRD_STATE;
    
--    attribute mark_debug    : string;
--    attribute mark_debug of iVID_END        : signal is "true";
--    attribute mark_debug of rd_cnt          : signal is "true";
--    attribute mark_debug of ctrl_state      : signal is "true";
--    attribute mark_debug of iREQ_BUFF_REN   : signal is "true";
--    attribute mark_debug of oREQ_BUFF_EMPTY : signal is "true";
--    attribute mark_debug of oREQ_BUFF_DOUT  : signal is "true";
        
begin
    
    -- reset the external buffer every frame/field
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iRESET='1' or iVID_END='1') then
                meta_buff_rst   <= '1';
            else
                meta_buff_rst   <= '0';
            end if;
        end if;
    end process;
    oMETA_BUFF_RST  <= meta_buff_rst;
    
    -- read request control
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iRESET='1') then    -- not request
                fifo_empty  <= '1';
                ctrl_state  <= IDLE;
            else
                case ctrl_state is
                when IDLE       =>
                                    if (iVID_END='1') then
                                        rd_cnt      <= 1;
                                        rd_addr     <= iPAGE_ST_AD;
                                        fifo_empty  <= '0';     -- request
                                        ctrl_state  <= WAIT_READ;
                                    end if;
                when WAIT_READ  => 
                                    if (iREQ_BUFF_REN='1') then -- in proc_out_rd_engine, the ren will be asserted every 3 clocks
                                        fifo_empty  <= '1';     -- clear
                                        fifo_dout   <= rd_addr;
                                        if (rd_cnt=gRD_BURST_NUM) then
                                            ctrl_state  <= IDLE;
                                        else
                                            ctrl_state  <= REQ_NEXT;
                                        end if;
                                    end if;
                when REQ_NEXT   =>
                                    rd_cnt      <= rd_cnt + 1;
                                    rd_addr     <= rd_addr + "1000";
                                    fifo_empty  <= '0';
                                    ctrl_state  <= WAIT_READ;
                when others     =>
                end case;
            end if;              
        end if;
    end process;
    oREQ_BUFF_EMPTY <= fifo_empty;
    oREQ_BUFF_DOUT  <= fifo_dout;
        
end rtl;
