--*******************************************************************************************************************
-- Description:
--      
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2019/05/17  ZK          Initial version
--*******************************************************************************************************************

library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

library work;
use work.alpha_ext_lut_pkg.all;

entity graphic_mixer is
port(
    iVID_STD            : in    std_logic_vector(8 downto 0);
    iVID_CLK            : in    std_logic;
    iVID_CE             : in    std_logic;
    iVID_FVH_IN         : in    std_logic_vector(2 downto 0);
    iVID_BG_IN          : in    std_logic_vector(19 downto 0);
    iVID_FILL_IN        : in    std_logic_vector(19 downto 0);
    iVID_KEY_IN         : in    std_logic_vector(19 downto 0);
    oVID_FVH_OUT        : out   std_logic_vector(2 downto 0);
    oVID_MIX_OUT        : out   std_logic_vector(19 downto 0);
    oVID_BG_OUT         : out   std_logic_vector(19 downto 0);
    oVID_FILL_OUT       : out   std_logic_vector(19 downto 0);
    oVID_KEY_OUT        : out   std_logic_vector(19 downto 0)
);
end graphic_mixer;

architecture rtl of graphic_mixer is
    
    constant cPROC_DELAY    : integer:=11;
    
    signal vid_fvh          : std_logic_vector(2 downto 0);
    signal vid_act          : std_logic;
    signal vid_bg_data      : std_logic_vector(19 downto 0);
    signal vid_fill_data    : std_logic_vector(19 downto 0);

    signal vid_act_444      : std_logic;
    signal vid_fvh_444      : std_logic_vector(2 downto 0);
    signal vid_y444_bg      : std_logic_vector(9 downto 0);
    signal vid_cb444_bg     : std_logic_vector(9 downto 0);
    signal vid_cr444_bg     : std_logic_vector(9 downto 0);
    signal vid_y444_fill    : std_logic_vector(9 downto 0);
    signal vid_cb444_fill   : std_logic_vector(9 downto 0);
    signal vid_cr444_fill   : std_logic_vector(9 downto 0);

    signal vid_key_d1       : std_logic_vector(19 downto 0);
    signal vid_alpha        : std_logic_vector(9 downto 0);
    signal vid_alpha_d0     : std_logic_vector(9 downto 0);
    signal vid_alpha_d1     : std_logic_vector(9 downto 0);
    
    signal vid_act_mixer    : std_logic;
    signal vid_fvh_mixer    : std_logic_vector(2 downto 0);
    signal vid_data_mixer   : std_logic_vector(29 downto 0);
    
    signal vid_act_422      : std_logic;
    signal vid_fvh422_mix   : std_logic_vector(2 downto 0);
    signal vid_y422_mix     : std_logic_vector(9 downto 0);  
    signal vid_c422_mix     : std_logic_vector(9 downto 0);
    signal vid_mix_fvh      : std_logic_vector(2 downto 0);
    signal vid_mix_data     : std_logic_vector(19 downto 0);
    
--    attribute mark_debug    : string;
--    attribute mark_debug of iVID_CE         : signal is "true";
--    attribute mark_debug of iVID_FVH_IN     : signal is "true";
--    attribute mark_debug of iVID_BG_IN      : signal is "true";
--    attribute mark_debug of iVID_FILL_IN    : signal is "true";
--    attribute mark_debug of iVID_KEY_IN     : signal is "true";
--    attribute mark_debug of oVID_FVH_OUT    : signal is "true";
--    attribute mark_debug of oVID_MIX_OUT    : signal is "true";
--    attribute mark_debug of oVID_BG_OUT     : signal is "true";
--    attribute mark_debug of oVID_FILL_OUT   : signal is "true";
--    attribute mark_debug of oVID_KEY_OUT    : signal is "true";
    
--    attribute mark_debug of vid_fvh         : signal is "true";
--    attribute mark_debug of vid_act         : signal is "true";
--    attribute mark_debug of vid_bg_data     : signal is "true";
--    attribute mark_debug of vid_fill_data   : signal is "true";

