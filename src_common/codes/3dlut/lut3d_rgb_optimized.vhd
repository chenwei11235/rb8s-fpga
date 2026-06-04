----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 2025/03/03 11:51:21
-- Design Name: 
-- Module Name: lut3d_rgb_optimized - Behavioral
-- Project Name: 
-- Target Devices: 
-- Tool Versions: 
-- Description: 
-------------------------------------------------------------------------------
-- 优化型3D LUT色域转换模块 - IEEE标准VHDL实现
-- 特性：
--   1. 33x33x33三维查找表，拆分为8个17x17x17分块存储
--   2. 10bit输入/输出精度
--   3. 三线性插值算法
--   4. 四级流水线：stage3 的 8 路乘加拆成两拍（4+4 部分和再相加），缓解长 DSP/CARRY 路径
--   5. 并行BRAM初始化接口
-------------------------------------------------------------------------------
-- Dependencies: 
-- 
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments:
-- 
----------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.std_logic_unsigned.all;


entity lut3d_rgb_optimized is
port (
    -- 系统接口
    clk       : in  std_logic;
    iBYPASS     : in    std_logic;
    -- 视频输入接口
    iVID_CE     : in    std_logic;
    iVID_FVH    : in    std_logic_vector(2 downto 0);
    r_in      : in  std_logic_vector(9 downto 0);
    g_in      : in  std_logic_vector(9 downto 0);
    b_in      : in  std_logic_vector(9 downto 0);
    -- 视频输出接口
    oVID_CE     : out   std_logic;
    oVID_FVH    : out   std_logic_vector(2 downto 0);
    r_out     : out std_logic_vector(9 downto 0);
    g_out     : out std_logic_vector(9 downto 0);
    b_out     : out std_logic_vector(9 downto 0);
    -- BRAM初始化接口
    init_addr  : in  std_logic_vector(12 downto 0);  -- 15bit地址空间
    init_data  : in  std_logic_vector(29 downto 0);  -- 30bit数据(RGB各10bit)
    init_we    : in  std_logic;  -- 写使能
    init_clk   : in  std_logic;  -- 写时钟
    init_bsel  : in  std_logic_vector(2 downto 0)   -- BRAM块选择(0-7)

);
end lut3d_rgb_optimized;

architecture rtl of lut3d_rgb_optimized is
-- VHDL属性声明
attribute use_dsp : string;
attribute use_dsp of rtl : architecture is "yes";


--双口RAM模块bram0相关的信号声明
signal clka_bram0   : std_logic;
signal ena_bram0    : std_logic;
signal wea_bram0    : std_logic_vector(0 downto 0);
signal addra_bram0  : std_logic_vector(12 downto 0);
signal dina_bram0   : std_logic_vector(29 downto 0);
signal clkb_bram0   : std_logic;
signal enb_bram0    : std_logic;
signal addrb_bram0  : std_logic_vector(12 downto 0);
signal doutb_bram0  : std_logic_vector(29 downto 0);
signal doutb_bram0_ODD  : std_logic_vector(29 downto 0);

--双口RAM模块bram1相关的信号声明
signal clka_bram1   : std_logic;
signal ena_bram1    : std_logic;
signal wea_bram1    : std_logic_vector(0 downto 0);
signal addra_bram1  : std_logic_vector(12 downto 0);
signal dina_bram1   : std_logic_vector(29 downto 0);
signal clkb_bram1   : std_logic;
signal enb_bram1    : std_logic;
signal addrb_bram1  : std_logic_vector(12 downto 0);
signal doutb_bram1  : std_logic_vector(29 downto 0);
signal doutb_bram1_ODD  : std_logic_vector(29 downto 0);

--双口RAM模块bram2相关的信号声明
signal clka_bram2   : std_logic;
signal ena_bram2    : std_logic;
signal wea_bram2    : std_logic_vector(0 downto 0);
signal addra_bram2  : std_logic_vector(12 downto 0);
signal dina_bram2   : std_logic_vector(29 downto 0);
signal clkb_bram2   : std_logic;
signal enb_bram2    : std_logic;
signal addrb_bram2  : std_logic_vector(12 downto 0);
signal doutb_bram2  : std_logic_vector(29 downto 0);

--双口RAM模块bram3相关的信号声明
signal clka_bram3   : std_logic;
signal ena_bram3    : std_logic;
signal wea_bram3    : std_logic_vector(0 downto 0);
signal addra_bram3  : std_logic_vector(12 downto 0);
signal dina_bram3   : std_logic_vector(29 downto 0);
signal clkb_bram3   : std_logic;
signal enb_bram3    : std_logic;
signal addrb_bram3  : std_logic_vector(12 downto 0);
signal doutb_bram3  : std_logic_vector(29 downto 0);

--双口RAM模块bram4相关的信号声明
signal clka_bram4   : std_logic;
signal ena_bram4    : std_logic;
signal wea_bram4    : std_logic_vector(0 downto 0);
signal addra_bram4  : std_logic_vector(12 downto 0);
signal dina_bram4   : std_logic_vector(29 downto 0);
signal clkb_bram4   : std_logic;
signal enb_bram4    : std_logic;
signal addrb_bram4  : std_logic_vector(12 downto 0);
signal doutb_bram4  : std_logic_vector(29 downto 0);

--双口RAM模块bram5相关的信号声明
signal clka_bram5   : std_logic;
signal ena_bram5    : std_logic;
signal wea_bram5    : std_logic_vector(0 downto 0);
signal addra_bram5  : std_logic_vector(12 downto 0);
signal dina_bram5   : std_logic_vector(29 downto 0);
signal clkb_bram5   : std_logic;
signal enb_bram5    : std_logic;
signal addrb_bram5  : std_logic_vector(12 downto 0);
signal doutb_bram5  : std_logic_vector(29 downto 0);

