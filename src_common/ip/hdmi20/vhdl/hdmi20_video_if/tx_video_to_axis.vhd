--*******************************************************************************************************************
--  Description:
--  video bus convert to axi4 stream   
--  axi stream data format,oVIDEO_tdata:
--     72      60      48      36      24      12      0
--       |       |      |  Cr0  |   Y1  |  Cb0  |   Y0  |                 all standard in yuv422 12bits 

--  video bus data format,iTX_VID_DATA:
--   96    84     72      60      48 |      36      24     12      0
--     Cr2  |  Y3   |  Cb2  |   Y2   |  Cr0  |  Y1  |  Cb0 |  Y0         4K   
--          |       |       |        |       |      |  C0  |  Y0         sd,hd,3g 
--      
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/09/14  LIGX        First draft
--  1.2     2018/01/17  ZK          Add some debug codes
--  1.3     2018/01/26  LIGX        fifo_ren and oVIDEO_tvalid signals are logical and by iVIDEO_tready directly
--*******************************************************************************************************************


library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

entity tx_video_to_axis is
    port(
        ----------------------video bus-------------------------
        iSYS_RST            : in    std_logic;
        iTX_VID_CLK         : in    std_logic;       --clk&en 13.5M in sd; 74.25M in hd; 148.5M in 3g and 4k
        iTX_VID_EN          : in    std_logic;       
        iTX_VID_DATA        : in    std_logic_vector(95 downto 0);  --4 pixel per clk in 4k mode,1 pixel per clk in others 
        iTX_VID_FVH         : in    std_logic_vector(2 downto 0);
        iTX_VID_4K          : in    std_logic;      --0: not 4k;    1: 4k
        
        ----------------axi stream to hdmi_tx_ss--------------------
        iAXIS_CLK           : in    std_logic;  --axi stream clock,connect to tx_video_clk of vphy,is pixel_clk/2 in 2ppc
        oVIDEO_tdata        : out   std_logic_vector ( 71 downto 0 );--2 pixel per clk
        oVIDEO_tlast        : out   std_logic;  --indicate end of each line
        iVIDEO_tready       : in    std_logic;  --
        oVIDEO_tuser        : out   std_logic;  --indicate start of each frame
        oVIDEO_tvalid       : out   std_logic;  --   
        oVIDEO_FID          : out   std_logic;
        
        ---------------------debug signal--------------------------
        oDEBUG_SIG          : out   std_logic_vector(7 downto 0)
    );
end tx_video_to_axis;

