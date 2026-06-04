--*******************************************************************************************************************
-- Description:
-- 
--      Multiplex Quad Link 2SI/SQD format to an integrated UHD format
--          Support 3840p/4096p
--          The timing tolerance is +/-0.5 line to the reference timing
--
--      Note: the output V flag is altered at SAV point, be careful to use it !
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/02/06  ZK          Initial version
--  1.2     2018/03/16  ZK          Generate FVH internally
--  1.3     2018/04/14  ZK          Update the ports of video_info 
--  1.4     2018/04/26  ligx        Add iVID_STD_MATCH port for mask input video standard mismatch with proc standard
--  1.5     2018/07/02  ZK          Latch v_out_d2 instead of v_out_d3 at sav_trs point to avoid the first active line is missed
--  1.6     2018/10/10  ZK          Report presence status even though all links are mismatched format
--  1.7     2019/03/12  ZK          Support procesing for both 2SI mode and SQD mode
--                                  Carry all low 8 bits for oUHD_STD to avoid capturing corrupted when video format is mismatched
-- 1.8      2020/04/08  ligx        Add port oVID_UHD_LINK_FVH
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.array_data_pkg.all;

entity quad_link_2si_multiplex is
port (
    ------------------------------------------------------------
    -- Inputs
    ------------------------------------------------------------
    -- Mode
    iMODE_SQ0_SI1       : in    std_logic;                  -- SQ mode (0) or 2SI mode (1)    
    -- Video
    iVID_CLK            : in    std_logic;                  -- all the input channels should be drived by the same clock 
    iVID_CE             : in    tD1_x4;               
    iVID_DATA           : in    tD20_x4;                      -- Y & C
    iVID_PRES           : in    tD1_x4;
    iVID_STD            : in    tD9_x4;
    iVID_STD_MATCH      : in    tD1_x4;
    ------------------------------------------------------------
    -- Outputs
    ------------------------------------------------------------
    oVID_UHD_LINK_FVH   : out   std_logic_vector(2 downto 0);
    
    oUHD_CE             : out   std_logic;
    oUHD_DATA           : out   std_logic_vector(95 downto 0);  -- Y0 & Cb0 & Y1 & Cr0 & Y2 & Cb2 & Y3 & Cr2
    oUHD_FVH            : out   std_logic_vector(2 downto 0);
    oUHD_PRES           : out   std_logic;
    oUHD_STD            : out   std_logic_vector(8 downto 0);
    ------------------------------------------------------------
    -- Timing Status
    ------------------------------------------------------------
    oPHASE_STATUS       : out   std_logic_vector(7 downto 0)    -- 2b for each channel. "00" phase is fine; "01": phase is delayed; "10": phase is advanced  
);
end quad_link_2si_multiplex;

