-----------------------------------------------------------------------------------------
-- Description
--      H Rotating
--      SV Gain and then Offset Adjusting   
--      Total 8 fixed clocks delay
-----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  KZ          2016/10/21  Initial Draft
-- 1.2  WYK         2020/02/24  Add the port iVID_FVH and oVID_FVH
-----------------------------------------------------------------------------------------

library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.std_logic_arith.all;
use IEEE.std_logic_unsigned.all;

library work;
use work.proc_hsv_pkg.all;

entity hsv_adj is
port(
    iCLK        : in    std_logic;
    iCLK_EN     : in    std_logic;
    -- Inputs
    iVID_FVH    : in    std_logic_vector(2 downto 0);
    iACT        : in    std_logic;
    iHf         : in    std_logic_vector(11 downto 0);   -- 0.00~359.75  (10 int + 2 frac)
    iSf         : in    std_logic_vector(11 downto 0);   -- 0.00~1023.00 (10 int + 2 frac)
    iVf         : in    std_logic_vector(11 downto 0);   -- 0.00~1023.00 (10 int + 2 frac)
    -- Controls
    iBYPASS     : in    std_logic;
    iHSV_CTRL   : in    tPROC_HSV_CTRL;
    -- Outputs
    oVID_FVH    : out   std_logic_vector(2 downto 0);
    oACT        : out   std_logic;
    oHf         : out   std_logic_vector(11 downto 0);  -- 0.00~359.75  (10 int + 2 frac)
    oSf         : out   std_logic_vector(11 downto 0);  -- 0.00~1023.00 (10 int + 2 frac)
    oVf         : out   std_logic_vector(11 downto 0)   -- 0.00~1023.00 (10 int + 2 frac)
);
end hsv_adj;