architecture Behavioral of tx_video_to_axis is
    component async_fifo_top 
    generic(
        USE_GB_TABLE            : boolean:=FALSE;       -- use table for gray-bin conversion instead of formula, only support FIFO_DEPTH_LOG2 is 3
        RAM_TYPE                : string := "distributed";
        FIFO_DEPTH_LOG2         : integer:= 8;          -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH              : integer:= 20;      
        ALMOST_FULL_OFFSET      : integer:= 3;          -- offset to full status
        ALMOST_EMPTY_OFFSET     : integer:= 3           -- offset to empty status
    );
    port(
        iRST            : in    std_logic;              -- reset, active high
        
        iWR_CLK         : in    std_logic;          
        iWR_EN          : in    std_logic;           
        iWR_DIN         : in    std_logic_vector((FIFO_WIDTH-1) downto 0); 

        iRD_CLK         : in    std_logic;    
        iRD_EN          : in    std_logic;     
        oRD_DOUT        : out   std_logic_vector((FIFO_WIDTH-1) downto 0);
        
        oFULL           : out   std_logic;              -- when full flag is asserted, stop to write data into fifo
        oALMOST_FULL    : out   std_logic;
        oEMPTY          : out   std_logic;              -- when empty flag is asserted, stop to read data from fifo
        oALMOST_EMPTY   : out   std_logic;
       
        oOVERFLOW       : out   std_logic
    );
    end component;
    
    signal vid_v        : std_logic;
    signal vid_h        : std_logic;
    signal vid_act_add  : std_logic_vector(7 downto 0);
    
    signal fifo_ren     : std_logic;
    signal fifo_ren_i   : std_logic;
    signal fifo_wen     : std_logic;
    signal fifo_w_cnt   : std_logic_vector(2 downto 0);
    signal axi_out_cnt   : std_logic_vector(1 downto 0);
    signal fifo_empty   : std_logic;
    signal fifo_alempty : std_logic;
    signal fifo_full    : std_logic;
    signal fifo_rdata   : std_logic_vector(195 downto 0);
    signal fifo_wdata   : std_logic_vector(195 downto 0); 
   
    type   tAXI_OUT_STATE is(IDLE,WAIT_DATA,LATCH_DATA,OUT_DATA,OUT_DONE);
    signal axi_out_state    : tAXI_OUT_STATE;
    
    signal trs_v        : std_logic;
    signal trs_h        : std_logic;
    signal trs_f        : std_logic;
    signal trs_v_d1     : std_logic;
    signal trs_v_fe     : std_logic;
    signal trs_h_d1     : std_logic;
    signal trs_h_fe     : std_logic;
    signal video_act    : std_logic;
    signal video_sof    : std_logic;
    signal axi_tuser    : std_logic;
    signal axi_tlast    : std_logic;
    
    signal tuser_last   : std_logic;
    signal tuser_out    : std_logic;
    signal tlast_out    : std_logic;
    signal tvalid_out   : std_logic;
    signal tfid_out     : std_logic;
    
    signal axis_data_out: std_logic_vector(71 downto 0);
    signal data_valid   : std_logic;
    
    signal vid_data_y   : std_logic_vector(7 downto 0);
    signal vid_data_c   : std_logic_vector(7 downto 0);
    signal vid_line_cnt : std_logic_vector(11 downto 0);
    signal vid_pixel_cnt: std_logic_vector(11 downto 0);
    
    attribute mark_debug    : string; 
--    attribute mark_debug of iTX_VID_FVH     : signal is "true";   
--    attribute mark_debug of iTX_VID_EN      : signal is "true";
--    attribute mark_debug of iTX_VID_DATA    : signal is "true";
--    attribute mark_debug of video_act       : signal is "true";
--    attribute mark_debug of trs_f           : signal is "true"; 
--    attribute mark_debug of trs_v           : signal is "true";
--    attribute mark_debug of trs_h           : signal is "true";
--    attribute mark_debug of trs_v_fe        : signal is "true";
--    attribute mark_debug of trs_h_fe        : signal is "true";
--    attribute mark_debug of vid_data_y      : signal is "true";
--    attribute mark_debug of vid_data_c      : signal is "true";
--    attribute mark_debug of vid_line_cnt    : signal is "true";
--    attribute mark_debug of vid_pixel_cnt   : signal is "true";
                        
--    attribute mark_debug of fifo_ren        : signal is "true";   
--    attribute mark_debug of fifo_wen        : signal is "true";
--    attribute mark_debug of fifo_empty      : signal is "true"; 
--    attribute mark_debug of fifo_rdata      : signal is "true";
--    attribute mark_debug of fifo_wdata      : signal is "true"; 
--    attribute mark_debug of axi_out_cnt     : signal is "true";
--    attribute mark_debug of axi_out_state   : signal is "true"; 
    
--    attribute mark_debug of oVIDEO_tuser    : signal is "true";
--    attribute mark_debug of oVIDEO_tlast    : signal is "true";
--    attribute mark_debug of oVIDEO_tvalid   : signal is "true";
--    attribute mark_debug of oVIDEO_tdata    : signal is "true";    
--    attribute mark_debug of iVIDEO_tready   : signal is "true"; 
    