--双口RAM模块bram6相关的信号声明
signal clka_bram6   : std_logic;
signal ena_bram6    : std_logic;
signal wea_bram6    : std_logic_vector(0 downto 0);
signal addra_bram6  : std_logic_vector(12 downto 0);
signal dina_bram6   : std_logic_vector(29 downto 0);
signal clkb_bram6   : std_logic;
signal enb_bram6    : std_logic;
signal addrb_bram6  : std_logic_vector(12 downto 0);
signal doutb_bram6  : std_logic_vector(29 downto 0);

--双口RAM模块bram7相关的信号声明
signal clka_bram7   : std_logic;
signal ena_bram7    : std_logic;
signal wea_bram7    : std_logic_vector(0 downto 0);
signal addra_bram7  : std_logic_vector(12 downto 0);
signal dina_bram7   : std_logic_vector(29 downto 0);
signal clkb_bram7   : std_logic;
signal enb_bram7    : std_logic;
signal addrb_bram7  : std_logic_vector(12 downto 0);
signal doutb_bram7  : std_logic_vector(29 downto 0);

signal b_out_reg    : std_logic_vector(9 downto 0);
signal g_out_reg    : std_logic_vector(9 downto 0);
signal r_out_reg    : std_logic_vector(9 downto 0);
signal init_bsel_reg  : std_logic_vector(2 downto 0);

signal b_in_dbg    : std_logic_vector(9 downto 0);
signal g_in_dbg    : std_logic_vector(9 downto 0);
signal r_in_dbg    : std_logic_vector(9 downto 0);

signal b_out_dbg    : std_logic_vector(9 downto 0);
signal g_out_dbg    : std_logic_vector(9 downto 0);
signal r_out_dbg    : std_logic_vector(9 downto 0);

signal init_we_dly  : std_logic_vector(2 downto 0);
signal ivid_ce_reg  : std_logic;
-- 流水线寄存器
type stage1_reg is record
    r_idx, g_idx, b_idx : integer range 0 to 31;
    r_frac, g_frac, b_frac : unsigned(4 downto 0);
    fvh                 :  std_logic_vector(2 downto 0);
end record;

type stage2_reg is record
    c000, c001, c010, c011, c100, c101, c110, c111 : std_logic_vector(29 downto 0);
    r_frac, g_frac, b_frac : unsigned(4 downto 0);
    fvh                 :  std_logic_vector(2 downto 0);
end record;

type stage3_reg is record
    r_frac, g_frac, b_frac : unsigned(4 downto 0);
    r_sum, g_sum, b_sum : unsigned(41 downto 0);
    fvh                 :  std_logic_vector(2 downto 0);
end record;

signal s1_reg : stage1_reg;
signal s2_reg : stage2_reg;
signal s3_reg : stage3_reg;
signal bram_idx : integer range 0 to 7;
signal sub_r, sub_g, sub_b : integer range 0 to 16;


-- 三维地址转一维
function get_ram_addr(r,g,b : integer) return integer is
begin
    return b*289 + g*17 + r; -- 行优先存储
end function;


    signal vid_act      : std_logic;
    signal vid_act_d1   : std_logic;
    signal vid_act_d2   : std_logic;
    signal vid_fvh_d1   : std_logic_vector(2 downto 0);
    signal vid_fvh_d2   : std_logic_vector(2 downto 0);
    signal vid_fvh_d3   : std_logic_vector(2 downto 0);
    signal vid_fvh_d4   : std_logic_vector(2 downto 0);
    signal vid_fvh_d5   : std_logic_vector(2 downto 0);
    signal vid_fvh_d6   : std_logic_vector(2 downto 0);
    signal vid_fvh_d7   : std_logic_vector(2 downto 0);
    signal vid_fvh_d8   : std_logic_vector(2 downto 0);
    signal vid_fvh_d9   : std_logic_vector(2 downto 0);   
    signal vid_ce_reg      : std_logic;
    signal vid_fvh_in      : std_logic_vector(2 downto 0);

    signal bypass_dly      : std_logic_vector(2 downto 0);
    
     
    signal br_idx_000, br_idx_001, br_idx_010, br_idx_011,br_idx_100, br_idx_101, br_idx_110, br_idx_111 : integer range 0 to 7;
    signal br_idx_000_r, br_idx_001_r, br_idx_010_r, br_idx_011_r,br_idx_100_r, br_idx_101_r, br_idx_110_r, br_idx_111_r : integer range 0 to 7;
    signal br_idx_000_d, br_idx_001_d, br_idx_010_d, br_idx_011_d,br_idx_100_d, br_idx_101_d, br_idx_110_d, br_idx_111_d : integer range 0 to 7;
             
    signal sub_r_000, sub_r_001, sub_r_010, sub_r_011,sub_r_100, sub_r_101, sub_r_110, sub_r_111 : integer range 0 to 16;
    signal sub_g_000, sub_g_001, sub_g_010, sub_g_011,sub_g_100, sub_g_101, sub_g_110, sub_g_111 : integer range 0 to 16;
    signal sub_b_000, sub_b_001, sub_b_010, sub_b_011,sub_b_100, sub_b_101, sub_b_110, sub_b_111 : integer range 0 to 16;

    signal w000, w001, w010, w011, w100, w101, w110, w111 : unsigned(14 downto 0);
    signal w000_reg, w001_reg, w010_reg, w011_reg, w100_reg, w101_reg, w110_reg, w111_reg : unsigned(14 downto 0);

    
    signal r_half0_cmb, r_half1_cmb, g_half0_cmb, g_half1_cmb, b_half0_cmb, b_half1_cmb : unsigned(24 downto 0);
    signal r_half0_reg, r_half1_reg, g_half0_reg, g_half1_reg, b_half0_reg, b_half1_reg : unsigned(24 downto 0);
    signal r_accum_pipe, g_accum_pipe, b_accum_pipe : unsigned(24 downto 0);

    signal full,empty,wr_en,rd_en,wr_rst_busy,rd_rst_busy,fifo_srst      : std_logic;
    signal fifo_din, fifo_dout     : std_logic_vector(32 downto 0);

    
