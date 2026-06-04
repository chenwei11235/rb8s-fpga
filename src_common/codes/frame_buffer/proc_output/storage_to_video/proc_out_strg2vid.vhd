--*******************************************************************************************************************
-- Description:
-- 
--      Non-4K (if g4K_SUPPORT='0'): only lower 40b bus are useful
--          b[39:30]: Y         G
--          b[29:20]: Cb/Cr     B
--          b[19:10]: NA        R
--          b[9:0]  : Alpha     Alpha
--      4K-Compatible (if g4K_SUPPORT='1'): 
--          lower 40b bus for non-4K standard, same assignment as above.
--          total 192b bus for 4K standard, as shown below.
--              MSB -> LSB (each component occupies 12b)
--              Y0/Cb0/NA/Y1/Cr0/NA/Y2/Cb2/NA/Y3/Cr2/NA/A0/A1/A2/A3
--              G0/B0/R0/G1/B1/R1/G2/B2/R2/G3/B3/R3/A0/A1/A2/A3  
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/12/06  ZK          Initial version
--  1.2     2017/12/26  ZK          Comment unused debug constrains
--  1.3     2018/01/09  ZK          Increase ALMOST_FULL_OFFSET of bridger_app2vid to 128 to avoid overflow
--  1.4     2018/01/17  ZK          Fill black Y/C data in HANC/VANC area
--  1.5     2018/01/22  ZK          Enlarge almost full threshould of bridger_app2vid to avoid buffer overflow
--                                  Optimize the generation of error flags
--  1.6     2018/02/01  ZK          Add module strg2vid_top_4k and support 4K format
--  1.7     2018/02/11  ZK          Clip illegal data at the last stage
--                                  Remove strg2vid_top_4k and merge strg2vid_yuv_4k into strg2vid_top
--  1.8     2018/03/01  ZK          Modify the assertion of vid_fifo_det_en
--  1.9     2018/03/22  ZK          Generate brdg_fifo_alempty2 flag for flow control
--  1.10    2018/08/13  ZK          Generate black signal when buffer is reset
--                                  Remove unused clipping function at output stage
--  1.11    2018/09/19  ZK          Add iFROCE_BLACK to avoid noisy data after power up
--  1.12    2019/02/26  ZK          Support passing VANC
--  1.13    2019/08/07  ZK          Support dynamically enable/disable the VANC extension for ST2110 
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity proc_out_strg2vid is
generic(
    g4K_SUPPORT     : std_logic:='0';
    g4K_ALPHA       : std_logic:='0';
    gRGB_SUPPORT    : std_logic:='0';
    gACTIVE_EXTEND  : std_logic:='0'                        -- '1' to extend the active video area
    );
port (
    --- Reset
    iRESET          : in    std_logic;                          -- this reset is necessary every time the buffer state is changed, including configurations and video status
    iFROCE_BLACK    : in    std_logic;
    iVANC_EXT       : in    std_logic;                          -- indicate whether VANC area is extended or not (normal)
    -- Interface Between Read Engine
    oVID_BUFF_READY : out   std_logic;                          -- iVID_CLK domain
    iVID_BUFF_RST   : in    std_logic;                          -- iVID_CLK domain
    iAPP_CLK        : in    std_logic;
    iAPP_VID_DVALID : in    std_logic;                          -- iAPP_CLK domain
    iAPP_VID_DATA   : in    std_logic_vector(127 downto 0);    -- iAPP_CLK domain
    iAPP_VID_MCNT   : in    std_logic_vector(1 downto 0);      -- iAPP_CLK domain 
    -- Video Clock & Timing
    iVID_CLK        : in    std_logic;
    iVID_CLK_EN     : in    std_logic;
    iVID_FVH        : in    std_logic_vector(2 downto 0);
    iVID_STD        : in    std_logic_vector(8 downto 0);
    iVID_LINE_SIZE  : in    std_logic_vector(11 downto 0);      -- video line size counted in byte
    iSTRG_FORMAT    : in    std_logic_vector(3 downto 0);       -- storage color format. 0000:YUV_422,0001:YUVA_4224,0010:RGB_444,0011:RGBA_4444
    iSTRG_DEPTH     : in    std_logic_vector(1 downto 0);       -- storage bit depth. 00:8-bit,01:10-bit,10:12-bit,11:16-bit
    oVID_DATA       : out   std_logic_vector(191 downto 0);
    oVID_FVH        : out   std_logic_vector(2 downto 0);
    -- Error Flags
    oERR_FLAGS      : out   std_logic_vector(15 downto 0)
);
end proc_out_strg2vid;

