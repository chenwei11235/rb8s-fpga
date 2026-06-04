-----------------------------------------------------------------------------------------
-- Description
--      RGB Gain and then Offset Adjusting   
--      Total 8 fixed clocks delay
-----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  KZ          2016/10/21  Initial Draft
-- 1.2  WYK         2020/02/21  Add the port oVID_FVH
-----------------------------------------------------------------------------------------

library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.std_logic_arith.all;
use IEEE.std_logic_unsigned.all;

library work;
use work.proc_rgb_pkg.all;

entity rgb_adj is
port(
    iCLK        : in    std_logic;
    iCLK_EN     : in    std_logic;
    -- Inputs
    iVID_FVH    : in    std_logic_vector(2 downto 0);
    iACT        : in    std_logic;
    iR_IN       : in    std_logic_vector(9 downto 0);
    iG_IN       : in    std_logic_vector(9 downto 0);
    iB_IN       : in    std_logic_vector(9 downto 0);
    -- Controls
    iBYPASS     : in    std_logic;
    iRGB_CTRL   : in    tPROC_RGB_CTRL;
    -- Outputs
    oVID_FVH    : out   std_logic_vector(2 downto 0);
    oACT        : out   std_logic;
    oR_OUT      : out   std_logic_vector(9 downto 0);
    oG_OUT      : out   std_logic_vector(9 downto 0);
    oB_OUT      : out   std_logic_vector(9 downto 0)
);
end rgb_adj;

architecture rtl of rgb_adj is

    component gain_offset is
    generic(
        gDATA_WIDTH     : integer:=10;      -- data width
        gGAIN_WIDTH     : integer:=11;      -- gain_in width
        gGAIN_FRAC_NUM  : integer:=7        -- the fractional bits of gain_in
        );
    port(
        iCLK        : in    std_logic;
        iCLK_EN     : in    std_logic;
        iDATA       : in    std_logic_vector(gDATA_WIDTH-1 downto 0);
        iGAIN_EN    : in    std_logic;
        iGAIN       : in    std_logic_vector(gGAIN_WIDTH-1 downto 0);
        iOFFSET_EN  : in    std_logic;
        iOFFSET     : in    std_logic_vector(gDATA_WIDTH downto 0);     -- the MSB is for sign, others are the absolute value
        oDATA       : out   std_logic_vector(gDATA_WIDTH-1 downto 0)
    );
    end component;

    type tFVH_DLY is array (8 downto 1) of std_logic_vector(2 downto 0);
    signal fvh_dly      : tFVH_DLY;
    
    signal act_dly          : std_logic_vector(8 downto 1);
    
    signal r_in             : std_logic_vector(9 downto 0);
    signal r_gain_en        : std_logic;
    signal r_offset_en      : std_logic;
    signal r_gain           : std_logic_vector(10 downto 0);
    signal r_offset         : std_logic_vector(10 downto 0);
    signal r_out            : std_logic_vector(9 downto 0);
    
    signal g_in             : std_logic_vector(9 downto 0);
    signal g_gain_en        : std_logic;
    signal g_offset_en      : std_logic;
    signal g_gain           : std_logic_vector(10 downto 0);
    signal g_offset         : std_logic_vector(10 downto 0);
    signal g_out            : std_logic_vector(9 downto 0);

    signal b_in             : std_logic_vector(9 downto 0);
    signal b_gain_en        : std_logic;
    signal b_offset_en      : std_logic;
    signal b_gain           : std_logic_vector(10 downto 0);
    signal b_offset         : std_logic_vector(10 downto 0);
    signal b_out            : std_logic_vector(9 downto 0);
    