attribute keep : string;       -- 声明keep属性类型
--attribute keep of r_in_dbg,g_in_dbg,b_in_dbg : signal is "true";  
--attribute keep of r_out_dbg,g_out_dbg,b_out_dbg : signal is "true";  
--attribute keep of vid_fvh_d7,vid_fvh_in : signal is "true"; 
--attribute keep of full,empty,wr_en,rd_en,wr_rst_busy,rd_rst_busy,fifo_srst : signal is "true"; 
--attribute keep of fifo_din, fifo_dout,bypass_dly : signal is "true";   
--attribute keep of doutb_bram0,doutb_bram1,doutb_bram2,doutb_bram3,doutb_bram4,doutb_bram5,doutb_bram6,doutb_bram7 : signal is "true";  

--attribute keep of s1_reg : signal is "true";  -- 应用属性到信号
--attribute keep of s2_reg : signal is "true";  -- 应用属性到信号
--attribute keep of s3_reg : signal is "true";  -- 应用属性到信号
--attribute keep of sub_r, sub_g, sub_b  : signal is "true";  -- 应用属性到信号
--attribute keep of vid_fvh_d2 : signal is "true";  -- 应用属性到信号
attribute keep of br_idx_000, br_idx_001, br_idx_010, br_idx_011,br_idx_100, br_idx_101, br_idx_110, br_idx_111 : signal is "true";  -- 应用属性到信号
attribute keep of sub_r_000, sub_r_001, sub_r_010, sub_r_011,sub_r_100, sub_r_101, sub_r_110, sub_r_111 : signal is "true";  -- 应用属性到信号
attribute keep of sub_g_000, sub_g_001, sub_g_010, sub_g_011,sub_g_100, sub_g_101, sub_g_110, sub_g_111 : signal is "true";  -- 应用属性到信号
attribute keep of sub_b_000, sub_b_001, sub_b_010, sub_b_011,sub_b_100, sub_b_101, sub_b_110, sub_b_111 : signal is "true";  -- 应用属性到信号
attribute keep of w000, w001, w010, w011, w100, w101, w110, w111 : signal is "true";  -- 应用属性到信号
attribute keep of w000_reg, w001_reg, w010_reg, w011_reg, w100_reg, w101_reg, w110_reg, w111_reg : signal is "true";  -- 应用属性到信号
attribute keep of r_accum_pipe, g_accum_pipe, b_accum_pipe : signal is "true";
attribute keep of b_out_reg, g_out_reg, r_out_reg, init_bsel_reg : signal is "true";  -- 应用属性到信号
--attribute keep of addrb_bram0, addrb_bram1, addrb_bram2, addrb_bram3 : signal is "true";  -- 应用属性到信号addrb_bram0
--attribute keep of addrb_bram4, addrb_bram5, addrb_bram6, addrb_bram7 : signal is "true";  -- 应用属性到信号addrb_bram0


COMPONENT blk_mem_gen_0
  PORT (
    clka : IN STD_LOGIC;
    ena : IN STD_LOGIC;
    wea : IN STD_LOGIC_VECTOR(0 DOWNTO 0);
    addra : IN STD_LOGIC_VECTOR(12 DOWNTO 0);
    dina : IN STD_LOGIC_VECTOR(29 DOWNTO 0);
    clkb : IN STD_LOGIC;
    enb : IN STD_LOGIC;
    addrb : IN STD_LOGIC_VECTOR(12 DOWNTO 0);
    doutb : OUT STD_LOGIC_VECTOR(29 DOWNTO 0)
  );
END COMPONENT;


COMPONENT fifo_generator_2
  PORT (
    clk : IN STD_LOGIC;
    srst : IN STD_LOGIC;
    din : IN STD_LOGIC_VECTOR(32 DOWNTO 0);
    wr_en : IN STD_LOGIC;
    rd_en : IN STD_LOGIC;
    dout : OUT STD_LOGIC_VECTOR(32 DOWNTO 0);
    full : OUT STD_LOGIC;
    empty : OUT STD_LOGIC;
    wr_rst_busy : OUT STD_LOGIC;
    rd_rst_busy : OUT STD_LOGIC
  );
END COMPONENT;

begin

    vid_act <= (not iVID_FVH(1)) and (not iVID_FVH(0));
    vid_fvh_in  <= iVID_FVH;

    -- stage3：R/G/B 各通道 4+4 乘加（组合），进程内再寄存合并
    r_half0_cmb <=
        resize(unsigned(s2_reg.c000(29 downto 20)) * w000, 25) +
        resize(unsigned(s2_reg.c001(29 downto 20)) * w001, 25) +
        resize(unsigned(s2_reg.c010(29 downto 20)) * w010, 25) +
        resize(unsigned(s2_reg.c011(29 downto 20)) * w011, 25);
    r_half1_cmb <=
        resize(unsigned(s2_reg.c100(29 downto 20)) * w100, 25) +
        resize(unsigned(s2_reg.c101(29 downto 20)) * w101, 25) +
        resize(unsigned(s2_reg.c110(29 downto 20)) * w110, 25) +
        resize(unsigned(s2_reg.c111(29 downto 20)) * w111, 25);
    g_half0_cmb <=
        resize(unsigned(s2_reg.c000(19 downto 10)) * w000, 25) +
        resize(unsigned(s2_reg.c001(19 downto 10)) * w001, 25) +
        resize(unsigned(s2_reg.c010(19 downto 10)) * w010, 25) +
        resize(unsigned(s2_reg.c011(19 downto 10)) * w011, 25);
    g_half1_cmb <=
        resize(unsigned(s2_reg.c100(19 downto 10)) * w100, 25) +
        resize(unsigned(s2_reg.c101(19 downto 10)) * w101, 25) +
        resize(unsigned(s2_reg.c110(19 downto 10)) * w110, 25) +
        resize(unsigned(s2_reg.c111(19 downto 10)) * w111, 25);
    b_half0_cmb <=
        resize(unsigned(s2_reg.c000(9 downto 0)) * w000, 25) +
        resize(unsigned(s2_reg.c001(9 downto 0)) * w001, 25) +
        resize(unsigned(s2_reg.c010(9 downto 0)) * w010, 25) +
        resize(unsigned(s2_reg.c011(9 downto 0)) * w011, 25);
    b_half1_cmb <=
        resize(unsigned(s2_reg.c100(9 downto 0)) * w100, 25) +
        resize(unsigned(s2_reg.c101(9 downto 0)) * w101, 25) +
        resize(unsigned(s2_reg.c110(9 downto 0)) * w110, 25) +
        resize(unsigned(s2_reg.c111(9 downto 0)) * w111, 25);

