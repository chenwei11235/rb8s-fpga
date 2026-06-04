--*******************************************************************************************************************
--  Description:
--  axi stream convert to video bus 
    -------------axi stream data format in yuv422 12bits dual pixel------------------------
    -------------------------iRX_VIDEO_tdata format -----------------------
    --   72      60      48      36      24      12      0
    --     |      |       | Cr0   | Y1    | Cb0   | Y0                     all standard in yuv422 12bits
    --     | R1   | B1    | G1    | R0    | B0    | G0                     RGB 8bits
   
    -------------video bus data format-------------------------
    -------------oRX_VID_DATA format-----------------------
    --   96    84     72      60      48 |      36      24     12      0
    --     Cr2  |  Y3   |  Cb2  |   Y2   |  Cr0  |  Y1  |  Cb0 |  Y0         4K   
    --          |       |       |        |       |      |  C0  |  Y0         sd,hd,3g
       
    --   96   88   80   72   64   56   48   40   32   24   16    8   0 | 
    --                                                  R0   B0   G0   | RGB 8bits
    --     R3   B3   G3|  R2   B2   G2|  R1   B2   G2|  R0   B0   G0   | RGB 8bits 4k mode
--      
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/09/14  LIGX          First draft
--	1.2     2018/03/13  LIGX        re-generate vid_en in sd mode
--                                  trs_v aligned with trs_h
--									Add iRX_VID_SD port
--  1.3     2018/04/16  ligx        remove no use port
--                                  fixed sd mode oRX_VID_EN timing error
--  1.4     2018/07/27  ZK          Reduce vid_en_blk to 8 clock for 4K format otherwise it will leads to
--                                  generate additional active pixel at 2160p50 format
--  1.5     2019/02/13  ligx        Add port iRX_VID_RGB1_YC0 for support RGB format
--*******************************************************************************************************************


library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

entity rx_axis_to_video is
    port(
        iSYS_RST        : in    std_logic;  
                    
        iRX_VID_4K      : in    std_logic; 
        iRX_VID_SD      : in    std_logic;
        iRX_VID_STD_I   : in    std_logic;
        iRX_VID_RGB1_YC0: in    std_logic;
        ---------------------axi stream from hdmi_rx_ss------------------
        iAXIS_CLK       : in    std_logic;    --half of the video clk;  27M in sd; 74.25M/2 in hd;  148.5M/2 in 3g;  594M/2 in 4k
        iRX_VIDEO_tdata : in    std_logic_vector ( 71 downto 0 );  --only uesd low 48 bits
        iRX_VIDEO_tlast : in    std_logic;
        oRX_VIDEO_tready: out   std_logic;
        iRX_VIDEO_tuser : in    std_logic;
        iRX_VIDEO_tvalid: in    std_logic;
        iRX_VIDEO_fid   : in    std_logic;      
        
        ----------------hdmi rx timing reference signal; hold 1 vid_clkth-------------------
        iVID_CLK        : in    std_logic;      --(150M)
        oRX_VID_EN      : out   std_logic;      --sd:13.5M; hd:74.25M; 3g:148.5M; 4K:148.5M/96bit        
        oRX_VID_FVH     : out   std_logic_vector(2 downto 0);
        oRX_VID_DATA    : out   std_logic_vector(95 downto 0)  --96bits in 4k,20bits in others    
    );
end rx_axis_to_video;

