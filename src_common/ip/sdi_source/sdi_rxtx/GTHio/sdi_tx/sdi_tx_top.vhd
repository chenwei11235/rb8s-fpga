
--*******************************************************************************************************************
--  Description:
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/03/08  ZK          First draft
--  1.2     2018/04/26  ZK          Add port iVID_VPLD and adopt new DscrPktEmb module
--  1.3     2018/07/05  ZK          Add gSDI_PHY and oVID_CLK_EN
--                                  Add gDL_EN in CRCemb to disable two CRC modules used for DL standard
--                                  Add port iVidMod to support using 150MHz clock
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.smpteHD3g_pkg.all;

entity sdi_tx_top is
generic(
    gEDH_EN     : std_logic:='1';
    gVPLD       : std_logic:='1';
    gLINE_NUM   : std_logic:='1';
    gCRC        : std_logic:='1';
    gSDI_PHY    : std_logic:='1'
);
port (
    -- Video Interface
    iVID_STD    : in    std_logic_vector(7 downto 0);
    iVID_VPLD   : in    std_logic_vector(31 downto 0);  -- msb:lsb => byte 1:4
    iVID_CLK    : in    std_logic;
    iVID_CLK_EN : in    std_logic;                      -- 148M/74M/27M
    iVID_DATA   : in    std_logic_vector(19 downto 0);  -- high 10b for SD
    oVID_CLK_EN : out   std_logic;
    oVID_DATA   : out   std_logic_vector(19 downto 0)
);
end sdi_tx_top;


architecture RTL of sdi_tx_top is

    attribute keep          : string;

    signal p1n0             : std_logic;
    signal std_sd           : std_logic;
    signal vid_mode         : std_logic_vector(1 downto 0);
    signal vid_freq         : std_logic;
    signal vid_psf          : std_logic;
    
    signal dout_edh         : std_logic_vector(9 downto 0);
    signal vid_data_edh     : std_logic_vector(9 downto 0);
    signal y1c0             : std_logic;
    signal vid_sd_data      : std_logic_vector(9 downto 0);
    signal vid_data_mgt     : std_logic_vector(19 downto 0);
    signal vid_data_en_mgt  : std_logic;
    
    signal vid_vpld         : std_logic_vector(31 downto 0);
    signal dout_pl          : std_logic_vector(19 downto 0);
    signal vid_data_pl      : std_logic_vector(19 downto 0);
    signal dout_ln          : std_logic_vector(79 downto 0);
    signal vid_data_ln      : std_logic_vector(19 downto 0);
    signal dout_crc         : std_logic_vector(19 downto 0);
    signal vid_data_crc     : std_logic_vector(19 downto 0);
    signal vid_data_scramb  : std_logic_vector(19 downto 0);
    signal vid_data_extnd   : std_logic_vector(19 downto 0);
    
--    attribute mark_debug    : string;
--    attribute mark_debug of iVID_STD        : signal is "true";
--    attribute mark_debug of iVID_CLK_EN     : signal is "true";
--    attribute mark_debug of iVID_DATA       : signal is "true";
--    attribute mark_debug of vid_data_en_mgt : signal is "true";
--    attribute mark_debug of vid_data_mgt    : signal is "true";
--    attribute mark_debug of vid_data_pl     : signal is "true";
--    attribute mark_debug of vid_data_ln     : signal is "true";
--    attribute mark_debug of vid_data_crc    : signal is "true";
    