architecture rtl of proc_out_strg2vid is

    signal reset                : std_logic;
    signal vid_buff_rst         : std_logic;
    
    signal brdg_fifo_ren        : std_logic;
    signal brdg_fifo_dout       : std_logic_vector(129 downto 0);
    signal brdg_fifo_dout_0     : std_logic_vector(15 downto 0);
    signal brdg_fifo_dout_1     : std_logic_vector(15 downto 0);
    signal brdg_fifo_dout_2     : std_logic_vector(15 downto 0);
    signal brdg_fifo_dout_3     : std_logic_vector(15 downto 0);
    signal brdg_fifo_dout_4     : std_logic_vector(15 downto 0);
    signal brdg_fifo_dout_5     : std_logic_vector(15 downto 0);
    signal brdg_fifo_dout_6     : std_logic_vector(15 downto 0);
    signal brdg_fifo_dout_7     : std_logic_vector(15 downto 0);
    signal brdg_fifo_dout_mcnt  : std_logic_vector(1 downto 0);
    signal brdg_fifo_ren_cnt    : std_logic_vector(23 downto 0);  
    signal brdg_fifo_full       : std_logic;
    signal brdg_fifo_alfull     : std_logic;
    signal brdg_fifo_empty      : std_logic;
    signal brdg_fifo_alempty    : std_logic;
    signal brdg_fifo_alempty2   : std_logic;
    signal brdg_fifo_alfull_d1  : std_logic;
    signal brdg_fifo_alfull_rclk: std_logic;
    signal brdg_fifo_full_d1    : std_logic;
    signal brdg_fifo_full_rclk  : std_logic;
    signal rd_engine_req        : std_logic;
    
    signal vid_std_4k           : std_logic;
    signal vid_dvalid_192b      : std_logic;
    signal vid_data_192b        : std_logic_vector(191 downto 0);
                
    signal vid_fifo_wen         : std_logic;
    signal vid_fifo_wdata       : std_logic_vector(191 downto 0);
    signal vid_fifo_ren         : std_logic;
    signal vid_fifo_rdata       : std_logic_vector(191 downto 0);
    signal vid_fifo_full        : std_logic;
    signal vid_fifo_alfull      : std_logic;
    signal vid_fifo_empty       : std_logic;
    signal vid_fifo_alempty     : std_logic;
    signal vid_fvh_d1           : std_logic_vector(2 downto 0);
    signal vid_fvh_d2           : std_logic_vector(2 downto 0);
    signal vid_dout             : std_logic_vector(191 downto 0);

    signal vid_out_dataY0       : std_logic_vector(7 downto 0);
    signal vid_out_dataC0       : std_logic_vector(7 downto 0);
    signal vid_out_dataY1       : std_logic_vector(7 downto 0);
    signal vid_out_dataC1       : std_logic_vector(7 downto 0);
    signal vid_out_dataY2       : std_logic_vector(7 downto 0);
    signal vid_out_dataC2       : std_logic_vector(7 downto 0);
    signal vid_out_dataY3       : std_logic_vector(7 downto 0);
    signal vid_out_dataC3       : std_logic_vector(7 downto 0);
        
    signal vid_fifo_det_en      : std_logic;
    signal vid_fifo_uflow       : std_logic;
    signal brdg_fifo_oflow      : std_logic;
    
