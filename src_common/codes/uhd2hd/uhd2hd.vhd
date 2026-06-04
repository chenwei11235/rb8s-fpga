--*******************************************************************************************************************
-- Description:
--      Sample 1/4 pixels for converting UHD to HD
--      Support both SQD and 2SI mode
--          for 2SI mode, automatically pick the present link
--
--      Phase Requirement for Link 2/3/4 relative to Link 1 (for SQD mode only)
--     (the requirement is based on the read timing control,buffer depth and buffer reset point)
--      Link 2: -0.5 line ~ + 1 line
--      Link 3: - 1 line ~ + 1.5 line
--      Link 4: - 1 line ~ + 1 line
--
--      Note: if converting to 1080i format or downgrade to half frame rate, the audio stream is corrupted. 
--            Meanwhile if UHD is SQD, the "interlace mode" of the capturing channel must be "Field" (revised on 2019/02/23)
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/10/02  ZK          Initial version
--  1.2     2019/01/15  ZK          Support converting to 1080i format
--  1.3     2019/02/22  ZK          Support half frame rate conversion
--  1.4     2019/02/24  ZK          Correct the mechanism for converting to 1080i from SQD format
--  1,5     2025/03/17  CW          Add module UHD2HD_2SI
--*******************************************************************************************************************

library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

library work;
use work.array_data_pkg.all;
use work.smpte_4k_pkg.all;

entity uhd2hd is
port(
    iVID_CLK    : in    std_logic;                      -- all links share the same master clock
    iSQD_MODE   : in    std_logic;                      -- '0' for 2SI mode; '1': for SDQ mode
    iUHD_PRES   : in    tD1_x4;
    iUHD_STD    : in    tD9_x4;
    iUHD_CE     : in    tD1_x4;
    iUHD_DATA   : in    tD20_x4;
    iHD_P2I_EN  : in    std_logic;                      -- '1' to convert to 1080i format
    iHD_HALF_FR : in    std_logic;                      -- '1' to down grade frame rate into half
    oHD_PRES    : out   std_logic;
    oHD_STD     : out   std_logic_vector(8 downto 0);
    oHD_CE      : out   std_logic;
    oHD_DATA    : out   std_logic_vector(19 downto 0)
);
end uhd2hd;

architecture rtl of uhd2hd is
    
    type tBUFF_DEPTH_x4 is array (0 to 3) of integer;
    constant cBUFF_DEPTH    : tBUFF_DEPTH_x4:=(10,10,11,11);
    constant cBLACK_Y       : std_logic_vector(9 downto 0):="0001000000";
    constant cBLACK_C       : std_logic_vector(9 downto 0):="1000000000";
    
    signal uhd_data         : tD96_x4;
    signal uhd_fvh          : tD3_x4;
    signal uhd_h_d0         : tD1_x4;
    signal uhd_h_d1         : tD1_x4;
    signal uhd_h_up         : tD1_x4;
    signal uhd_h_dn         : tD1_x4;
    signal uhd_pxl_cnt      : tD2_x4;
    signal uhd_v_d0         : tD1_x4;
    signal uhd_v_d1         : tD1_x4;
    signal uhd_v_up         : tD1_x4;
    signal uhd_ln_cnt       : tD1_x4;
    signal v_dly_cnt        : tD2_x4;
    
    signal buff_rst         : tD1_x4;
    signal buffer_wen       : tD1_x4;
    signal buffer_wdata     : tD16_x4;
    signal buffer_ren       : tD1_x4;
    signal buffer_rdata     : tD16_x4;
    signal buffer_full      : tD1_x4;
    signal buffer_empty     : tD1_x4;
    signal bufferH_rst      : std_logic;
    signal bufferH_rst_dly  : std_logic_vector(7 downto 0);
    signal bufferH_wen      : std_logic;   
    signal bufferH_wdata    : std_logic_vector(19 downto 0);
    signal bufferH_ren      : std_logic;     
    signal bufferH_rdata    : std_logic_vector(19 downto 0);
        
    signal base_std         : std_logic_vector(8 downto 0);
    signal base_ce          : std_logic;
    signal base_fvh         : std_logic_vector(2 downto 0);
    signal base_fvh_d1      : std_logic_vector(2 downto 0);
    signal base_v_dly       : std_logic;
    signal base_h_up        : std_logic;
 
    signal hd_ce            : std_logic;
    signal hd_fvh           : std_logic_vector(2 downto 0);
    signal hd_fvh_d1        : std_logic_vector(2 downto 0);
    signal hd_fvh_d2        : std_logic_vector(2 downto 0);
    signal hd_fvh_d3        : std_logic_vector(2 downto 0);
    signal hd_h_up          : std_logic;
    signal hd_pxl_cnt       : std_logic_vector(10 downto 0);
    signal hd_ln_cnt        : std_logic;
    signal buff_rd          : tD1_x4;
    signal buff_rd_d1       : tD1_x4;
    signal buff_hanc_rd     : std_logic;
    signal buff_hanc_rd_d1  : std_logic;
    
    signal hd_v_up          : std_logic;
    signal frame_active     : std_logic;
    signal hd_mux_ce        : std_logic;
    signal hd_mux_data      : std_logic_vector(19 downto 0);
    signal hd_mux_fvh       : std_logic_vector(2 downto 0);
    signal hd_sqd_data      : std_logic_vector(95 downto 0);
    
    signal hd_std_out       : std_logic_vector(8 downto 0);
    signal hd_ce_out        : std_logic;
    signal hd_data_out      : std_logic_vector(19 downto 0);
    