architecture rtl of hsv_adj is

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
            
    signal hue_adj_en       : std_logic;
    signal hue_offset       : std_logic_vector(8 downto 0);
    signal hue_adjusted     : std_logic_vector(9 downto 0);
    signal hue_frac         : std_logic_vector(1 downto 0);
    signal hue_adjust_over  : std_logic;
    signal hue_adjusted_d2  : std_logic_vector(9 downto 0);
    signal hue_frac_d2      : std_logic_vector(1 downto 0);
    signal hue_adjusted_d3  : std_logic_vector(9 downto 0);
    signal hue_frac_d3      : std_logic_vector(1 downto 0);
    signal hue_adjusted_d4  : std_logic_vector(11 downto 0);
    type tHUE_DLY is array(4 downto 1) of std_logic_vector(11 downto 0);
    signal hue_adj_en_dly   : std_logic_vector(4 downto 1);
    signal hue_in_dly       : tHUE_DLY; 
    signal hue_out          : std_logic_vector(11 downto 0);
    signal hue_out_d6       : std_logic_vector(11 downto 0);
    signal hue_out_d7       : std_logic_vector(11 downto 0);
    signal hue_out_d8       : std_logic_vector(11 downto 0);
    
    signal s_in             : std_logic_vector(11 downto 0);
    signal s_gain_en        : std_logic;
    signal s_offset_en      : std_logic;
    signal s_gain           : std_logic_vector(10 downto 0);
    signal s_offset         : std_logic_vector(12 downto 0);
    signal s_out            : std_logic_vector(11 downto 0);
    
    signal v_in             : std_logic_vector(11 downto 0);
    signal v_gain_en        : std_logic;
    signal v_offset_en      : std_logic;
    signal v_gain           : std_logic_vector(10 downto 0);
    signal v_offset         : std_logic_vector(12 downto 0);
    signal v_out            : std_logic_vector(11 downto 0);
    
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
    --  Hue Processing
    ---------------------------------------------------------------------------
    hue_adj_en  <= iHSV_CTRL.hsv_h_adj_en and iACT and (not iBYPASS);
    hue_offset  <= iHSV_CTRL.hue_offset;
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                hue_adjusted    <= ('0' & iHf(10 downto 2)) + ('0' & hue_offset);
                hue_frac        <= iHf(1 downto 0);
            end if;
        end if;
    end process;
    
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (hue_adjusted>=conv_std_logic_vector(360,10)) then
                    hue_adjust_over <= '1';
                else
                    hue_adjust_over <= '0';
                end if;
                hue_adjusted_d2 <= hue_adjusted;
                hue_frac_d2     <= hue_frac;
            end if;
        end if;
    end process;
    
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (hue_adjust_over='1') then
                    hue_adjusted_d3 <= hue_adjusted_d2 - conv_std_logic_vector(360,10);
                else
                    hue_adjusted_d3 <= hue_adjusted_d2;
                end if;
                hue_frac_d3     <= hue_frac_d2;
            end if;
        end if;
    end process;
    
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                hue_adjusted_d4 <= '0' & hue_adjusted_d3(8 downto 0) & hue_frac_d3;
                
                -- PipeLine Delay to Match Hue Processing
                hue_adj_en_dly  <= hue_adj_en_dly(3 downto 1) & hue_adj_en;
                hue_in_dly      <= hue_in_dly(3 downto 1) & iHf;   
            end if;
        end if;
    end process;
    
    -- Multiplexing
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (hue_adj_en_dly(4)='1') then
                    hue_out <= hue_adjusted_d4;
                else
                    hue_out <= hue_in_dly(4);
                end if;
            end if;
        end if;
    end process;
    
    -- PipeLine Delay to Match Hue Processing
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                hue_out_d6  <= hue_out;
                hue_out_d7  <= hue_out_d6;
                hue_out_d8  <= hue_out_d7;
            end if;
        end if;
    end process;
    oHf <= hue_out_d8;
    
    ---------------------------------------------------------------------------
    --  Saturation Processing
    ---------------------------------------------------------------------------
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                s_in        <= iSf;
                s_gain_en   <= iACT and iHSV_CTRL.hsv_s_gain_en and (not iBYPASS);
                s_offset_en <= iACT and iHSV_CTRL.hsv_s_offset_en and (not iBYPASS);
            end if;
        end if;
    end process;
    s_gain      <= iHSV_CTRL.s_gain;            -- (4 int + 7 frac)
    s_offset    <= iHSV_CTRL.s_offset & "00";   -- (b10: sign; b9..0: abs offset)
    
    s_gain_offset_inst: gain_offset
    generic map(
        gDATA_WIDTH     => 12,      -- data width
        gGAIN_WIDTH     => 11,     -- gain_in width
        gGAIN_FRAC_NUM  => 7        -- the fractional bits of gain_in
    )
    port map(
        iCLK        => iCLK,
        iCLK_EN     => iCLK_EN,
        iDATA       => s_in,
        iGAIN_EN    => s_gain_en,
        iGAIN       => s_gain,
        iOFFSET_EN  => s_offset_en,
        iOFFSET     => s_offset,    -- the MSB is for sign, others are the absolute value
        oDATA       => s_out
    );
    oSf <= s_out;

    ---------------------------------------------------------------------------
    --  Value Processing
    ---------------------------------------------------------------------------
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                v_in        <= iVf;
                v_gain_en   <= iACT and iHSV_CTRL.hsv_v_gain_en and (not iBYPASS);
                v_offset_en <= iACT and iHSV_CTRL.hsv_v_offset_en and (not iBYPASS);
            end if;
        end if;
    end process;
    v_gain      <= iHSV_CTRL.v_gain;            -- (4 int + 7 frac)
    v_offset    <= iHSV_CTRL.v_offset & "00";   -- (b10: sign; b9..0: abs offset)
    
    v_gain_offset_inst: gain_offset
    generic map(
        gDATA_WIDTH     => 12,      -- data width
        gGAIN_WIDTH     => 11,     -- gain_in width
        gGAIN_FRAC_NUM  => 7        -- the fractional bits of gain_in
    )
    port map(
        iCLK        => iCLK,
        iCLK_EN     => iCLK_EN,
        iDATA       => v_in,
        iGAIN_EN    => v_gain_en,
        iGAIN       => v_gain,
        iOFFSET_EN  => v_offset_en,
        iOFFSET     => v_offset,    -- the MSB is for sign, others are the absolute value
        oDATA       => v_out
    );
    oVf <= v_out;
    
end rtl;

