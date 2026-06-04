-----------------------------------------------------------------------------------------
-- Description:
--
--      Alpha Backend Processing
--      1. Alphas Clear
--      2. Alpha Erasing
--      3. Alpha Enhancing
--      4. Active Flag Extension
--      5. Morphology Processing
--
--      Total Processing Delay = 1+2+10 (+1 line) = 13 pixels + 1 line
--
-----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  KZ          2016/09/22  Initial Draft
-- 1.2  KZ          2016/10/12  Add LUT RAM for Alpha Enhancing
-- 1.3  KZ          2017/02/09  Disable gLUT_RAM_READ for both alp_erasing_inst and alp_enhance_inst
-- 1.4  KZ          2017/03/28  Support new alpha backend processing (3 Look-up Tables)
-----------------------------------------------------------------------------------------
library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

library work;
use work.alpha_maptable_pkg.all;

entity alpha_backend_proc is
port (
    iCLK            : in    std_logic;
    iCLK_EN         : in    std_logic;                      -- 13M for SD
    -- Inputs
    iACT            : in    std_logic;                      -- original active flag
    iALPHA          : in    std_logic_vector(9 downto 0);
    -- Outputs
    oACT            : out   std_logic;                      -- extended active flag (asserted every line)
    oALPHA          : out   std_logic_vector(9 downto 0);
    -- Alpha Map Table
    iALPHA_OL_DISP  : in    std_logic;  -- enable to display alpha outlines
    iALPHA_OUTLINES : in    tD1_table;
    iALPHA_MAP_EN   : in    tD1_table;
    iLUT_RAM_CLK    : in    std_logic;
    iLUT_RAM_WEN    : in    tD1_table;
    iLUT_RAM_WADDR  : in    tD10_table;
    iLUT_RAM_WDATA  : in    tD10_table;
    iLUT_RAM_RADDR  : in    tD10_table;
    oLUT_RAM_RDATA  : out   tD10_table;
    -- Morphology Processing
    iALP_MRPH_EN    : in    std_logic;
    iALP_MRPH_MODE  : in    std_logic;                      -- 形态学处理模式，0=腐蚀；1=膨胀
    iALP_MRPH_MODEL : in    std_logic_vector(1 downto 0);   -- 形态学处理模型,0/1/2
    iALP_PURE_PRTCT : in    std_logic                       -- pure alpha protection
);
end alpha_backend_proc;