process(init_clk)
begin
    if (init_clk'event and init_clk='1') then
        init_we_dly(0)  <= init_we;
        init_we_dly(1)  <= init_we_dly(0);
        init_we_dly(2)  <= init_we_dly(1);
    end if;   
end process;

-- 初始化8张 3D LUT
clka_bram0 <= init_clk;
clka_bram1 <= init_clk;
clka_bram2 <= init_clk;
clka_bram3 <= init_clk;
clka_bram4 <= init_clk;
clka_bram5 <= init_clk;
clka_bram6 <= init_clk;
clka_bram7 <= init_clk;

init_bsel_reg <= init_bsel;
ena_bram0 <= '1' when init_bsel_reg = "000" else '0';
ena_bram1 <= '1' when init_bsel_reg = "001" else '0';
ena_bram2 <= '1' when init_bsel_reg = "010" else '0';
ena_bram3 <= '1' when init_bsel_reg = "011" else '0';
ena_bram4 <= '1' when init_bsel_reg = "100" else '0';
ena_bram5 <= '1' when init_bsel_reg = "101" else '0';
ena_bram6 <= '1' when init_bsel_reg = "110" else '0';
ena_bram7 <= '1' when init_bsel_reg = "111" else '0';

wea_bram0(0) <= init_we_dly(1);
wea_bram1(0) <= init_we_dly(1);
wea_bram2(0) <= init_we_dly(1);
wea_bram3(0) <= init_we_dly(1);
wea_bram4(0) <= init_we_dly(1);
wea_bram5(0) <= init_we_dly(1);
wea_bram6(0) <= init_we_dly(1);
wea_bram7(0) <= init_we_dly(1);

addra_bram0 <= init_addr;
addra_bram1 <= init_addr;
addra_bram2 <= init_addr;
addra_bram3 <= init_addr;
addra_bram4 <= init_addr;
addra_bram5 <= init_addr;
addra_bram6 <= init_addr;
addra_bram7 <= init_addr;

dina_bram0  <= init_data;
dina_bram1  <= init_data;
dina_bram2  <= init_data;
dina_bram3  <= init_data;
dina_bram4  <= init_data;
dina_bram5  <= init_data;
dina_bram6  <= init_data;
dina_bram7  <= init_data;

-- 3D LUT 读数据接口逻辑
clkb_bram0 <= clk;
clkb_bram1 <= clk;
clkb_bram2 <= clk;
clkb_bram3 <= clk;
clkb_bram4 <= clk;
clkb_bram5 <= clk;
clkb_bram6 <= clk;
clkb_bram7 <= clk;

enb_bram0 <= iVID_CE;
enb_bram1 <= iVID_CE;
enb_bram2 <= iVID_CE;
enb_bram3 <= iVID_CE;
enb_bram4 <= iVID_CE;
enb_bram5 <= iVID_CE;
enb_bram6 <= iVID_CE;
enb_bram7 <= iVID_CE;


-- 实例化双口RAM模块   bram0
bram0 : blk_mem_gen_0
PORT MAP (
    clka => clka_bram0,
    ena => ena_bram0,
    wea => wea_bram0,
    addra => addra_bram0,
    dina => dina_bram0,
    clkb => clkb_bram0,
    enb => enb_bram0,
    addrb => addrb_bram0,
    doutb => doutb_bram0
);

-- 实例化双口RAM模块   bram1
bram1 : blk_mem_gen_0
PORT MAP (
    clka => clka_bram1,
    ena => ena_bram1,
    wea => wea_bram1,
    addra => addra_bram1,
    dina => dina_bram1,
    clkb => clkb_bram1,
    enb => enb_bram1,
    addrb => addrb_bram1,
    doutb => doutb_bram1
);

-- 实例化双口RAM模块   bram2
bram2 : blk_mem_gen_0
PORT MAP (
    clka => clka_bram2,
    ena => ena_bram2,
    wea => wea_bram2,
    addra => addra_bram2,
    dina => dina_bram2,
    clkb => clkb_bram2,
    enb => enb_bram2,
    addrb => addrb_bram2,
    doutb => doutb_bram2
);

  -- 实例化双口RAM模块   bram3
bram3 : blk_mem_gen_0
PORT MAP (
    clka => clka_bram3,
    ena => ena_bram3,
    wea => wea_bram3,
    addra => addra_bram3,
    dina => dina_bram3,
    clkb => clkb_bram3,
    enb => enb_bram3,
    addrb => addrb_bram3,
    doutb => doutb_bram3
);

-- 实例化双口RAM模块   bram4
bram4 : blk_mem_gen_0
PORT MAP (
    clka => clka_bram4,
    ena => ena_bram4,
    wea => wea_bram4,
    addra => addra_bram4,
    dina => dina_bram4,
    clkb => clkb_bram4,
    enb => enb_bram4,
    addrb => addrb_bram4,
    doutb => doutb_bram4
);        

-- 实例化双口RAM模块   bram5
bram5 : blk_mem_gen_0
PORT MAP (
    clka => clka_bram5,
    ena => ena_bram5,
    wea => wea_bram5,
    addra => addra_bram5,
    dina => dina_bram5,
    clkb => clkb_bram5,
    enb => enb_bram5,
    addrb => addrb_bram5,
    doutb => doutb_bram5
);

-- 实例化双口RAM模块   bram6
bram6 : blk_mem_gen_0
PORT MAP (
    clka => clka_bram6,
    ena => ena_bram6,
    wea => wea_bram6,
    addra => addra_bram6,
    dina => dina_bram6,
    clkb => clkb_bram6,
    enb => enb_bram6,
    addrb => addrb_bram6,
    doutb => doutb_bram6
);                    

-- 实例化双口RAM模块   bram7
bram7 : blk_mem_gen_0
PORT MAP (
    clka => clka_bram7,
    ena => ena_bram7,
    wea => wea_bram7,
    addra => addra_bram7,
    dina => dina_bram7,
    clkb => clkb_bram7,
    enb => enb_bram7,
    addrb => addrb_bram7,
    doutb => doutb_bram7
);        



-- 流水线阶段1：地址计算
process(clk)
begin
    if rising_edge(clk) then
        if (iVID_CE='1') then
            s1_reg.r_idx  <= to_integer(unsigned(r_in(9 downto 5)));
            s1_reg.g_idx  <= to_integer(unsigned(g_in(9 downto 5)));
            s1_reg.b_idx  <= to_integer(unsigned(b_in(9 downto 5)));
            s1_reg.r_frac <= unsigned(r_in(4 downto 0));
            s1_reg.g_frac <= unsigned(g_in(4 downto 0));
            s1_reg.b_frac <= unsigned(b_in(4 downto 0));

            s1_reg.fvh  <= iVID_FVH;

        end if;
    end if;
end process;

        
-- 流水线阶段2：8顶点数据并行读取（完整实现）
process(clk)
begin
    if rising_edge(clk) then
--        if((iVID_CE='1') and (init_we = '0'))then
        if(iVID_CE='1')then
        -- 并行计算各顶点参数（无依赖关系）
        -- 顶点000 (base point)
        br_idx_000_r <= (s1_reg.b_idx mod 2) * 4 + (s1_reg.g_idx mod 2) * 2 + (s1_reg.r_idx mod 2);
        sub_r_000 <= s1_reg.r_idx/2;
        sub_g_000 <= s1_reg.g_idx/2;
        sub_b_000 <= s1_reg.b_idx/2;

        -- 顶点001 (r+1)
        br_idx_001_r <= (s1_reg.b_idx mod 2) * 4 + (s1_reg.g_idx mod 2) * 2 + ((s1_reg.r_idx+1) mod 2);
        sub_r_001 <= (s1_reg.r_idx+1)/2;
        sub_g_001 <= s1_reg.g_idx/2;
        sub_b_001 <= s1_reg.b_idx/2;

        -- 顶点010 (g+1)
        br_idx_010_r <= (s1_reg.b_idx mod 2) * 4 + ((s1_reg.g_idx+1) mod 2) * 2 + (s1_reg.r_idx mod 2);
        sub_r_010 <= s1_reg.r_idx/2;
        sub_g_010 <= (s1_reg.g_idx+1)/2;
        sub_b_010 <= s1_reg.b_idx/2;

        -- 顶点011 (g+1, r+1)
        br_idx_011_r <= (s1_reg.b_idx mod 2) * 4 + ((s1_reg.g_idx+1) mod 2) * 2 + ((s1_reg.r_idx+1) mod 2);
        sub_r_011 <= (s1_reg.r_idx+1)/2;
        sub_g_011 <= (s1_reg.g_idx+1)/2;
        sub_b_011 <= s1_reg.b_idx/2;

        -- 顶点100 (b+1)
        br_idx_100_r <= ((s1_reg.b_idx+1) mod 2) * 4 + (s1_reg.g_idx mod 2) * 2 + (s1_reg.r_idx mod 2);
        sub_r_100 <= s1_reg.r_idx/2;
        sub_g_100 <= s1_reg.g_idx/2;
        sub_b_100 <= (s1_reg.b_idx+1)/2;

        -- 顶点101 (b+1, r+1)
        br_idx_101_r <= ((s1_reg.b_idx+1) mod 2) * 4 + (s1_reg.g_idx mod 2) * 2 + ((s1_reg.r_idx+1) mod 2);
        sub_r_101 <= (s1_reg.r_idx+1)/2;
        sub_g_101 <= s1_reg.g_idx/2;
        sub_b_101 <= (s1_reg.b_idx+1)/2;

        -- 顶点110 (b+1, g+1)
        br_idx_110_r <= ((s1_reg.b_idx+1) mod 2) * 4 + ((s1_reg.g_idx+1) mod 2) * 2 + (s1_reg.r_idx mod 2);
        sub_r_110 <= s1_reg.r_idx/2;
        sub_g_110 <= (s1_reg.g_idx+1)/2;
        sub_b_110 <= (s1_reg.b_idx+1)/2;

        -- 顶点111 (b+1, g+1, r+1)
        br_idx_111_r <= ((s1_reg.b_idx+1) mod 2) * 4 + ((s1_reg.g_idx+1) mod 2) * 2 + ((s1_reg.r_idx+1) mod 2);
        sub_r_111 <= (s1_reg.r_idx+1)/2;
        sub_g_111 <= (s1_reg.g_idx+1)/2;
        sub_b_111 <= (s1_reg.b_idx+1)/2;

        br_idx_000 <= br_idx_000_r;
        br_idx_001 <= br_idx_001_r;
        br_idx_010 <= br_idx_010_r;
        br_idx_011 <= br_idx_011_r;
        br_idx_100 <= br_idx_100_r;
        br_idx_101 <= br_idx_101_r;
        br_idx_110 <= br_idx_110_r;
        br_idx_111 <= br_idx_111_r;
        

        br_idx_000_d <= br_idx_000;
        br_idx_001_d <= br_idx_001;
        br_idx_010_d <= br_idx_010;
        br_idx_011_d <= br_idx_011;
        br_idx_100_d <= br_idx_100;
        br_idx_101_d <= br_idx_101;
        br_idx_110_d <= br_idx_110;
        br_idx_111_d <= br_idx_111;
       
        
        
        -- 获取顶点000的表地址
        case br_idx_000_r is
            when 0 => addrb_bram0 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_000, sub_g_000, sub_b_000),13));
            when 1 => addrb_bram1 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_000, sub_g_000, sub_b_000),13));
            when 2 => addrb_bram2 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_000, sub_g_000, sub_b_000),13));
            when 3 => addrb_bram3 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_000, sub_g_000, sub_b_000),13));
            when 4 => addrb_bram4 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_000, sub_g_000, sub_b_000),13));
            when 5 => addrb_bram5 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_000, sub_g_000, sub_b_000),13));
            when 6 => addrb_bram6 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_000, sub_g_000, sub_b_000),13));
            when 7 => addrb_bram7 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_000, sub_g_000, sub_b_000),13));
        end case;

        -- 获取顶点001的表地址
        case br_idx_001_r is
            when 0 => addrb_bram0 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_001, sub_g_001, sub_b_001),13));
            when 1 => addrb_bram1 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_001, sub_g_001, sub_b_001),13));
            when 2 => addrb_bram2 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_001, sub_g_001, sub_b_001),13));
            when 3 => addrb_bram3 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_001, sub_g_001, sub_b_001),13));
            when 4 => addrb_bram4 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_001, sub_g_001, sub_b_001),13));
            when 5 => addrb_bram5 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_001, sub_g_001, sub_b_001),13));
            when 6 => addrb_bram6 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_001, sub_g_001, sub_b_001),13));
            when 7 => addrb_bram7 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_001, sub_g_001, sub_b_001),13));
        end case;

        -- 获取顶点010的表地址
        case br_idx_010_r is
            when 0 => addrb_bram0 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_010, sub_g_010, sub_b_010),13));
            when 1 => addrb_bram1 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_010, sub_g_010, sub_b_010),13));
            when 2 => addrb_bram2 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_010, sub_g_010, sub_b_010),13));
            when 3 => addrb_bram3 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_010, sub_g_010, sub_b_010),13));
            when 4 => addrb_bram4 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_010, sub_g_010, sub_b_010),13));
            when 5 => addrb_bram5 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_010, sub_g_010, sub_b_010),13));
            when 6 => addrb_bram6 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_010, sub_g_010, sub_b_010),13));
            when 7 => addrb_bram7 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_010, sub_g_010, sub_b_010),13));
       end case;

        -- 获取顶点011的表地址
        case br_idx_011_r is
            when 0 => addrb_bram0 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_011, sub_g_011, sub_b_011),13));
            when 1 => addrb_bram1 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_011, sub_g_011, sub_b_011),13));
            when 2 => addrb_bram2 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_011, sub_g_011, sub_b_011),13));
            when 3 => addrb_bram3 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_011, sub_g_011, sub_b_011),13));
            when 4 => addrb_bram4 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_011, sub_g_011, sub_b_011),13));
            when 5 => addrb_bram5 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_011, sub_g_011, sub_b_011),13));
            when 6 => addrb_bram6 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_011, sub_g_011, sub_b_011),13));
            when 7 => addrb_bram7 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_011, sub_g_011, sub_b_011),13));
        end case;

        -- 获取顶点100的表地址
        case br_idx_100_r is
            when 0 => addrb_bram0 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_100, sub_g_100, sub_b_100),13));
            when 1 => addrb_bram1 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_100, sub_g_100, sub_b_100),13));
            when 2 => addrb_bram2 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_100, sub_g_100, sub_b_100),13));
            when 3 => addrb_bram3 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_100, sub_g_100, sub_b_100),13));
            when 4 => addrb_bram4 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_100, sub_g_100, sub_b_100),13));
            when 5 => addrb_bram5 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_100, sub_g_100, sub_b_100),13));
            when 6 => addrb_bram6 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_100, sub_g_100, sub_b_100),13));
            when 7 => addrb_bram7 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_100, sub_g_100, sub_b_100),13));
        end case;

        -- 获取顶点101的表地址
        case br_idx_101_r is
            when 0 => addrb_bram0 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_101, sub_g_101, sub_b_101),13));
            when 1 => addrb_bram1 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_101, sub_g_101, sub_b_101),13));
            when 2 => addrb_bram2 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_101, sub_g_101, sub_b_101),13));
            when 3 => addrb_bram3 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_101, sub_g_101, sub_b_101),13));
            when 4 => addrb_bram4 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_101, sub_g_101, sub_b_101),13));
            when 5 => addrb_bram5 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_101, sub_g_101, sub_b_101),13));
            when 6 => addrb_bram6 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_101, sub_g_101, sub_b_101),13));
            when 7 => addrb_bram7 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_101, sub_g_101, sub_b_101),13));
        end case;

        -- 获取顶点110的表地址
        case br_idx_110_r is
            when 0 => addrb_bram0 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_110, sub_g_110, sub_b_110),13));
            when 1 => addrb_bram1 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_110, sub_g_110, sub_b_110),13));
            when 2 => addrb_bram2 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_110, sub_g_110, sub_b_110),13));
            when 3 => addrb_bram3 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_110, sub_g_110, sub_b_110),13));
            when 4 => addrb_bram4 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_110, sub_g_110, sub_b_110),13));
            when 5 => addrb_bram5 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_110, sub_g_110, sub_b_110),13));
            when 6 => addrb_bram6 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_110, sub_g_110, sub_b_110),13));
            when 7 => addrb_bram7 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_110, sub_g_110, sub_b_110),13));
        end case;

        -- 顶点111数据读取
        case br_idx_111_r is
            when 0 => addrb_bram0 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_111, sub_g_111, sub_b_111),13));
            when 1 => addrb_bram1 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_111, sub_g_111, sub_b_111),13));
            when 2 => addrb_bram2 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_111, sub_g_111, sub_b_111),13));
            when 3 => addrb_bram3 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_111, sub_g_111, sub_b_111),13));
            when 4 => addrb_bram4 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_111, sub_g_111, sub_b_111),13));
            when 5 => addrb_bram5 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_111, sub_g_111, sub_b_111),13));
            when 6 => addrb_bram6 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_111, sub_g_111, sub_b_111),13));
            when 7 => addrb_bram7 <= std_logic_vector(to_unsigned(get_ram_addr(sub_r_111, sub_g_111, sub_b_111),13));
        end case;

        -- 并行读取各顶点数据（独立case语句）   
        -- 顶点000数据读取
        case br_idx_000_d is
            when 0 => s2_reg.c000 <= doutb_bram0;
            when 1 => s2_reg.c000 <= doutb_bram1;
            when 2 => s2_reg.c000 <= doutb_bram2;
            when 3 => s2_reg.c000 <= doutb_bram3;
            when 4 => s2_reg.c000 <= doutb_bram4;
            when 5 => s2_reg.c000 <= doutb_bram5;
            when 6 => s2_reg.c000 <= doutb_bram6;
            when 7 => s2_reg.c000 <= doutb_bram7;
        end case;

        -- 顶点001数据读取
        case br_idx_001_d is
            when 0 => s2_reg.c001 <= doutb_bram0;
            when 1 => s2_reg.c001 <= doutb_bram1;
            when 2 => s2_reg.c001 <= doutb_bram2;
            when 3 => s2_reg.c001 <= doutb_bram3;
            when 4 => s2_reg.c001 <= doutb_bram4;
            when 5 => s2_reg.c001 <= doutb_bram5;
            when 6 => s2_reg.c001 <= doutb_bram6;
            when 7 => s2_reg.c001 <= doutb_bram7;
        end case;

        -- 顶点010数据读取
        case br_idx_010_d is
            when 0 => s2_reg.c010 <= doutb_bram0;
            when 1 => s2_reg.c010 <= doutb_bram1;
            when 2 => s2_reg.c010 <= doutb_bram2;
            when 3 => s2_reg.c010 <= doutb_bram3;
            when 4 => s2_reg.c010 <= doutb_bram4;
            when 5 => s2_reg.c010 <= doutb_bram5;
            when 6 => s2_reg.c010 <= doutb_bram6;
            when 7 => s2_reg.c010 <= doutb_bram7;
       end case;

        -- 顶点011数据读取
        case br_idx_011_d is
            when 0 => s2_reg.c011 <= doutb_bram0;
            when 1 => s2_reg.c011 <= doutb_bram1;
            when 2 => s2_reg.c011 <= doutb_bram2;
            when 3 => s2_reg.c011 <= doutb_bram3;
            when 4 => s2_reg.c011 <= doutb_bram4;
            when 5 => s2_reg.c011 <= doutb_bram5;
            when 6 => s2_reg.c011 <= doutb_bram6;
            when 7 => s2_reg.c011 <= doutb_bram7;
        end case;

        -- 顶点100数据读取
        case br_idx_100_d is
            when 0 => s2_reg.c100 <= doutb_bram0;
            when 1 => s2_reg.c100 <= doutb_bram1;
            when 2 => s2_reg.c100 <= doutb_bram2;
            when 3 => s2_reg.c100 <= doutb_bram3;
            when 4 => s2_reg.c100 <= doutb_bram4;
            when 5 => s2_reg.c100 <= doutb_bram5;
            when 6 => s2_reg.c100 <= doutb_bram6;
            when 7 => s2_reg.c100 <= doutb_bram7;
        end case;

        -- 顶点101数据读取
        case br_idx_101_d is
            when 0 => s2_reg.c101 <= doutb_bram0;
            when 1 => s2_reg.c101 <= doutb_bram1;
            when 2 => s2_reg.c101 <= doutb_bram2;
            when 3 => s2_reg.c101 <= doutb_bram3;
            when 4 => s2_reg.c101 <= doutb_bram4;
            when 5 => s2_reg.c101 <= doutb_bram5;
            when 6 => s2_reg.c101 <= doutb_bram6;
            when 7 => s2_reg.c101 <= doutb_bram7;
        end case;

        -- 顶点110数据读取
        case br_idx_110_d is
            when 0 => s2_reg.c110 <= doutb_bram0;
            when 1 => s2_reg.c110 <= doutb_bram1;
            when 2 => s2_reg.c110 <= doutb_bram2;
            when 3 => s2_reg.c110 <= doutb_bram3;
            when 4 => s2_reg.c110 <= doutb_bram4;
            when 5 => s2_reg.c110 <= doutb_bram5;
            when 6 => s2_reg.c110 <= doutb_bram6;
            when 7 => s2_reg.c110 <= doutb_bram7;
        end case;

        -- 顶点111数据读取
        case br_idx_111_d is
            when 0 => s2_reg.c111 <= doutb_bram0;
            when 1 => s2_reg.c111 <= doutb_bram1;
            when 2 => s2_reg.c111 <= doutb_bram2;
            when 3 => s2_reg.c111 <= doutb_bram3;
            when 4 => s2_reg.c111 <= doutb_bram4;
            when 5 => s2_reg.c111 <= doutb_bram5;
            when 6 => s2_reg.c111 <= doutb_bram6;
            when 7 => s2_reg.c111 <= doutb_bram7;
        end case;

        -- 传递插值参数
        s2_reg.r_frac <= s1_reg.r_frac;
        s2_reg.g_frac <= s1_reg.g_frac;
        s2_reg.b_frac <= s1_reg.b_frac;
        
        s2_reg.fvh  <= s1_reg.fvh;

        end if;
    end if;
