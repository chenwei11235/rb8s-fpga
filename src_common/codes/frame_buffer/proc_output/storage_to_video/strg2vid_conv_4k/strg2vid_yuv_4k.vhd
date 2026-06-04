--*******************************************************************************************************************
-- Description:
-- 
-- Limitation: 
--      Not support 4096 resolution !  
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/01/31  ZK          Initial version           
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity strg2vid_yuv_4k is
port (
    -- Reset
    iBUFF_RST       : in    std_logic;                          -- reset signal asserted every frame/field
    -- Clock
    iVID_CLK        : in    std_logic;
    -- Bit Depth
    iSTRG_DEPTH     : in    std_logic_vector(1 downto 0);       -- "00": 8b; "01":10b
    iALPHA_EN       : in    std_logic;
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
    oVID_FIFO_WDATA : out   std_logic_vector(191 downto 0);
    -- Debug
    oDEBUG_OUT      : out   std_logic_vector(31 downto 0)
);
end strg2vid_yuv_4k;

architecture rtl of strg2vid_yuv_4k is

    signal format_yuv8b     : std_logic;
    signal format_yuva8b    : std_logic;
    signal format_yuv10b    : std_logic;
    signal format_yuva10b   : std_logic;
    signal bw_ctrl_cnt_top  : std_logic_vector(2 downto 0);
    signal bw_ctrl_cnt      : std_logic_vector(2 downto 0);
    signal bw_full_run      : std_logic;
    
    signal brdg_fifo_ren    : std_logic;
    signal brg_fifo_ren_d1  : std_logic;
    signal brg_fifo_ren_d2  : std_logic;
    signal brg_fifo_ren_d3  : std_logic;
    signal brg_fifo_ren_d4  : std_logic;
    signal bw_ctrl_cnt_d1   : std_logic_vector(2 downto 0);
    signal bw_ctrl_cnt_d2   : std_logic_vector(2 downto 0);
    signal bw_ctrl_cnt_d3   : std_logic_vector(2 downto 0);
    signal bw_ctrl_cnt_d4   : std_logic_vector(2 downto 0);
    signal buff_data_128b   : std_logic_vector(127 downto 0);
    signal buff_data_128b_l : std_logic_vector(127 downto 0);
    
    signal vid_data_appd    : std_logic;
    signal vid_fifo_wen     : std_logic;
    signal vid_fifo_wdata   : std_logic_vector(191 downto 0);
    
--    attribute mark_debug    : string;
--    attribute mark_debug of bw_ctrl_cnt     : signal is "true";
--    attribute mark_debug of brdg_fifo_ren   : signal is "true";
--    attribute mark_debug of brg_fifo_ren_d3 : signal is "true";
--    attribute mark_debug of vid_data_appd   : signal is "true";
--    attribute mark_debug of buff_data_128b  : signal is "true";
    
begin
    
    format_yuv8b    <= '1' when (iSTRG_DEPTH="00" and iALPHA_EN='0') else '0';
    format_yuva8b   <= '1' when (iSTRG_DEPTH="00" and iALPHA_EN='1') else '0';
    format_yuv10b   <= '1' when (iSTRG_DEPTH="01" and iALPHA_EN='0') else '0';
    format_yuva10b  <= '1' when (iSTRG_DEPTH="01" and iALPHA_EN='1') else '0';
        
    bw_ctrl_cnt_top <= "001" when format_yuv8b='1' else
                       "011" when format_yuva8b='1' else
                       "010" when format_yuv10b='1' else
                       "000" when format_yuva10b='1' else
                       "000";
    bw_full_run     <= format_yuva10b;
    
    -- bridge fifo read enable and flag
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iBUFF_RST='1') then
                bw_ctrl_cnt     <= "000";
                brdg_fifo_ren   <= '0';
            elsif (iBRDG_FIFO_EMPTY='0' and iVID_FIFO_ALFULL='0') then
                if (bw_ctrl_cnt=bw_ctrl_cnt_top) then
                    bw_ctrl_cnt     <= "000";
                    brdg_fifo_ren   <= bw_full_run;
                else
                    bw_ctrl_cnt     <= bw_ctrl_cnt + '1';
                    brdg_fifo_ren   <= '1';
                end if;
            else
                brdg_fifo_ren   <= '0';
            end if;
        end if;
    end process;
    oBRDG_FIFO_REN  <= brdg_fifo_ren;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            brg_fifo_ren_d1 <= brdg_fifo_ren;
            brg_fifo_ren_d2 <= brg_fifo_ren_d1;
            brg_fifo_ren_d3 <= brg_fifo_ren_d2;
            brg_fifo_ren_d4 <= brg_fifo_ren_d3;
            bw_ctrl_cnt_d1  <= bw_ctrl_cnt;
            bw_ctrl_cnt_d2  <= bw_ctrl_cnt_d1;
            bw_ctrl_cnt_d3  <= bw_ctrl_cnt_d2;
            bw_ctrl_cnt_d4  <= bw_ctrl_cnt_d3;
            if (brg_fifo_ren_d2='1') then
                buff_data_128b  <= iBRDG_FIFO_RDATA(127 downto 0);
            end if;
        end if;
    end process;    
    