architecture rtl of quad_link_2si_multiplex is
    
    signal vin_data         : tD96_x4;
    signal vin_fvh          : tD3_x4;
    
    signal no_valid_source  : std_logic;        
    signal vid_ce_mux       : std_logic;
    signal vid_fvh_mux      : std_logic_vector(2 downto 0);
    signal vid_pres_mux     : std_logic;
    signal vid_std_mux      : std_logic_vector(8 downto 0);
    
    signal vid_fvh_mux_d1   : std_logic_vector(2 downto 0);
    signal act_start        : std_logic;
    signal act_start_ast    : std_logic;
    signal act_start_ast_d1 : std_logic;
    signal act_start_out    : std_logic;
    signal eav_flag         : std_logic;
    
    signal pixel_cnt_top    : std_logic_vector(10 downto 0);
    signal pixel_cnt_out    : std_logic_vector(10 downto 0);
    signal line_cnt_out     : std_logic_vector(11 downto 0);
    signal h_out            : std_logic;
    signal v_out            : std_logic;
    signal f_out            : std_logic;

    signal vid_fvh_d1       : tD3_x4;
    signal vid_buff_rst     : tD1_x4;
    signal vid_act_area     : tD1_x4;
    signal vid_buff_wdata   : tD80_x4;
    signal vid_buff_sft_cnt : tD2_x4;
    signal vid_buff_wen     : tD1_x4;
    signal vid_buff_ren     : tD1_x4;   
    signal vid_buff_rdata   : tD80_x4;
    signal vid_buff_full    : tD1_x4;
    signal vid_buff_empty   : tD1_x4;
    signal vid_buff_over    : tD1_x4;
    signal vid_buff_over_q  : tD1_x4;
    signal vid_buff_under   : tD1_x4;
    signal vid_buff_under_q : tD1_x4;

    signal vid_buff_rd      : std_logic;
    signal vid_buff_rd_d2   : std_logic;
    signal h_half           : std_logic;
    signal h_half_d1        : std_logic;     
    signal h_half_d2        : std_logic;
    
    signal h_out_d1         : std_logic;
    signal h_out_d2         : std_logic;
    signal h_out_d3         : std_logic;
    signal v_out_d1         : std_logic;
    signal v_out_d2         : std_logic;
    signal v_out_d3         : std_logic;
    signal vid_out          : std_logic_vector(79 downto 0);
    signal sav_trs          : std_logic;
    signal eav_trs          : std_logic;
    signal h_out_d4         : std_logic;
    signal v_out_d4         : std_logic;
    signal vid_out_trs      : std_logic_vector(79 downto 0);
    
--    attribute mark_debug    : string;
    
--    attribute mark_debug of iVID_PRES       : signal is "true";
--    attribute mark_debug of vin_fvh         : signal is "true";
--    attribute mark_debug of vid_ce_mux      : signal is "true";
--    attribute mark_debug of vid_fvh_mux     : signal is "true";
--    attribute mark_debug of vid_pres_mux    : signal is "true";
--    attribute mark_debug of vid_std_mux     : signal is "true";
--    attribute mark_debug of act_start       : signal is "true";
--    attribute mark_debug of eav_flag        : signal is "true";
--    attribute mark_debug of act_start_ast   : signal is "true";
--    attribute mark_debug of act_start_out   : signal is "true";
--    attribute mark_debug of pixel_cnt_out   : signal is "true";
--    attribute mark_debug of line_cnt_out    : signal is "true";
--    attribute mark_debug of h_out           : signal is "true";
--    attribute mark_debug of v_out           : signal is "true";

--    attribute mark_debug of vid_buff_rst    : signal is "true";
--    attribute mark_debug of vid_act_area    : signal is "true";
--    attribute mark_debug of vid_buff_sft_cnt: signal is "true";
--    attribute mark_debug of vid_buff_wen    : signal is "true";
--    attribute mark_debug of vid_buff_ren    : signal is "true"; 
--    attribute mark_debug of vid_buff_full   : signal is "true";
--    attribute mark_debug of vid_buff_empty  : signal is "true";
--    attribute mark_debug of vid_buff_over   : signal is "true";
--    attribute mark_debug of vid_buff_under  : signal is "true";

--    attribute mark_debug of vid_buff_rd     : signal is "true";
--    attribute mark_debug of h_half          : signal is "true";
--    attribute mark_debug of h_half_d1       : signal is "true";
--    attribute mark_debug of h_half_d2       : signal is "true";
    
--    attribute mark_debug of h_out_d2        : signal is "true";
--    attribute mark_debug of v_out_d2        : signal is "true";
--    attribute mark_debug of vid_buff_rd_d2  : signal is "true";
    
--    attribute mark_debug of h_out_d3        : signal is "true";
--    attribute mark_debug of v_out_d3        : signal is "true";
--    attribute mark_debug of vid_out         : signal is "true";
--    attribute mark_debug of sav_trs         : signal is "true";
--    attribute mark_debug of eav_trs         : signal is "true";
    
--    attribute mark_debug of h_out_d4        : signal is "true";
--    attribute mark_debug of v_out_d4        : signal is "true";
--    attribute mark_debug of vid_out_trs     : signal is "true";
    