--    attribute mark_debug    : string;
--    attribute mark_debug of iAPP_VID_DVALID     : signal is "true";   
--    attribute mark_debug of brdg_fifo_full      : signal is "true";  
--    attribute mark_debug of brdg_fifo_alfull    : signal is "true";  
--    attribute mark_debug of vid_buff_rst        : signal is "true";  
--    attribute mark_debug of brdg_fifo_ren       : signal is "true";   
--    attribute mark_debug of brdg_fifo_ren_cnt   : signal is "true";
--    attribute mark_debug of brdg_fifo_dout_0    : signal is "true";  
--    attribute mark_debug of brdg_fifo_dout_1    : signal is "true";  
--    attribute mark_debug of brdg_fifo_dout_2    : signal is "true";  
--    attribute mark_debug of brdg_fifo_dout_3    : signal is "true";  
--    attribute mark_debug of brdg_fifo_dout_4    : signal is "true";  
--    attribute mark_debug of brdg_fifo_dout_5    : signal is "true";  
--    attribute mark_debug of brdg_fifo_dout_6    : signal is "true";  
--    attribute mark_debug of brdg_fifo_dout_7    : signal is "true";  
--    attribute mark_debug of brdg_fifo_dout_mcnt : signal is "true";  
--    attribute mark_debug of brdg_fifo_empty     : signal is "true"; 

--    attribute mark_debug of brdg_fifo_alfull        : signal is "true";  
--    attribute mark_debug of brdg_fifo_full          : signal is "true"; 
--    attribute mark_debug of brdg_fifo_alfull_rclk   : signal is "true";  
--    attribute mark_debug of brdg_fifo_full_rclk     : signal is "true"; 
--    attribute mark_debug of brdg_fifo_alempty       : signal is "true";
--    attribute mark_debug of brdg_fifo_alempty2      : signal is "true";
--    attribute mark_debug of brdg_fifo_empty         : signal is "true"; 
--    attribute mark_debug of rd_engine_req           : signal is "true"; 

--    attribute mark_debug of vid_fifo_wen            : signal is "true"; 
--    attribute mark_debug of vid_out_dataY0          : signal is "true"; 
--    attribute mark_debug of vid_out_dataY1          : signal is "true"; 
--    attribute mark_debug of vid_out_dataY2          : signal is "true"; 
--    attribute mark_debug of vid_out_dataY3          : signal is "true"; 
--    attribute mark_debug of vid_fifo_alfull         : signal is "true";
--    attribute mark_debug of vid_fifo_empty          : signal is "true"; 
--    attribute mark_debug of vid_fifo_alempty        : signal is "true"; 
--    attribute mark_debug of vid_fifo_ren            : signal is "true";   
                                        
