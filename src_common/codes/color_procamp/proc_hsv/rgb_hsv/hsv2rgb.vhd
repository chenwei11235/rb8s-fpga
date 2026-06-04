-----------------------------------------------------------------------------------------
-- Description
--      HSV to RGB Converter
--  --------------------------------------------
--      hi = mod(h/60,6) 
--      f  = h/60 - hi
--      p  = v*(1-s)       = v - v*s
--      q  = v*(1-f*s)     = v - v*s*f
--      t  = v*(1-(1-f)*s) = v - v*s - v*s*f
--
--      (r,g,b)= (v,t,p)    if hi=0
--               (q,v,p)    if hi=1
--               (p,v,t)    if hi=2
--               (p,q,v)    if hi=3
--               (t,p,v)    if hi=4
--               (v,p,q)    if hi=5
--  --------------------------------------------
--
-----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  KZ          2016/08/31  Initial Draft
-- 1.2  KZ          2017/03/28  Correct the judgment for vs_over and vsf_over
-- 1.3  KZ          2017/04/06  Initialize the math tables to avoid random noise data after FPGA cold reboots
-----------------------------------------------------------------------------------------

library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

--library work;
--use work.divider_table_pkg.all;

entity hsv2rgb is
port(
    iCLK        : in    std_logic;
    iCLK_EN     : in    std_logic;
    iBYPASS     : in    std_logic;
    iVID_FVH    : in    std_logic_vector(2 downto 0);
    iACT        : in    std_logic;
    iH_IN       : in    std_logic_vector(11 downto 0);  -- 0.00~359.75  (10 int + 2 frac)
    iS_IN       : in    std_logic_vector(11 downto 0);  -- 0.00~1023.00 (10 int + 2 frac)
    iV_IN       : in    std_logic_vector(11 downto 0);  -- 0.00~1023.00 (10 int + 2 frac)
    iA_IN       : in    std_logic_vector(9 downto 0);   -- alpha input 
    oVID_FVH    : out   std_logic_vector(2 downto 0);
    oACT        : out   std_logic;
    oR_OUT      : out   std_logic_vector(9 downto 0);
    oG_OUT      : out   std_logic_vector(9 downto 0);
    oB_OUT      : out   std_logic_vector(9 downto 0);
    oA_OUT      : out   std_logic_vector(9 downto 0);
    -- Hue RAM Initialization
    iHUE_CLK    : in    std_logic;
    iHUE_WEN    : in    std_logic;
    iHUE_WADDR  : in    std_logic_vector(10 downto 0);
    iHUE_WDATA  : in    std_logic_vector(12 downto 0)
);
end hsv2rgb;

architecture rtl of hsv2rgb is
    
    constant cVECTOR1   : std_logic_vector(63 downto 0):=(others=>'1');
    constant cVECTOR0   : std_logic_vector(63 downto 0):=(others=>'0');
    
    ------------------------------------------------------------
    -- Pipe Line Delay
    ------------------------------------------------------------
    signal act_dly      : std_logic_vector(8 downto 1);
    type tHSV_DLY is array (8 downto 1) of std_logic_vector(35 downto 0);
    type tALPHA_DLY is array (8 downto 1) of std_logic_vector(9 downto 0);
    signal hsv_dly      : tHSV_DLY;
    signal alpha_dly    : tALPHA_DLY;
    type tFVH_DLY is array (8 downto 1) of std_logic_vector(2 downto 0);
    signal fvh_dly      : tFVH_DLY;
    
    ------------------------------------------------------------
    -- Calculation
    ------------------------------------------------------------