begin

    -----------------------------------------------------------
    -- FVH Slicing
    -----------------------------------------------------------
    video_fvh_grp: for i in 0 to 3 generate
        video_fvh_slice: entity work.video_info
        generic map(
            gSD_BUS_20b => '0'    -- '0': 27MHz with 10b; '1':13.5MHz with 20b
        )
        port map(
            iSTD_4K     => '0',
            iSTD_SD     => '0',
            iCLK        => iVID_CLK,
            iCLK_EN     => iVID_CE(i),                     -- 27M(13.5MHz)/74M/148M
            iVID_IN     => (conv_std_logic_vector(0,96-20) & iVID_DATA(i)),
            iALPHA_IN   => (others=>'0'),
            oVID_OUT    => vin_data(i),
            oALPHA_OUT  => open,
            oVID_YnC    => open,
            oVID_TRS    => open,
            oVID_FVH    => vin_fvh(i)
        );
    end generate video_fvh_grp;
    
    -----------------------------------------------------------
    -- Output Timing Generation
    -----------------------------------------------------------
    -- timing selection
    no_valid_source <= not ((iVID_PRES(0) and iVID_STD_MATCH(0)) or
                           (iVID_PRES(1) and iVID_STD_MATCH(1)) or
                           (iVID_PRES(2) and iVID_STD_MATCH(2)) or
                           (iVID_PRES(3) and iVID_STD_MATCH(3)));
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_PRES(0)='1') and ((iVID_STD_MATCH(0) or no_valid_source) = '1') then
                vid_ce_mux  <= iVID_CE(0);
                vid_fvh_mux <= vin_fvh(0);
                vid_pres_mux<= '1';
                vid_std_mux <= iVID_STD(0);
            elsif (iVID_PRES(1)='1') and ((iVID_STD_MATCH(1) or no_valid_source) = '1') then
                vid_ce_mux  <= iVID_CE(1);
                vid_fvh_mux <= vin_fvh(1);
                vid_pres_mux<= '1';
                vid_std_mux <= iVID_STD(1);
            elsif (iVID_PRES(2)='1') and ((iVID_STD_MATCH(2) or no_valid_source) = '1') then
                vid_ce_mux  <= iVID_CE(2);
                vid_fvh_mux <= vin_fvh(2);
                vid_pres_mux<= '1';
                vid_std_mux <= iVID_STD(2);
            elsif (iVID_PRES(3)='1') and ((iVID_STD_MATCH(3) or no_valid_source)= '1') then
                vid_ce_mux  <= iVID_CE(3);
                vid_fvh_mux <= vin_fvh(3);
                vid_pres_mux<= '1';
                vid_std_mux <= iVID_STD(3);
            else
                vid_ce_mux  <= '0';
                vid_fvh_mux <= "000";
                vid_pres_mux<= '0';
                vid_std_mux <= (others=>'0');
            end if;
        end if;
    end process;
    
    oVID_UHD_LINK_FVH   <= vid_fvh_mux;
    
    -- generate output timing: delay one line
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (vid_ce_mux='1') then
                vid_fvh_mux_d1  <= vid_fvh_mux;
                if (act_start='1') then
                    act_start_ast   <= '1';
                elsif (eav_flag='1') then
                    act_start_ast   <= '0';
                end if;
                
                act_start_ast_d1<= act_start_ast;
                act_start_out   <= (not act_start_ast) and act_start_ast_d1;
            end if;
        end if;
    end process;
    act_start   <= (not vid_fvh_mux(1)) and vid_fvh_mux_d1(1);
    eav_flag    <= vid_fvh_mux(0) and (not vid_fvh_mux_d1(0));
    
    -- output fvh
    pixel_cnt_top   <= conv_std_logic_vector(5500/4-1,11) when (vid_std_mux(3 downto 0)="0010" or vid_std_mux(3 downto 0)="0011") else  -- 23/24 fps
                       conv_std_logic_vector(5280/4-1,11) when (vid_std_mux(3 downto 0)="0101" or vid_std_mux(3 downto 0)="1001") else  -- 25/50 fps
                       conv_std_logic_vector(4400/4-1,11);  -- 29/30/59/60 fps
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (vid_ce_mux='1') then
                if (act_start_out='1') then
                    pixel_cnt_out   <= (others=>'0');
                    line_cnt_out    <= conv_std_logic_vector(1,12);
                elsif (pixel_cnt_out=pixel_cnt_top) then
                    pixel_cnt_out   <= (others=>'0');
                    line_cnt_out    <= line_cnt_out + '1';
                else
                    pixel_cnt_out   <= pixel_cnt_out + '1';
                end if;
            end if;
        end if;
    end process;
    h_out   <= '0' when (vid_std_mux(7)='0' and pixel_cnt_out<=conv_std_logic_vector(3840/4-1,11)) else
               '0' when (vid_std_mux(7)='1' and pixel_cnt_out<=conv_std_logic_vector(4096/4-1,11)) else
               '1';
    v_out   <= '0' when line_cnt_out<=conv_std_logic_vector(2160,12) else '1';
    f_out   <= '0';

    -----------------------------------------------------------
    -- Input Buffer
    -----------------------------------------------------------
    quad_input_buffer: for i in 0 to 3 generate
    
        -- buffer reset at falling edge of V (EAV) 
        process(iVID_CLK)
        begin
            if (iVID_CLK'event and iVID_CLK='1') then
                if (iVID_CE(i)='1') then
                    vid_fvh_d1(i)   <= vin_fvh(i);
                end if;
            end if;
        end process;
        vid_buff_rst(i) <= (not vin_fvh(i)(1)) and vid_fvh_d1(i)(1);
        
        -- data multiplex
        vid_act_area(i) <= (not vin_fvh(i)(0)) and (not vin_fvh(i)(1));
        process(iVID_CLK)
        begin
            if (iVID_CLK'event and iVID_CLK='1') then
                if (iVID_CE(i)='1') then
                    if (iVID_PRES(i)='0') then
                        vid_buff_wdata(i)   <= "0001000000" & "1000000000" & "0001000000" & "1000000000" &
                                               "0001000000" & "1000000000" & "0001000000" & "1000000000";
                        vid_buff_wen(i)     <= '1';
                    elsif (vid_act_area(i)='1') then
                        vid_buff_sft_cnt(i) <= vid_buff_sft_cnt(i) + '1';
                        if (iMODE_SQ0_SI1='1') then -- 2SI mode
                            vid_buff_wdata(i)(39 downto 0)  <= vid_buff_wdata(i)(19 downto 0) & vin_data(i)(19 downto 0);
                            if (vid_buff_sft_cnt(i)(0)='1') then
                                vid_buff_wen(i) <= '1';
                            else
                                vid_buff_wen(i) <= '0';
                            end if;
                        else                        -- SQD mode
                            vid_buff_wdata(i)(79 downto 0)  <= vid_buff_wdata(i)(59 downto 0) & vin_data(i)(19 downto 0);
                            if (vid_buff_sft_cnt(i)="11") then
                                vid_buff_wen(i) <= '1';
                            else
                                vid_buff_wen(i) <= '0';
                            end if;
                        end if;
                    else
                        vid_buff_sft_cnt(i) <= "00";
                        vid_buff_wen(i)     <= '0';
                    end if;
                else
                    vid_buff_wen(i) <= '0';
                end if;
            end if;
        end process;
        
        -- The following explanation is suitable for 2SI processing. The mechansim for SQD is simliar
        -- the video buffer is 80b x 2048, for 2 1920p lines (2SI mode use lower 40b only).
        -- when starts to read, the read speed is twice of write speed (within one UHD line duration, it reads out 960 data while 480 data are writen in)
        -- each buffer has 480 data as a pool, this is to tolerate timing difference up-to +/-0.5 line among each link
        -- ----------------------------------------------------------------------------------------
        -- valid data number in the the buffer 
        -- (refer to the UHD timing, take 1920 pixels as example, assume all links are exactly phase aligned)
        -- ----------------------------------------------------------------------------------------
        --                      buffer 1    buffer 2    buffer 3    buffer 4
        --  act_start_out='1'   960         960         960         960
        --  end of line 1       480         480         1440        1440 
        --  end of line 2       960         960         960         960
        --  end of line 3       480         480         1440        1440
        --  end of line 4       960         960         960         960
        -- ---------------------------------------------------------------------------------------
        video_buffer: entity work.sync_fifo_top
        generic map(
            RAM_TYPE            => "block",
            FIFO_DEPTH_LOG2     => 11,          -- fifo_depth = (2**FIFO_DEPTH_LOG2)
            FIFO_WIDTH          => 80,     
            ALMOST_FULL_OFFSET  => 4,           -- offset to full status
            ALMOST_EMPTY_OFFSET => 4            -- offset to empty status
        )
        port map(
            iRST                => vid_buff_rst(i),
            iCLK                => iVID_CLK,
                   
            iWR_EN              => vid_buff_wen(i),          
            iWR_DIN             => vid_buff_wdata(i), 
     
            iRD_EN              => vid_buff_ren(i),    
            oRD_DOUT            => vid_buff_rdata(i),
            
            oFULL               => vid_buff_full(i),
            oALMOST_FULL        => open,
            oEMPTY              => vid_buff_empty(i),
            oALMOST_EMPTY       => open
        );
        
        -- status detection
        process(iVID_CLK)
        begin
            if (iVID_CLK'event and iVID_CLK='1') then
                if (iVID_CE(i)='1' and vid_buff_rst(i)='1') then
                    vid_buff_over(i)    <= '0';
                    vid_buff_over_q(i)  <= vid_buff_over(i);
                elsif (vid_buff_full(i)='1' and vid_buff_wen(i)='1') then
                    vid_buff_over(i)    <= '1';
                end if;
            end if;
        end process;
        
        process(iVID_CLK)
        begin
            if (iVID_CLK'event and iVID_CLK='1') then
                if (vid_ce_mux='1' and act_start_out='1') then
                    vid_buff_under(i)   <= '0';
                    vid_buff_under_q(i) <= vid_buff_under(i);
                elsif (vid_buff_empty(i)='1' and vid_buff_ren(i)='1') then
                    vid_buff_under(i)    <= '1';
                end if;
            end if;
        end process;
        
        -- 2b for each channel. "00" phase is fine; "01": phase is delayed; "10": phase is advanced; "11": unexpected (error)
        oPHASE_STATUS(2*i)  <= (not iVID_PRES(i)) or vid_buff_under_q(i);
        oPHASE_STATUS(2*i+1)<= (not iVID_PRES(i)) or vid_buff_over_q(i);
    end generate quad_input_buffer;

    -----------------------------------------------------------
    -- Output Control
    -----------------------------------------------------------
    h_half  <= '0' when (vid_std_mux(7)='0' and pixel_cnt_out<=conv_std_logic_vector(3840/8-1,11)) else
               '0' when (vid_std_mux(7)='1' and pixel_cnt_out<=conv_std_logic_vector(4096/8-1,11)) else
               '1';
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (vid_ce_mux='1') then
                if (h_out='0' and v_out='0') then
                    vid_buff_rd <= '1';
                else
                    vid_buff_rd <= '0';
                end if;
                vid_buff_rd_d2  <= vid_buff_rd;
                h_half_d1       <= h_half;      -- timing aligned to vid_buff_rd
                h_half_d2       <= h_half_d1;   -- timing aligned to vid_buff_rd_d2
            end if;
        end if;
    end process;
    vid_buff_ren(0) <= vid_ce_mux and vid_buff_rd and line_cnt_out(0) and (iMODE_SQ0_SI1 or (not h_half_d1));
    vid_buff_ren(1) <= vid_ce_mux and vid_buff_rd and line_cnt_out(0) and (iMODE_SQ0_SI1 or h_half_d1);
    vid_buff_ren(2) <= vid_ce_mux and vid_buff_rd and (not line_cnt_out(0)) and (iMODE_SQ0_SI1 or (not h_half_d1));
    vid_buff_ren(3) <= vid_ce_mux and vid_buff_rd and (not line_cnt_out(0)) and (iMODE_SQ0_SI1 or h_half_d1);
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (vid_ce_mux='1') then
                h_out_d1    <= h_out;
                h_out_d2    <= h_out_d1;
                h_out_d3    <= h_out_d2;
                v_out_d1    <= v_out;
                v_out_d2    <= v_out_d1;
                v_out_d3    <= v_out_d2;
                if (h_out_d2='0' and v_out_d2='0') then
                    if (iMODE_SQ0_SI1='1') then
                        if (vid_buff_rd_d2='1' and line_cnt_out(0)='1') then
                            vid_out <= vid_buff_rdata(0)(39 downto 0) & vid_buff_rdata(1)(39 downto 0) ;
                        elsif (vid_buff_rd_d2='1' and line_cnt_out(0)='0') then
                            vid_out <= vid_buff_rdata(2)(39 downto 0)  & vid_buff_rdata(3)(39 downto 0) ;
                        end if;
                    else
                        if (vid_buff_rd_d2='1' and line_cnt_out(0)='1' and h_half_d2='0') then
                            vid_out <= vid_buff_rdata(0);
                        elsif (vid_buff_rd_d2='1' and line_cnt_out(0)='1' and h_half_d2='1') then
                            vid_out <= vid_buff_rdata(1);    
                        elsif (vid_buff_rd_d2='1' and line_cnt_out(0)='0' and h_half_d2='0') then
                            vid_out <= vid_buff_rdata(2);
                        else
                            vid_out <= vid_buff_rdata(3);
                        end if;
                    end if;
                else
                    vid_out <= "0001000000" & "1000000000" & "0001000000" & "1000000000" &
                               "0001000000" & "1000000000" & "0001000000" & "1000000000";
                end if;
            end if;
        end if;
    end process;
    
    -----------------------------------------------------------
    -- TRS Embedding
    -----------------------------------------------------------
    sav_trs <= (not h_out_d2) and h_out_d3;     -- one clock ahead
    eav_trs <= h_out_d3 and (not h_out_d4);
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (vid_ce_mux='1') then
                h_out_d4    <= h_out_d3;
                v_out_d4    <= v_out_d3;
                if (sav_trs='1') then
                    vid_out_trs <= "1111111111" & "1111111111" & 
                                   "0000000000" & "0000000000" &
                                   "0000000000" & "0000000000" & 
                                   ('1' & '0' & v_out_d2 & '0' & "000000") & ('1' & '0' & v_out_d2 & '0' & "000000");
                elsif (eav_trs='1') then
                    vid_out_trs <= "1111111111" & "1111111111" & 
                                   "0000000000" & "0000000000" &
                                   "0000000000" & "0000000000" & 
                                   ('1' & '0' & v_out_d3 & '1' & "000000") & ('1' & '0' & v_out_d3 & '1' & "000000");
                else
                    vid_out_trs <= vid_out;
                end if;
            end if;
        end if;
    end process;
  
    -- latch out
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then  
            oUHD_CE     <= vid_ce_mux;
            oUHD_DATA   <= vid_out_trs(79 downto 70) & "00" & vid_out_trs(69 downto 60) & "00" &
                           vid_out_trs(59 downto 50) & "00" & vid_out_trs(49 downto 40) & "00" &
                           vid_out_trs(39 downto 30) & "00" & vid_out_trs(29 downto 20) & "00" &
                           vid_out_trs(19 downto 10) & "00" & vid_out_trs(9 downto 0) & "00";
            oUHD_FVH    <= '0' & v_out_d4 & h_out_d4;
            oUHD_PRES   <= vid_pres_mux;
            oUHD_STD    <= '1' & vid_std_mux(7 downto 0);  -- pass all info for downstream to correctly assert black signals when video standard is mismatched
        end if;
    end process;
    
end rtl;