architecture Behavioral of rx_axis_to_video is
    component async_fifo_s2f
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
    end component;
    signal  rx_vid_4k       : std_logic;
    signal  rx_vid_4k_axi   : std_logic;
    signal  trs_v           : std_logic;
    signal  trs_h           : std_logic;
    signal  trs_h_d         : std_logic;
    signal  vid_tuser_d1    : std_logic;
    signal  vid_fid         : std_logic;
    signal  vid_sof         : std_logic;
    signal  vid_sof_d1      : std_logic;
    signal  vid_sof_re      : std_logic;
    signal  vid_eof         : std_logic;
    signal  vid_eof_d1      : std_logic;
    signal  vid_eof_re      : std_logic;        
    signal  vid_eol         : std_logic;
    signal  vid_eol_d1      : std_logic;
    signal  vid_eol_d2      : std_logic;
    signal  vid_eol_re      : std_logic;
    signal  vid_eol_re_d1   : std_logic;
    signal  vid_eol_re_d2   : std_logic;    
    
    signal  vid_sol         : std_logic;
    signal  vid_sol_re      : std_logic;
    signal  vid_sol_d1      : std_logic;
    
    signal  line_cnt        : std_logic_vector(11 downto 0); --
    signal  max_lines       : std_logic_vector(11 downto 0); --max to 4096
    signal  line_num        : std_logic_vector(11 downto 0);
    signal  line_num_0      : std_logic_vector(11 downto 0);
    signal  line_num_1      : std_logic_vector(11 downto 0);
    signal  line_num0_latch : std_logic_vector(11 downto 0);
    signal  line_num1_latch : std_logic_vector(11 downto 0);
    
    signal fifo_ren         : std_logic;
    signal fifo_wen         : std_logic;
    signal fifo_wen_d1      : std_logic;
    signal fifo_empty       : std_logic;
    signal fifo_empty_d1    : std_logic;
    signal fifo_rdata       : std_logic_vector(99 downto 0);
    signal fifo_wdata       : std_logic_vector(99 downto 0);
    signal fifo_wdata_d1    : std_logic_vector(99 downto 0);
    
     
    signal fifo_wr4k_cnt    : std_logic_vector(2 downto 0);
    --signal fifo_n4k_cnt : std_logic_vector(2 downto 0);
    signal fifo_rd_flag     : std_logic;    
    signal fifo_ren_d1      : std_logic;
    signal fifo_ren_d2      : std_logic;
    signal vid_en           : std_logic;        
    signal vid_en_blk_cnt   : std_logic_vector(4 downto 0);
    signal vid_en_blk_cnt_top:std_logic_vector(4 downto 0);
    signal vid_en_blk       : std_logic;
    signal vid_fvh_out      : std_logic_vector(2 downto 0);
    signal vid_data_out     : std_logic_vector(95 downto 0);  
    signal vid_data_out_d1  : std_logic_vector(23 downto 0); 
    signal vid_data_out_d2  : std_logic_vector(23 downto 0);
    signal vid_rx_data_in   : std_logic_vector(47 downto 0);
    
    signal blk_vid_clk_cnt  : std_logic_vector(3 downto 0);
    signal sd_vid_en_cnt    : std_logic_vector(3 downto 0);
    signal sd_vid_data      : std_logic_vector(23 downto 0); 
    signal sd_vid_en        : std_logic;
    
    signal blk_line_cnt     : std_logic_vector(3 downto 0);     --line counter in blank
    signal blk_pixel_cnt    : std_logic_vector(6 downto 0);     --pixel counter in blank
    signal blk_trs_h        : std_logic;
    signal blk_trs_v        : std_logic;
    signal latch_fbit_blk   : std_logic;
    
    --debug signal       
    signal vid_rx_data_y    : std_logic_vector(9 downto 0);
    signal vid_rx_data_c    : std_logic_vector(9 downto 0);
    signal vid_line_cnt     : std_logic_vector(11 downto 0);
    signal vid_pixel_cnt    : std_logic_vector(12 downto 0);
    signal hdmi_vid_line_cnt     : std_logic_vector(11 downto 0);
    signal hdmi_vid_pixel_cnt    : std_logic_vector(12 downto 0);
    
    attribute mark_debug    : string;    
