--*******************************************************************************************************************
-- Description:
-- 
--      Convert storage data (128b-based) to video bus (20b-based), support yuva8b and yuva10b
--Output:
--  Y           Cb/Cr        Alpha
--b[29:19]      b[19:10]     b[9:0]           10bit
--b[29:22]      b[19:12]     b[9:2]           8bit
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2019/03/14  ligx        Initial version 
--  1.2     2019/04/16  ligx        Remapping oVID_FIFO_WDATA definition          
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity strg2vid_yuva is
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
    oVID_FIFO_WDATA : out   std_logic_vector(29 downto 0);      -- Y + C + A
    -- Debug
    oDEBUG_OUT      : out   std_logic_vector(31 downto 0)
);
end strg2vid_yuva;

architecture rtl of strg2vid_yuva is
    signal vid_std_sd       : std_logic;
    signal vid_std_720p     : std_logic;
    signal fifo_pixel_cnt   : std_logic_vector(3 downto 0);
    signal fifo_pixel_top   : std_logic_vector(3 downto 0);
    signal fifo_pre_rd_point: std_logic_vector(3 downto 0);   
    signal burst_per_line   : std_logic_vector(10 downto 0);
    signal burst_cnt        : std_logic_vector(10 downto 0);
    signal last_burst_cyc   : std_logic;
    signal last_two_burst_cyc: std_logic;
    signal brdg_read_assert : std_logic;
    type tCONV_STATE is (IDLE,PRE_READ_DATA,CONV_VID_DATA);
    signal conv_state       : tCONV_STATE;    
    
    signal brdg_fifo_ren    : std_logic;
    signal brg_fifo_ren_d1  : std_logic;
    signal brg_fifo_ren_d2  : std_logic;
    signal brg_fifo_ren_d3  : std_logic;
    signal brg_fifo_ren_d4  : std_logic;
    signal brg_fifo_ren_d5  : std_logic;
    signal buff_data_128b   : std_logic_vector(127 downto 0);
    signal buff_data_128b_1 : std_logic_vector(127 downto 0);
    signal buff_data_128b_2 : std_logic_vector(127 downto 0);    
    
    signal fifo_wdata_8bit  : std_logic_vector(23 downto 0);
    signal fifo_wdata_10bit : std_logic_vector(29 downto 0);
    signal vid_fifo_wen     : std_logic;
    signal vid_fifo_wdata   : std_logic_vector(29 downto 0);
   
--    attribute mark_debug    : string;
--    attribute mark_debug of iBUFF_RST           : signal is "true";
--    attribute mark_debug of iVID_FIFO_ALFULL    : signal is "true";
--    attribute mark_debug of brdg_read_assert    : signal is "true";
--    attribute mark_debug of iBRDG_FIFO_EMPTY    : signal is "true";    
--    attribute mark_debug of conv_state          : signal is "true";
--    attribute mark_debug of burst_cnt           : signal is "true";
--    attribute mark_debug of last_burst_cyc      : signal is "true";
--    attribute mark_debug of last_two_burst_cyc  : signal is "true";
--    attribute mark_debug of burst_per_line      : signal is "true";
--    attribute mark_debug of fifo_pixel_cnt      : signal is "true";
--    attribute mark_debug of brdg_fifo_ren       : signal is "true";
--    attribute mark_debug of buff_data_128b      : signal is "true";
--    attribute mark_debug of buff_data_128b_1    : signal is "true";
--    attribute mark_debug of buff_data_128b_2    : signal is "true";
--    attribute mark_debug of vid_fifo_wen        : signal is "true";
--    attribute mark_debug of oVID_FIFO_WEN       : signal is "true";
--    attribute mark_debug of oVID_FIFO_WDATA      : signal is "true";
   
