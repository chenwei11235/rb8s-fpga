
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
--  1.4    2021/01/07   xx          Removed vanc_copy module,smpte352 payload embed all links
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.smpte_4k_pkg.all;
use work.smpte_pkg_conv.all;

entity sdi_tx_12g_top is
generic(
    gEDH_EN     : std_logic:='1';   -- only used for link 1
    gVPLD       : std_logic:='1';   -- only used for link 1
    gLINE_NUM   : std_logic:='1';   -- only used for link 1
    gVANC_COPY  : std_logic:='1';   -- used for each link
    gCRC        : std_logic:='1'    -- used for each link
);
port (
    -- Video Interface
    iVID_STD    : in    std_logic_vector(8 downto 0);
    iVID_VPLD   : in    std_logic_vector(31 downto 0);      -- msb:lsb => byte 1:4
    iVID_CLK    : in    std_logic;                           -- 297M@12G; 148M@SD/3G/6G; 74M@HD
    iVID_CLK_EN : in    std_logic;                           -- 148M@12G; 74M@6G; 27M@SD; '1'@HD/3G;              
    iVID_DATA   : in    std_logic_vector(79 downto 0);      -- b[9:0] for SD; b[19:0] for HD/3G; b[79:0] for 6G/12G; Y on higher 10b
    oVID_CLK_EN : out   std_logic;
    oVID_DATA   : out   std_logic_vector(79 downto 0)
);
end sdi_tx_12g_top;

architecture RTL of sdi_tx_12g_top is

    signal p1n0             : std_logic;
    signal std_sd           : std_logic;
    signal std_uhd          : std_logic;
    signal vid_mode         : std_logic_vector(1 downto 0);
    signal vid_vpld_in      : std_logic_vector(31 downto 0);
    signal vid_vpld_emb     : std_logic_vector(31 downto 0);
    signal vpld_cpy_en      : std_logic;
    
    signal dout_edh         : std_logic_vector(9 downto 0);
    signal vid_data_edh     : std_logic_vector(9 downto 0);
    signal vid_data_in      : std_logic_vector(79 downto 0);
    signal dout_pl          : std_logic_vector(79 downto 0);
    signal vid_data_pl      : std_logic_vector(79 downto 0);
    signal dout_ln          : std_logic_vector(79 downto 0);
    signal vid_data_ln      : std_logic_vector(79 downto 0);
    signal dout_copy        : std_logic_vector(79 downto 0);
    signal vid_data_copy    : std_logic_vector(79 downto 0);
    signal vid_data_dly_pl_o: std_logic_vector(79 downto 0);
    signal vid_data_dly     : std_logic_vector(79 downto 0);
    signal dout_crc         : std_logic_vector(79 downto 0);
    signal vid_data_crc     : std_logic_vector(79 downto 0);

    
--    attribute mark_debug    : string;
--    attribute mark_debug of iVID_STD        : signal is "true";
--    attribute mark_debug of iVID_CLK_EN     : signal is "true";
--    attribute mark_debug of iVID_DATA       : signal is "true";

--    attribute mark_debug of vid_data_in    : signal is "true";
--    attribute mark_debug of vid_data_pl     : signal is "true";
--    attribute mark_debug of vid_data_ln     : signal is "true";
--    attribute mark_debug of vid_data_dly    : signal is "true";
--    attribute mark_debug of vid_data_copy   : signal is "true";
--    attribute mark_debug of vid_data_crc    : signal is "true";
    
begin

    p1n0        <= '1'  when iVID_STD=vidStd_SD_625 else '0';
    std_sd      <= vidStd_is_rate_SD(iVID_STD);
    std_uhd     <= vidStd_is_rate_6Gb(iVID_STD) or vidStd_is_rate_12Gb(iVID_STD);
    vid_mode    <= "01" when vidStd_is_rate_SD('0' & iVID_STD(7 downto 0))='1' else     -- SD
                   "10" when vidStd_is_rate_3Gb('0' & iVID_STD(7 downto 0))='1' else    -- 3G
                   "00";                                                                -- HD
               
    ---------------------------------------------------------------------------------------------
    -- Link 1 Processing Path
    ---------------------------------------------------------------------------------------------
    -- EDH
    edh_ins:entity work.edh_top
    port map(
        clk         => iVID_CLK,                -- input 27 mhz clock
        clk_en      => iVID_CLK_EN,
        enable      => '1',                     -- bypass=0, enable=1
        p1n0        => p1n0,                    -- 525=0, 625=1 standard
        mon0_ins1   => '1',                     -- 0=monitor, 1=insert
        din         => iVID_DATA(9 downto 0),   -- input d1 data bus
        dout        => dout_edh,                -- output d1 data bus
    
        edh_pre_rx  => open,
        anc_flag_rx => open,
        ap_flag_rx  => open,
        ff_flag_rx  => open,
    
        edherr_cnt  => open,
        edherr_clr  => '0'
    );
    vid_data_edh    <= dout_edh when gEDH_EN='1' else iVID_DATA(9 downto 0);
    
    -- 1 clock delay for HD/3G
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                if (std_sd='1') then
                    vid_data_in(19 downto 0)<= vid_data_edh & vid_data_edh;
                else
                    vid_data_in             <= iVID_DATA;
                end if;
            end if;
        end if;
    end process; 
    
    
    ---------------------------------------------------------------------------------------------
    -- For each link
    ---------------------------------------------------------------------------------------------
    vid_vpld_in     <= iVID_VPLD;  -- byte 4 bit 2 is used for "Audio copy status"
    vid_vpld_emb    <= vid_vpld_in(7 downto 0) & vid_vpld_in(15 downto 8) & vid_vpld_in(23 downto 16) & vid_vpld_in(31 downto 24);
    
    pl_emb_group: for i in 0 to 3 generate 
        -- payload embed
        pl_ins: entity work.DscrPktEmb 
        port map( 
            iClk            => iVID_CLK,
            iVidMod         => vid_mode,
            iDscrDataVal    => '1',
            iDscrData       => vid_vpld_emb,    -- msb:lsb <=> byte 4/3/2/1
            iDin            => vid_data_in(20*i+19 downto 20*i),
            iDinEn          => iVID_CLK_EN,
            iDscrPktBpass   => '0',
            iDL_En          => '0',
            oDout           => dout_pl(20*i+19 downto 20*i),
            oDebug          => open
        );
    end generate pl_emb_group;
        
    -- Line num insert
    ln_ins: entity work.LineEmb
    port map( 
        iVidMod     => vid_mode,
        clk         => iVID_CLK,
        Din         => dout_pl,   ---80 bit 
        DinEn       => iVID_CLK_EN,
        Dout        => dout_ln
    );
    
    crc_ins_group: for i in 0 to 3 generate
        crc_ins: entity work.CRCemb 
        generic map(
            gDL_EN      => '0'      -- '1' to support DL standard
            )
        port map (
            iVidMod     => vid_mode,
            clk         => iVID_CLK,
            Din         => dout_ln(20*i+19 downto 20*i),
            DinEn       => iVID_CLK_EN,
            Dout        => dout_crc(20*i+19 downto 20*i)
        );
    end generate crc_ins_group;
    
    vid_data_crc    <= dout_crc;
    
    ---------------------------------------------------------------------------------------------
    -- Output
    ---------------------------------------------------------------------------------------------
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                oVID_DATA   <= vid_data_crc;
            end if;
        end if;
    end process;
    oVID_CLK_EN <= iVID_CLK_EN;
    
end RTL;