architecture rtl of alpha_backend_proc is

    component alp_erasing
    generic(
        gLUT_RAM_READ   : std_logic:='1'    -- enable read ram data
        );
    port(
        iCLK            : in    std_logic;
        iCLK_EN         : in    std_logic;
        -- Inputs/Outputs
        iALPHA          : in    std_logic_vector(9 downto 0);
        oALPHA          : out   std_logic_vector(9 downto 0);
        -- Controls
        iALP_ERS_EN     : in    std_logic;
        -- LUT RAM
        iLUT_RAM_CLK    : in    std_logic;
        iLUT_RAM_WEN    : in    std_logic;
        iLUT_RAM_WADDR  : in    std_logic_vector(9 downto 0);
        iLUT_RAM_WDATA  : in    std_logic_vector(9 downto 0);
        iLUT_RAM_RADDR  : in    std_logic_vector(9 downto 0);
        oLUT_RAM_RDATA  : out   std_logic_vector(9 downto 0)
    );
    end component;
    
    component alpha_maptable
    generic(
        gLUT_RAM_READ   : std_logic:='1'    -- enable read ram data
        );
    port(
        iCLK            : in    std_logic;
        iCLK_EN         : in    std_logic;
        -- Inputs/Outputs
        iALPHA          : in    std_logic_vector(9 downto 0);
        oALPHA          : out   std_logic_vector(9 downto 0);
        -- Controls
        iALPHA_OL_DISP  : in    std_logic;  -- enable to display alpha outlines
        iALPHA_OUTLINES : in    tD1_table;
        iALPHA_MAP_EN   : in    tD1_table;
        -- LUT RAM
        iLUT_RAM_CLK    : in    std_logic;
        iLUT_RAM_WEN    : in    tD1_table;
        iLUT_RAM_WADDR  : in    tD10_table;
        iLUT_RAM_WDATA  : in    tD10_table;
        iLUT_RAM_RADDR  : in    tD10_table;
        oLUT_RAM_RDATA  : out   tD10_table
    );
    end component;

    component act_extend
    port (
        iCLK        : in    std_logic;
        iCLK_EN     : in    std_logic;                      -- 13M for SD
        -- Inputs
        iACT        : in    std_logic;                      -- original active flag
        -- Outputs
        oACT        : out   std_logic;                      -- one-clock delaeyd
        oACT_EXT    : out   std_logic;                      -- extended active flag (generated every video line)
        oACT_END    : out   std_logic                       -- end of active flag (one clock high)
    );
    end component;
    
    component alp_morphology
    generic(
        gLINE_BUF_SIZE  : integer:=11     -- line buffer size of 2^n
        );
    port(
        iCLK            : in    std_logic;
        iCLK_EN         : in    std_logic;                      -- 13M for SD
        -- Inputs
        iACT            : in    std_logic;                      -- original active flag
        iALPHA          : in    std_logic_vector(9 downto 0);
        -- Outputs
        oACT            : out   std_logic;                      -- output active flag
        oALPHA          : out   std_logic_vector(9 downto 0);   -- (it has additional 1 line delay)
        -- Controls
        iALP_MRPH_EN    : in    std_logic;
        iALP_MRPH_MODE  : in    std_logic;                      -- 形态学处理模式，0=腐蚀；1=膨胀(不支持）
        iALP_MRPH_MODEL : in    std_logic_vector(1 downto 0);   -- 形态学处理模型,0/1/2
        iALP_PURE_PRTCT : in    std_logic                       -- pure alpha protection
    );
    end component;
    
    component prbs_20bit
    port (
        iCLK            : in    std_logic; 
        iCLK_EN         : in    std_logic;
        oPRBS_DATA      : out   std_logic_vector (19 downto 0)
     );
    end component;

    signal alpha_in     : std_logic_vector(9 downto 0);
    signal act_d1       : std_logic;
    
    signal alpha_erased : std_logic_vector(9 downto 0);
    signal alpha_enhanced:std_logic_vector(9 downto 0);
    signal act_d2       : std_logic;
    signal act_ext_d2   : std_logic;
    signal act_end_d2   : std_logic;
    
    signal act_d3       : std_logic;
    signal act_ext_d3   : std_logic;
    signal act_ext_d4   : std_logic;
    signal act_ext_d5   : std_logic;
    
    signal line_cnt     : std_logic_vector(5 downto 0);
    signal value_cnt    : std_logic_vector(3 downto 0);
    signal alpha_prbs   : std_logic_vector(19 downto 0);
    signal alpha_debug  : std_logic_vector(9 downto 0);
    
    attribute keep      : string;
    attribute keep of act_d2        : signal is "true";
    attribute keep of act_ext_d2    : signal is "true";
    attribute keep of act_ext_d3    : signal is "true";
    attribute keep of line_cnt      : signal is "true";
    attribute keep of value_cnt     : signal is "true";
        
begin

    -----------------------------------------------------
    -- Alpha Clear
    -----------------------------------------------------
    -- clear alpha for in-active video area
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (iACT='1') then
                    alpha_in    <= iALPHA;
                else    -- the outside alpha should not affect the processing
                    if (iALP_MRPH_MODE='0') then        -- decaying
                        alpha_in    <= (others=>'1');   -- assuming the maximum value
                    else
                        alpha_in    <= (others=>'0');   -- assuming the minimum value
                    end if;
                end if;
                act_d1  <= iACT;
            end if;
        end if;
    end process;
    
--    -----------------------------------------------------
--    -- Alpha Erasing
--    -----------------------------------------------------
--    -- 2 clocks fixed delay
--    alp_erasing_inst: alp_erasing
--    generic map(
--        gLUT_RAM_READ   => '0'    -- enable read ram data
--        )
--    port map(
--        iCLK            => iCLK,
--        iCLK_EN         => iCLK_EN,
--        -- Inputs/Outputs
--        iALPHA          => alpha_in,
--        oALPHA          => alpha_erased,
--        -- Controls
--        iALP_ERS_EN     => iALP_ERS_EN,
--        -- LUT RAM
--        iLUT_RAM_CLK    => iLUT_RAM_CLK,
--        iLUT_RAM_WEN    => iLUT_RAM_WEN,
--        iLUT_RAM_WADDR  => iLUT_RAM_WADDR,
--        iLUT_RAM_WDATA  => iLUT_RAM_WDATA,
--        iLUT_RAM_RADDR  => iLUT_RAM_RADDR,
--        oLUT_RAM_RDATA  => oLUT_RAM_RDATA
--    );
--
--    -----------------------------------------------------
--    -- Alpha Enhanced
--    -----------------------------------------------------
--    -- 2 clocks fixed delay
--    alp_enhance_inst: alp_erasing
--    generic map(
--        gLUT_RAM_READ   => '0'    -- enable read ram data
--        )
--    port map(
--        iCLK            => iCLK,
--        iCLK_EN         => iCLK_EN,
--        -- Inputs/Outputs
--        iALPHA          => alpha_erased,
--        oALPHA          => alpha_enhanced,
--        -- Controls
--        iALP_ERS_EN     => iALP_EHA_EN,
--        -- LUT RAM
--        iLUT_RAM_CLK    => iLUT_RAM_CLK,
--        iLUT_RAM_WEN    => iLUT_RAM2_WEN,
--        iLUT_RAM_WADDR  => iLUT_RAM2_WADDR,
--        iLUT_RAM_WDATA  => iLUT_RAM2_WDATA,
--        iLUT_RAM_RADDR  => iLUT_RAM2_RADDR,
--        oLUT_RAM_RDATA  => oLUT_RAM2_RDATA
--    );

    -----------------------------------------------------
    -- Alpha Map Table
    -----------------------------------------------------
    -- 2 clocks fixed delay
    alpha_maptable_inst: alpha_maptable
    generic map(
        gLUT_RAM_READ   => '0'      -- enable read ram data
        )
    port map(
        iCLK            => iCLK,
        iCLK_EN         => iCLK_EN,
        -- Inputs/Outputs
        iALPHA          => alpha_in,
        oALPHA          => alpha_enhanced,
        -- Controls
        iALPHA_OL_DISP  => iALPHA_OL_DISP,  -- enable to display alpha outlines
        iALPHA_OUTLINES => iALPHA_OUTLINES,
        iALPHA_MAP_EN   => iALPHA_MAP_EN,
        -- LUT RAM
        iLUT_RAM_CLK    => iLUT_RAM_CLK,
        iLUT_RAM_WEN    => iLUT_RAM_WEN,
        iLUT_RAM_WADDR  => iLUT_RAM_WADDR,
        iLUT_RAM_WDATA  => iLUT_RAM_WDATA,
        iLUT_RAM_RADDR  => iLUT_RAM_RADDR,
        oLUT_RAM_RDATA  => oLUT_RAM_RDATA
    );

    -----------------------------------------------------
    -- Active Flag Extension
    -----------------------------------------------------
    -- Extend the active flag for every line
    -- 1 clock fixed delay
    act_ext_inst:act_extend
    port map(
        iCLK        => iCLK,
        iCLK_EN     => iCLK_EN,
        -- Inputs
        iACT        => act_d1,          -- original active flag
        -- Outputs
        oACT        => act_d2,          -- one-clock delaeyd
        oACT_EXT    => act_ext_d2,      -- extended active flag (generated every video line)
        oACT_END    => act_end_d2       -- end of active flag (one clock high)
    );
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                act_d3      <= act_d2;
                act_ext_d3  <= act_ext_d2;
                act_ext_d4  <= act_ext_d3;
                act_ext_d5  <= act_ext_d4;
            end if;
        end if;
    end process;

    -----------------------------------------------------
    -- Morphology Processing
    -----------------------------------------------------
    -- 1 line + 10 pixels fixed delay
    alpha_morphology_inst: alp_morphology
    generic map(
        gLINE_BUF_SIZE  => 11     -- line buffer size of 2^n
    )
    port map(
        iCLK            => iCLK,
        iCLK_EN         => iCLK_EN,             -- 13M for SD
        -- Inputs
        iACT            => act_ext_d3,  --act_ext_d5,          -- original active flag
        iALPHA          => alpha_enhanced,      -- alpha_debug,         -- 
        -- Outputs
        oACT            => oACT,
        oALPHA          => oALPHA,
        -- Controls
        iALP_MRPH_EN    => iALP_MRPH_EN,
        iALP_MRPH_MODE  => iALP_MRPH_MODE,      -- 形态学处理模式，0=腐蚀；1=膨胀(不支持）
        iALP_MRPH_MODEL => iALP_MRPH_MODEL,     -- 形态学处理模型,0/1/2
        iALP_PURE_PRTCT => iALP_PURE_PRTCT      -- pure alpha protection
    );

    -----------------------------------------------------
    -- Debug Codes
    -----------------------------------------------------
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (act_end_d2='1') then
                    line_cnt    <= line_cnt + '1';
                    value_cnt   <= (others=>'1');
                elsif (act_d2='1') then
                    value_cnt   <= value_cnt + '1';
                end if;
            end if;
        end if;
    end process;
--    alpha_debug <= line_cnt & value_cnt;

    prbs_inst: prbs_20bit
    port map(
        iCLK            => iCLK,
        iCLK_EN         => iCLK_EN,
        oPRBS_DATA      => alpha_prbs
     );
    alpha_debug <= alpha_prbs(9 downto 0);
    
--    line_delay_inst: entity work.vid_one_line_delay
--    generic map(
--        gLINE_MSR_EN    => TRUE,    -- enable line measurement based on iACT flag
--        gDATA_WIDTH     => 10,
--        gMAX_DELAY      => 12       -- buffer depth, 2^n
--        )
--    port map(
--        iCLK            => iCLK,
--        iCLK_EN         => iCLK_EN,
--        -- Info
--        iACT            => iACT,            -- active flag, used for line measurement when gLINE_MSR_EN='1'
--        iLINE_SIZE      => (others=>'0'),   -- pixel number of 1 line, used for line measurement  when gLINE_MSR_EN='0'
--        -- Controls
--        iPIXEL_DELAY    => x"005",    -- pixel number to delay
--        -- Inputs/Outputs
--        iDATA_IN        => (line_cnt & value_cnt),
--        oDATA_OUT       => alpha_debug
--    );
                    
            
end rtl;