begin  
    
    vid_std_sd      <= iVID_STD(5);
    vid_std_720p    <= iVID_STD(6);
    
    burst_per_line  <= iVID_LINE_SIZE(11 downto 1) - '1';        
    fifo_pixel_top  <= "1011" when iSTRG_DEPTH="01" else
                       "1111" when iSTRG_DEPTH="00" else
                       "0000";    
    fifo_pre_rd_point   <= fifo_pixel_top - "0101";
    
    -- bridge fifo read enable and flag
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iBUFF_RST='1') then
               brdg_read_assert<= '0';
            elsif (fifo_pixel_cnt=fifo_pre_rd_point) then
               if (iBRDG_FIFO_EMPTY='0' and iVID_FIFO_ALFULL='0') then
                   brdg_read_assert<= '1';
               else
                   brdg_read_assert<= '0';
               end if;
            end if;          
       end if;
    end process;
    
    --three burst data as 16pixel(8bit) or 12pixel(10bit)
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then   
            --if (iBRDG_FIFO_EMPTY='0' and iVID_FIFO_ALFULL='0') then    
                brg_fifo_ren_d1 <= brdg_fifo_ren;
                brg_fifo_ren_d2 <= brg_fifo_ren_d1;
                brg_fifo_ren_d3 <= brg_fifo_ren_d2;
                brg_fifo_ren_d4 <= brg_fifo_ren_d3;
                brg_fifo_ren_d5 <= brg_fifo_ren_d4;
                
                if (brg_fifo_ren_d2='1' and brg_fifo_ren_d3='0') then       --latch first burst data in every cycle
                    buff_data_128b_2    <= iBRDG_FIFO_RDATA(127 downto 0);                
                end if;
                if (brg_fifo_ren_d3='1' and brg_fifo_ren_d4='0') then       --latch second burst data in every cycle
                    buff_data_128b_1    <= iBRDG_FIFO_RDATA(127 downto 0);
                end if;
                if (brg_fifo_ren_d4='1' and brg_fifo_ren_d5='0') then       --latch third burst data in every cycle
                    buff_data_128b      <= iBRDG_FIFO_RDATA(127 downto 0);
                end if;
            --end if;
        end if;
    end process;    
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iBUFF_RST='1') then
                burst_cnt   <= (others=>'0');
            elsif (brdg_fifo_ren = '1') then
                burst_cnt   <= burst_cnt + '1';
            elsif (burst_cnt>=burst_per_line) then
                burst_cnt   <= (others=>'0');
            end if;
            
            if (fifo_pixel_cnt=fifo_pixel_top) or (conv_state=IDLE) then
                if(burst_cnt = burst_per_line-"10") then
                    last_two_burst_cyc  <= '1';
                else                    
                    last_two_burst_cyc  <= '0';                     
                end if;
                
                if (burst_cnt>=burst_per_line) then
                    last_burst_cyc  <= '1';
                else
                    last_burst_cyc  <= '0';
                end if;                                   
            end if;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iBUFF_RST='1') then                
                fifo_pixel_cnt  <= (others=>'0');
                brdg_fifo_ren   <= '0';
                conv_state      <= IDLE;
            else
                case conv_state is
                
                when IDLE =>
                    if(brg_fifo_ren_d2 = '1') then
                        brdg_fifo_ren   <= '0';
                    end if;
                    if(brg_fifo_ren_d3 = '1') then          --first and second burst data are loaded
                        conv_state      <= CONV_VID_DATA;   --can output video data
                    end if;
                    
                    if (iBRDG_FIFO_EMPTY='0' and iVID_FIFO_ALFULL='0') then                                         
                        if(brg_fifo_ren_d2 = '0') then
                            brdg_fifo_ren   <= '1';                         
                        end if;                         
                    --else
                    --    brdg_fifo_ren   <= '0';   
                    end if;                 
                when PRE_READ_DATA  =>      --read next three burst data in advance 
                    fifo_pixel_cnt   <= fifo_pixel_cnt + '1';
                    if (brdg_read_assert='0' or brg_fifo_ren_d2 = '1') then          --fifo is not ready or the first burst data have loaded
                        conv_state      <= CONV_VID_DATA;   --contiune to output video data  in this cycle 
                        brdg_fifo_ren   <= '0';             --three burst data have finished read                                    
                    else                       
                        brdg_fifo_ren   <= '1';             --reading next burst data
                    end if;                    
                when CONV_VID_DATA  =>  
                    if (fifo_pixel_cnt=fifo_pixel_top) then
                        fifo_pixel_cnt   <= (others=>'0');
                    else
                        fifo_pixel_cnt   <= fifo_pixel_cnt + '1';
                    end if;                  
                    if (fifo_pixel_cnt=fifo_pixel_top) then                        
                        if (brdg_read_assert='1') then  
                            conv_state  <= CONV_VID_DATA;   
                        else
                            conv_state  <= IDLE;
                        end if;
                    elsif(fifo_pixel_cnt=fifo_pre_rd_point)then     --                         
                        conv_state  <= PRE_READ_DATA; 
                    end if;
                when others =>
                end case;
            end if;
        end if;
    end process;   
   
    oBRDG_FIFO_REN  <= brdg_fifo_ren when burst_cnt<=burst_per_line else '0';  
   