--    attribute mark_debug of vid_act_444     : signal is "true";
--    attribute mark_debug of vid_y444_bg     : signal is "true";
--    attribute mark_debug of vid_cb444_bg    : signal is "true";
--    attribute mark_debug of vid_cr444_bg    : signal is "true";
--    attribute mark_debug of vid_y444_fill   : signal is "true";
--    attribute mark_debug of vid_cb444_fill  : signal is "true";
--    attribute mark_debug of vid_cr444_fill  : signal is "true";
--    attribute mark_debug of vid_alpha_d1    : signal is "true";
    
--    attribute mark_debug of vid_act_mixer   : signal is "true";
--    attribute mark_debug of vid_data_mixer  : signal is "true";
    
--    attribute mark_debug of vid_act_422     : signal is "true";
--    attribute mark_debug of vid_fvh422_mix  : signal is "true";
--    attribute mark_debug of vid_y422_mix    : signal is "true";
--    attribute mark_debug of vid_c422_mix    : signal is "true";
--    attribute mark_debug of vid_mix_data    : signal is "true";
    
begin

    ----------------------------------------------------------------------------------
    -- BG/Fill: DC Remove (2 clocks delay)
    ----------------------------------------------------------------------------------
    bg_dc_remove: entity work.yc_offset_remove
    port map(
        iBYPASS     => '0',
        iVID_CLK    => iVID_CLK,
        iVID_CE     => iVID_CE,
        iVID_FVH    => iVID_FVH_IN,
        iVID_DATA   => iVID_BG_IN,
        oVID_FVH    => vid_fvh,
        oVID_DATA   => vid_bg_data 
    );
    vid_act <= not (vid_fvh(1) or vid_fvh(0));
    
    fill_dc_remove: entity work.yc_offset_remove
    port map(
        iBYPASS     => '0',
        iVID_CLK    => iVID_CLK,
        iVID_CE     => iVID_CE,
        iVID_FVH    => iVID_FVH_IN,
        iVID_DATA   => iVID_FILL_IN,
        oVID_FVH    => open,
        oVID_DATA   => vid_fill_data 
    );
    ----------------------------------------------------------------------------------
    -- BG/Fill: 422 -> 444 (2 clock delay)
    ----------------------------------------------------------------------------------
    bg_yuv444: entity work.yc422to444_dulplicate
    port map(
        iBYPASS         => '0',
        iVID_CLK        => iVID_CLK,
        iVID_CE         => iVID_CE,
        iVID_FVH        => vid_fvh,
        iVID_Y422       => vid_bg_data(19 downto 10),
        iVID_C422       => vid_bg_data(9 downto 0),
        oVID_FVH        => vid_fvh_444,
        oVID_Y444       => vid_y444_bg,
        oVID_CB444      => vid_cb444_bg,
        oVID_CR444      => vid_cr444_bg
    );
    vid_act_444 <= not (vid_fvh_444(1) or vid_fvh_444(0));
    
    fill_yuv444: entity work.yc422to444_dulplicate
    port map(
        iBYPASS         => '0',
        iVID_CLK        => iVID_CLK,
        iVID_CE         => iVID_CE,
        iVID_FVH        => vid_fvh,
        iVID_Y422       => vid_fill_data(19 downto 10),
        iVID_C422       => vid_fill_data(9 downto 0),
        oVID_FVH        => open,
        oVID_Y444       => vid_y444_fill,
        oVID_CB444      => vid_cb444_fill,
        oVID_CR444      => vid_cr444_fill
    );
    
    ----------------------------------------------------------------------------------
    --  Key: Alpha Extend
    ----------------------------------------------------------------------------------
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                vid_key_d1  <= iVID_KEY_IN;
                vid_alpha   <= cALPHA_EXT_LUT(conv_integer(vid_key_d1(19 downto 10)));
                vid_alpha_d0<= vid_alpha;
                vid_alpha_d1<= vid_alpha_d0;
            end if;
        end if;
    end process;
    
    ----------------------------------------------------------------------------------
    -- Mixer (4 clocks delay)
    ----------------------------------------------------------------------------------
    vid_mixer_inst: entity work.vid_mixer
    port map(
        iVID_CLK        => iVID_CLK,
        iVID_CE         => iVID_CE,
        iVID_FVH_IN     => vid_fvh_444,
        iVID_BG_IN      => (vid_y444_bg & vid_cb444_bg & vid_cr444_bg),
        iVID_FILL_IN    => (vid_y444_fill & vid_cb444_fill & vid_cr444_fill),
        iVID_KEY_IN     => vid_alpha_d1,
        oVID_FVH_OUT    => vid_fvh_mixer,
        oVID_MIX_OUT    => vid_data_mixer
    );
    vid_act_mixer   <= not (vid_fvh_mixer(1) or vid_fvh_mixer(0));
    
    ----------------------------------------------------------------------------------
    -- Mix: 444 -> 422 (1 clock delay)
    ----------------------------------------------------------------------------------
    mix_yuv422: entity work.yc444to422_sample
    port map(
        iBYPASS     => '0',
        iVID_CLK    => iVID_CLK,
        iVID_CE     => iVID_CE,
        iVID_FVH    => vid_fvh_mixer,
        iVID_Y444   => vid_data_mixer(29 downto 20),
        iVID_CB444  => vid_data_mixer(19 downto 10),
        iVID_CR444  => vid_data_mixer(9 downto 0),
        oVID_FVH    => vid_fvh422_mix,
        oVID_Y422   => vid_y422_mix, 
        oVID_C422   => vid_c422_mix
    );
    
    ----------------------------------------------------------------------------------
    -- Mix: DC Add (1 clock delay)
    ----------------------------------------------------------------------------------
    mix_dc_add: entity work.yc_offset_add
    port map(
        iBYPASS     => '0',
        iCLIP_EN    => '0',      -- '1' clip to 0x40-0x3AC/0x40-0x3C0; '0': clip to 0x4-0x3FB
        iVID_CLK    => iVID_CLK,
        iVID_CE     => iVID_CE,
        iVID_FVH    => vid_fvh422_mix,
        iVID_DATA   => (vid_y422_mix & vid_c422_mix), 
        oVID_FVH    => vid_mix_fvh,
        oVID_DATA   => vid_mix_data 
    );
    
    ----------------------------------------------------------------------------------
    -- Latch Out (1 clock delay)
    ----------------------------------------------------------------------------------
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                oVID_FVH_OUT    <= vid_mix_fvh;
                oVID_MIX_OUT    <= vid_mix_data;
            end if;
        end if;
    end process;
    
    ----------------------------------------------------------------------------------
    -- Pipe Line Delay for BG/FILL/KEY
    ----------------------------------------------------------------------------------
    delay_bg: entity work.pipe_delay
    generic map(
        gBUS_WID    => 20,
        gDELAYS     => cPROC_DELAY
    )
    port map(
        iCLK        => iVID_CLK,
        iCLK_EN     => iVID_CE,
        -- bus delay
        iDIN_BUS    => iVID_BG_IN,
        oDOUT_BUS   => oVID_BG_OUT,
        -- bit delay
        iDIN_BIT    => '0',
        oDOUT_BIT   => open
    );
    
    delay_fill: entity work.pipe_delay
    generic map(
        gBUS_WID    => 20,
        gDELAYS     => cPROC_DELAY
    )
    port map(
        iCLK        => iVID_CLK,
        iCLK_EN     => iVID_CE,
        -- bus delay
        iDIN_BUS    => iVID_FILL_IN,
        oDOUT_BUS   => oVID_FILL_OUT,
        -- bit delay
        iDIN_BIT    => '0',
        oDOUT_BIT   => open
    );
    
    delay_key: entity work.pipe_delay
    generic map(
        gBUS_WID    => 20,
        gDELAYS     => cPROC_DELAY
    )
    port map(
        iCLK        => iVID_CLK,
        iCLK_EN     => iVID_CE,
        -- bus delay
        iDIN_BUS    => iVID_KEY_IN,
        oDOUT_BUS   => oVID_KEY_OUT,
        -- bit delay
        iDIN_BIT    => '0',
        oDOUT_BIT   => open
    );
                                    
end rtl;

