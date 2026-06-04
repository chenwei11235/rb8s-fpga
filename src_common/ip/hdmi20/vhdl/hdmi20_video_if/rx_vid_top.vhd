--*******************************************************************************************************************
--  Description:

--      
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.0     2018/04/13  LIGX         First draft
--  1.1     2019/02/13  ligx        Add gbr2ycbcr_proc for support RGB Format
--  1.2     2019/10/29  ligx        Corrected rx error in 4K RGB mode
--*******************************************************************************************************************

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

library UNISIM;
use UNISIM.VComponents.all;

library work;
use work.array_data_pkg.all;
use work.MatrixMultPkg.all;
use work.hdmi20_pkg.all;
use work.smpte_4k_pkg.all;

entity rx_vid_top is
    port (
        iVID_CLK                : in    std_logic;  --hdmi2.0 ip axi clock; sd:13.5m/2; hd:74.25m/2; 3g:148.5m/2; 6g: 297m/2; 12g:594m/2
        iCLK_150M               : in    std_logic;
        iRX_VID_RST             : in    std_logic;                
        iRX_VID_STD             : in    std_logic_vector(8 downto 0);
        iRX_VID_2020            : in    std_logic;  --1:bt2020  
        iRX_VID_CLOR_TYPE       : in    std_logic;  --1:RGB;    0:YUV
        iRX_VID_RGB_FULL_RANGE  : in    std_logic;  --1:full range; 0:limited range
        iHDMI_RX_TLAST          : in    std_logic; 
        oHDMI_RX_TREADY         : out   std_logic; 
        iHDMI_RX_TUSER          : in    std_logic; 
        iHDMI_RX_TVALID         : in    std_logic; 
        iHDMI_RX_FID            : in    std_logic; 
        iHDMI_RX_TDATA          : in    std_logic_vector(71 downto 0);
        
        --rx video bus 
        oRX_VID_EN              : out   std_logic;                      --27M in sd; 74.25M in hd; 148.5M in 3g and 4k
        oRX_VID_DATA            : out   std_logic_vector(95 downto 0)   ---- Y0/Cb0/Y1/Cr0/Y2/Cb2/Y3/Cr2 in 4K
        
    );
end rx_vid_top;

architecture    RTL of rx_vid_top is    
    
    signal  vid_rx_tdata        : std_logic_vector(71 downto 0); 
    signal  vid_rx_tlast        : std_logic; 
    signal  vid_rx_tready       : std_logic;
    signal  vid_rx_tuser        : std_logic;
    signal  vid_rx_tvalid       : std_logic;
    signal  vid_rx_fid          : std_logic;
    
    signal  rx_vid_data         : std_logic_vector(95 downto 0);
    signal  rx_vid_en           : std_logic;
    signal  rx_vid_fvh          : std_logic_vector(2 downto 0);
    
    
    signal vid_std_sd           : std_logic;
    signal vid_std_4k           : std_logic;
    signal vid_std_6G           : std_logic;
    signal vid_std_i            : std_logic;
    signal vid_clor_yuv         : std_logic;
    
    signal vid_trs_emb_en       : std_logic;
    signal vid_trs_emb_vdin     : std_logic_vector(95 downto 0);
    signal vid_trs_emb_adin     : std_logic_vector(47 downto 0);
    signal vid_trs_emb_fvhin    : std_logic_vector(2 downto 0);
    signal vid_trs_emb_vdout    : std_logic_vector(95 downto 0);
    signal vid_trs_emb_adout    : std_logic_vector(47 downto 0); 
    signal vid_trs_emb_fvhout   : std_logic_vector(2 downto 0);
    signal vid_trs_emb_ydin     : std_logic_vector(9 downto 0); 
    signal vid_trs_emb_cdin     : std_logic_vector(9 downto 0); 
    signal vid_trs_emb_ydout    : std_logic_vector(9 downto 0); 
    signal vid_trs_emb_cdout    : std_logic_vector(9 downto 0); 
    
    signal vid_bus_fvh          : std_logic_vector(2 downto 0);
    signal vid_bus_data         : std_logic_vector(95 downto 0);
    signal vid_fvh_gbr          : std_logic_vector(2 downto 0);
