library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity cmg_lut_3d is
port (
    clk       : in  std_logic;
    reset     : in  std_logic;
    -- 10-bit RGB输入
    r_in      : in  std_logic_vector(9 downto 0);
    g_in      : in  std_logic_vector(9 downto 0);
    b_in      : in  std_logic_vector(9 downto 0);
    -- 10-bit RGB输出
    r_out     : out std_logic_vector(9 downto 0);
    g_out     : out std_logic_vector(9 downto 0);
    b_out     : out std_logic_vector(9 downto 0)
);
end cmg_lut_3d;

architecture rtl of cmg_lut_3d is

-- LUT存储定义
type ram_type is array (0 to 35936) of std_logic_vector(29 downto 0); -- 33^3 = 35937
signal lut_ram : ram_type := (others => (others => '0'));

-- 流水线寄存器
type stage1_reg is record
    r_idx, g_idx, b_idx : integer range 0 to 31;  -- 5bit索引
    r_frac, g_frac, b_frac : unsigned(4 downto 0);-- 5bit小数部分
end record;

type stage2_reg is record
    c000, c001, c010, c011, c100, c101, c110, c111 : std_logic_vector(29 downto 0);
    r_frac, g_frac, b_frac : unsigned(4 downto 0);
end record;

type stage3_reg is record
    r_sum, g_sum, b_sum : unsigned(19 downto 0); -- 20bit累加器
end record;

signal s1_reg : stage1_reg;
signal s2_reg : stage2_reg;
signal s3_reg : stage3_reg;

-- 三维地址转一维
function get_ram_addr(r,g,b : integer) return integer is
begin
    return r*33*33 + g*33 + b; -- 行优先存储
end function;

begin

-- 三级流水线处理
process(clk)
    variable addr : integer;
    variable w000, w001, w010, w011, w100, w101, w110, w111 : unsigned(14 downto 0);
    variable r_accum, g_accum, b_accum : unsigned(19 downto 0);

begin
    if rising_edge(clk) then
        -- Stage 1: 输入解析
        if reset = '1' then
            s1_reg <= (0,0,0, (others=>'0'), (others=>'0'), (others=>'0'));
        else
            s1_reg.r_idx <= to_integer(unsigned(r_in(9 downto 5)));
            s1_reg.g_idx <= to_integer(unsigned(g_in(9 downto 5)));
            s1_reg.b_idx <= to_integer(unsigned(b_in(9 downto 5)));
            s1_reg.r_frac <= unsigned(r_in(4 downto 0));
            s1_reg.g_frac <= unsigned(g_in(4 downto 0));
            s1_reg.b_frac <= unsigned(b_in(4 downto 0));
        end if;

        -- Stage 2: BRAM读取
        addr := get_ram_addr(s1_reg.r_idx, s1_reg.g_idx, s1_reg.b_idx);
        s2_reg.c000 <= lut_ram(addr);
        s2_reg.c001 <= lut_ram(addr + 1);
        s2_reg.c010 <= lut_ram(addr + 33);
        s2_reg.c011 <= lut_ram(addr + 34);
        s2_reg.c100 <= lut_ram(addr + 33*33);
        s2_reg.c101 <= lut_ram(addr + 33*33 + 1);
        s2_reg.c110 <= lut_ram(addr + 33*33 + 33);
        s2_reg.c111 <= lut_ram(addr + 33*33 + 34);
        s2_reg.r_frac <= s1_reg.r_frac;
        s2_reg.g_frac <= s1_reg.g_frac;
        s2_reg.b_frac <= s1_reg.b_frac;

        -- Stage 3: 三线性插值计算
--    begin
        -- 权重计算（定点整数运算）
        w000 := (31 - s2_reg.r_frac) * (31 - s2_reg.g_frac) * (31 - s2_reg.b_frac);
        w001 := (31 - s2_reg.r_frac) * (31 - s2_reg.g_frac) * s2_reg.b_frac;
        w010 := (31 - s2_reg.r_frac) * s2_reg.g_frac * (31 - s2_reg.b_frac);
        w011 := (31 - s2_reg.r_frac) * s2_reg.g_frac * s2_reg.b_frac;
        w100 := s2_reg.r_frac * (31 - s2_reg.g_frac) * (31 - s2_reg.b_frac);
        w101 := s2_reg.r_frac * (31 - s2_reg.g_frac) * s2_reg.b_frac;
        w110 := s2_reg.r_frac * s2_reg.g_frac * (31 - s2_reg.b_frac);
        w111 := s2_reg.r_frac * s2_reg.g_frac * s2_reg.b_frac;

        -- 红色通道累加
        r_accum := 
            resize(unsigned(s2_reg.c000(29 downto 20)) * w000, 20) +
            resize(unsigned(s2_reg.c001(29 downto 20)) * w001, 20) +
            resize(unsigned(s2_reg.c010(29 downto 20)) * w010, 20) +
            resize(unsigned(s2_reg.c011(29 downto 20)) * w011, 20) +
            resize(unsigned(s2_reg.c100(29 downto 20)) * w100, 20) +
            resize(unsigned(s2_reg.c101(29 downto 20)) * w101, 20) +
            resize(unsigned(s2_reg.c110(29 downto 20)) * w110, 20) +
            resize(unsigned(s2_reg.c111(29 downto 20)) * w111, 20);

        -- 绿色通道累加
        g_accum := 
            resize(unsigned(s2_reg.c000(19 downto 10)) * w000, 20) +
            resize(unsigned(s2_reg.c001(19 downto 10)) * w001, 20) +
            resize(unsigned(s2_reg.c010(19 downto 10)) * w010, 20) +
            resize(unsigned(s2_reg.c011(19 downto 10)) * w011, 20) +
            resize(unsigned(s2_reg.c100(19 downto 10)) * w100, 20) +
            resize(unsigned(s2_reg.c101(19 downto 10)) * w101, 20) +
            resize(unsigned(s2_reg.c110(19 downto 10)) * w110, 20) +
            resize(unsigned(s2_reg.c111(19 downto 10)) * w111, 20);

        -- 蓝色通道累加
        b_accum := 
            resize(unsigned(s2_reg.c000(9 downto 0)) * w000, 20) +
            resize(unsigned(s2_reg.c001(9 downto 0)) * w001, 20) +
            resize(unsigned(s2_reg.c010(9 downto 0)) * w010, 20) +
            resize(unsigned(s2_reg.c011(9 downto 0)) * w011, 20) +
            resize(unsigned(s2_reg.c100(9 downto 0)) * w100, 20) +
            resize(unsigned(s2_reg.c101(9 downto 0)) * w101, 20) +
            resize(unsigned(s2_reg.c110(9 downto 0)) * w110, 20) +
            resize(unsigned(s2_reg.c111(9 downto 0)) * w111, 20);

        -- 舍入处理（加0.5*2^19后取高10bit）
        s3_reg.r_sum <= r_accum + 262144; 
        s3_reg.g_sum <= g_accum + 262144;
        s3_reg.b_sum <= b_accum + 262144;
        end if;
    end process;

    -- 输出结果
    r_out <= std_logic_vector(s3_reg.r_sum(19 downto 10));
    g_out <= std_logic_vector(s3_reg.g_sum(19 downto 10));
    b_out <= std_logic_vector(s3_reg.b_sum(19 downto 10));

end rtl;