--    attribute mark_debug of iRX_VIDEO_tlast     : signal is "true";    
--    attribute mark_debug of iRX_VIDEO_tuser     : signal is "true";
--    attribute mark_debug of iRX_VIDEO_tvalid    : signal is "true";
--    attribute mark_debug of iRX_VIDEO_tdata     : signal is "true";
--    attribute mark_debug of iRX_VIDEO_fid       : signal is "true";
--    attribute mark_debug of line_cnt            : signal is "true";
--    attribute mark_debug of line_num            : signal is "true";
--    attribute mark_debug of oRX_VID_FVH             : signal is "true";
--    attribute mark_debug of oRX_VID_EN              : signal is "true";
--    attribute mark_debug of oRX_VID_DATA             : signal is "true";
--    attribute mark_debug of vid_en                  : signal is "true";
--    attribute mark_debug of vid_en_blk              : signal is "true";
--    attribute mark_debug of trs_v                  : signal is "true";
--    attribute mark_debug of trs_h                  : signal is "true";
--    attribute mark_debug of blk_trs_h              : signal is "true";
--    attribute mark_debug of blk_trs_v              : signal is "true";
--    attribute mark_debug of vid_en_blk_cnt         : signal is "true";
--    attribute mark_debug of sd_vid_en_cnt         : signal is "true";
--    attribute mark_debug of sd_vid_en               : signal is "true";
--    attribute mark_debug of sd_vid_data               : signal is "true";
--    attribute mark_debug of blk_pixel_cnt             : signal is "true";
--    attribute mark_debug of blk_line_cnt              : signal is "true";
--    attribute mark_debug of fifo_rd_flag            : signal is "true";
--    attribute mark_debug of vid_rx_data_y           : signal is "true";
--    attribute mark_debug of vid_rx_data_c           : signal is "true";
--    attribute mark_debug of vid_sof_re             : signal is "true";
--    attribute mark_debug of vid_eof_re             : signal is "true";
--    attribute mark_debug of vid_eol_re             : signal is "true";
--    attribute mark_debug of vid_sol_re             : signal is "true";
--    attribute mark_debug of vid_line_cnt             : signal is "true";
--    attribute mark_debug of vid_pixel_cnt             : signal is "true";
--    attribute mark_debug of hdmi_vid_line_cnt             : signal is "true";
--    attribute mark_debug of hdmi_vid_pixel_cnt             : signal is "true";
--    attribute mark_debug of vid_fid             : signal is "true";
--    attribute mark_debug of fifo_rdata           : signal is "true";
--    attribute mark_debug of fifo_wdata           : signal is "true";
--    attribute mark_debug of fifo_wen           : signal is "true";
--    attribute mark_debug of fifo_empty          : signal is "true";
--    attribute mark_debug of fifo_ren            : signal is "true";
    --attribute mark_debug of fifo_rd_stat        : signal is "true";
    