begin

    ---------------------------------------------------------------------------
    --  Vid fvh
    ---------------------------------------------------------------------------
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                fvh_dly <= fvh_dly(7 downto 1) & iVID_FVH;
            end if;
        end if;
    end process;
    oVID_FVH    <= fvh_dly(8);    
    
    ---------------------------------------------------------------------------
    --  Active Flag
    ---------------------------------------------------------------------------
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                act_dly <= act_dly(7 downto 1) & iACT;
            end if;
        end if;
    end process;
    oACT    <= act_dly(8);
    
    ---------------------------------------------------------------------------
    --  Red Processing
    ---------------------------------------------------------------------------
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                r_in        <= iR_IN;
                r_gain_en   <= iACT and iRGB_CTRL.rgb_r_gain_en and (not iBYPASS);
                r_offset_en <= iACT and iRGB_CTRL.rgb_r_offset_en and (not iBYPASS);
            end if;
        end if;
    end process;
    r_gain      <= iRGB_CTRL.r_gain;        -- (4 int + 7 frac)
    r_offset    <= iRGB_CTRL.r_offset;      -- (b10: sign; b9..0: abs offset)
        
    r_gain_offset_inst: gain_offset
    generic map(
        gDATA_WIDTH     => 10,      -- data width
        gGAIN_WIDTH     => 11,      -- gain_in width
        gGAIN_FRAC_NUM  => 7        -- the fractional bits of gain_in
    )
    port map(
        iCLK        => iCLK,
        iCLK_EN     => iCLK_EN,
        iDATA       => r_in,
        iGAIN_EN    => r_gain_en,
        iGAIN       => r_gain,
        iOFFSET_EN  => r_offset_en,
        iOFFSET     => r_offset,    -- the MSB is for sign, others are the absolute value
        oDATA       => r_out
    );
    oR_OUT  <= r_out;

    ---------------------------------------------------------------------------
    --  Green Processing
    ---------------------------------------------------------------------------
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                g_in        <= iG_IN;
                g_gain_en   <= iACT and iRGB_CTRL.rgb_g_gain_en and (not iBYPASS);
                g_offset_en <= iACT and iRGB_CTRL.rgb_g_offset_en and (not iBYPASS);
            end if;
        end if;
    end process;
    g_gain      <= iRGB_CTRL.g_gain;        -- (4 int + 7 frac)
    g_offset    <= iRGB_CTRL.g_offset;      -- (b10: sign; b9..0: abs offset)
        
    g_gain_offset_inst: gain_offset
    generic map(
        gDATA_WIDTH     => 10,      -- data width
        gGAIN_WIDTH     => 11,      -- gain_in width
        gGAIN_FRAC_NUM  => 7        -- the fractional bits of gain_in
    )
    port map(
        iCLK        => iCLK,
        iCLK_EN     => iCLK_EN,
        iDATA       => g_in,
        iGAIN_EN    => g_gain_en,
        iGAIN       => g_gain,
        iOFFSET_EN  => g_offset_en,
        iOFFSET     => g_offset,    -- the MSB is for sign, others are the absolute value
        oDATA       => g_out
    );
    oG_OUT  <= g_out;

    ---------------------------------------------------------------------------
    --  Blue Processing
    ---------------------------------------------------------------------------
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                b_in        <= iB_IN;
                b_gain_en   <= iACT and iRGB_CTRL.rgb_b_gain_en and (not iBYPASS);
                b_offset_en <= iACT and iRGB_CTRL.rgb_b_offset_en and (not iBYPASS);
            end if;
        end if;
    end process;
    b_gain      <= iRGB_CTRL.b_gain;        -- (4 int + 7 frac)
    b_offset    <= iRGB_CTRL.b_offset;      -- (b10: sign; b9..0: abs offset)
        
    b_gain_offset_inst: gain_offset
    generic map(
        gDATA_WIDTH     => 10,      -- data width
        gGAIN_WIDTH     => 11,      -- gain_in width
        gGAIN_FRAC_NUM  => 7        -- the fractional bits of gain_in
    )
    port map(
        iCLK        => iCLK,
        iCLK_EN     => iCLK_EN,
        iDATA       => b_in,
        iGAIN_EN    => b_gain_en,
        iGAIN       => b_gain,
        iOFFSET_EN  => b_offset_en,
        iOFFSET     => b_offset,    -- the MSB is for sign, others are the absolute value
        oDATA       => b_out
    );
    oB_OUT  <= b_out;
    
end rtl;