end process;


-- 流水线阶段3：三线性插值计算
process(clk)
begin
    if rising_edge(clk) then
        if (iVID_CE='1') then
        -- 传递插值参数
        s3_reg.r_frac <= s2_reg.r_frac;
        s3_reg.g_frac <= s2_reg.g_frac;
        s3_reg.b_frac <= s2_reg.b_frac;

        -- 计算各顶点权重因子
        w000_reg <= (not s3_reg.b_frac) * (not s3_reg.g_frac) * (not s3_reg.r_frac);
        w001_reg <= (not s3_reg.b_frac) * (not s3_reg.g_frac) * s3_reg.r_frac;
        w010_reg <= (not s3_reg.b_frac) * s3_reg.g_frac * (not s3_reg.r_frac);
        w011_reg <= (not s3_reg.b_frac) * s3_reg.g_frac * s3_reg.r_frac;
        w100_reg <= s3_reg.b_frac * (not s3_reg.g_frac) * (not s3_reg.r_frac);
        w101_reg <= s3_reg.b_frac * (not s3_reg.g_frac) * s3_reg.r_frac;
        w110_reg <= s3_reg.b_frac * s3_reg.g_frac * (not s3_reg.r_frac);
        w111_reg <= s3_reg.b_frac * s3_reg.g_frac * s3_reg.r_frac;

 
        w000 <= w000_reg;
        w001 <= w001_reg;
        w010 <= w010_reg;
        w011 <= w011_reg;
        w100 <= w100_reg;
        w101 <= w101_reg;
        w110 <= w110_reg;
        w111 <= w111_reg;


