--*******************************************************************************************************************
-- Description:
-- 
--      Demultiplex UHD to Quad Link 2SI/SQD format
--          Support 3840p/4096p
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/02/07  ZK          Initial version
--  1.2     2018/03/15  ZK          Follow the update of vid_trs_emb
--  1.3     2019/02/24  ZK          Correct the V timing issue which makes the picture one line shifted above
--  1.4     2019/03/12  ZK          Support procesing for both 2SI mode and SQD mode     
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.array_data_pkg.all;

entity quad_link_2si_demultiplex is
port (
    iVID_CLK        : in    std_logic;                      -- all the input channels should be drived by the same clock 
    iMODE_SQ0_SI1   : in    std_logic;                      -- SQ mode (0) or 2SI mode (1)  
    ------------------------------------------------------------
    -- Input
    ------------------------------------------------------------
    iUHD_CE         : in    std_logic;
    iUHD_DATA       : in    std_logic_vector(95 downto 0);  -- Y0 & Cb0 & Y1 & Cr0 & Y2 & Cb2 & Y3 & Cr2
    iUHD_FVH        : in    std_logic_vector(2 downto 0);
    iUHD_STD        : in    std_logic_vector(8 downto 0);
    ------------------------------------------------------------
    -- Outputs
    ------------------------------------------------------------
    oVID_STD        : out   std_logic_vector(8 downto 0);
    oVID_CE         : out   std_logic;
    oVID_FVH        : out   std_logic_vector(2 downto 0);         
    oVID_DATA       : out   tD20_x4;                        -- Y & C
    ------------------------------------------------------------
    -- Debug
    ------------------------------------------------------------
    oDEBUG_OUT       : out   std_logic_vector(31 downto 0)
);
end quad_link_2si_demultiplex;

architecture rtl of quad_link_2si_demultiplex is
    
    signal uhd_data0        : std_logic_vector(7 downto 0);
    signal uhd_data1        : std_logic_vector(7 downto 0);
    signal uhd_data2        : std_logic_vector(7 downto 0);
    signal uhd_data3        : std_logic_vector(7 downto 0);
    signal uhd_data4        : std_logic_vector(7 downto 0);
    signal uhd_data5        : std_logic_vector(7 downto 0);
    signal uhd_data6        : std_logic_vector(7 downto 0);
    signal uhd_data7        : std_logic_vector(7 downto 0);

    signal uhd_fvh_d1       : std_logic_vector(2 downto 0);
    signal out_start_wait   : std_logic_vector(2 downto 0);
    signal act_start_out    : std_logic;
    signal uhd_v_fe         : std_logic;
    signal uhd_eav          : std_logic;
    signal uhd_sav          : std_logic;   
    
    signal pixel_cnt_top    : std_logic_vector(11 downto 0);
    signal pixel_cnt_out    : std_logic_vector(11 downto 0);
    signal line_cnt_out     : std_logic_vector(11 downto 0);
    signal h_out            : std_logic;
    signal v_out            : std_logic;
    signal f_out            : std_logic;

    signal line_cnt_in      : std_logic_vector(11 downto 0);
    signal pixel_cnt_in     : std_logic_vector(11 downto 0);
    signal h_half           : std_logic;
    signal h_half_d1        : std_logic;
    signal vid_buff_wen_1   : std_logic;
    signal vid_buff_wen_2   : std_logic;
    signal vid_buff_wen     : tD1_x4;
    signal vid_buff_wdata   : tD80_x4;
    signal vid_buff_ren     : std_logic;
    signal vid_buff_rdata   : tD80_x4;
    signal vid_buff_full    : tD1_x4;
    signal vid_buff_alfull  : tD1_x4;
    signal vid_buff_empty   : tD1_x4;
    signal vid_buff_alempty : tD1_x4;
    signal vid_buff_over    : tD1_x4;
    signal vid_buff_under   : tD1_x4;
    
    signal buff_rd_cnt      : std_logic_vector(1 downto 0);
    signal vid_buff_rd      : std_logic;
    signal vid_buff_rd_d1   : std_logic;
    signal h_out_d1         : std_logic;
    signal h_out_d2         : std_logic;
    signal h_out_d3         : std_logic;
    signal v_out_d1         : std_logic;
    signal v_out_d2         : std_logic;
    signal v_out_d3         : std_logic;
    signal v_out_d4         : std_logic;
    signal vid_out          : tD96_x4;
    signal vid_out_sft      : tD80_x4;
    signal fvh_out          : std_logic_vector(2 downto 0);
    signal vid_out_trs      : tD96_x4;
    signal fvh_out_trs      : tD3_x4;
    signal fvh_out_trs0     : std_logic_vector(2 downto 0);
    