begin   
   async_fifo_s2f_inst:async_fifo_s2f
   generic map(
       gFIFO_WIDTH     => 100
   )
   port map(
       iRST            => iSYS_RST,         -- reset, active high
       
       iWR_CLK         => iAXIS_CLK,        --sd:27M; hd:37.125M; 3g:74.25M; 4k:297m           
       iWR_EN          => fifo_wen_d1,         --fifo_wen is 148.5M ,iAXIS_CLK is 297M in 4K, 
       iWR_DIN         => fifo_wdata_d1, 
   
       iRD_CLK         => iVID_CLK,         --150M
       iRD_EN          => fifo_ren,     
       oRD_DOUT        => fifo_rdata,
       
       oEMPTY          => fifo_empty
   );  
   
   ---------------------------------------------
   --write fifo
   --two 48bits data merge to one 96bits data write into fifo in 4k mode
   --48bits(2 pixels) data write into fifo in non 4K mode
   ---------------------------------------------     
    vid_rx_data_in  <= iRX_VIDEO_tdata(71 downto 64) & iRX_VIDEO_tdata(59 downto 52) & iRX_VIDEO_tdata(47 downto 40) &  --R1B1G1
                       iRX_VIDEO_tdata(35 downto 28) & iRX_VIDEO_tdata(23 downto 16) & iRX_VIDEO_tdata(11 downto 4)  when iRX_VID_RGB1_YC0 = '1' else --R0B0G0
                       iRX_VIDEO_tdata(47 downto 0);        --V0Y1U0Y0
    process(iAXIS_CLK)
    begin
        if(iAXIS_CLK'event and iAXIS_CLK = '1') then
            rx_vid_4k_axi   <= iRX_VID_4K;
            vid_tuser_d1    <= iRX_VIDEO_tuser;
            fifo_wen_d1     <= fifo_wen;
            fifo_wdata_d1   <= fifo_wdata; 
            if(iSYS_RST = '1') then
                fifo_wr4k_cnt   <= "000";                
            elsif(iRX_VIDEO_tvalid = '1') then  --asserted tvalid.write data into fifo when fifo not full
                fifo_wdata(98 downto 96)    <= iRX_VIDEO_fid & vid_tuser_d1 & iRX_VIDEO_tlast;
                if(rx_vid_4k_axi = '0') then   --video format isn't 4k
                    fifo_wen    <= '1';
                    fifo_wdata(47 downto 0)  <= vid_rx_data_in;  --2 pixels,                  
                else
                    if(iRX_VIDEO_tlast = '1') then --the end of  line
                        fifo_wr4k_cnt <= "000";
                    else
                        fifo_wr4k_cnt <= fifo_wr4k_cnt + '1'; 
                    end if;                   
                    fifo_wen    <= fifo_wr4k_cnt(0);     --write two data each 2 clk at one time.
                    fifo_wdata(95 downto 0)  <= vid_rx_data_in & fifo_wdata(95 downto 48);  --2 48bits data merge to 96 bits,write to fifo
                end if;
            else
                fifo_wen    <= '0';                
            end if;
        end if; 
    end process;
    oRX_VIDEO_tready    <= '1';  

     ---------------------------------------------
     --read fifo
     ---------------------------------------------         
    fifo_ren        <= not fifo_empty and fifo_rd_flag;  
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK = '1') then
            rx_vid_4k       <= iRX_VID_4K;
            fifo_ren_d1     <= fifo_ren;
            fifo_ren_d2     <= fifo_ren_d1;
            if(iSYS_RST = '1') then
                fifo_rd_flag    <= '1'; 
            else                                 
                vid_fvh_out     <= fifo_rdata(98 downto 96);                
                if(rx_vid_4k = '1') then               --in 4k mode
                    fifo_rd_flag    <= '1';
                    vid_en          <= fifo_ren_d1;                     
                    vid_data_out    <= fifo_rdata(95 downto 0);                        
                else          --in sd,hd,3g mode                     
                    if(fifo_ren = '1') then --fifo not empty,start read one data
                        fifo_rd_flag    <= '0';
                    else                     
                        fifo_rd_flag    <= '1'; 
                    end if;
                    vid_en          <= fifo_ren_d1 or fifo_ren_d2;  --because of 2pp in axis side,hold 1 clk at the last data
                    if(fifo_rd_flag = '0') then   --one 48bits to two 24bits
                        vid_data_out(23 downto 0)    <= fifo_rdata(23 downto 0);  --first output
                    else
                        vid_data_out(23 downto 0)    <= fifo_rdata(47 downto 24); --last output
                    end if;                                                     
                end if;          
            end if;
        end if;   
    end process;
                 
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK = '1') then
            if(fifo_ren_d1 = '1') then
                vid_fid     <= fifo_rdata(98);
                vid_sof     <= fifo_rdata(97);
                vid_eol     <= fifo_rdata(96);                                
            end if;
            vid_sof_d1  <= vid_sof;
            vid_eol_d1  <= vid_eol; 
            vid_eol_d2  <= vid_eol_d1;
            vid_eol_re  <= vid_eol_d1 and (not vid_eol_d2);  --end of line  of rising edge   
            vid_eol_re_d1   <= vid_eol_re;
            vid_eol_re_d2   <= vid_eol_re_d1;      
        end if;
    end process;
    vid_sof_re <= vid_sof and (not vid_sof_d1);  
    
    ------------------generate satrt of line---------------------
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK = '1') then
            if(fifo_ren_d1 = '1') then  --video data valid
                vid_sol   <= '1';
            elsif(vid_eol_re = '1') then --end of line,fifo_ren is '0' during blank area until fifo is not empty
                vid_sol   <= '0';
            end if;            
            vid_sol_d1  <= vid_sol;                                              
        end if;
    end process;
    vid_sol_re <= not vid_sol_d1 and vid_sol;    --first rising edge of fifo_empty after EOL 
      
    ------------------generate line counter of previous field/frame  ---------------------    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK = '1') then
            --if(vid_en = '1') then
                if(vid_sof_re = '1') then
                    if(vid_fid = '1') then
                        line_num_0  <= (others=>'0');
                        line_num0_latch <= line_num_0;
                    else
                        line_num_1  <= (others=>'0');
                        line_num1_latch <= line_num_1;
                    end if;
                elsif(vid_eol_re = '1') then           --active line count
                    if(vid_fid = '1') then
                        line_num_0    <= line_num_0 + '1'; 
                    else
                        line_num_1    <= line_num_1 + '1'; 
                    end if;            
                end if;
            --end if;            
        end if;
    end process;
    
    ------------------generate line counter of current field/frame  ---------------------    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK = '1') then            
            if(vid_sof_re = '1') then
                line_cnt  <= (others=>'0');
            elsif(vid_eol_re = '1') then           --active line count
                line_cnt    <= line_cnt + '1';            
            end if;
            
            if(vid_fid = '1') then
                line_num    <= line_num0_latch;
            else
                line_num    <= line_num1_latch;
            end if;
            
            if(line_cnt = line_num) then
                vid_eof <= '1';
            else
                vid_eof <= '0';
            end if; 
            vid_eof_d1  <= vid_eof;                         
        end if;
    end process;   
    vid_eof_re  <= vid_eof and (not vid_eof_d1);
    
    ------------------trs in active video --------------------    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK = '1') then  --hold 1 sys_clk
            if(vid_sof_re = '1') then
                trs_v   <= '0';
            elsif(vid_eof_re = '1') then
                trs_v   <='1';
            end if;
            
            if(vid_sol_re = '1') then
                trs_h   <= '0';
            elsif(vid_eol_re_d2 = '1') then
                trs_h   <= '1';
            end if;            
        end if;
    end process;  
    
      
    ------------------generate clock enable in vertical blanking and horizontal blanking -------------------- 
    -- at least generate 2 lines in vertical blanking; every line at least contain 32 pixels; every clock enable hold 11 clocks interval  
    -- only generate 32 clock enable in horizontal blanking;
    -- 
    vid_en_blk_cnt_top  <= "00111" when rx_vid_4k='1' else "11111"; -- for non-4K format, it must assert enough number of clock enable during HANC
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK = '1') then  
            if(trs_v = '1') then --In vertical blanking area,
                if(sd_vid_en = '1') then 
                     blk_vid_clk_cnt <= (others=>'0');
                     vid_en_blk      <= '0';                      
                elsif(blk_vid_clk_cnt = "1011") then           
                    blk_vid_clk_cnt <= (others=>'0');
                    vid_en_blk      <= '1';
                else
                    blk_vid_clk_cnt <= blk_vid_clk_cnt + '1';
                    vid_en_blk      <= '0';
                end if; 
            else
                if(trs_h = '0') or (sd_vid_en = '1') then
                    vid_en_blk_cnt  <= (others=>'0');
                    blk_vid_clk_cnt <= (others=>'0');
                    vid_en_blk      <= '0';
                elsif( vid_en_blk_cnt /= vid_en_blk_cnt_top) then     --only generate 32 vid_en_blk in horizontal blank                           
                    if(blk_vid_clk_cnt = "1011") then       --generate vid_en_blk each 32 iVID_CLKs
                        blk_vid_clk_cnt <= (others=>'0');
                        vid_en_blk_cnt  <= vid_en_blk_cnt + '1';
                        vid_en_blk      <= '1';
                    else
                        blk_vid_clk_cnt <= blk_vid_clk_cnt + '1';
                        vid_en_blk      <= '0';
                    end if;
                else
                    vid_en_blk  <= '0';
                end if;   
            end if;
        end if;
    end process;        
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK = '1') then  
            if(trs_v = '1') then --blank area                
                if(vid_en_blk = '1') then
                    if(blk_trs_v  = '1') then                    
                        blk_pixel_cnt   <= blk_pixel_cnt + '1';
                    end if;
                    
                    if(blk_pixel_cnt = x"64") then          --
                        blk_trs_h   <= '1'; 
                        if(blk_line_cnt = "1111") then      --generate 16 lines                           
                            blk_trs_v   <= '0';          
                        end if;                                                   
                    elsif(blk_pixel_cnt = x"7f") then 
                        blk_pixel_cnt   <= (others=>'0');
                        blk_trs_h       <= '0'; 
                        blk_line_cnt    <= blk_line_cnt + '1';                                                                             
                    end if;
                end if;
            else
                blk_line_cnt    <= (others=>'0');
                blk_pixel_cnt   <= (others=>'0');
                blk_trs_h       <= '1';
                blk_trs_v       <= '1';
            end if;
        end if;
    end process;
    
    ------------------------------------------------------------------------------------------------------
    --In sd mode,two contiunous vid_en need to divide into two discrete vid_en,at least have 5 iVID_CLK interval.
    ------------------------------------------------------------------------------------------------------
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK = '1') then 
            if(vid_en = '1') then
                vid_data_out_d1     <= vid_data_out(23 downto 0);
                vid_data_out_d2     <= vid_data_out_d1;                                                     
            end if;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK = '1') then             
            if(vid_en = '1') then
                sd_vid_en_cnt   <= "0000";
            elsif(sd_vid_en_cnt /= "1101")  then
                sd_vid_en_cnt   <= sd_vid_en_cnt + '1';
            end if;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK = '1') then
            if(iRX_VID_SD = '1') then             
                if(sd_vid_en_cnt = "0001") then  
                    sd_vid_en       <= '1';
                    sd_vid_data     <= vid_data_out_d2;  
                elsif(sd_vid_en_cnt = "1100") then
                    sd_vid_en   <= '1';
                    sd_vid_data <= vid_data_out_d1;
                else
                    sd_vid_en   <= '0';
                end if; 
            else
                sd_vid_en   <= '0';
            end if;           
        end if;
    end process;
    
    ------------------ output latch --------------------
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK = '1') then   
            if(iRX_VID_SD = '0') then              
                oRX_VID_EN      <= vid_en_blk or vid_en;           
                oRX_VID_DATA    <= vid_data_out;
            else
                oRX_VID_EN      <= vid_en_blk or sd_vid_en;           
                oRX_VID_DATA    <= conv_std_logic_vector(0,(96-24)) & sd_vid_data;
            end if;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK = '1') then            
            if(vid_en_blk = '1') then
                if (blk_line_cnt = "0111") and (blk_pixel_cnt = x"63") then
                    latch_fbit_blk    <= '1';
                else
                    latch_fbit_blk    <= '0';
                end if;
            end if;            
        end if;
    end process; 
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK = '1') then             
            if(iRX_VID_STD_I = '1') then
                if(latch_fbit_blk = '1') then
                    oRX_VID_FVH(2)  <= not vid_fid;                     
                end if;
            else
                oRX_VID_FVH(2)  <= vid_fid;
            end if;            
        end if;
    end process;     
    
    oRX_VID_FVH(1)  <= trs_v and blk_trs_v;
    oRX_VID_FVH(0)  <= trs_h and blk_trs_h;
    
  
end Behavioral;