--        w000_reg <= (not s2_reg.b_frac) * (not s2_reg.g_frac);
--        w001_reg <= (not s2_reg.b_frac) * (not s2_reg.g_frac);
--        w010_reg <= (not s2_reg.b_frac) * s2_reg.g_frac;
--        w011_reg <= (not s2_reg.b_frac) * s2_reg.g_frac;
--        w100_reg <= s2_reg.b_frac * (not s2_reg.g_frac);
--        w101_reg <= s2_reg.b_frac * (not s2_reg.g_frac);
--        w110_reg <= s2_reg.b_frac * s2_reg.g_frac;
--        w111_reg <= s2_reg.b_frac * s2_reg.g_frac;

 
--        w000 <= w000_reg * (not s3_reg.r_frac);
--        w001 <= w001_reg * s3_reg.r_frac;
--        w010 <= w010_reg * (not s3_reg.r_frac);
--        w011 <= w011_reg * s3_reg.r_frac;
--        w100 <= w100_reg * (not s3_reg.r_frac);
--        w101 <= w101_reg * s3_reg.r_frac;
--        w110 <= w110_reg * (not s3_reg.r_frac);
--        w111 <= w111_reg * s3_reg.r_frac;

       

        r_half0_reg <= r_half0_cmb;
        r_half1_reg <= r_half1_cmb;
        g_half0_reg <= g_half0_cmb;
        g_half1_reg <= g_half1_cmb;
        b_half0_reg <= b_half0_cmb;
        b_half1_reg <= b_half1_cmb;

        r_accum_pipe <= r_half0_reg + r_half1_reg;
        g_accum_pipe <= g_half0_reg + g_half1_reg;
        b_accum_pipe <= b_half0_reg + b_half1_reg;

        s3_reg.r_sum <= resize(
            (r_accum_pipe * to_unsigned(144170, 18)) + resize(shift_left(to_unsigned(1, 32), 31), r_accum_pipe'length + 18),
            42);
        s3_reg.g_sum <= resize(
            (g_accum_pipe * to_unsigned(144170, 18)) + resize(shift_left(to_unsigned(1, 32), 31), g_accum_pipe'length + 18),
            42);
        s3_reg.b_sum <= resize(
            (b_accum_pipe * to_unsigned(144170, 18)) + resize(shift_left(to_unsigned(1, 32), 31), b_accum_pipe'length + 18),
            42);        
        s3_reg.fvh  <= s2_reg.fvh;
        
        end if;
    end if;
end process;


-- 输出阶段（保持原始规格化方式）
process(clk)
begin
    if rising_edge(clk) then
        ivid_ce_reg <= iVID_CE;

        if (iVID_CE='1') then
            r_out_dbg <= std_logic_vector(s3_reg.r_sum(41 downto 32));  -- 144170 * 31^3 =  4294879097 = 2^32 + 1174;  精度约为 0.9999997
            g_out_dbg <= std_logic_vector(s3_reg.g_sum(41 downto 32));  -- 144170 * 31^3 =  4294879097 = 2^32 + 1174;  精度约为 0.9999997
            b_out_dbg <= std_logic_vector(s3_reg.b_sum(41 downto 32));  -- 144170 * 31^3 =  4294879097 = 2^32 + 1174;  精度约为 0.9999997

            vid_fvh_d1  <= s3_reg.fvh;
            vid_fvh_d2  <= vid_fvh_d1;
            vid_fvh_d3  <= vid_fvh_d2;
            vid_fvh_d4  <= vid_fvh_d3;
            vid_fvh_d5  <= vid_fvh_d4;
            vid_fvh_d6  <= vid_fvh_d5;
            vid_fvh_d7  <= vid_fvh_d6;
        end if;
    end if;
end process;

    b_in_dbg <= b_in;
    g_in_dbg <= g_in;
    r_in_dbg <= r_in;

    r_out <= r_out_dbg when (iBYPASS='0') else r_in;
    g_out <= g_out_dbg when (iBYPASS='0') else g_in;
    b_out <= b_out_dbg when (iBYPASS='0') else b_in;

    oVID_FVH    <= vid_fvh_d6 when (iBYPASS='0') else iVID_FVH;

    oVID_CE     <= ivid_ce_reg when (iBYPASS='0') else iVID_CE;


end rtl;