--    attribute mark_debug    : string;
--    attribute mark_debug of iUHD_CE             : signal is "true";
--    attribute mark_debug of iUHD_FVH            : signal is "true";
--    attribute mark_debug of uhd_data0           : signal is "true";
--    attribute mark_debug of uhd_data1           : signal is "true";
--    attribute mark_debug of uhd_data2           : signal is "true";
--    attribute mark_debug of uhd_data3           : signal is "true";
--    attribute mark_debug of uhd_data4           : signal is "true";
--    attribute mark_debug of uhd_data5           : signal is "true";
--    attribute mark_debug of uhd_data6           : signal is "true";
--    attribute mark_debug of uhd_data7           : signal is "true";
    
--    attribute mark_debug of out_start_wait      : signal is "true";
--    attribute mark_debug of act_start_out       : signal is "true";
--    attribute mark_debug of uhd_v_fe            : signal is "true";
--    attribute mark_debug of uhd_eav             : signal is "true";
--    attribute mark_debug of uhd_sav             : signal is "true";  
--    attribute mark_debug of pixel_cnt_out       : signal is "true";
--    attribute mark_debug of line_cnt_out        : signal is "true";
--    attribute mark_debug of h_out               : signal is "true";
--    attribute mark_debug of v_out               : signal is "true";
    
--    attribute mark_debug of line_cnt_in         : signal is "true";
--    attribute mark_debug of pixel_cnt_in        : signal is "true";
--    attribute mark_debug of h_half              : signal is "true";
--    attribute mark_debug of h_half_d1           : signal is "true";
--    attribute mark_debug of vid_buff_wen_1      : signal is "true";
--    attribute mark_debug of vid_buff_wen_2      : signal is "true";
--    attribute mark_debug of vid_buff_wen        : signal is "true";
--    attribute mark_debug of vid_buff_ren        : signal is "true";
--    attribute mark_debug of vid_buff_full       : signal is "true";
--    attribute mark_debug of vid_buff_alfull     : signal is "true";
--    attribute mark_debug of vid_buff_empty      : signal is "true";
--    attribute mark_debug of vid_buff_alempty    : signal is "true";
--    attribute mark_debug of vid_buff_over       : signal is "true";
--    attribute mark_debug of vid_buff_under      : signal is "true";
    
--    attribute mark_debug of buff_rd_cnt         : signal is "true";
--    attribute mark_debug of vid_buff_rd         : signal is "true";
--    attribute mark_debug of vid_buff_rd_d1      : signal is "true";
--    attribute mark_debug of h_out_d2            : signal is "true";
--    attribute mark_debug of v_out_d2            : signal is "true";
--    attribute mark_debug of vid_out             : signal is "true";
--    attribute mark_debug of h_out_d3            : signal is "true";
--    attribute mark_debug of v_out_d3            : signal is "true";
--    attribute mark_debug of fvh_out_trs0        : signal is "true";
--    attribute mark_debug of vid_out_trs         : signal is "true";
    
