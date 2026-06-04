--*******************************************************************************************************************
-- Description:
--      Requirements:
--      if gODDR_EN='0', gSD_BUS_20b must be '1', iVID_CE must be '1', iVID_CLK should be 148MHz/74MHz/148.5MHz for 3G/HD/SD standards.
--      if gODDR_EN='1', iVID_CLK must be 148.5MHz for SD format (iVID_CE could either 13.5MHz or 27MHz depending on gSD_BUS_20b).
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/04/17  ZK          Initial version
--  1.2     2018/05/04  ZK          Generate 27M clock output for SD format although the data bus is still 20b
--*******************************************************************************************************************
LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.STD_LOGIC_ARITH.ALL;
USE IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.smpte_4k_pkg.all;

library UNISIM;
use UNISIM.vcomponents.all;

entity hdmi_tx_vid is
generic(
    gODDR_EN        : std_logic:='1';   -- use ODDR primitive for outputing clock and data
    gSD_BUS_20b     : std_logic:='0';   -- 10b or 20b bus for SD format
    gHD_CLK_DIV2    : std_logic:='1'    -- divide iVID_CLK by 2 for HD format when outuput clock
    );
port ( 
    iVID_CLK        : in    std_logic;
    iVID_CE         : in    std_logic;
    iVID_DATA       : in    std_logic_vector(19 downto 0);  -- embedded sync format
    iVID_STD        : in    std_logic_vector(8 downto 0);
    
    oHDMI_OUT_CLK   : out   std_logic;
    oHDMI_OUT_B_CB  : out   std_logic_vector(7 downto 0);
    oHDMI_OUT_R_CR  : out   std_logic_vector(7 downto 0);
    oHDMI_OUT_G_Y   : out   std_logic_vector(7 downto 0);
    oHDMI_OUT_HSYNC : out   std_logic;
    oHDMI_OUT_VSYNC : out   std_logic;
    oHDMI_OUT_DE    : out   std_logic
);
end hdmi_tx_vid;

architecture rtl of hdmi_tx_vid is

    signal vid_std_sd       : std_logic;
    signal vid_std_hd       : std_logic;
    signal vid_ce_sd20b     : std_logic;
    signal vid_data_sd20b   : std_logic_vector(19 downto 0);
    signal vid_ce_in        : std_logic;
    signal vid_data_in      : std_logic_vector(19 downto 0);
    signal vid_data         : std_logic_vector(95 downto 0);
    signal vid_fvh          : std_logic_vector(2 downto 0);
    
    signal hdmi_out_clk     : std_logic;
    signal hdmi_out_b_cb_p  : std_logic_vector(7 downto 0);
    signal hdmi_out_r_cr_p  : std_logic_vector(7 downto 0);
    signal hdmi_out_g_y_p   : std_logic_vector(7 downto 0);
    signal hdmi_out_hsync   : std_logic;
    signal hdmi_out_vsync   : std_logic;
    signal hdmi_out_de      : std_logic;
      
    signal reg_out          : std_logic_vector(26 downto 0);
    signal reg_oddr_out     : std_logic_vector(26 downto 0);
    signal clk_3g_d1        : std_logic;
    signal clk_3g_d2        : std_logic;
    signal clk_hd_div       : std_logic;
    signal clk_hd_d1        : std_logic;
    signal clk_hd_d2        : std_logic;
    signal sd_clk_cnt       : std_logic_vector(3 downto 0);
    signal clk_sd_d1        : std_logic;
    signal clk_sd_d2        : std_logic;
    signal clk_oddr_d1      : std_logic;
    signal clk_oddr_d2      : std_logic;
         