--    attribute mark_debug    : string;
--    attribute mark_debug of uhd_fvh         : signal is "true";
--    attribute mark_debug of uhd_h_d0        : signal is "true";
--    attribute mark_debug of uhd_h_up        : signal is "true";
--    attribute mark_debug of uhd_pxl_cnt     : signal is "true";
--    attribute mark_debug of uhd_v_d0        : signal is "true";
--    attribute mark_debug of uhd_v_up        : signal is "true";
--    attribute mark_debug of uhd_ln_cnt      : signal is "true";
--    attribute mark_debug of v_dly_cnt       : signal is "true";
        
--    attribute mark_debug of buff_rst        : signal is "true";
--    attribute mark_debug of buffer_wen      : signal is "true";
--    attribute mark_debug of buffer_wdata    : signal is "true";
--    attribute mark_debug of buffer_ren      : signal is "true";
--    attribute mark_debug of buffer_rdata    : signal is "true";
--    attribute mark_debug of buffer_full     : signal is "true";
--    attribute mark_debug of buffer_empty    : signal is "true";
    
--    attribute mark_debug of base_fvh        : signal is "true";
--    attribute mark_debug of base_fvh_d1     : signal is "true";
--    attribute mark_debug of base_h_up       : signal is "true";
--    attribute mark_debug of hd_ce           : signal is "true";
--    attribute mark_debug of hd_fvh          : signal is "true";
--    attribute mark_debug of hd_h_up         : signal is "true";
--    attribute mark_debug of hd_pxl_cnt      : signal is "true";
--    attribute mark_debug of hd_ln_cnt       : signal is "true";
--    attribute mark_debug of buff_rd         : signal is "true";
--    attribute mark_debug of buff_rd_d1      : signal is "true";
--    attribute mark_debug of hd_mux_data     : signal is "true";
--    attribute mark_debug of hd_mux_fvh      : signal is "true";
    