--    -- sub-burst counter cycle, the sub-burst is defined as 1/4 DDR burst (128b)
--    -- note: iVID_LINE_SIZE is counted in ddr data width (64b=8 bytes), each read operation is 1/4 DDR burst (128b)
--    burst_per_line  <= iVID_LINE_SIZE(11 downto 1) - '1';
    
    --  4K data bus
    --  MSB -> LSB (each component occupies 12b)
    --  191/179/167/155/143/131/119/107/095/083/071/059/047/035/023/011
    --  Y0 /Cb0/NA /Y1 /Cr0/NA /Y2 /Cb2/NA /Y3 /Cr2/NA /A0 /A1 /A2 /A3
    --  G0 /B0 /R0 /G1 /B1 /R1 /G2 /B2/ R2/ G3/ B3/ R3 /A0 /A1 /A2 /A3    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iBUFF_RST='1') then
                vid_data_appd   <= '0';
                vid_fifo_wen    <= '0';
                vid_fifo_wdata  <= (others=>'0');
            else
                if (format_yuv8b='1') then
                    if (brg_fifo_ren_d3='1') then
                        vid_data_appd   <= '1';
                        vid_fifo_wen    <= '1';
                        vid_fifo_wdata(191 downto 180)  <= buff_data_128b(15 downto 8) & "0000";    --Y0
                        vid_fifo_wdata(179 downto 168)  <= buff_data_128b(7 downto 0) & "0000";     --Cb0
                        vid_fifo_wdata(155 downto 144)  <= buff_data_128b(31 downto 24) & "0000";   --Y1
                        vid_fifo_wdata(143 downto 132)  <= buff_data_128b(23 downto 16) & "0000";   --Cr0
                        vid_fifo_wdata(119 downto 108)  <= buff_data_128b(47 downto 40) & "0000";   --Y2
                        vid_fifo_wdata(107 downto 96)   <= buff_data_128b(39 downto 32) & "0000";   --Cb2
                        vid_fifo_wdata(83 downto 72)    <= buff_data_128b(63 downto 56) & "0000";   --Y3
                        vid_fifo_wdata(71 downto 60)    <= buff_data_128b(55 downto 48) & "0000";   --Cr2
                    elsif (vid_data_appd='1') then
                        vid_data_appd   <= '0';
                        vid_fifo_wen    <= '1';
                        vid_fifo_wdata(191 downto 180)  <= buff_data_128b(15+64 downto 8+64) & "0000";    --Y4
                        vid_fifo_wdata(179 downto 168)  <= buff_data_128b(7+64 downto 0+64) & "0000";     --Cb4
                        vid_fifo_wdata(155 downto 144)  <= buff_data_128b(31+64 downto 24+64) & "0000";   --Y5
                        vid_fifo_wdata(143 downto 132)  <= buff_data_128b(23+64 downto 16+64) & "0000";   --Cr4
                        vid_fifo_wdata(119 downto 108)  <= buff_data_128b(47+64 downto 40+64) & "0000";   --Y6
                        vid_fifo_wdata(107 downto 96)   <= buff_data_128b(39+64 downto 32+64) & "0000";   --Cb6
                        vid_fifo_wdata(83 downto 72)    <= buff_data_128b(63+64 downto 56+64) & "0000";   --Y7
                        vid_fifo_wdata(71 downto 60)    <= buff_data_128b(55+64 downto 48+64) & "0000";   --Cr6
                    else
                        vid_fifo_wen    <= '0';
                    end if;
                elsif (format_yuv10b='1') then
                    if (brg_fifo_ren_d3='1' and bw_ctrl_cnt_d3="001") then
                        vid_data_appd   <= '0';
                        vid_fifo_wen    <= '1';
                        vid_fifo_wdata(191 downto 180)  <= buff_data_128b(19 downto 10) & "00";    --Y0
                        vid_fifo_wdata(179 downto 168)  <= buff_data_128b(9 downto 0) & "00";     --Cb0
                        vid_fifo_wdata(155 downto 144)  <= buff_data_128b(41 downto 32) & "00";   --Y1
                        vid_fifo_wdata(143 downto 132)  <= buff_data_128b(29 downto 20) & "00";   --Cr0
                        vid_fifo_wdata(119 downto 108)  <= buff_data_128b(61 downto 52) & "00";   --Y2
                        vid_fifo_wdata(107 downto 96)   <= buff_data_128b(51 downto 42) & "00";   --Cb2
                        vid_fifo_wdata(83 downto 72)    <= buff_data_128b(83 downto 74) & "00";   --Y3
                        vid_fifo_wdata(71 downto 60)    <= buff_data_128b(73 downto 64) & "00";   --Cr2
                        buff_data_128b_l                <= buff_data_128b;
                    elsif (brg_fifo_ren_d3='1' and bw_ctrl_cnt_d3="010") then
                        vid_data_appd   <= '1';
                        vid_fifo_wen    <= '1';
                        vid_fifo_wdata(191 downto 180)  <= buff_data_128b_l(105 downto 96) & "00";   --Y4
                        vid_fifo_wdata(179 downto 168)  <= buff_data_128b_l(93 downto 84) & "00";    --Cb4
                        vid_fifo_wdata(155 downto 144)  <= buff_data_128b_l(125 downto 116) & "00";  --Y5
                        vid_fifo_wdata(143 downto 132)  <= buff_data_128b_l(115 downto 106) & "00";  --Cr4
                        vid_fifo_wdata(119 downto 108)  <= buff_data_128b(19 downto 10) & "00";      --Y6
                        vid_fifo_wdata(107 downto 96)   <= buff_data_128b(9 downto 0) & "00";        --Cb6
                        vid_fifo_wdata(83 downto 72)    <= buff_data_128b(41 downto 32) & "00";      --Y7
                        vid_fifo_wdata(71 downto 60)    <= buff_data_128b(29 downto 20) & "00";      --Cr6
                        buff_data_128b_l             <= buff_data_128b;
                    elsif (vid_data_appd='1') then
                        vid_data_appd   <= '0';
                        vid_fifo_wen    <= '1';
                        vid_fifo_wdata(191 downto 180)  <= buff_data_128b_l(61 downto 52) & "00";    --Y8
                        vid_fifo_wdata(179 downto 168)  <= buff_data_128b_l(51 downto 42) & "00";    --Cb8
                        vid_fifo_wdata(155 downto 144)  <= buff_data_128b_l(83 downto 74) & "00";    --Y9
                        vid_fifo_wdata(143 downto 132)  <= buff_data_128b_l(73 downto 64) & "00";    --Cr8
                        vid_fifo_wdata(119 downto 108)  <= buff_data_128b_l(105 downto 96) & "00";   --Y10
                        vid_fifo_wdata(107 downto 96)   <= buff_data_128b_l(93 downto 84) & "00";    --Cb10
                        vid_fifo_wdata(83 downto 72)    <= buff_data_128b_l(125 downto 116) & "00";  --Y11
                        vid_fifo_wdata(71 downto 60)    <= buff_data_128b_l(115 downto 106) & "00";  --Cr10
                    else
                        vid_fifo_wen    <= '0';
                    end if;
                elsif (format_yuva8b='1') then
                elsif (format_yuva10b='1') then
                end if;
            end if;
        end if;
    end process;
    oVID_FIFO_WEN   <= vid_fifo_wen;
    oVID_FIFO_WDATA <= vid_fifo_wdata;
                                                   
end rtl;