begin

    p1n0    <= '1'  when iVID_STD=x"11" else '0';
    std_sd  <= '1'  when iVID_STD=x"11" or iVID_STD=x"10" else '0';
    vid_mode<= "01" when std_sd='1' else            -- SD
               "10" when iVID_STD(6)='1' else       -- 3G
               "00";                                -- HD
    vid_freq<= std_sd or iVID_STD(0);
    with iVID_STD select
    vid_psf <= '1'  when vidStd_1080psf_30 | vidStd_1080psf_29 | vidStd_1080psf_25 |
                         vidStd_1080psf_24 | vidStd_1080psf_23,
               '0'  when others;
    
    ---------------------------------------------------------------------------------------------
    -- EDH (For SD)
    ---------------------------------------------------------------------------------------------
    edh_ins:entity work.edh_top
    port map(
        clk         => iVID_CLK,                -- input 27 mhz clock
        clk_en      => iVID_CLK_EN,
        enable      => '1',                 -- bypass=0, enable=1
        p1n0        => p1n0,                    -- 525=0, 625=1 standard
        mon0_ins1   => '1',                     -- 0=monitor, 1=insert
        din         => iVID_DATA(19 downto 10), -- input d1 data bus
        dout        => dout_edh,                -- output d1 data bus
    
        edh_pre_rx  => open,
        anc_flag_rx => open,
        ap_flag_rx  => open,
        ff_flag_rx  => open,
    
        edherr_cnt  => open,
        edherr_clr  => '0'
    );
    vid_data_edh    <= dout_edh when gEDH_EN='1' else iVID_DATA(19 downto 10);
    
    ---------------------------------------------------------------------------------------------
    -- Convert SD Bus to 20bit
    ---------------------------------------------------------------------------------------------
    -- convert 27MHz 10b format to 13.5MHz 20b for SD when gSDI_PHY='1'
    sd_bus_conv: if gSDI_PHY='1' generate
        YC_Det: entity work.Timing_Slicer
        port map(
            iVid_Clk    => iVID_CLK,
            iVid_din_en => iVID_CLK_EN,
            iVid_din    => vid_data_edh,    -- Y/C for HD
            oY1C0       => y1c0,
            oCb0Cr1     => open,
            oTRS_F      => open,
            oTRS_V      => open,
            oTRS_H      => open,
            oDL_Ch      => open             -- aligned with input, '0':Link_B; '1':Link_A
        );
        process(iVID_CLK)
        begin
            if (iVID_CLK'event and iVID_CLK='1') then
                if (iVID_CLK_EN='1') then
                    if (std_sd='1') then
                        if (y1c0='0') then
                            vid_sd_data  <= vid_data_edh;
                        else
                            vid_data_mgt <= vid_data_edh & vid_sd_data;
                        end if;
                    else
                        vid_data_mgt <= iVID_DATA;
                    end if;
                end if;
                vid_data_en_mgt <= (not std_sd and iVID_CLK_EN) or (std_sd and iVID_CLK_EN and y1c0);
            end if;
        end process;
    end generate sd_bus_conv;
    
    -- pass 27MHz 10b format to output for SD when gSDI_PHY='0'
    bus_bypass: if gSDI_PHY='0' generate
        process(iVID_CLK)
        begin
            if (iVID_CLK'event and iVID_CLK='1') then
                if (std_sd='1') then
                    vid_data_mgt    <= vid_data_edh & vid_data_edh;
                else
                    vid_data_mgt    <= iVID_DATA;
                end if;
                vid_data_en_mgt <= iVID_CLK_EN;
            end if;
        end process;
    end generate bus_bypass;
    
    ---------------------------------------------------------------------------------------------
    -- Video Payload
    ---------------------------------------------------------------------------------------------
    -- invert the byte order
    vid_vpld    <= iVID_VPLD(7 downto 0) & iVID_VPLD(15 downto 8) & iVID_VPLD(23 downto 16) & iVID_VPLD(31 downto 24);
    pl_ins: entity work.DscrPktEmb 
    port map( 
        iClk            => iVID_CLK,
        iVidMod         => vid_mode,
        iDscrDataVal    => '1',
        iDscrData       => vid_vpld, -- msb:lsb <=> byte 4/3/2/1
        iDin            => vid_data_mgt,
        iDinEn          => vid_data_en_mgt,
        iDscrPktBpass   => '0',
        iDL_En          => '0',
        oDout           => dout_pl,
        oDebug          => open
    );
    vid_data_pl     <= dout_pl when gVPLD='1' else vid_data_mgt;
               
    ---------------------------------------------------------------------------------------------
    -- Line Number
    ---------------------------------------------------------------------------------------------
    ln_ins: entity work.LineEmb
    port map( 
        iVidMod     => vid_mode,
        clk         => iVID_CLK,
        Din         => conv_std_logic_vector(0,60) & vid_data_pl,
        DinEn       => vid_data_en_mgt,
        Dout        => dout_ln
    );
    vid_data_ln     <= dout_ln(19 downto 0) when gLINE_NUM='1' else vid_data_pl;
    
    ---------------------------------------------------------------------------------------------
    -- CRC
    ---------------------------------------------------------------------------------------------
    crc_ins: entity work.CRCemb 
    generic map(
        gDL_EN      => '0'      -- '1' to support DL standard
        )
    port map (
        iVidMod     => vid_mode,
        clk         => iVID_CLK,
        Din         => vid_data_ln,
        DinEn       => vid_data_en_mgt,
        Dout        => dout_crc
    );
    vid_data_crc    <= dout_crc when gCRC='1' else vid_data_ln;
    
    ---------------------------------------------------------------------------------------------
    -- Scrambler
    ---------------------------------------------------------------------------------------------
    TXSCRMB: entity work.Scramb
    port map (
        clk    => iVID_CLK,
        Din    => vid_data_crc,
        DinEn  => vid_data_en_mgt,
        Dout   => vid_data_scramb
    );

    ---------------------------------------------------------------------------------------------
    -- Bit Extension
    ---------------------------------------------------------------------------------------------
    TXBITEXTN: entity work.BitExtnd
    port map (
        clk    => iVID_CLK,
        Din    => vid_data_scramb,
        DinEn  => vid_data_en_mgt,
        Dout   => vid_data_extnd
    );
    oVID_CLK_EN <= '1'            when gSDI_PHY='1' else vid_data_en_mgt;
    oVID_DATA   <= vid_data_extnd when gSDI_PHY='1' else vid_data_crc;
        
end RTL;




