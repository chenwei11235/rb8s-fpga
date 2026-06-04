-----------------------------------------------------------------------------------------
-- Description
--      Generate video timing flags
--
--          oVID_YnC: 00/01/10/11 => Cb/Y0/Cr/Y1 (for SD)
--                    bit(0): 0/1 => Cb/Cr (for HD)
--                                   Y0/Y1
--          oVID_TRS: one-clock high aligned with 0x3FF
--          oVID_FVH: F/V is altered after EAV
--                    H is the flag for Active Video area (Low Active)
--          oVID_PIC: toggled every other frame at line 1    
--
-----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  ZK          2017/11/01  Initial Draft
-- 1.2  ZK          2017/11/27  Correct the standard recognization between 1080i and 1080p
-- 1.3  ZK          2018/01/05  Remove the port iSTD_SD and add port oVID_LNCNT
-- 1.4  ZK          2018/01/24  Support slice FVH for 4K format
-- 1.5  LGX         2018/03/13  Add back the port iSTD_SD
-- 1.6  ZK          2018/04/12  Add module sd525_vblk_crrct
--                              Remove generating oVID_PIC and oVID_LNCNT
-- 1.7  ZK          2018/09/18  Add gSD525_CRRCT
-- 1.8  ligx        2019/04/15  iALPHA_IN use low 20 bit in non-4k mode 
-- 1.9  CW          2025/06/11  Add input port iVID_FVH and iproc_source_sel 
-----------------------------------------------------------------------------------------
library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

entity video_info_fvh is
generic(
    gSD525_CRRCT: std_logic:='1';   -- '1' enable SD525 VANC correction block
    gSD525_MODE : std_logic:='1';   -- '0': 480 active lines; '1': 487 active lines
    gSD_BUS_20b : std_logic:='0'    -- '0': 27MHz with 10b; '1':13.5MHz with 20b
    );
port (
    iSTD_4K     : in    std_logic;
    iSTD_SD     : in    std_logic;
    iCLK        : in    std_logic;
    iCLK_EN     : in    std_logic;                      -- 27M(13.5MHz)/74M/148M
    iVID_FVH    : in    std_logic_vector(2 downto 0);
    iproc_source_sel    : in    std_logic_vector(4 downto 0);
    iVID_IN     : in    std_logic_vector(95 downto 0);
    iALPHA_IN   : in    std_logic_vector(47 downto 0);
    oVID_OUT    : out   std_logic_vector(95 downto 0);
    oALPHA_OUT  : out   std_logic_vector(47 downto 0);
    oVID_YnC    : out   std_logic_vector(1 downto 0);
    oVID_TRS    : out   std_logic;
    oVID_FVH    : out   std_logic_vector(2 downto 0)
    );
end video_info_fvh;

architecture rtl of video_info_fvh is

    component timing_slicer_fvh
    port (
        iVid_Clk        : in    std_logic;
        iVid_din_en     : in    std_logic;
        iVid_din        : in    std_logic_vector (9 downto 0);    -- Y/C for HD
        iVID_FVH        : in    std_logic_vector(2 downto 0);
        iproc_source_sel    : in    std_logic_vector(4 downto 0);
        oY1C0           : out   std_logic;
        oCb0Cr1         : out   std_logic;
        oTRS_F          : out   std_logic;
        oTRS_V          : out   std_logic;
        oTRS_H          : out   std_logic;
        oDL_Ch          : out   std_logic   -- aligned with input, '0':Link_B; '1':Link_A
    );
    end component;
    
    component timing_slicer_20b_fvh
    port (
        iVid_Clk        : in    std_logic;
        iVid_din_en     : in    std_logic;                      -- 13.5MHz/74MHz/148MHz
        iVid_din        : in    std_logic_vector(19 downto 0);  -- Y@19..10; C@9..0
        iVID_FVH        : in    std_logic_vector(2 downto 0);
        iproc_source_sel    : in    std_logic_vector(4 downto 0);
        oCb0Cr1         : out   std_logic;
        oTRS_F          : out   std_logic;
        oTRS_V          : out   std_logic;
        oTRS_H          : out   std_logic;
        oDL_Ch          : out   std_logic   -- aligned with input, '0':Link_B; '1':Link_A
    );
    end component;
    
    signal vid_din_d0   : std_logic_vector(19 downto 0);
    signal alpha_din_d0 : std_logic_vector(19 downto 0);
    signal trs_f_d0     : std_logic;
    signal trs_v_d0     : std_logic;
    signal trs_h_d0     : std_logic;
    signal trs_fvh      : std_logic_vector(2 downto 0);
    signal trs_h_d1     : std_logic;
    signal trs_flag     : std_logic;
    signal ync          : std_logic_vector(1 downto 0);
    
    type tDATA20_DLY is array (4 downto 0) of std_logic_vector(19 downto 0);
    type tDATA10_DLY is array (4 downto 0) of std_logic_vector(9 downto 0);
    type tDATA3_DLY  is array (4 downto 0) of std_logic_vector(2 downto 0);
    type tDATA2_DLY  is array (4 downto 0) of std_logic_vector(1 downto 0);
    signal vid_din_dly  : tDATA20_DLY;
    signal alpha_din_dly: tDATA20_DLY;
    signal ync_dly      : tDATA2_DLY;    
    signal trs_fvh_dly  : tDATA3_DLY;
    
    signal trs_f_4k     : std_logic;
    signal trs_v_4k     : std_logic;
    signal trs_h_4k     : std_logic;
    signal trs_4k       : std_logic;
    signal vid_din4k_d1 : std_logic_vector(95 downto 0);
    signal alpha_din4k_d1:std_logic_vector(47 downto 0);
    
    signal vid_data_out         : std_logic_vector(95 downto 0);
    signal vid_alpha_out        : std_logic_vector(47 downto 0);
    signal vid_ync_out          : std_logic_vector(1 downto 0);
    signal vid_trs_out          : std_logic;
    signal vid_fvh_out          : std_logic_vector(2 downto 0);
    signal vid_fvh_crrct_in     : std_logic_vector(2 downto 0);
    signal vid_data_crrct_in    : std_logic_vector(146 downto 0);
    signal vid_fvh_crrct_out    : std_logic_vector(2 downto 0);
    signal vid_data_crrct_out   : std_logic_vector(146 downto 0);
        