--    -- 12 pixels as 3 ddr burst data  for yuva 10b
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            case(fifo_pixel_cnt) is
            when "0000" => 
                fifo_wdata_10bit(29 downto 10)    <= buff_data_128b_2(19 downto 0);     --Y0/Cb0
                fifo_wdata_10bit(9 downto 0)      <= buff_data_128b_1(9 downto 0);    --Alpha0    
            when "0001" => 
                fifo_wdata_10bit(29 downto 10)    <= buff_data_128b_2(41 downto 32)&buff_data_128b_2(29 downto 20);     --Y1/Cr0
                fifo_wdata_10bit(9 downto 0)      <= buff_data_128b_1(19 downto 10);    --Alpha1    
            when "0010" => 
                fifo_wdata_10bit(29 downto 10)    <= buff_data_128b_2(61 downto 42);     --Y2/Cb2
                fifo_wdata_10bit(9 downto 0)      <= buff_data_128b_1(29 downto 20);    --Alpha2    
            when "0011" => 
                fifo_wdata_10bit(29 downto 10)    <= buff_data_128b_2(83 downto 64);     --Y3/Cr2
                fifo_wdata_10bit(9 downto 0)      <= buff_data_128b_1(41 downto 32);    --Alpha3   
            when "0100" => 
                fifo_wdata_10bit(29 downto 10)    <= buff_data_128b_2(105 downto 96)&buff_data_128b_2(93 downto 84);     --Y4/Cb4
                fifo_wdata_10bit(9 downto 0)      <= buff_data_128b_1(51 downto 42);    --Alpha4 
            when "0101" => 
                fifo_wdata_10bit(29 downto 10)    <= buff_data_128b_2(125 downto 106);     --Y5/Cr4
                fifo_wdata_10bit(9 downto 0)      <= buff_data_128b_1(61 downto 52);    --Alpha5  
            when "0110" => 
                fifo_wdata_10bit(29 downto 10)    <= buff_data_128b_1(83 downto 64);     --Y6/Cb6
                fifo_wdata_10bit(9 downto 0)      <= buff_data_128b(73 downto 64);    --Alpha6   
            when "0111" => 
                fifo_wdata_10bit(29 downto 10)    <= buff_data_128b_1(105 downto 96)&buff_data_128b_1(93 downto 84);     --Y7/Cr6
                fifo_wdata_10bit(9 downto 0)      <= buff_data_128b(83 downto 74);    --Alpha7    
            when "1000" => 
                fifo_wdata_10bit(29 downto 10)    <= buff_data_128b_1(125 downto 106);     --Y8/Cb8
                fifo_wdata_10bit(9 downto 0)      <= buff_data_128b(93 downto 84);    --Alpha8   
            when "1001" => 
                fifo_wdata_10bit(29 downto 10)    <= buff_data_128b(19 downto 0);     --Y9/Cr8
                fifo_wdata_10bit(9 downto 0)      <= buff_data_128b(105 downto 96);    --Alpha8   
            when "1010" => 
                fifo_wdata_10bit(29 downto 10)    <= buff_data_128b(41 downto 32)&buff_data_128b(29 downto 20);     --Y10/Cb10
                fifo_wdata_10bit(9 downto 0)      <= buff_data_128b(115 downto 106);    --Alpha10 
            when "1011" => 
                fifo_wdata_10bit(29 downto 10)    <= buff_data_128b(61 downto 42);     --Y11/Cr10
                fifo_wdata_10bit(9 downto 0)      <= buff_data_128b(125 downto 116);    --Alpha11   
            when others =>             
            end case;          
        end if;
    end process;
    
    --    -- 16 pixels as 3 ddr burst  for yuva 8b    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            case(fifo_pixel_cnt) is
            when "0000" => 
                fifo_wdata_8bit(23 downto 8)    <= buff_data_128b_2(15 downto 0);     --Y0/Cb0
                fifo_wdata_8bit(7 downto 0)     <= buff_data_128b_1(7 downto 0);    --Alpha0    
            when "0001" => 
                fifo_wdata_8bit(23 downto 8)    <= buff_data_128b_2(31 downto 16);     --Y1/Cr0
                fifo_wdata_8bit(7 downto 0)     <= buff_data_128b_1(15 downto 8);    --Alpha1    
            when "0010" => 
                fifo_wdata_8bit(23 downto 8)    <= buff_data_128b_2(47 downto 32);     --Y2/Cb2
                fifo_wdata_8bit(7 downto 0)     <= buff_data_128b_1(23 downto 16);    --Alpha2    
            when "0011" => 
                fifo_wdata_8bit(23 downto 8)    <= buff_data_128b_2(63 downto 48);     --Y3/Cr2
                fifo_wdata_8bit(7 downto 0)     <= buff_data_128b_1(31 downto 24);    --Alpha3   
            when "0100" => 
                fifo_wdata_8bit(23 downto 8)    <= buff_data_128b_2(79 downto 64);     --Y4/Cb4
                fifo_wdata_8bit(7 downto 0)     <= buff_data_128b_1(39 downto 32);    --Alpha4 
            when "0101" => 
                fifo_wdata_8bit(23 downto 8)    <= buff_data_128b_2(95 downto 80);     --Y5/Cr4
                fifo_wdata_8bit(7 downto 0)     <= buff_data_128b_1(47 downto 40);    --Alpha5  
            when "0110" => 
                fifo_wdata_8bit(23 downto 8)    <= buff_data_128b_2(111 downto 96);     --Y6/Cb6
                fifo_wdata_8bit(7 downto 0)     <= buff_data_128b_1(55 downto 48);    --Alpha6   
            when "0111" => 
                fifo_wdata_8bit(23 downto 8)    <= buff_data_128b_2(127 downto 112);     --Y7/Cr6
                fifo_wdata_8bit(7 downto 0)     <= buff_data_128b_1(63 downto 56);    --Alpha7    
                
            when "1000" => 
                fifo_wdata_8bit(23 downto 8)    <= buff_data_128b_1(79 downto 64);     --Y8/Cb8
                fifo_wdata_8bit(7 downto 0)     <= buff_data_128b(71 downto 64);    --Alpha8   
            when "1001" => 
                fifo_wdata_8bit(23 downto 8)    <= buff_data_128b_1(95 downto 80);     --Y9/Cr8
                fifo_wdata_8bit(7 downto 0)     <= buff_data_128b(79 downto 72);    --Alpha8   
            when "1010" => 
                fifo_wdata_8bit(23 downto 8)    <= buff_data_128b_1(111 downto 96);     --Y10/Cb10
                fifo_wdata_8bit(7 downto 0)     <= buff_data_128b(87 downto 80);    --Alpha10 
            when "1011" => 
                fifo_wdata_8bit(23 downto 8)    <= buff_data_128b_1(127 downto 112);     --Y11/Cr10
                fifo_wdata_8bit(7 downto 0)     <= buff_data_128b(95 downto 88);    --Alpha11  
            when "1100" => 
                fifo_wdata_8bit(23 downto 8)    <= buff_data_128b(15 downto 0);     --Y12/Cr12
                fifo_wdata_8bit(7 downto 0)     <= buff_data_128b(103 downto 96);    --Alpha12
            when "1101" => 
                fifo_wdata_8bit(23 downto 8)    <= buff_data_128b(31 downto 16);     --Y13/Cb12
                fifo_wdata_8bit(7 downto 0)     <= buff_data_128b(111 downto 104);    --Alpha13 
            when "1110" => 
                fifo_wdata_8bit(23 downto 8)    <= buff_data_128b(47 downto 32);     --Y14/Cr14
                fifo_wdata_8bit(7 downto 0)     <= buff_data_128b(119 downto 112);    --Alpha14  
            when "1111" => 
                fifo_wdata_8bit(23 downto 8)    <= buff_data_128b(63 downto 48);     --Y15/Cr14
                fifo_wdata_8bit(7 downto 0)     <= buff_data_128b(127 downto 120);    --Alpha15        
            when others =>             
            end case;          
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if(conv_state = CONV_VID_DATA or conv_state = PRE_READ_DATA) then
                vid_fifo_wen    <= '1';                
                if(iSTRG_DEPTH = "00") then  --8bit
                    vid_fifo_wdata <= fifo_wdata_8bit(23 downto 16)&"00"&fifo_wdata_8bit(15 downto 8)&"00"&fifo_wdata_8bit(7 downto 0)&"00";
                    if(vid_std_sd = '1') then
                        if (burst_cnt>=burst_per_line) then   -- the last sub-bursts every line
                            vid_fifo_wen   <= '0';
                            --vid_fifo_wdata <= (others=>'0');
                        end if;                    
                    end if;                   
                elsif(iSTRG_DEPTH = "01") then  --10bit 
                    vid_fifo_wdata <= fifo_wdata_10bit;                   
                    if (vid_std_720p='1') then
                        if ((last_two_burst_cyc = '1' and (fifo_pixel_cnt(3)='1')) or
                            last_burst_cyc = '1') then   -- the last threes sub-bursts every line
                            vid_fifo_wen   <= '0';
                            --vid_fifo_wdata <= (others=>'0');
                        end if;                       
                    end if;
                end if;                             
            else
                vid_fifo_wen    <= '0';
            end if;
            
            oVID_FIFO_WEN   <= vid_fifo_wen;
        end if;
    end process; 
    oVID_FIFO_WDATA <= vid_fifo_wdata;
                                               
end rtl;