--    constant hue_mod6_table : tHUE_MOD6_TABLE:=cHUE_MOD6_TABLE;
--    signal hue_mod6_table:tHUE_MOD6_TABLE:=cHUE_MOD6_TABLE;
--    attribute ram_style : string;
--    attribute ram_style of hue_mod6_table   : signal is "block";
    signal hue_raddr    : std_logic_vector(10 downto 0); 
    signal hue_rdata    : std_logic_vector(12 downto 0); 
    signal vs_i         : std_logic_vector(23 downto 0);
            
    signal f            : std_logic_vector(9 downto 0);
    signal hi           : std_logic_vector(2 downto 0);
    signal vs           : std_logic_vector(23 downto 0);
    
    signal vsf          : std_logic_vector(33 downto 0);
    signal vs_over      : std_logic;
    signal vs_trim      : std_logic_vector(13 downto 0);
    signal hi_d2        : std_logic_vector(2 downto 0);
    
    signal vsf_over     : std_logic;
    signal vsf_trim     : std_logic_vector(13 downto 0);
    signal vs_trim_d3   : std_logic_vector(13 downto 0);
    signal hi_d3        : std_logic_vector(2 downto 0);

    signal vsf_trim_d4  : std_logic_vector(13 downto 0);
    signal vs_trim_d4   : std_logic_vector(13 downto 0);
    signal hi_d4        : std_logic_vector(2 downto 0);
    signal v_d4         : std_logic_vector(13 downto 0);

    signal p_i          : std_logic_vector(13 downto 0);
    signal q_i          : std_logic_vector(13 downto 0);
    signal t_i          : std_logic_vector(13 downto 0);
    signal hi_d5        : std_logic_vector(2 downto 0);
    signal p_i_over     : std_logic;
    signal q_i_over     : std_logic;
    signal t_i_over     : std_logic;
    
    signal p            : std_logic_vector(9 downto 0);
    signal q            : std_logic_vector(9 downto 0);
    signal t            : std_logic_vector(9 downto 0);
    signal hi_d6        : std_logic_vector(2 downto 0);
    signal v_d6         : std_logic_vector(9 downto 0);
    
    signal r_out        : std_logic_vector(9 downto 0);
    signal g_out        : std_logic_vector(9 downto 0);
    signal b_out        : std_logic_vector(9 downto 0);
    
    component DualRam
    generic(
        RAM_TYPE        : string:="block";
        DEPTH_LOG2      : integer:=10;
        WIDTH           : integer:=20
        );
    port (
        iWR_CLK         : in    std_logic;
        iWR_EN          : in    std_logic;
        iWR_ADDR        : in    std_logic_vector((DEPTH_LOG2-1) downto 0);
        iWR_DATA        : in    std_logic_vector((WIDTH-1) downto 0);
        
        iRD_CLK         : in    std_logic;
        iRD_EN          : in    std_logic;
        iRD_ADDR        : in    std_logic_vector((DEPTH_LOG2-1) downto 0);
        oRD_DATA        : out   std_logic_vector((WIDTH-1) downto 0)
    );
    end component;

begin

    ------------------------------------------------------------
    -- Pipe Line Delay
    ------------------------------------------------------------
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                act_dly(8 downto 1)     <= act_dly(7 downto 1) & iACT;
                alpha_dly(8 downto 1)   <=alpha_dly(7 downto 1) & iA_IN; 
                hsv_dly(1)              <= (iH_IN & iS_IN & iV_IN);
                hsv_dly(8 downto 2)     <= hsv_dly(7 downto 1);
                fvh_dly(8 downto 1)     <= fvh_dly(7 downto 1) & iVID_FVH; 
            end if;
        end if;
    end process;
    
    ------------------------------------------------------------
    -- Calculation
    ------------------------------------------------------------
    --      hi = int(h/60) 
    --      f  = h/60 - hi
    --      vs = v*s
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                f   <= hue_rdata(9 downto 0);
                hi  <= hue_rdata(12 downto 10);
                vs_i<= iS_IN * iV_IN;
                vs  <= vs_i;
            end if;
        end if;
    end process;
                
    -- vsf = v*s*f    
    -- trim vs to 14b length (10 int + 4 frac)    
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                vsf     <= vs * f;
                
                if (vs(23 downto 9)=cVECTOR1(23 downto 9)) then
                    vs_over <= '1';
                else
                    vs_over <= '0';
                end if;
                vs_trim <= vs(23 downto 10) + vs(9);    --(10 int + 4 frac)
                
                hi_d2   <= hi;
            end if;
        end if;
    end process;
    
    -- trim vsf to 14b length (10 int + 4 frac)
    -- clip vs
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (vsf(33 downto 19)=cVECTOR1(33 downto 19)) then
                    vsf_over<= '1';
                else
                    vsf_over<= '0';
                end if;
                vsf_trim<= vsf(33 downto 20) + vsf(19);
                
                if (vs_over='1') then
                    vs_trim_d3  <= (others=>'1');
                else
                    vs_trim_d3  <= vs_trim;
                end if;
                
                hi_d3   <= hi_d2;
            end if;
        end if;
    end process;

    -- clip vsf
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (vsf_over='1') then
                    vsf_trim_d4 <= (others=>'1');
                else
                    vsf_trim_d4 <= vsf_trim;
                end if;
                vs_trim_d4  <= vs_trim_d3;
                hi_d4       <= hi_d3;
            end if;
        end if;   
    end process;