begin
    
    oDEBUG_SIG(0)  <= fifo_full;
    
    trs_f   <= iTX_VID_FVH(2);
    trs_v   <= iTX_VID_FVH(1);
    trs_h   <= iTX_VID_FVH(0);
    video_act     <= not trs_v and not trs_h;    
    trs_v_fe    <= trs_v_d1 and (not trs_v);
    trs_h_fe    <= trs_h_d1 and (not trs_h);
    
    process( iTX_VID_CLK )
    begin
        if (iTX_VID_CLK'event and iTX_VID_CLK='1') then
            if(iTX_VID_EN = '1') then                
                trs_v_d1     <= trs_v;
                trs_h_d1     <= trs_h;
                if(trs_v_fe = '1') then
                    video_sof <= '1';                
                elsif(video_act = '1')  and  (video_sof = '1')  then                     
                    if(iTX_VID_4K = '0') then                     
                        if(fifo_w_cnt = "111") then  --axi_tuser synchronous with fifo_wen
                            video_sof   <= '0';
                            axi_tuser   <= '1'; 
                        else
                            axi_tuser   <= '0';                                       
                        end if;
                    else
                        if(fifo_w_cnt(0) = '1') then  --axi_tuser synchronous with fifo_wen
                            video_sof   <= '0';
                            axi_tuser   <= '1'; 
                        else
                            axi_tuser   <= '0';                                       
                        end if;
                    end if;
                else
                    axi_tuser   <= '0';                           
                end if;                 
            end if;
        end if;
    end process;        
   ---------------------------------------------
   --fifo data: 195  |  194  |   193  |  192       |                 191-0
   --                        | t_user |  fid       |  vid_data7,vid_data6...vid_data0(24bits)
   ---------------------------------------------
   fifo_ren <= fifo_ren_i and iVIDEO_tready;
   async_fifo_top_inst : async_fifo_top
   generic map(
       USE_GB_TABLE            => FALSE,       -- use table for gray-bin conversion instead of formula, only support FIFO_DEPTH_LOG2 is 3
       RAM_TYPE                => "block",
       FIFO_DEPTH_LOG2         => 5,          -- fifo_depth = (2**FIFO_DEPTH_LOG2)
       FIFO_WIDTH              => 196,      
       ALMOST_FULL_OFFSET      => 3,          -- offset to full status
       ALMOST_EMPTY_OFFSET     => 3           -- offset to empty status
   )
   port map(
       iRST            => iSYS_RST,              -- reset, active high
       
       iWR_CLK         => iTX_VID_CLK,       --   
       iWR_EN          => fifo_wen,          --13.5M/8 in sd; 74.25M/8 in hd; 148.5M/8 in 3g; 148.5M/2 in 4k
       iWR_DIN         => fifo_wdata,        --8 pixels C6,Y7,C6,Y6,C4,Y5,C4,Y4,C2,Y3,C2,Y2,C0,Y1,C0,Y0

       iRD_CLK         => iAXIS_CLK,        --half of tx_video_clk
       iRD_EN          => fifo_ren,     
       oRD_DOUT        => fifo_rdata,       --2 pixels C0,Y1,C0,Y0
       
       oFULL           => fifo_full,              -- when full flag is asserted, stop to write data into fifo
       oALMOST_FULL    => open,
       oEMPTY          => fifo_empty,              -- when empty flag is asserted, stop to read data from fifo
       oALMOST_EMPTY   => fifo_alempty,        
       oOVERFLOW       => open
   ); 
    
   --------------------------------------------
   -- 8 pixels(24bits) merge to 1 data 
   -- write fifo control
   --------------------------------------------
   fifo_wdata(194) <= trs_h;
   fifo_wdata(193) <= axi_tuser ;  --axi_last generated by fifo_empty in fifo read side
   fifo_wdata(192) <= trs_f;                           
    process( iTX_VID_CLK )
    begin
        if(iTX_VID_CLK'event and iTX_VID_CLK = '1') then                
            if(iTX_VID_EN = '1') then  
                --fifo_wdata(195)              <= video_act;
                if( video_act = '1' ) then
                    fifo_w_cnt   <= fifo_w_cnt + '1'; 
                    if(iTX_VID_4K = '0') then    --8 data(24bits) merge into 1 data  in non 4K mode                                     
                        if(fifo_w_cnt = "111") then
                            fifo_wen    <= '1';
                        else
                            fifo_wen    <= '0';
                        end if; 
                        fifo_wdata(191 downto 0) <= iTX_VID_DATA(23 downto 0) & fifo_wdata(191 downto 24);                               
                    else                        --2 data(96bits) merge into 1 data in 4K mode
                        fifo_wen    <= fifo_w_cnt(0);                        
                        fifo_wdata(191 downto 0) <= iTX_VID_DATA(95 downto 0) & fifo_wdata(191 downto 96);  
                    end if;
                else
                    fifo_wen    <= '0';
                    fifo_w_cnt  <= (others=>'0');
                end if;
            else
                fifo_wen    <= '0';                 
            end if;
        end if;
    end process; 
   
   ----------------------------------------------------
   --  read fifo
   --  base on read rate is almost equal to write rate,use almost empty of fifo
   --  during active video data,fifo will not be empty
   ----------------------------------------------------   
   
    process( iAXIS_CLK )
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if(iSYS_RST = '1') then
                axi_out_state   <= IDLE;
            else                
                case axi_out_state is
                when IDLE       =>
                    axi_out_cnt  <= (others=>'0');
                    tvalid_out   <= '0';
                    if(fifo_alempty = '0') then           --when fifo to be wrote several datas,start read data from fifo         
                        axi_out_state   <= WAIT_DATA;
                        fifo_ren_i        <= '1';
                    end if;
                when WAIT_DATA=>
                    fifo_ren_i        <= '0';
                    axi_out_state   <= LATCH_DATA;
                when LATCH_DATA =>                    
                    tvalid_out      <= '1';
                    axi_out_cnt     <= "01";
                    axi_out_state   <= OUT_DATA;                    
                    tfid_out        <= fifo_rdata(192);
                    tuser_out       <= fifo_rdata(193);
                    axis_data_out(47 downto 0)  <= fifo_rdata(47 downto 0);                                                                                       
                when OUT_DATA    =>
                    tuser_out       <= '0';
                    if(iVIDEO_tready = '1') then          --       
                        axi_out_cnt  <= axi_out_cnt + '1';  --increase output counter                                      
                        case axi_out_cnt is
                        when "00"   =>  
                            axis_data_out(47 downto 0)  <= fifo_rdata(47 downto 0);
                            tvalid_out  <= '1';                            
                        when "01"   =>                              
                            axis_data_out(47 downto 0)  <= fifo_rdata(95 downto 48);                            
                        when "10"   => 
                            axis_data_out(47 downto 0)  <= fifo_rdata(143 downto 96);
                            if(fifo_empty = '0') then
                                fifo_ren_i    <= '1'; --read next data
                            end if;
                        when "11"   =>  
                            fifo_ren_i        <= '0';
                            axis_data_out(47 downto 0)  <= fifo_rdata(191 downto 144);                                                        
                            if(fifo_empty = '1') then
                                axi_out_state   <= OUT_DONE; 
                                tlast_out       <= '1';                                                                          
                            end if;
                        when others =>
                        end case;
--                    else
--                        tvalid_out  <= '0';
--                        fifo_ren_i    <= '0';
                    end if;
                when OUT_DONE    =>
                    tvalid_out  <= '0';
                    tlast_out   <= '0'; 
                    if(iVIDEO_tready = '1') then    --the last data in fifo to be confirmed
                        axi_out_state   <= IDLE;
                    end if; 
                when others     =>
                end case;
            end if;
        end if;
    end process;    
    
    oVIDEO_tuser    <= tuser_out;
    oVIDEO_tlast    <= tlast_out;
    oVIDEO_tvalid   <= tvalid_out and iVIDEO_tready; 
    oVIDEO_tdata    <= axis_data_out; 
    oVIDEO_FID      <= tfid_out;
    
    ----------------------------------------------------
    --  debug
    ----------------------------------------------------
    vid_data_y  <= iTX_VID_DATA(11 downto 4);
    vid_data_c  <= iTX_VID_DATA(23 downto 16);
    process( iTX_VID_CLK )
    begin
        if (iTX_VID_CLK'event and iTX_VID_CLK='1') then
            if(iTX_VID_EN = '1') then
                if (trs_v_fe='1') then
                    vid_line_cnt    <= (others=>'0');
                elsif (trs_h_fe='1') then
                    vid_line_cnt    <= vid_line_cnt + '1';
                end if;
                
                if (trs_h='1') then
                    vid_pixel_cnt   <= (others=>'0');
                else
                    vid_pixel_cnt   <= vid_pixel_cnt + '1';
                end if;
            end if;
        end if;
    end process;
    
end Behavioral;