begin
    
    -- the following signals are for chipscope only
    uhd_data0   <= iUHD_DATA(11 downto 4);
    uhd_data1   <= iUHD_DATA(23 downto 16);
    uhd_data2   <= iUHD_DATA(35 downto 28);
    uhd_data3   <= iUHD_DATA(47 downto 40);
    uhd_data4   <= iUHD_DATA(59 downto 52);
    uhd_data5   <= iUHD_DATA(71 downto 64);
    uhd_data6   <= iUHD_DATA(83 downto 76);
    uhd_data7   <= iUHD_DATA(95 downto 88);
    
    -----------------------------------------------------------
    -- Output Timing Generation
    -----------------------------------------------------------
    -- generate output timing: align to the second line SAV of UHD active video area for 2SI mode (if aligned to the third line, the buffer 1&2 will be overflowed)
    --                         align to the third line SAV of UHD active video area for SQD mode (if aligned to the second line, the buffer 4 will be underflowed)
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iUHD_CE='1') then
                uhd_fvh_d1  <= iUHD_FVH;
                if (uhd_v_fe='1') then
                    out_start_wait  <= "000";
                elsif (out_start_wait="000" and uhd_eav='1') then
                    if (iMODE_SQ0_SI1='1') then
                        out_start_wait  <= "010";
                    else
                        out_start_wait  <= "001";
                    end if;
                elsif (out_start_wait="001" and uhd_eav='1') then
                    out_start_wait  <= "010";
                elsif (out_start_wait="010" and uhd_sav='1') then
                    out_start_wait  <= "011";
                elsif (out_start_wait="011") then
                    out_start_wait  <= "100";    -- hold here
                end if;
                
                if (out_start_wait="011") then
                    act_start_out   <= '1';
                else
                    act_start_out   <= '0';
                end if;
            end if;
        end if;
    end process;
    uhd_v_fe    <= (not iUHD_FVH(1)) and uhd_fvh_d1(1);
    uhd_eav     <= iUHD_FVH(0) and (not uhd_fvh_d1(0));
    uhd_sav     <= (not iUHD_FVH(0)) and uhd_fvh_d1(0);    
    
    -- output fvh
    pixel_cnt_top   <= conv_std_logic_vector(2750-1,12) when (iUHD_STD(3 downto 0)="0010" or iUHD_STD(3 downto 0)="0011") else  -- 23/24 fps
                       conv_std_logic_vector(2640-1,12) when (iUHD_STD(3 downto 0)="0101" or iUHD_STD(3 downto 0)="1001") else  -- 25/50 fps
                       conv_std_logic_vector(2200-1,12);  -- 29/30/59/60 fps
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iUHD_CE='1') then
                -- pixel counter: starts at SAV
                if (act_start_out='1') then
                    pixel_cnt_out   <= (others=>'0');
                elsif (pixel_cnt_out=pixel_cnt_top) then
                    pixel_cnt_out   <= (others=>'0');
                else
                    pixel_cnt_out   <= pixel_cnt_out + '1';
                end if;
                -- line counter: starts at EAV
                if (act_start_out='1') then
                    line_cnt_out    <= conv_std_logic_vector(1,12);
                elsif (pixel_cnt_out=conv_std_logic_vector(1920-1,12)) then
                    if (line_cnt_out=conv_std_logic_vector(1125,12)) then
                        line_cnt_out    <= conv_std_logic_vector(1,12);
                    else
                        line_cnt_out    <= line_cnt_out + '1';
                    end if;
                end if;
            end if;
        end if;
    end process;
    h_out   <= '0' when (iUHD_STD(7)='0' and pixel_cnt_out<=conv_std_logic_vector(1920-1,11)) else
               '0' when (iUHD_STD(7)='1' and pixel_cnt_out<=conv_std_logic_vector(2048-1,11)) else
               '1';
    v_out   <= '0' when line_cnt_out<=conv_std_logic_vector(1080,12) else '1';
    f_out   <= '0';

    -----------------------------------------------------------
    -- Quad Buffer
    -----------------------------------------------------------
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iUHD_CE='1') then
                if (uhd_v_fe='1') then
                    line_cnt_in <= conv_std_logic_vector(1,12);
                elsif (uhd_eav='1') then
                    line_cnt_in <= line_cnt_in + '1';
                end if;
            end if;
        end if;
    end process;
               
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iUHD_CE='1') then
                if (iUHD_FVH(0)='1') then
                    pixel_cnt_in    <= (others=>'0');
                else
                    pixel_cnt_in    <= pixel_cnt_in + '1';
                end if;
                h_half_d1   <= h_half;
            end if;
        end if;
    end process;
    h_half  <= '0' when (iUHD_STD(7)='0' and pixel_cnt_in<=conv_std_logic_vector(3840/8-1,12)) else
               '0' when (iUHD_STD(7)='1' and pixel_cnt_in<=conv_std_logic_vector(4096/8-1,12)) else
               '1';
               
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iUHD_CE='1') then
                vid_buff_wen_1      <= (not iUHD_FVH(0)) and (not iUHD_FVH(1)) and line_cnt_in(0);
                vid_buff_wen_2      <= (not iUHD_FVH(0)) and (not iUHD_FVH(1)) and (not line_cnt_in(0));
                if (iMODE_SQ0_SI1='1') then
                    vid_buff_wdata(0)(39 downto 0)  <= iUHD_DATA(95 downto 86) & iUHD_DATA(83 downto 74) & iUHD_DATA(71 downto 62) & iUHD_DATA(59 downto 50);
                    vid_buff_wdata(1)(39 downto 0)  <= iUHD_DATA(47 downto 38) & iUHD_DATA(35 downto 26) & iUHD_DATA(23 downto 14) & iUHD_DATA(11 downto 2);
                else
                    vid_buff_wdata(0)(79 downto 0)  <= iUHD_DATA(95 downto 86) & iUHD_DATA(83 downto 74) & iUHD_DATA(71 downto 62) & iUHD_DATA(59 downto 50) & 
                                                       iUHD_DATA(47 downto 38) & iUHD_DATA(35 downto 26) & iUHD_DATA(23 downto 14) & iUHD_DATA(11 downto 2);
                    vid_buff_wdata(1)(79 downto 0)  <= iUHD_DATA(95 downto 86) & iUHD_DATA(83 downto 74) & iUHD_DATA(71 downto 62) & iUHD_DATA(59 downto 50) & 
                                                       iUHD_DATA(47 downto 38) & iUHD_DATA(35 downto 26) & iUHD_DATA(23 downto 14) & iUHD_DATA(11 downto 2);
                end if;
            else
                vid_buff_wen_1      <= '0';
                vid_buff_wen_2      <= '0';
            end if;
        end if;
    end process;
    vid_buff_wen(0)     <= vid_buff_wen_1 and (iMODE_SQ0_SI1 or (not h_half_d1));
    vid_buff_wen(1)     <= vid_buff_wen_1 and (iMODE_SQ0_SI1 or h_half_d1);
    vid_buff_wen(2)     <= vid_buff_wen_2 and (iMODE_SQ0_SI1 or (not h_half_d1));
    vid_buff_wen(3)     <= vid_buff_wen_2 and (iMODE_SQ0_SI1 or h_half_d1);
    vid_buff_wdata(2)   <= vid_buff_wdata(0);
    vid_buff_wdata(3)   <= vid_buff_wdata(1);
    
    quad_buffer: for i in 0 to 3 generate
        
        -- The following explanation is suitable for 2SI mode
        -- the video buffer is 40b x 1024, for 1 1920p line
        -- when starts to read, the read speed is 1/2 of write speed (within one UHD line duration, it reads out 480 data while 960 data are writen in)
        -- ----------------------------------------------------------------------------------------
        -- valid data number in the the buffer 
        -- (refer to the UHD timing, take 1920p as example)
        -- ----------------------------------------------------------------------------------------
        --                      buffer 1    buffer 2    buffer 3    buffer 4
        --  end of line 1       960         960         0           0        (starts to read)
        --  end of line 2       480         480         480         480
        --  end of line 3       960         960         0           0
        --  end of line 4       480         480         480         480
        -- ---------------------------------------------------------------------------------------
        video_buffer: entity work.sync_fifo_top
        generic map(
            RAM_TYPE            => "block",
            FIFO_DEPTH_LOG2     => 10,          -- fifo_depth = (2**FIFO_DEPTH_LOG2)
            FIFO_WIDTH          => 80,     
            ALMOST_FULL_OFFSET  => 480,         -- offset to full status
            ALMOST_EMPTY_OFFSET => 480          -- offset to empty status
        )
        port map(
            iRST                => uhd_v_fe,
            iCLK                => iVID_CLK,
                   
            iWR_EN              => vid_buff_wen(i),          
            iWR_DIN             => vid_buff_wdata(i), 
     
            iRD_EN              => vid_buff_ren,    
            oRD_DOUT            => vid_buff_rdata(i),
            
            oFULL               => vid_buff_full(i),
            oALMOST_FULL        => vid_buff_alfull(i),
            oEMPTY              => vid_buff_empty(i),
            oALMOST_EMPTY       => vid_buff_alempty(i)
        );
        
        -- debug only
        process(iVID_CLK)
        begin
            if (iVID_CLK'event and iVID_CLK='1') then
                if (uhd_v_fe='1') then
                    vid_buff_over(i)    <= '0';
                elsif (vid_buff_full(i)='1' and vid_buff_wen(i)='1') then
                    vid_buff_over(i)    <= '1';
                end if;
                
                if (uhd_v_fe='1') then
                    vid_buff_under(i)   <= '0';
                elsif (vid_buff_empty(i)='1' and vid_buff_ren='1') then
                    vid_buff_under(i)   <= '1';
                end if;
            end if;
        end process;

    end generate quad_buffer;

    -----------------------------------------------------------
    -- Output Demultiplex
    -----------------------------------------------------------
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iUHD_CE='1') then
                if (h_out='0' and v_out='0') then
                    buff_rd_cnt <= buff_rd_cnt + '1';
                else
                    buff_rd_cnt <= "00";
                end if;
                if (h_out='0' and v_out='0') then
                    if (iMODE_SQ0_SI1='1' and buff_rd_cnt(0)='0') then
                        vid_buff_rd <= '1';
                    elsif (iMODE_SQ0_SI1='0' and buff_rd_cnt="00") then
                        vid_buff_rd <= '1';
                    else
                        vid_buff_rd <= '0';
                    end if;
                else
                    vid_buff_rd <= '0';
                end if;
                vid_buff_rd_d1  <= vid_buff_rd;
            end if;
        end if;
    end process;
    vid_buff_ren    <= vid_buff_rd and iUHD_CE;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iUHD_CE='1') then
                h_out_d1    <= h_out;
                h_out_d2    <= h_out_d1;
                h_out_d3    <= h_out_d2;
                v_out_d1    <= v_out;
                v_out_d2    <= v_out_d1;
                v_out_d3    <= v_out_d2;
                output_each_link: for i in 0 to 3 loop
                    if (h_out_d2='0' and v_out_d2='0') then
                        if (iMODE_SQ0_SI1='1') then
                            if (vid_buff_rd_d1='1') then
                                vid_out(i)(19 downto 0) <= vid_buff_rdata(i)(39 downto 20);
                            else
                                vid_out(i)(19 downto 0) <= vid_buff_rdata(i)(19 downto 0);
                            end if;
                        else
                            if (vid_buff_rd_d1='1') then
                                vid_out(i)(19 downto 0)     <= vid_buff_rdata(i)(79 downto 60);
                                vid_out_sft(i)(59 downto 0) <= vid_buff_rdata(i)(59 downto 0);
                            else
                                vid_out(i)(19 downto 0)     <= vid_out_sft(i)(59 downto 40);
                                vid_out_sft(i)(59 downto 0) <= vid_out_sft(i)(39 downto 0) & conv_std_logic_vector(0,20);
                            end if;
                        end if;
                    else
                        vid_out(i)(19 downto 0) <= "0001000000" & "1000000000";
                    end if;
                end loop;
            end if;
        end if;
    end process;
    fvh_out <= '0' & v_out_d3 & h_out_d3;
    
    -----------------------------------------------------------
    -- TRS Embedding
    -----------------------------------------------------------
    trs_emb_each_link: for i in 0 to 3 generate
        vid_trs_emb_inst: entity work.vid_trs_emb
        port map(
            iVID_CLK        => iVID_CLK,
            iVID_CE         => iUHD_CE,         -- 13.5M/74M/148M
            iVID_DATA       => vid_out(i),      -- 20b bus
            iVID_ALPHA      => (others=>'1'),
            iVID_FVH        => fvh_out,         -- H: active low for active video pixel
            iVID_STD_4K     => '0',
            iVID_STD_SD     => '0',
            oVID_DATA       => vid_out_trs(i),
            oVID_ALPHA      => open,
            oVID_FVH        => fvh_out_trs(i)
        );
    end generate trs_emb_each_link;
    fvh_out_trs0<= fvh_out_trs(0);
    oVID_STD    <= '0' & iUHD_STD(7) & "000" & iUHD_STD(3 downto 0);
    oVID_CE     <= iUHD_CE;
    oVID_FVH    <= fvh_out_trs0;       
    oVID_DATA(0)<= vid_out_trs(0)(19 downto 0);
    oVID_DATA(1)<= vid_out_trs(1)(19 downto 0);
    oVID_DATA(2)<= vid_out_trs(2)(19 downto 0);
    oVID_DATA(3)<= vid_out_trs(3)(19 downto 0);
    
end rtl;