--    signal vid_data_gbr         : std_logic_vector(35 downto 0);
--    signal vid_r_no_dc          : std_logic_vector(7 downto 0);
--    signal vid_g_no_dc          : std_logic_vector(7 downto 0);
--    signal vid_b_no_dc          : std_logic_vector(7 downto 0);
    signal trs_fvh_in           : std_logic_vector(2 downto 0);
    
    signal vid_data_gbr         : std_logic_vector(95 downto 0);
    signal vid_r_no_dc          : tD8_x4;
    signal vid_g_no_dc          : tD8_x4;
    signal vid_b_no_dc          : tD8_x4;
    
    -- 4K Bus Spliting
    signal splt_fvh             : std_logic_vector(2 downto 0);
    signal splt_data            : tD24_x4;
    signal splt_alpha           : tD10_x4;
    
    signal coeff_gbr2yc         : D3x3x18array;
    signal vid_proc_ce          : tD1_x4;
    signal vid_proc_fvh         : tD3_x4;
    signal vid_proc_data        : tD20_x4;
    
    signal vid_in_data          : tD36_x4;
    
    signal vid_merg_fvh         : std_logic_vector(2 downto 0);
    signal vid_merg_data        : std_logic_vector(95 downto 0);
    
    signal vid_sd10b_ce         : std_logic;
    signal vid_sd10b_data       : std_logic_vector(9 downto 0); 
    
    attribute mark_debug : string;   
--    attribute mark_debug of iRX_VID_RGB_FULL_RANGE       : signal is "true";    
--   attribute mark_debug of rx_vid_en               : signal is "true";  
--    attribute mark_debug of vid_trs_emb_fvhin       : signal is "true"; 
--    attribute mark_debug of vid_trs_emb_vdin        : signal is "true"; 
--    attribute mark_debug of vid_trs_emb_fvhout       : signal is "true"; 
--    attribute mark_debug of vid_trs_emb_vdout        : signal is "true";
--    attribute mark_debug of vid_proc_ce             : signal is "true";    
--    attribute mark_debug of vid_proc_fvh            : signal is "true";    
--    attribute mark_debug of vid_proc_data           : signal is "true";    
--    attribute mark_debug of vid_bus_fvh             : signal is "true";    
--    attribute mark_debug of vid_bus_data            : signal is "true"; 
--    attribute mark_debug of vid_data_gbr            : signal is "true";
--    attribute mark_debug of vid_r_no_dc            : signal is "true"; 
--    attribute mark_debug of vid_g_no_dc            : signal is "true"; 
--    attribute mark_debug of vid_b_no_dc            : signal is "true";  
--    attribute mark_debug of vid_fvh_gbr            : signal is "true";
    