begin
    
    vid_std_4k  <= iVID_STD(8) and g4K_SUPPORT;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            reset   <= iRESET;
        end if;
    end process;
    vid_buff_rst    <= reset or iVID_BUFF_RST;
        
    ------------------------------------------------------------
    -- Buffer Bridge Between APP and Video Buffer
    ------------------------------------------------------------
    -- the threshold of ALMOST_FULL_OFFSET should be deep enough
    -- based on the mechanism of ddr_cmd_fifo_inst in proc_out_rd_engine, it should request 6 read operations (512b data) at a time.
    -- when rd_engine_req is de-asserted based on the brdg_fifo_alfull flag, there may be some un-processed commands living in
    --      1. app_cmd_buffer of mig_arbiter. Its depth is 8, and in the worst it may contain up-to 12 read commands.
    --      2. ddr_cmd_fifo_inst of proc_out_rd_engine. It may contain 6 read commands.
    --      3. response latency from rd_engine_req to ddr_cmd_fifo_inst. It may lead to an extra 6 read commands.
    --      4. buffered commands in bus_conv_fifo of mig_arbiter. The worst situation is it is full of un-processed commands (we won't design it
    --           based on the worst situation, but we need to have a banlace between bridger_app2vid and bus_conv_fifo)
    -- therefore the threshold should at least be 24x4=96
    ------------------------------------------------------------ 
    bridger_app2vid: entity work.async_fifo_top
    generic map(
        USE_GB_TABLE            => FALSE,       -- use table for gray-bin conversion instead of formula, only support FIFO_DEPTH_LOG2 is 3
        RAM_TYPE                => "block",
        FIFO_DEPTH_LOG2         => 9,           -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH              => (2+128),      
        ALMOST_FULL_OFFSET      => (2**9-192),   -- offset to full status
        ALMOST_EMPTY_OFFSET     => 64           -- offset to empty status
    )
    port map(
        iRST            => vid_buff_rst,        -- reset, active high
        
        iWR_CLK         => iAPP_CLK,       
        iWR_EN          => (iAPP_VID_DVALID and (not brdg_fifo_full)),
        iWR_DIN         => (iAPP_VID_MCNT & iAPP_VID_DATA),
    
        iRD_CLK         => iVID_CLK,   
        iRD_EN          => brdg_fifo_ren,   
        oRD_DOUT        => brdg_fifo_dout,
        
        oFULL           => brdg_fifo_full,
        oALMOST_FULL    => brdg_fifo_alfull,
        oEMPTY          => brdg_fifo_empty,
        oALMOST_EMPTY   => brdg_fifo_alempty,
        
        oOVERFLOW       => open
    );
    -- generate extra brdg_fifo_alempty2 flag for 4K flow control
    -- Note: if using brdg_fifo_empty, it may read bridger_app2vid underflow; if using brdg_fifo_alempty, it will reduce the bandwidth
    bridger_app2vid_alempty2: entity work.async_fifo_top
    generic map(
        USE_GB_TABLE            => FALSE,       -- use table for gray-bin conversion instead of formula, only support FIFO_DEPTH_LOG2 is 3
        RAM_TYPE                => "distributed",
        FIFO_DEPTH_LOG2         => 9,           -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH              => 1,      
        ALMOST_FULL_OFFSET      => (2**9-96),   -- offset to full status
        ALMOST_EMPTY_OFFSET     => 4            -- offset to empty status
    )
    port map(
        iRST            => vid_buff_rst,        -- reset, active high
        
        iWR_CLK         => iAPP_CLK,       
        iWR_EN          => (iAPP_VID_DVALID and (not brdg_fifo_full)),
        iWR_DIN         => (others=>'0'),
    
        iRD_CLK         => iVID_CLK,   
        iRD_EN          => brdg_fifo_ren,   
        oRD_DOUT        => open,
        
        oFULL           => open,
        oALMOST_FULL    => open,
        oEMPTY          => open,
        oALMOST_EMPTY   => brdg_fifo_alempty2,
        
        oOVERFLOW       => open
    );
    -- for debug only
    brdg_fifo_dout_0    <= brdg_fifo_dout(15 downto 0);
    brdg_fifo_dout_1    <= brdg_fifo_dout(31 downto 16);
    brdg_fifo_dout_2    <= brdg_fifo_dout(47 downto 32);
    brdg_fifo_dout_3    <= brdg_fifo_dout(63 downto 48);
    brdg_fifo_dout_4    <= brdg_fifo_dout(79 downto 64);
    brdg_fifo_dout_5    <= brdg_fifo_dout(95 downto 80);
    brdg_fifo_dout_6    <= brdg_fifo_dout(111 downto 96);
    brdg_fifo_dout_7    <= brdg_fifo_dout(127 downto 112);
    brdg_fifo_dout_mcnt <= brdg_fifo_dout(129 downto 128);
    process(vid_buff_rst,iVID_CLK)
    begin
        if (vid_buff_rst='1') then
            brdg_fifo_ren_cnt   <= (others=>'0');
        elsif (iVID_CLK'event and iVID_CLK='1') then
            if (brdg_fifo_ren='1') then
                brdg_fifo_ren_cnt   <= brdg_fifo_ren_cnt + '1';
            end if;
        end if;
    end process;
    
    -- request generation to the read engine
    process(iAPP_CLK)
    begin
        if (iAPP_CLK'event and iAPP_CLK='1') then
            brdg_fifo_full_d1   <= brdg_fifo_full;
            brdg_fifo_alfull_d1 <= brdg_fifo_alfull;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            brdg_fifo_full_rclk     <= brdg_fifo_full_d1;
            brdg_fifo_alfull_rclk   <= brdg_fifo_alfull_d1;
            if (vid_buff_rst='1') then
                rd_engine_req   <= '0';
            elsif (brdg_fifo_alfull_rclk='1') then
                rd_engine_req   <= '0'; 
            elsif (brdg_fifo_alempty='1') then
                rd_engine_req   <= '1';
            end if;
        end if;
    end process;
    oVID_BUFF_READY <= rd_engine_req;

    ------------------------------------------------------------
    -- Bus Conversion
    ------------------------------------------------------------
    strg2vid_conv: entity work.strg2vid_top
    generic map(
        g4K_SUPPORT         => g4K_SUPPORT
        )
    port map(
        -- Reset
        iBUFF_RST           => vid_buff_rst,        -- reset signal asserted every frame/field
        -- Clock
        iVID_CLK            => iVID_CLK,
        -- Video Info
        iVID_STD            => iVID_STD,
        iVID_LINE_SIZE      => iVID_LINE_SIZE,      -- video line size counted in ddr data width (64b=8 bytes)
        iSTRG_FORMAT        => iSTRG_FORMAT,        -- storage color format. 0000:YUV_422,0001:YUVA_4224,0010:RGB_444,0011:RGBA_4444
        iSTRG_DEPTH         => iSTRG_DEPTH,         -- storage bit depth. 00:8-bit,01:10-bit,10:12-bit,11:16-bit
        -- Interface between the bridge buffer
        iBRDG_FIFO_EMPTY    => brdg_fifo_empty,
        iBRDG_FIFO_ALEMPTY  => brdg_fifo_alempty2,  --brdg_fifo_alempty,
        oBRDG_FIFO_REN      => brdg_fifo_ren,
        iBRDG_FIFO_RDATA    => brdg_fifo_dout,
        -- Interface between the video buffer
        iVID_FIFO_ALFULL    => vid_fifo_alfull,     -- threshold must be bigger than 32
        oVID_FIFO_WEN       => vid_dvalid_192b,
        oVID_FIFO_WDATA     => vid_data_192b,        -- Y + Cb/Cr + Alpha (all 1')
        -- Debug
        oDEBUG_OUT          => open
    );
        
    ------------------------------------------------------------
    -- Video Buffer
    ------------------------------------------------------------
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            vid_fifo_wen    <= vid_dvalid_192b;
            vid_fifo_wdata  <= vid_data_192b;
        end if;
    end process;
    vid_out_dataY0  <= vid_fifo_wdata(191 downto 184);
    vid_out_dataC0  <= vid_fifo_wdata(179 downto 172);
    vid_out_dataY1  <= vid_fifo_wdata(155 downto 148);
    vid_out_dataC1  <= vid_fifo_wdata(143 downto 136);
    vid_out_dataY2  <= vid_fifo_wdata(119 downto 112);
    vid_out_dataC2  <= vid_fifo_wdata(107 downto 100);
    vid_out_dataY3  <= vid_fifo_wdata(83 downto 76);
    vid_out_dataC3  <= vid_fifo_wdata(71 downto 64);
                
    vid_buffer_inst: entity work.proc_out_video_buffer
    generic map(
        g4K_SUPPORT     => g4K_SUPPORT,
        g4K_ALPHA       => g4K_ALPHA,
        gRGB_SUPPORT    => gRGB_SUPPORT
        )
    port map(
        iVID_CLK        => iVID_CLK,
        iBUFF_RST       => vid_buff_rst,
        iBUFF_WEN       => vid_fifo_wen,
        iBUFF_WDATA     => vid_fifo_wdata,
        iBUFF_REN       => vid_fifo_ren,
        oBUFF_RDATA     => vid_fifo_rdata,
        oBUFF_FULL      => vid_fifo_full,
        oBUFF_ALFULL    => vid_fifo_alfull,
        oBUFF_EMPTY     => vid_fifo_empty,
        oBUFF_ALEMPTY   => vid_fifo_alempty
    );
    vid_fifo_ren    <= (not iVID_FVH(0)) and (not iVID_FVH(1)) and iVID_CLK_EN;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                vid_fvh_d1      <= iVID_FVH;
                vid_fvh_d2      <= vid_fvh_d1;
                if (vid_buff_rst='0' and iFROCE_BLACK='0' and vid_fvh_d1(0)='0' and vid_fvh_d1(1)='0') then     -- active video and buffer enabled
                    vid_dout    <= vid_fifo_rdata;
                else
                    if (vid_std_4k='0') then
                        vid_dout    <= (others=>'0');
                        vid_dout(39 downto 30)  <= "0001000000";    -- Y
                        vid_dout(29 downto 20)  <= "1000000000";    -- C
                        vid_dout(9 downto 0)    <= (others=>'1');     -- alpha
                    else
                        vid_dout    <= (others=>'0');
                        vid_dout(191 downto 180)<= "000100000000";  --Y0
                        vid_dout(179 downto 168)<= "100000000000";  --Cb0
                        vid_dout(155 downto 144)<= "000100000000";  --Y1
                        vid_dout(143 downto 132)<= "100000000000";  --Cr0
                        vid_dout(119 downto 108)<= "000100000000";  --Y2
                        vid_dout(107 downto 96) <= "100000000000";  --Cb2
                        vid_dout(83 downto 72)  <= "000100000000";  --Y3
                        vid_dout(71 downto 60)  <= "100000000000";  --Cr2
                        vid_dout(47 downto 0)   <= (others=>'1');     -- alpha
                    end if;
                end if;
            end if;
        end if;
    end process;
    
    -- Recover VANC to normal
    active_area_extended: if gACTIVE_EXTEND='1' generate
        active_area_recover: entity work.active_area_extend
        generic map(
            gDATA_WIDTH     => 192
            )
        port map(
            -- General Control
            iEXT_EN         => iVANC_EXT,
            iEXT_MODE       => '1',
            -- Video
            iVID_STD        => iVID_STD,
            iVID_CLK        => iVID_CLK,
            iVID_CE         => iVID_CLK_EN,
            iVID_DATA       => vid_dout,
            iVID_FVH        => vid_fvh_d2,
            -- Extend Output
            oVID_DATA       => oVID_DATA,
            oVID_FVH_EXT    => oVID_FVH
        );
    end generate active_area_extended;
    
    active_area_normal: if gACTIVE_EXTEND='0' generate
        -- latch out
        process(iVID_CLK)
        begin
            if (iVID_CLK'event and iVID_CLK='1') then
                if (iVID_CLK_EN='1') then
                    oVID_FVH    <= vid_fvh_d2;
                    oVID_DATA   <= vid_dout;
                end if;
            end if;
        end process; 
    end generate active_area_normal;
    
    ------------------------------------------------------------
    -- Error Detection
    ------------------------------------------------------------
    oERR_FLAGS(0)   <= vid_fifo_uflow;
    oERR_FLAGS(1)   <= brdg_fifo_oflow;
                     
    -- bandwidth underflow
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (reset='1') then             -- manual reset asserted by buffer enable control
                vid_fifo_det_en <= '0';
            elsif (iVID_BUFF_RST='1') then  -- this is actual iVID_END signal, asserted every frame/field
                vid_fifo_det_en <= '1';
            end if;
            
            if (reset='1') then
                vid_fifo_uflow  <= '0';
            elsif (vid_fifo_det_en='1' and vid_fifo_ren='1' and vid_fifo_empty='1') then
                vid_fifo_uflow  <= '1';
            end if;
        end if;
    end process;
    
    -- bridge fifo overflow: bridge fifo is not deep enough to handle the latency of the ddr app core
    process(iRESET,iAPP_CLK)
    begin
        if (iRESET='1') then
            brdg_fifo_oflow <= '0';
        elsif (iAPP_CLK'event and iAPP_CLK='1') then
            if (iAPP_VID_DVALID='1' and brdg_fifo_full='1') then
                brdg_fifo_oflow <= '1';
            end if;
        end if;
    end process;
     
end rtl;