--    attribute mark_debug    : string;
    
--    attribute mark_debug of iCLK_EN     : signal is "true";
--    attribute mark_debug of iSTD_4K     : signal is "true";
--    attribute mark_debug of trs_v_d0    : signal is "true";
--    attribute mark_debug of trs_h_d0    : signal is "true";
--    attribute mark_debug of trs_fvh     : signal is "true";
--    attribute mark_debug of oVID_FVH    : signal is "true";

--    attribute mark_debug of vid_din_d0  : signal is "true";
--    attribute mark_debug of trs_f_d0    : signal is "true";
--    attribute mark_debug of trs_v_d0    : signal is "true";
--    attribute mark_debug of trs_h_d0    : signal is "true";

    attribute DONT_TOUCH : string;
    attribute DONT_TOUCH of trs_f_d0, trs_v_d0, trs_h_d0 ,iproc_source_sel,trs_fvh, vid_fvh_crrct_out,vid_din_d0: signal is "TRUE";
    
begin
    
    vid_din_d0  <= iVID_IN(19 downto 0);
    alpha_din_d0<= iALPHA_IN(19 downto 0);
    
    sd_bus_10b: if gSD_BUS_20b='0' generate
        timing_inst:timing_slicer_fvh
        port map(
            iVid_Clk        => iCLK,
            iVid_din_en     => iCLK_EN,
            iVid_din        => vid_din_d0(9 downto 0),  -- Y/C for HD
            iVID_FVH        => iVID_FVH,
            iproc_source_sel  => iproc_source_sel,
            oY1C0           => open,
            oCb0Cr1         => open,
            oTRS_F          => trs_f_d0,
            oTRS_V          => trs_v_d0,
            oTRS_H          => trs_h_d0,
            oDL_Ch          => open
        );
    end generate sd_bus_10b;
    
    sd_bus_20b: if gSD_BUS_20b='1' generate
        timing_inst:timing_slicer_20b_fvh
        port map(
            iVid_Clk        => iCLK,
            iVid_din_en     => iCLK_EN,
            iVid_din        => vid_din_d0,
            iVID_FVH        => iVID_FVH,
            iproc_source_sel  => iproc_source_sel,
            oCb0Cr1         => open,
            oTRS_F          => trs_f_d0,
            oTRS_V          => trs_v_d0,
            oTRS_H          => trs_h_d0,
            oDL_Ch          => open
        );
    end generate sd_bus_20b;
    
    -- TRS for 4K
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (iVID_IN(95 downto 88)=x"FF" and iVID_IN(71 downto 64)=x"00" and iVID_IN(47 downto 40)=x"00") then
                    trs_f_4k    <= iVID_IN(22);
                    trs_v_4k    <= iVID_IN(21);
                    trs_h_4k    <= iVID_IN(20);
                    trs_4k      <= '1';
                else
                    trs_4k      <= '0';
                end if;
            end if;
        end if;
    end process;
    
    trs_fvh <= (trs_f_d0 & trs_v_d0 & trs_h_d0) when iSTD_4K='0' else
               (trs_f_4k & trs_v_4k & trs_h_4k);
    
    -- TRS Flag
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                trs_h_d1    <= trs_h_d0;
                trs_flag    <= trs_h_d0 xor trs_h_d1;
            end if;
        end if;
    end process;
    
    -- YnC Flag
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (trs_flag='1') then
                    ync <= "10";
                else
                    ync <= ync + '1';
                end if;
            end if;
        end if;
    end process;
    
    -- Pipe Line Delay
    -- trs_flag is supposed to be aligned with 0x3FF word, it is necessary to delay 5 clocks
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                ync_dly         <= ync_dly(3 downto 0) & ync;
                trs_fvh_dly     <= trs_fvh_dly(3 downto 0) & trs_fvh;
                vid_din_dly     <= vid_din_dly(3 downto 0) & vid_din_d0;
                alpha_din_dly   <= alpha_din_dly(3 downto 0) & alpha_din_d0;
                vid_din4k_d1    <= iVID_IN;
                alpha_din4k_d1  <= iALPHA_IN;
            end if;
        end if;
    end process;
    
    -- Output
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (iSTD_4K='1') then
                    vid_data_out    <= vid_din4k_d1;
                    vid_alpha_out   <= alpha_din4k_d1;
                    vid_ync_out     <= "00";
                    vid_trs_out     <= trs_4k;
                    vid_fvh_out(2)  <= trs_fvh(2);
                    vid_fvh_out(1)  <= trs_fvh(1);
                    vid_fvh_out(0)  <= trs_fvh(0) or trs_fvh_dly(0)(0);  -- active video flag (active low)
                elsif (gSD_BUS_20b='0' or iSTD_SD='0') then
                    vid_data_out    <= conv_std_logic_vector(0,96-20) & vid_din_dly(4);
                    vid_alpha_out   <= conv_std_logic_vector(0,48-20) & alpha_din_dly(4);
                    vid_ync_out     <= ync_dly(4);
                    vid_trs_out     <= trs_flag;
                    vid_fvh_out(2)  <= trs_fvh_dly(0)(2);
                    vid_fvh_out(1)  <= trs_fvh_dly(0)(1);
                    vid_fvh_out(0)  <= trs_fvh_dly(0)(0) or trs_fvh_dly(4)(0);  -- active video flag (active low)
                else
                    vid_data_out    <= conv_std_logic_vector(0,96-20) & vid_din_dly(2);
                    vid_alpha_out   <= conv_std_logic_vector(0,48-20) & alpha_din_dly(2);
                    vid_ync_out     <= ync_dly(2);
                    vid_trs_out     <= trs_flag;
                    vid_fvh_out(2)  <= trs_fvh_dly(0)(2);
                    vid_fvh_out(1)  <= trs_fvh_dly(0)(1);
                    vid_fvh_out(0)  <= trs_fvh_dly(0)(0) or trs_fvh_dly(2)(0);  -- active video flag (active low)
                end if;
            end if;
        end if;
    end process;
    
    -- SD525 VBLK correction
    vid_fvh_crrct_in    <= vid_fvh_out;
    vid_data_crrct_in   <= vid_trs_out & vid_ync_out & vid_alpha_out & vid_data_out;
    sd525_vblk_crrct_inst: entity work.sd525_vblk_crrct
    generic map(
        gVBLK_MODE  => gSD525_MODE,
        gDATA_WIDTH => 147
        )
    port map(
        iVID_CLK    => iCLK,
        iVID_CE     => iCLK_EN,
        iVID_FVH    => vid_fvh_crrct_in,
        iVID_DATA   => vid_data_crrct_in,
        oVID_FVH    => vid_fvh_crrct_out,
        oVID_DATA   => vid_data_crrct_out
    );
    oVID_OUT    <= vid_data_crrct_out(95 downto 0)      when gSD525_CRRCT='1' else vid_data_crrct_in(95 downto 0);
    oALPHA_OUT  <= vid_data_crrct_out(143 downto 96)    when gSD525_CRRCT='1' else vid_data_crrct_in(143 downto 96);
    oVID_YnC    <= vid_data_crrct_out(145 downto 144)   when gSD525_CRRCT='1' else vid_data_crrct_in(145 downto 144);
    oVID_TRS    <= vid_data_crrct_out(146)              when gSD525_CRRCT='1' else vid_data_crrct_in(146);
    oVID_FVH    <= vid_fvh_crrct_out                    when gSD525_CRRCT='1' else vid_fvh_crrct_in;
    
end rtl;