begin  
    
    vid_std_sd      <= vidStd_is_rate_SD(iRX_VID_STD);
    vid_std_6G      <= vidStd_is_rate_6Gb(iRX_VID_STD);
    vid_std_4k      <= vidStd_is_rate_12Gb(iRX_VID_STD) or vid_std_6G;
    vid_std_i       <= get_vid_std_i(iRX_VID_STD);
    
    vid_clor_yuv    <= (not iRX_VID_CLOR_TYPE);
    
    vid_rx_tlast    <= iHDMI_RX_TLAST;     
    vid_rx_tuser    <= iHDMI_RX_TUSER; 
    vid_rx_tvalid   <= iHDMI_RX_TVALID; 
    vid_rx_fid      <= iHDMI_RX_FID; 
    vid_rx_tdata    <= iHDMI_RX_TDATA;
    oHDMI_RX_TREADY <= vid_rx_tready; 
    
    rx_axis_to_video_inst : entity work.rx_axis_to_video
    port map(
        iSYS_RST            => iRX_VID_RST,
        iAXIS_CLK           => iVID_CLK,
        iRX_VID_4K          => vid_std_4k,
        iRX_VID_SD          => vid_std_sd,
        iRX_VID_STD_I       => vid_std_i,
        iRX_VID_RGB1_YC0    => iRX_VID_CLOR_TYPE,
        
        iRX_VIDEO_fid       => vid_rx_fid,
        iRX_VIDEO_tdata     => vid_rx_tdata, 
        iRX_VIDEO_tlast     => vid_rx_tlast,
        oRX_VIDEO_tready    => vid_rx_tready,
        iRX_VIDEO_tuser     => vid_rx_tuser,
        iRX_VIDEO_tvalid    => vid_rx_tvalid,
        
        iVID_CLK            =>  iCLK_150M,        
        oRX_VID_EN          =>  rx_vid_en,    --13.5M in sd;74M in hd; 148M in 3g and 4k
        oRX_VID_FVH         =>  rx_vid_fvh,
        oRX_VID_DATA        =>  rx_vid_data        
      ); 
      
      
      rx_video_bus_swap_inst: entity work.video_bus_swap
      Port map (
          iVID_CLK          => iCLK_150M,
          iVID_EN           => rx_vid_en,
          iBYPASS           => iRX_VID_CLOR_TYPE,
          iVID_DIR_R0T1     => '0',
          iVID_DATA         => rx_vid_data,
          iVID_FVH          => rx_vid_fvh, --aligned to  oRX_VID_DATA
          iVID_STD          => iRX_VID_STD,
          oHDMI_VID_CLKEN   => open,
          oHDMI_VID_DATA    => vid_bus_data,
          oHDMI_VID_FVH     => vid_bus_fvh
      );                      

    coeff_gbr2yc(0)(0) <= x"0405"&"00" when vid_std_sd='1'      else 
                          x"04A5"&"00" when iRX_VID_2020 = '1'  else
                          x"04E6"&"00";
    coeff_gbr2yc(0)(1) <= x"00C8"&"00" when vid_std_sd='1'      else 
                          x"0068"&"00" when iRX_VID_2020 = '1'  else
                          x"007F"&"00";
    coeff_gbr2yc(0)(2) <= x"020C"&"00" when vid_std_sd='1'      else
                          x"01CD"&"00" when iRX_VID_2020 = '1'  else 
                          x"0175"&"00";
    coeff_gbr2yc(1)(0) <= x"FDAF"&"11" when vid_std_sd='1'      else
                          x"FD7B"&"11" when iRX_VID_2020 = '1'  else 
                          x"FD4E"&"11";
    coeff_gbr2yc(1)(1) <= x"0381"&"00";
    coeff_gbr2yc(1)(2) <= x"FED2"&"11" when vid_std_sd='1'      else
                          x"FF07"&"11" when iRX_VID_2020 = '1'  else  
                          x"FF33"&"11";
    coeff_gbr2yc(2)(0) <= x"FD12"&"11" when vid_std_sd='1'      else
                          x"FCC8"&"11" when iRX_VID_2020 = '1'  else  
                          x"FCD2"&"11";
    coeff_gbr2yc(2)(1) <= x"FF6F"&"11" when vid_std_sd='1'      else
                          x"FFB9"&"11" when iRX_VID_2020 = '1'  else  
                          x"FFAF"&"11";
    coeff_gbr2yc(2)(2) <= x"0381"&"00";
    
    RBG_REMOVE_DC: for i in 0 to 3 generate
    process(iCLK_150M)
        begin
            if(iCLK_150M'event and iCLK_150M='1') then
                if(rx_vid_en='1') then
                    vid_fvh_gbr <= vid_bus_fvh;   
                    -- RBG remove dc offset                 
                    if(iRX_VID_RGB_FULL_RANGE = '0') then                   --RGB Limited Range
                        if(vid_bus_data(i*24+23 downto i*24+16) >= x"10") then  
                            vid_r_no_dc(i) <= vid_bus_data(i*24+23 downto i*24+16) - x"10";  --red
                        else
                            vid_r_no_dc(i) <= (others=>'0');
                        end if;
                        if(vid_bus_data(i*24+15 downto i*24+8) >= x"10") then                    
                            vid_b_no_dc(i) <= vid_bus_data(i*24+15 downto i*24+8) - x"10";   --blue
                        else
                            vid_b_no_dc(i) <= (others=>'0');
                        end if;
                        if(vid_bus_data(i*24+7 downto i*24+0) >= x"10") then
                            vid_g_no_dc(i) <= vid_bus_data(i*24+7 downto i*24+0) - x"10";    --green
                        else
                            vid_g_no_dc(i) <= (others=>'0');
                        end if;
                    else
                        vid_r_no_dc(i) <= vid_bus_data(i*24+23 downto i*24+16);
                        vid_b_no_dc(i) <= vid_bus_data(i*24+15 downto i*24+8);
                        vid_g_no_dc(i) <= vid_bus_data(i*24+7 downto i*24+0);
                    end if;                     
                end if;
            end if;
        end process;
    end generate RBG_REMOVE_DC;
        
    -- RBG to GBR  
    vid_data_gbr    <= vid_g_no_dc(0) & vid_b_no_dc(0)&  vid_r_no_dc(0)&  
                       vid_g_no_dc(1) & vid_b_no_dc(1)&  vid_r_no_dc(1)&
                       vid_g_no_dc(2) & vid_b_no_dc(2)&  vid_r_no_dc(2)&
                       vid_g_no_dc(3) & vid_b_no_dc(3)&  vid_r_no_dc(3);
                          
    bus_4k_spliting_inst: entity work.bus_4k_spliting
    port map(
        iVID_CLK    => iCLK_150M,
        iVID_CE     => rx_vid_en,
        iVID_DATA   => vid_data_gbr,
        iVID_ALPHA  => (others=>'0'),
        iVID_FVH    => vid_fvh_gbr,
        oSPLT_FVH   => splt_fvh,
        oSPLT_DATA  => splt_data,
        oSPLT_ALPHA => open
    );     
    
    process(iCLK_150M)
    begin
        if (iCLK_150M'event and iCLK_150M='1') then
            if(rx_vid_en = '1') then                
                if (vid_std_4k='1') then 
                    -- channel 1 is 4K, distribute it to four processing channels (12b bus for 4K foramt)  
                    trs_fvh_in      <= splt_fvh;              
                    vid_in_data(0)  <= splt_data(0)(23 downto 16)&"0000"&splt_data(0)(15 downto 8)&"0000"&splt_data(0)(7 downto 0)&"0000";
                    vid_in_data(1)  <= splt_data(1)(23 downto 16)&"0000"&splt_data(1)(15 downto 8)&"0000"&splt_data(1)(7 downto 0)&"0000";
                    vid_in_data(2)  <= splt_data(2)(23 downto 16)&"0000"&splt_data(2)(15 downto 8)&"0000"&splt_data(2)(7 downto 0)&"0000";
                    vid_in_data(3)  <= splt_data(3)(23 downto 16)&"0000"&splt_data(3)(15 downto 8)&"0000"&splt_data(3)(7 downto 0)&"0000";                    
                else
                    -- each input occupies each processing channel, support SD/HD/3G only (10b bus for non-4K format)
                    trs_fvh_in      <= vid_fvh_gbr;
                    vid_in_data(0)  <= vid_data_gbr(95 downto 88)&"0000"&vid_data_gbr(87 downto 80)&"0000"&vid_data_gbr(79 downto 72)&"0000";
                end if;
            end if;
        end if;
    end process;
    
    RGB_CONV_4K_GRP: for i in 0 to 3 generate       
        gbr2ycbcr_proc_inst: entity work.gbr2ycbcr_proc
         generic map(
             gCAL_BITS   => 10
             )
         port map(
             iVID_CLK    => iCLK_150M,
             iVID_CE     => rx_vid_en,
             iVID_FVH    => trs_fvh_in,
             iVID_GBR    => vid_in_data(i),
             oVID_CE     => vid_proc_ce(i),
             oVID_FVH    => vid_proc_fvh(i), 
             oVID_YC     => vid_proc_data(i),
             -- Control
             iBYPASS     => '0',
             iCLIP_EN    => '1',
             iLUT_EN     => '0',
--             iSDR2HDR_EN => '0',
             -- YC2RGB Coff
             iCOEFF      => coeff_gbr2yc,
             -- LUT Coff
             iLUT_CLK    => '0',
             iLUT_WEN    => '0',
             iLUT_WADDR  => (others=>'0'),
             iLUT_WDATA  => (others=>'0')
         ); 
    end generate RGB_CONV_4K_GRP;   
    
    bus_4k_merging: entity work.bus_4k_merging
    port map(
        iVID_CLK    => iCLK_150M,
        iVID_CE     => rx_vid_en,
        iVID_FVH    => vid_proc_fvh(0),
        iVID_DATA   => vid_proc_data,
        iVID_ALPHA  => (others=>(others=>'0')),
        oMERG_FVH   => vid_merg_fvh,
        oMERG_DATA  => vid_merg_data,
        oMERG_ALPHA => open
    ); 
      
      vid_trs_emb_en    <= vid_proc_ce(0)  when vid_clor_yuv='0' else rx_vid_en;
      vid_trs_emb_fvhin <= vid_proc_fvh(0) when vid_clor_yuv='0' and vid_std_4k = '0' else   --RGB non-4k
                           vid_merg_fvh    when vid_clor_yuv='0' and vid_std_4k = '1' else   --RGB 4k             
                           vid_bus_fvh;                                                      --YUV
      
      vid_trs_emb_vdin  <= conv_std_logic_vector(0,(96-20)) & vid_proc_data(0) when vid_clor_yuv='0' and vid_std_4k = '0' else --NON-4K RGB 
                           vid_merg_data                                          when vid_clor_yuv='0' and vid_std_4k = '1' else  --4K RGB                            
                           vid_bus_data;        --YUV
            
      -----------------------------------------------------------
      -- Video TRS Embed
      -----------------------------------------------------------      
      -- support 4k 96bits
      vid_trs_emb_4k: entity work.vid_trs_emb
      port map(
          iVID_CLK        => iCLK_150M,
          iVID_CE         => vid_trs_emb_en,          -- 13.5M/74M/148M
          iVID_DATA       => vid_trs_emb_vdin,        -- 96b bus
          iVID_ALPHA      => (others=>'0'),
          iVID_FVH        => vid_trs_emb_fvhin,      -- H: active low for active video pixel
          iVID_STD_SD     => vid_std_sd,
          iVID_STD_4K     => vid_std_4k,
          oVID_DATA       => vid_trs_emb_vdout,
          oVID_ALPHA      => open, 
          oVID_FVH        => vid_trs_emb_fvhout
      );
      
      -----------------------------------------------------------
      -- SD 20b -> 10b
      ----------------------------------------------------------- 
      sd_20b_10b:entity work.SD20TO10BIT
      port map(
          iCLK_VID        => iCLK_150M,
          iCLK_EN         => vid_trs_emb_en,
          iVID_FVH        => (others=>'0'),     -- not care
          iVID_DATA       => vid_trs_emb_vdout(19 downto 0),
          iVID_ALPHA      => vid_trs_emb_adout(9 downto 0),
          oDATA_EN        => vid_sd10b_ce,
          oVID_FVH        => open,
          oVID_DATA       => vid_sd10b_data,
          oVID_ALPHA      => open
      );
      
      process(iCLK_150M)
      begin
          if (iCLK_150M'event and iCLK_150M='1') then
              if (vid_std_sd='1') then
                  oRX_VID_EN     <= vid_sd10b_ce;
                  oRX_VID_DATA   <= conv_std_logic_vector(0,96-20) & vid_sd10b_data & vid_sd10b_data;
              else
                  oRX_VID_EN     <= vid_trs_emb_en;
                  oRX_VID_DATA   <= vid_trs_emb_vdout; 
              end if;
          end if;
      end process;      
      
end RTL;