begin
    
    vid_std_sd  <= vidStd_is_rate_SD(iVID_STD);
    vid_std_hd  <= vidStd_is_rate_HD(iVID_STD);
    
    ----------------------------------------------------------
    ---- SD Bus Conversion
    ----------------------------------------------------------
    sd_20b_conv: if (gSD_BUS_20b='0') generate 
        SD10TO20BIT_inst: entity work.SD10TO20BIT
        port map(
            iCLK_VID    => iVID_CLK,
            iDATA_EN    => iVID_CE,
            iVID_DATA   => iVID_DATA(9 downto 0),
            iVID_ALPHA  => (others=>'0'),
            oCLK_EN     => vid_ce_sd20b,
            oVID_DATA   => vid_data_sd20b,
            oVID_ALPHA  => open
        );
        process(iVID_CLK)
        begin
            if (iVID_CLK'event and iVID_CLK='1') then
                if (vid_std_sd='1') then
                    vid_ce_in   <= vid_ce_sd20b;
                    vid_data_in <= vid_data_sd20b;
                else
                    vid_ce_in   <= iVID_CE;
                    vid_data_in <= iVID_DATA;
                end if;
            end if;
        end process;
    end generate sd_20b_conv;
    
    sd_20b_pass: if (gSD_BUS_20b='1') generate 
        process(iVID_CLK)
        begin
            if (iVID_CLK'event and iVID_CLK='1') then
                vid_ce_in   <= iVID_CE;
                vid_data_in <= iVID_DATA;
            end if;
        end process;
    end generate sd_20b_pass;
    
    ----------------------------------------------------------
    ---- FVH Generation
    ----------------------------------------------------------
    video_info_inst: entity work.video_info
    generic map(
        gSD525_MODE => '1',   -- '0': 480 active lines; '1': 487 active lines
        gSD_BUS_20b => '1'    -- '0': 27MHz with 10b; '1':13.5MHz with 20b
        )
    port map(
        iSTD_4K     => '0',
        iSTD_SD     => vid_std_sd,
        iCLK        => iVID_CLK,
        iCLK_EN     => vid_ce_in,                      -- 27M(13.5MHz)/74M/148M
        iVID_IN     => (conv_std_logic_vector(0,96-20) & vid_data_in),
        iALPHA_IN   => (others=>'0'),
        oVID_OUT    => vid_data,
        oALPHA_OUT  => open,
        oVID_YnC    => open,
        oVID_TRS    => open,
        oVID_FVH    => vid_fvh
    );
    
    ----------------------------------------------------------
    ---- SIL9136 Timing Generation
    ----------------------------------------------------------
    hdmi_tx_9136_inst: entity work.hdmi_tx_9136
    port map( 
        -- hdmi tx signals      
        iTX_CLK_IN      => iVID_CLK,                -- tx video sys clk sd:13.5M; hd:74M; 3G: 148.5M
        iTX_CLK_CE      => vid_ce_in,
        iTX_DATA_IN     => vid_data(19 downto 0),
        iTX_STD_IN      => iVID_STD,                -- tx video standard: defined in "smpte_4k_pkg.vhd"
        iTX_FVH_IN      => vid_fvh,
        
        oHDMI_OUT_CLK   => hdmi_out_clk,
        oHDMI_OUT_B_CB  => hdmi_out_b_cb_p,
        oHDMI_OUT_R_CR  => hdmi_out_r_cr_p,
        oHDMI_OUT_G_Y   => hdmi_out_g_y_p,
        oHDMI_OUT_HSYNC => hdmi_out_hsync,
        oHDMI_OUT_VSYNC => hdmi_out_vsync,
        oHDMI_OUT_DE    => hdmi_out_de
    );
      
    ----------------------------------------------------------
    ---- ODDR
    ----------------------------------------------------------
    reg_to_port: if gODDR_EN='0' generate
        oHDMI_OUT_CLK       <= hdmi_out_clk;
        oHDMI_OUT_B_CB      <= hdmi_out_b_cb_p;
        oHDMI_OUT_R_CR      <= hdmi_out_r_cr_p;
        oHDMI_OUT_G_Y       <= hdmi_out_g_y_p;
        oHDMI_OUT_HSYNC     <= hdmi_out_hsync;
        oHDMI_OUT_VSYNC     <= hdmi_out_vsync;
        oHDMI_OUT_DE        <= hdmi_out_de;
    end generate reg_to_port;
    
    oddr_to_port: if gODDR_EN='1' generate
        -- signals
        reg_out    <= hdmi_out_de & hdmi_out_vsync & hdmi_out_hsync & hdmi_out_g_y_p & hdmi_out_r_cr_p & hdmi_out_b_cb_p;
        reg_oddr: for i in 0 to 26 generate
            reg_oddr_inst : ODDRE1
            generic map (
                IS_C_INVERTED => '0',  -- Optional inversion for C
                IS_D1_INVERTED => '0', -- Optional inversion for D1
                IS_D2_INVERTED => '0', -- Optional inversion for D2
                SRVAL => '0'           -- Initializes the ODDRE1 Flip-Flops to the specified value ('0', '1')
            )
            port map (
                Q   => reg_oddr_out(i), -- 1-bit output: Data output to IOB
                C   => iVID_CLK,        -- 1-bit input: High-speed clock input
                D1  => reg_out(i),      -- 1-bit input: Parallel data input 1
                D2  => reg_out(i),      -- 1-bit input: Parallel data input 2
                SR  => '0'              -- 1-bit input: Active High Async Reset
             );
            oHDMI_OUT_B_CB      <= reg_oddr_out(7 downto 0);
            oHDMI_OUT_R_CR      <= reg_oddr_out(15 downto 8);
            oHDMI_OUT_G_Y       <= reg_oddr_out(23 downto 16);
            oHDMI_OUT_HSYNC     <= reg_oddr_out(24);
            oHDMI_OUT_VSYNC     <= reg_oddr_out(25);
            oHDMI_OUT_DE        <= reg_oddr_out(26);
        end generate reg_oddr;
        
        -- clock
        clk_3g_d1   <= '1';
        clk_3g_d2   <= '0';
        
        process(iVID_CLK)
        begin
            if (iVID_CLK'event and iVID_CLK='1') then
                clk_hd_div  <=  vid_ce_in;
            end if;
        end process;
        clk_hd_d1   <= '1' when gHD_CLK_DIV2='0' else clk_hd_div;
        clk_hd_d2   <= '0' when gHD_CLK_DIV2='0' else clk_hd_div;
        
        process(iVID_CLK)
        begin
            if (iVID_CLK'event and iVID_CLK='1') then
                if (vid_ce_in='1') then -- vid_ce_in is always 13.5MHz
                    sd_clk_cnt  <= (others=>'0');
                else
                    sd_clk_cnt  <= sd_clk_cnt + '1';
                end if;
                
                -- for SD format, the data bus is 20b, but the clock should be sent 27MHz for pixel dulplicate requirement for HDMI stream
                if (sd_clk_cnt="0000") then
                    clk_sd_d1   <= '0';
                    clk_sd_d2   <= '0';
                elsif (sd_clk_cnt="0010") then
                    clk_sd_d1   <= '1';
                    clk_sd_d2   <= '1';
                elsif (sd_clk_cnt="0101") then
                    clk_sd_d1   <= '0';
                    clk_sd_d2   <= '0';
                elsif (sd_clk_cnt="1000") then
                    clk_sd_d1   <= '1';
                    clk_sd_d2   <= '1';
                end if;
            end if;
        end process;
        
        process(iVID_CLK)
        begin
            if (iVID_CLK'event and iVID_CLK='1') then
                if (vid_std_sd='1') then
                    clk_oddr_d1 <= clk_sd_d1;
                    clk_oddr_d2 <= clk_sd_d2;
                elsif (vid_std_hd='1') then
                    -- when gHD_CLK_DIV2='1', clk_oddr_d1/clk_oddr_d2 are actually identical to vid_ce_in because they are delayed two clocks to it
                    clk_oddr_d1 <= clk_hd_d1;
                    clk_oddr_d2 <= clk_hd_d2;
                else
                    clk_oddr_d1 <= clk_3g_d1;
                    clk_oddr_d2 <= clk_3g_d2;
                end if;
            end if;
        end process;
        
        clk_oddr_inst : ODDRE1
        generic map (
            IS_C_INVERTED => '0',  -- Optional inversion for C
            IS_D1_INVERTED => '0', -- Optional inversion for D1
            IS_D2_INVERTED => '0', -- Optional inversion for D2
            SRVAL => '0'           -- Initializes the ODDRE1 Flip-Flops to the specified value ('0', '1')
        )
        port map (
            Q   => oHDMI_OUT_CLK,   -- 1-bit output: Data output to IOB
            C   => iVID_CLK,        -- 1-bit input: High-speed clock input
            D1  => clk_oddr_d1,     -- 1-bit input: Parallel data input 1
            D2  => clk_oddr_d2,     -- 1-bit input: Parallel data input 2
            SR  => '0'              -- 1-bit input: Active High Async Reset
         );
         
    end generate oddr_to_port;   
   
end rtl;
