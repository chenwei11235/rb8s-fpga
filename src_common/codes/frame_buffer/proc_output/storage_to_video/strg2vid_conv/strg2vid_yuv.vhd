--*******************************************************************************************************************
-- Description:
-- 
--      Convert storage data (128b-based) to video bus (20b-based), support yuv8b and yuv10b
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/01/17  ZK          Initial version           
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity strg2vid_yuv is
port (
    -- Reset
    iBUFF_RST       : in    std_logic;                          -- reset signal asserted every frame/field
    -- Clock
    iVID_CLK        : in    std_logic;
    -- Bit Depth
    iSTRG_DEPTH     : in    std_logic_vector(1 downto 0);       -- "00": 8b; "01":10b
    -- Video Info
    iVID_STD        : in    std_logic_vector(8 downto 0);
    iVID_LINE_SIZE  : in    std_logic_vector(11 downto 0);      -- video line size counted in ddr data width (64b=8 bytes)
    -- Interface between the bridge buffer
    iBRDG_FIFO_EMPTY: in    std_logic;
    oBRDG_FIFO_REN  : out   std_logic;
    iBRDG_FIFO_RDATA: in    std_logic_vector(129 downto 0);
    -- Interface between the video buffer
    iVID_FIFO_ALFULL: in    std_logic;                          -- threshold must be bigger than 32
    oVID_FIFO_WEN   : out   std_logic;
    oVID_FIFO_WDATA : out   std_logic_vector(19 downto 0);      -- Y + Cb/Cr
    -- Debug
    oDEBUG_OUT      : out   std_logic_vector(31 downto 0)
);
end strg2vid_yuv;

architecture rtl of strg2vid_yuv is

    signal vid_std_sd       : std_logic;
    signal vid_std_720p     : std_logic;
    signal burst_per_line   : std_logic_vector(10 downto 0);
    signal burst_cnt        : std_logic_vector(10 downto 0);
    signal brdg_read_assert : std_logic;
    signal brdg_fifo_ren    : std_logic;
    signal brg_fifo_ren_d1  : std_logic;
    signal brg_fifo_ren_d2  : std_logic;
    signal buff_data_128b   : std_logic_vector(127 downto 0);
    signal buff_data_mcnt   : std_logic_vector(1 downto 0);
    signal buff_data_20b    : std_logic_vector(19 downto 0);
    
    type tCONV_STATE is (IDLE,WAIT_FIFO_DATA1,WAIT_FIFO_DATA2,LATCH_DATA,CONV_VID_DATA);
    signal conv_state       : tCONV_STATE;
    signal pixel_cnt        : std_logic_vector(2 downto 0);
    signal pixel_cnt_top    : std_logic_vector(2 downto 0);
    signal fifo_ren_point   : std_logic_vector(2 downto 0);
    signal burst_data_mask  : std_logic;
    signal vid_fifo_wen     : std_logic;
    signal vid_fifo_wdata   : std_logic_vector(19 downto 0);
                   
--    attribute mark_debug    : string;
--    attribute mark_debug of burst_per_line      : signal is "true";
--    attribute mark_debug of burst_cnt           : signal is "true";
--    attribute mark_debug of brdg_read_assert    : signal is "true";
--    attribute mark_debug of brdg_fifo_ren       : signal is "true";
--    attribute mark_debug of brg_fifo_ren_d2     : signal is "true";
--    attribute mark_debug of buff_data_128b      : signal is "true";
--    attribute mark_debug of buff_data_20b       : signal is "true";
--    attribute mark_debug of buff_data_mcnt      : signal is "true";
--    attribute mark_debug of conv_state          : signal is "true";
--    attribute mark_debug of pixel_cnt           : signal is "true";
--    attribute mark_debug of burst_data_mask     : signal is "true";
--    attribute mark_debug of vid_fifo_wen        : signal is "true";
--    attribute mark_debug of vid_fifo_wdata      : signal is "true";
    