--    v_d4    <= (hsv_dly(4)(11 downto 0) & "00");
    v_d4    <= (hsv_dly(5)(11 downto 0) & "00");
    
    --      p  = v*(1-s)       = v - v*s
    --      q  = v*(1-f*s)     = v - v*s*f
    --      t  = v*(1-(1-f)*s) = v - v*s + v*s*f 
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                p_i     <= v_d4 - vs_trim_d4;
                q_i     <= v_d4 - vsf_trim_d4;
                t_i     <= v_d4 - vs_trim_d4 + vsf_trim_d4;
                hi_d5   <= hi_d4;
            end if;
        end if;
    end process;
    p_i_over    <= '1' when p_i(13 downto 3)=cVECTOR1(13 downto 3) else '0'; 
    q_i_over    <= '1' when q_i(13 downto 3)=cVECTOR1(13 downto 3) else '0'; 
    t_i_over    <= '1' when t_i(13 downto 3)=cVECTOR1(13 downto 3) else '0'; 
    
    -- round the result
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (p_i_over='1') then
                    p   <= (others=>'1');
                else
                    p   <= p_i(13 downto 4) + p_i(3);
                end if;
                if (q_i_over='1') then
                    q   <= (others=>'1');
                else
                    q   <= q_i(13 downto 4) + q_i(3);
                end if;
                if (t_i_over='1') then
                    t   <= (others=>'1');
                else
                    t   <= t_i(13 downto 4) + t_i(3);
                end if;
                hi_d6   <= hi_d5;
            end if;
        end if;
    end process;
--    v_d6    <= hsv_dly(6)(11 downto 2);
    v_d6    <= hsv_dly(7)(11 downto 2);
     
    --      (r,g,b)= (v,t,p)    if hi=0
    --               (q,v,p)    if hi=1
    --               (p,v,t)    if hi=2
    --               (p,q,v)    if hi=3
    --               (t,p,v)    if hi=4
    --               (v,p,q)    if hi=5
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                case hi_d6 is
                when "000"  =>  r_out   <= v_d6;
                                g_out   <= t;
                                b_out   <= p;
                when "001"  =>  r_out   <= q;
                                g_out   <= v_d6;
                                b_out   <= p;
                when "010"  =>  r_out   <= p;
                                g_out   <= v_d6;
                                b_out   <= t;
                when "011"  =>  r_out   <= p;
                                g_out   <= q;
                                b_out   <= v_d6;
                when "100"  =>  r_out   <= t;
                                g_out   <= p;
                                b_out   <= v_d6;
                when "101"  =>  r_out   <= v_d6;
                                g_out   <= p;
                                b_out   <= q;
                when others =>
                end case;
            end if;
        end if;
    end process;
    
    ------------------------------------------------------------
    -- Output Latch
    ------------------------------------------------------------
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                oVID_FVH    <= fvh_dly(8);
                oACT        <= act_dly(8);
                oA_OUT      <= alpha_dly(8);
                if (iBYPASS='0' and act_dly(8)='1') then
                    oR_OUT  <= r_out;
                    oG_OUT  <= g_out;
                    oB_OUT  <= b_out;
                else
                    oR_OUT  <= hsv_dly(8)(35 downto 26);
                    oG_OUT  <= hsv_dly(8)(23 downto 14);
                    oB_OUT  <= hsv_dly(8)(11 downto 2);
                end if;
            end if;
        end if;
    end process;

    ------------------------------------------------------------
    -- RAM Initialization
    ------------------------------------------------------------
--    process(iHUE_CLK)
--    begin
--        if (iHUE_CLK'event and iHUE_CLK='1') then
--            if (iHUE_WEN='1') then
--                hue_mod6_table(conv_integer(iHUE_WADDR)) <= iHUE_WDATA;
--            end if;
--        end if;
--    end process;
    
--    process(iCLK)
--    begin
--        if (iCLK'event and iCLK='1') then
--            if (iCLK_EN='1') then
--                hue_rdata   <= hue_mod6_table(conv_integer(iH_IN(10 downto 0)));
--            end if;
--        end if;
--    end process;

    hue_raddr   <= iH_IN(10 downto 0);
    hue_mod6_table: DualRam
    generic map(
        RAM_TYPE        => "block",
        DEPTH_LOG2      => 11,
        WIDTH           => 13
        )
    port map(
        iWR_CLK         => iHUE_CLK,
        iWR_EN          => iHUE_WEN,
        iWR_ADDR        => iHUE_WADDR,
        iWR_DATA        => iHUE_WDATA,
        
        iRD_CLK         => iCLK,
        iRD_EN          => iCLK_EN,
        iRD_ADDR        => hue_raddr,
        oRD_DATA        => hue_rdata
    );
    
end rtl;