begin

    -------------------------------------------------------------------------
    -- Input Side
    -------------------------------------------------------------------------
    input_side: for i in 0 to 3 generate
        video_info_inst: entity work.video_info
        generic map(
            gSD525_CRRCT=> '0',   -- '1' enable SD525 VANC correction block
            gSD525_MODE => '0',   -- '0': 480 active lines; '1': 487 active lines
            gSD_BUS_20b => '0'    -- '0': 27MHz with 10b; '1':13.5MHz with 20b
            )
        port map(
            iSTD_4K     => '0',
            iSTD_SD     => '0',
            iCLK        => iVID_CLK,
            iCLK_EN     => iUHD_CE(i),                    -- 27M(13.5MHz)/74M/148M
            iVID_IN     => (conv_std_logic_vector(0,96-20) & iUHD_DATA(i)),
            iALPHA_IN   => (others=>'0'),
            oVID_OUT    => uhd_data(i),
            oALPHA_OUT  => open,
            oVID_YnC    => open,
            oVID_TRS    => open,
            oVID_FVH    => uhd_fvh(i)
        );
        
        uhd_h_d0(i) <= uhd_fvh(i)(0);
        uhd_h_up(i) <= uhd_h_d0(i) and (not uhd_h_d1(i));
        uhd_h_dn(i) <= uhd_h_d1(i) and (not uhd_h_d0(i));
        process(iVID_CLK)
        begin
            if (iVID_CLK'event and iVID_CLK='1') then
                if (iUHD_CE(i)='1') then
                    if (uhd_h_d0(i)='1') then  -- HANC
                        uhd_pxl_cnt(i)  <= "00";
                    else
                        uhd_pxl_cnt(i)  <= uhd_pxl_cnt(i) + '1';
                    end if;                    
                    uhd_h_d1(i) <= uhd_h_d0(i);
                end if;
            end if;
        end process;
        
        uhd_v_d0(i) <= uhd_fvh(i)(1);
        uhd_v_up(i) <= uhd_v_d0(i) and (not uhd_v_d1(i));
        process(iVID_CLK)
        begin
            if (iVID_CLK'event and iVID_CLK='1') then
                if (iUHD_CE(i)='1') then
                    if (uhd_v_d0(i)='1') then   -- VANC
                        uhd_ln_cnt(i)   <= '0';
                    elsif (uhd_h_up(i)='1') then    -- note: uhd_h_up is aligned to uhd_h_d0 and uhd_ln_cnt will alter after EAV, therefore for the first active line, uhd_ln_cnt is '1'
                        uhd_ln_cnt(i)   <= not uhd_ln_cnt(i);
                    end if;
                    uhd_v_d1(i) <= uhd_v_d0(i);
                end if;
            end if;
        end process;
        
        -- assert buffer reset (1 line delayed from uhd_v_up, and trigger at SAV)
        process(iVID_CLK)
        begin
            if (iVID_CLK'event and iVID_CLK='1') then
                if (iUHD_CE(i)='1') then
                    if (uhd_v_up(i)='1') then
                        v_dly_cnt(i)    <= "00";
                    elsif (uhd_h_dn(i)='1' and v_dly_cnt(i)/="11") then
                        v_dly_cnt(i)    <= v_dly_cnt(i) + '1';
                    end if;
                end if;
            end if;
        end process;
        buff_rst(i) <= uhd_h_dn(i) and v_dly_cnt(i)(1) and (not v_dly_cnt(i)(0));
        
        -- assert buffer wen
        process(iVID_CLK)
        begin
            if (iVID_CLK'event and iVID_CLK='1') then
                if (iUHD_CE(i)='1') then
                    if (uhd_v_d0(i)='0' and uhd_h_d0(i)='0' and uhd_ln_cnt(i)='1' and uhd_pxl_cnt(i)(1)='0') then
                        buffer_wen(i)   <= '1';
                        buffer_wdata(i) <= uhd_data(i)(19 downto 12) & uhd_data(i)(9 downto 2); -- for saving BRAM resources, here only reserved 8 bits for Y and C
                    else
                        buffer_wen(i)   <= '0';
                    end if;
                else
                    buffer_wen(i)   <= '0';
                end if;
            end if;
        end process;
        
        -- video buffer
        -- for link 1/2, the buffer depth should be at least 960; 
        -- for link 3, the buffer depth should be at least (960+4) 
        -- for link 4, the buffer depth should be at least (960+480+4)
        --  where the number 4 is the timing delay of H from out side to input side
        uhd2hd_vid_buffer: entity work.sync_fifo_top
        generic map(
            RAM_TYPE            => "block",
            FIFO_DEPTH_LOG2     => cBUFF_DEPTH(i),
            FIFO_WIDTH          => 16,      
            ALMOST_FULL_OFFSET  => 2,
            ALMOST_EMPTY_OFFSET => 2
        )
        port map(
            iRST             => buff_rst(i),
            iCLK            => iVID_CLK,
                   
            iWR_EN          => buffer_wen(i),    
            iWR_DIN         => buffer_wdata(i),
     
            iRD_EN          => buffer_ren(i),   
            oRD_DOUT        => buffer_rdata(i),
            
            oFULL           => buffer_full(i),
            oALMOST_FULL    => open,
            oEMPTY          => buffer_empty(i),
            oALMOST_EMPTY   => open
        );
        
    end generate input_side;

    -- HANC Area from Link 1
    -- the hanc timing at output side (hd_mux_fvh) is 5 clocks delayed to input side (uhd_fvh),
    -- therefore the buffer is only necessary to be deeper than 5, and bufferH_rst should be later than the processing delay as well.
    -- Note: actually, the HANC area is one-line shifted after re-inserting, therefore TRS/LN/CRC are incorrect and TRS will be re-inserted.
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iUHD_CE(0)='1') then
                if (uhd_h_d0(0)='1') then
                    bufferH_wen     <= '1';
                    bufferH_wdata   <= uhd_data(0)(19 downto 0);
                else
                    bufferH_wen  <= '0';
                end if;
            else
                bufferH_wen <= '0';
            end if;
        end if;
    end process;
    -- the reset is delayed several clocks after SAV, this is to guarantee no any operation for both write and read during reset
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iUHD_CE(0)='1') then
                bufferH_rst_dly <= bufferH_rst_dly(bufferH_rst_dly'high-1 downto 0) & buff_rst(0);
            end if;
        end if;
    end process;
    bufferH_rst <= bufferH_rst_dly(bufferH_rst_dly'high);

    link1_hanc_buffer: entity work.sync_fifo_top
    generic map(
        RAM_TYPE            => "distributed",
        FIFO_DEPTH_LOG2     => 3,
        FIFO_WIDTH          => 20,      
        ALMOST_FULL_OFFSET  => 2,
        ALMOST_EMPTY_OFFSET => 2
    )
    port map(
        iRST            => bufferH_rst,
        iCLK            => iVID_CLK,
               
        iWR_EN          => bufferH_wen,    
        iWR_DIN         => bufferH_wdata,
 
        iRD_EN          => bufferH_ren,   
        oRD_DOUT        => bufferH_rdata,
        
        oFULL           => open,
        oALMOST_FULL    => open,
        oEMPTY          => open,
        oALMOST_EMPTY   => open
    );
    
    -------------------------------------------------------------------------
    -- Output Side
    -------------------------------------------------------------------------
    -- selecting between each link
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iUHD_PRES(0)='1') then
                base_std    <= '0' & iUHD_STD(0)(7 downto 0);
                base_ce     <= iUHD_CE(0);
                base_fvh    <= uhd_fvh(0);
            elsif (iUHD_PRES(1)='1') then
                base_std    <=  '0' & iUHD_STD(1)(7 downto 0);
                base_ce     <= iUHD_CE(1);
                base_fvh    <= uhd_fvh(1);
            elsif (iUHD_PRES(2)='1') then
                base_std    <=  '0' & iUHD_STD(2)(7 downto 0);
                base_ce     <= iUHD_CE(2);
                base_fvh    <= uhd_fvh(2);
            elsif (iUHD_PRES(3)='1') then
                base_std    <=  '0' & iUHD_STD(3)(7 downto 0);
                base_ce     <= iUHD_CE(3);
                base_fvh    <= uhd_fvh(3);
            end if;
        end if;
    end process;
    
    -- re-generate output timing (V is one-line delayed to input)
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (base_ce='1') then
                base_fvh_d1 <= base_fvh;
                if (base_h_up='1') then     -- base_h_up is timing aligned to base_fvh
                    base_v_dly  <= base_fvh_d1(1);
                end if;
            end if;
        end if;
    end process;
    base_h_up   <= base_fvh(0) and (not base_fvh_d1(0));
    
    -- output control
    hd_ce       <= base_ce;
    hd_fvh      <= '0' & base_v_dly & base_fvh_d1(0);
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (hd_ce='1') then
                hd_fvh_d1   <= hd_fvh;
            end if;
        end if;
    end process;
    hd_h_up <= hd_fvh(0) and (not hd_fvh_d1(0));
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (hd_ce='1') then
                if (hd_fvh(0)='1') then
                    hd_pxl_cnt  <= (others=>'0');
                else
                    hd_pxl_cnt  <= hd_pxl_cnt + '1';
                end if;
                
                if (hd_fvh(1)='1') then
                    hd_ln_cnt   <= '0';
                elsif (hd_h_up='1') then
                    hd_ln_cnt   <= not hd_ln_cnt;
                end if;
            end if;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (hd_ce='1') then
                if (iUHD_PRES(0)='1' and hd_fvh(1)='0' and hd_fvh(0)='0' and hd_ln_cnt='1' and hd_pxl_cnt=conv_std_logic_vector(0,11)) then
                    buff_rd(0)  <= '1';
                elsif (hd_pxl_cnt=conv_std_logic_vector(960,11)) then
                    buff_rd(0)  <= '0';
                end if;
                if (iUHD_PRES(1)='1' and hd_fvh(1)='0' and hd_fvh(0)='0' and hd_ln_cnt='1' and hd_pxl_cnt=conv_std_logic_vector(960,11)) then
                    buff_rd(1)  <= '1';
                elsif (hd_fvh(0)='1') then
                    buff_rd(1)  <= '0';
                end if;
                if (iUHD_PRES(2)='1' and hd_fvh(1)='0' and hd_fvh(0)='0' and hd_ln_cnt='0' and hd_pxl_cnt=conv_std_logic_vector(0,11)) then
                    buff_rd(2)  <= '1';
                elsif (hd_pxl_cnt=conv_std_logic_vector(960,11)) then
                    buff_rd(2)  <= '0';
                end if;
                if (iUHD_PRES(3)='1' and hd_fvh(1)='0' and hd_fvh(0)='0' and hd_ln_cnt='0' and hd_pxl_cnt=conv_std_logic_vector(960,11)) then
                    buff_rd(3)  <= '1';
                elsif (hd_fvh(0)='1') then
                    buff_rd(3)  <= '0';
                end if;
                if (iUHD_PRES(0)='1' and hd_fvh(0)='1') then
                    buff_hanc_rd<= '1';
                else
                    buff_hanc_rd<= '0';
                end if;
            end if;
        end if;
    end process;
    buffer_ren(0)   <= hd_ce and buff_rd(0);
    buffer_ren(1)   <= hd_ce and buff_rd(1);
    buffer_ren(2)   <= hd_ce and buff_rd(2);
    buffer_ren(3)   <= hd_ce and buff_rd(3);
    bufferH_ren     <= hd_ce and buff_hanc_rd;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (hd_ce='1') then
                buff_rd_d1      <= buff_rd;
                buff_hanc_rd_d1 <= buff_hanc_rd;
                if (buff_rd_d1(0)='1') then
                    hd_mux_data <= buffer_rdata(0)(15 downto 8) & "00" & buffer_rdata(0)(7 downto 0) & "00";
                elsif (buff_rd_d1(1)='1') then
                    hd_mux_data <= buffer_rdata(1)(15 downto 8) & "00" & buffer_rdata(1)(7 downto 0) & "00";
                elsif (buff_rd_d1(2)='1') then
                    hd_mux_data <= buffer_rdata(2)(15 downto 8) & "00" & buffer_rdata(2)(7 downto 0) & "00";
                elsif (buff_rd_d1(3)='1') then
                    hd_mux_data <= buffer_rdata(3)(15 downto 8) & "00" & buffer_rdata(3)(7 downto 0) & "00";
                elsif (buff_hanc_rd_d1='1') then
                    hd_mux_data <= bufferH_rdata;
                else
                    hd_mux_data <= cBLACK_Y & cBLACK_C;
                end if;
            end if;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (hd_ce='1') then
                hd_fvh_d2   <= hd_fvh_d1;
                hd_fvh_d3   <= hd_fvh_d2;
            end if;
        end if;
    end process;
    hd_mux_fvh  <= hd_fvh_d3;
    
    -- Downto half framerate for progressive standard
    hd_v_up <= hd_fvh_d2(1) and (not hd_fvh_d3(1));
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iHD_HALF_FR='0') then
                frame_active    <= '1';
            elsif (hd_ce='1' and hd_v_up='1') then
                frame_active    <= not frame_active;
            end if;
        end if;
    end process;
    hd_mux_ce   <= hd_ce and frame_active;
    
    vid_trs_emb_inst: entity work.vid_trs_emb
    port map(
        iVID_CLK        => iVID_CLK,
        iVID_CE         => hd_mux_ce,       -- 13.5M/74M/148M
        iVID_DATA       => (conv_std_logic_vector(0,96-20) & hd_mux_data),     -- 20b bus
        iVID_ALPHA      => (others=>'1'),
        iVID_FVH        => hd_mux_fvh,      -- H: active low for active video pixel
        iVID_STD_4K     => '0',
        iVID_STD_SD     => '0',
        oVID_DATA       => hd_sqd_data,
        oVID_ALPHA      => open,
        oVID_FVH        => open
    );

    -------------------------------------------------------------------------
    -- Multiplexing between SQD mode and 2SI mode
    -------------------------------------------------------------------------
    hd_std_out  <= base_std when iHD_HALF_FR='0' else
                   vidStd_1080p_25 when base_std=vidStd_1080p_50 else
                   vidStd_1080p_29 when base_std=vidStd_1080p_59 else
                   vidStd_1080p_30 when base_std=vidStd_1080p_60 else
                   base_std;
                   
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iSQD_MODE='1') then
                hd_ce_out   <= hd_mux_ce;
                hd_data_out <= hd_sqd_data(19 downto 0);
            else        -- 2SI mode
                if (iUHD_PRES(0)='1') then
                    hd_ce_out   <= iUHD_CE(0);
                    hd_data_out <= iUHD_DATA(0);
                elsif (iUHD_PRES(1)='1') then
                    hd_ce_out   <= iUHD_CE(1);
                    hd_data_out <= iUHD_DATA(1);
                elsif (iUHD_PRES(2)='1') then
                    hd_ce_out   <= iUHD_CE(2);
                    hd_data_out <= iUHD_DATA(2);
                elsif (iUHD_PRES(3)='1') then
                    hd_ce_out   <= iUHD_CE(3);
                    hd_data_out <= iUHD_DATA(3);
                end if;
            end if;
        end if;
    end process;
--    oHD_PRES    <= iUHD_PRES(0) or iUHD_PRES(1) or iUHD_PRES(2) or iUHD_PRES(3);
--    oHD_STD     <= hd_std_out;
--    oHD_CE      <= hd_ce_out;
--    oHD_DATA    <= hd_data_out;

        
    -------------------------------------------------------------------------
    -- Progressive to Interlaced Conversion
    -------------------------------------------------------------------------
    p2i_convert_inst: entity work.p2i_convert
    port map(
        iP2I_EN     => iHD_P2I_EN,
        iSQD_MODE   => iSQD_MODE,
        iVID_CLK    => iVID_CLK,
        iVID_CLK_EN => hd_ce_out,
        iVID_DIN    => hd_data_out,
        iVID_STD    => hd_std_out,
        oVID_CLK_EN => oHD_CE,
        oVID_DOUT   => oHD_DATA,
        oVID_STD    => oHD_STD
    );
    oHD_PRES    <= iUHD_PRES(0) or iUHD_PRES(1) or iUHD_PRES(2) or iUHD_PRES(3);
         
end rtl;