begin
    
    vid_std_sd      <= iVID_STD(5);
    vid_std_720p    <= iVID_STD(6);
    
    -- sub-burst counter cycle, the sub-burst is defined as 1/4 DDR burst (128b)
    -- note: iVID_LINE_SIZE is counted in ddr data width (64b=8 bytes), each read operation is 1/4 DDR burst (128b)
    burst_per_line  <= iVID_LINE_SIZE(11 downto 1) - '1';    
    pixel_cnt_top   <= "111" when iSTRG_DEPTH="00" else -- 8b depth
                       "101" when iSTRG_DEPTH="01" else -- 10b depth
                       "000";
    fifo_ren_point  <= pixel_cnt_top - "011";

    -- bridge fifo read enable and flag
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iBUFF_RST='1') then
                brdg_fifo_ren   <= '0';
                brdg_read_assert<= '0';
            elsif (conv_state=IDLE and iBRDG_FIFO_EMPTY='0' and iVID_FIFO_ALFULL='0') then
                brdg_fifo_ren   <= '1';
            elsif (pixel_cnt=fifo_ren_point) then
                if (iBRDG_FIFO_EMPTY='0' and iVID_FIFO_ALFULL='0') then
                    brdg_fifo_ren   <= '1';
                    brdg_read_assert<= '1';
                else
                    brdg_fifo_ren   <= '0';
                    brdg_read_assert<= '0';
                end if;
            else
                brdg_fifo_ren   <= '0';
            end if;
        end if;
    end process;
    oBRDG_FIFO_REN  <= brdg_fifo_ren;
        
    -- wait two clocks for latching data
    -- 1 clock for signal multiplexing outside; 1 clock for fifo read out
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            brg_fifo_ren_d1 <= brdg_fifo_ren;
            brg_fifo_ren_d2 <= brg_fifo_ren_d1;
            if (brg_fifo_ren_d2='1') then
                buff_data_128b  <= iBRDG_FIFO_RDATA(127 downto 0);
                buff_data_mcnt  <= iBRDG_FIFO_RDATA(129 downto 128);
            elsif (iSTRG_DEPTH="00") then   -- only shift buff_data_128b for 8b depth
                buff_data_128b  <= x"0000" & buff_data_128b(127 downto 16);
            end if;
            
            if (brg_fifo_ren_d2='1') then
                buff_data_20b   <= iBRDG_FIFO_RDATA(19 downto 0);
            else
                case pixel_cnt is
                when "000"  =>  buff_data_20b   <= buff_data_128b(41 downto 32) & buff_data_128b(29 downto 20);
                when "001"  =>  buff_data_20b   <= buff_data_128b(61 downto 42);
                when "010"  =>  buff_data_20b   <= buff_data_128b(83 downto 64);
                when "011"  =>  buff_data_20b   <= buff_data_128b(105 downto 96) & buff_data_128b(93 downto 84);
                when "100"  =>  buff_data_20b   <= buff_data_128b(125 downto 106);
                when others  =>  buff_data_20b   <= (others=>'0');
                end case;
            end if;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iBUFF_RST='1') then
                burst_cnt       <= (others=>'0');
                pixel_cnt       <= (others=>'0');
                conv_state      <= IDLE;
            else
                case conv_state is
                when IDLE           =>  
                                if (iBRDG_FIFO_EMPTY='0' and iVID_FIFO_ALFULL='0') then
                                    conv_state  <= WAIT_FIFO_DATA1;
                                end if;
                when WAIT_FIFO_DATA1=>  -- null state for signal multiplexing outside
                                conv_state      <= WAIT_FIFO_DATA2;
                when WAIT_FIFO_DATA2=>  -- null state for waiting fifo read out data
                                conv_state      <= LATCH_DATA;
                when LATCH_DATA     =>  -- null state for latching data by brg_fifo_ren_d2
                                conv_state      <= CONV_VID_DATA;
                when CONV_VID_DATA  =>
                                if (pixel_cnt=pixel_cnt_top) then
                                    pixel_cnt   <= (others=>'0');
                                    if (burst_cnt=burst_per_line) then
                                        burst_cnt   <= (others=>'0');
                                    else
                                        burst_cnt   <= burst_cnt + '1';
                                    end if;
                                    if (brdg_read_assert='1') then  -- buff_data_128b is already loaded
                                        conv_state  <= CONV_VID_DATA;   
                                    else
                                        conv_state  <= IDLE;
                                    end if;
                                else
                                    pixel_cnt   <= pixel_cnt + '1';
                                end if;
                when others =>
                end case;
            end if;
        end if;
    end process;
    
    -- buff_data_20b/buff_data_128b and (conv_state=CONV_VID_DATA) are aligned with brg_fifo_ren_d3
    -- the signal burst_data_mask is only used as a debug flag
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (conv_state=CONV_VID_DATA) then
                if (iSTRG_DEPTH="00") then
                    if (vid_std_sd='1') then
                        if (burst_cnt=burst_per_line or burst_cnt=(burst_per_line-'1')) then   -- the last two sub-bursts every line
                            burst_data_mask <= '1';
                            vid_fifo_wen    <= '0';
                            vid_fifo_wdata  <= (others=>'0');
                        else
                            burst_data_mask <= '0';
                            vid_fifo_wen    <= '1';
                            vid_fifo_wdata  <= buff_data_128b(15 downto 8) & "00" & buff_data_128b(7 downto 0) & "00";
                       end if;
                    else
                        burst_data_mask <= '0';
                        vid_fifo_wen    <= '1';
                        vid_fifo_wdata  <= buff_data_128b(15 downto 8) & "00" & buff_data_128b(7 downto 0) & "00";
                    end if;
                elsif (iSTRG_DEPTH="01") then
                    if (vid_std_720p='1') then
                        if (burst_cnt=burst_per_line or burst_cnt=(burst_per_line-'1') or (burst_cnt=(burst_per_line-"10") and pixel_cnt(2 downto 1)/="00")) then   -- the last threes sub-bursts every line
                            burst_data_mask <= '1';
                            vid_fifo_wen    <= '0';
                            vid_fifo_wdata  <= (others=>'0');
                        else
                            burst_data_mask <= '0';
                            vid_fifo_wen    <= '1';
                            vid_fifo_wdata  <= buff_data_20b;
                        end if;
                    else
                        burst_data_mask <= '0';
                        vid_fifo_wen    <= '1';
                        vid_fifo_wdata  <= buff_data_20b;
                    end if;
                end if;
            else
                burst_data_mask <= '0';
                vid_fifo_wen    <= '0';
                vid_fifo_wdata  <= (others=>'0');
            end if;
        end if;
    end process;
    oVID_FIFO_WEN   <= vid_fifo_wen;
    oVID_FIFO_WDATA <= vid_fifo_wdata;
                                               
end rtl;
