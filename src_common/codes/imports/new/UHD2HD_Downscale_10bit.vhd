--代码说明：
--水平插值：每个输入周期将四个相邻像素两两平均，生成两个中间像素h_avg0_rgb和h_avg1_rgb
--
--行缓存管理：使用双端口RAM缓存奇数行的中间像素数据，偶数行时读取缓存进行垂直平均
--
--垂直平均：将当前行（偶数行）的中间像素与缓存的奇数行对应像素平均，得到输出像素
--
--同步信号处理：通过延迟场/行同步信号fvh_out，确保与输出数据时序对齐
--
--时钟域控制：所有操作在150MHz时钟下进行，利用din_valid控制数据处理有效性
--
--该代码实现了UHD到HD的双线性下采样，满足题目要求的水平和垂直插值逻辑

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use ieee.std_logic_unsigned.all;
library xpm;
use xpm.vcomponents.all;

entity UHD2HD_Downscaler is
    Port (
        clk_150MHz    : in  STD_LOGIC;                    -- 150MHz主时钟
        reset         : in  STD_LOGIC;                    -- 全局复位（高有效）
        vid_std       : in  STD_LOGIC_VECTOR(8 downto 0);
        din_valid     : in  STD_LOGIC;                    -- 输入数据有效标志
        fvh_in        : in  STD_LOGIC_VECTOR(2 downto 0); -- 帧/场/行同步[F,V,H]
        pixel0_rgb    : in  STD_LOGIC_VECTOR(29 downto 0);-- 输入像素0(R[29:20],G[19:10],B[9:0])
        pixel1_rgb    : in  STD_LOGIC_VECTOR(29 downto 0);
        pixel2_rgb    : in  STD_LOGIC_VECTOR(29 downto 0);
        pixel3_rgb    : in  STD_LOGIC_VECTOR(29 downto 0);
        oHD_STD       : out   std_logic_vector(8 downto 0);
        dout_valid    : out STD_LOGIC;                    -- 输出数据有效标志
        fvh_out       : out STD_LOGIC_VECTOR(2 downto 0); -- 同步信号输出
        dout_rgb      : out STD_LOGIC_VECTOR(29 downto 0) -- 输出像素数据
    );
end UHD2HD_Downscaler;

architecture rtl of UHD2HD_Downscaler is
-- VHDL属性声明
attribute use_dsp : string;
attribute use_dsp of rtl : architecture is "yes";

--architecture Behavioral of UHD2HD_Downscaler is
    -- 输入数据
    signal  pixel0    : STD_LOGIC_VECTOR(29 downto 0);-- 输入像素0(R[29:20],G[19:10],B[9:0])
    signal  pixel1    : STD_LOGIC_VECTOR(29 downto 0);
    signal  pixel2    : STD_LOGIC_VECTOR(29 downto 0);
    signal  pixel3    : STD_LOGIC_VECTOR(29 downto 0);

    signal  pixel0_dly    : STD_LOGIC_VECTOR(29 downto 0);
    signal  pixel1_dly    : STD_LOGIC_VECTOR(29 downto 0);
    signal  pixel2_dly    : STD_LOGIC_VECTOR(29 downto 0);
    signal  pixel3_dly    : STD_LOGIC_VECTOR(29 downto 0);
    
    signal din_valid_dly   : STD_LOGIC_VECTOR(5 downto 0);
    
    signal  dout_rgb_reg     : STD_LOGIC_VECTOR(29 downto 0);
    -- 水平插值信号
    signal h_avg0_rgb, h_avg1_rgb, h_avg2_rgb, h_avg3_rgb : STD_LOGIC_VECTOR(29 downto 0) := (others => '0');
    signal h_avg_rgb_d1, h_avg_rgb_d2, h_avg_rgb_d3, h_avg_rgb_d4 : STD_LOGIC_VECTOR(59 downto 0) := (others => '0');
    signal sum_r0, sum_g0, sum_b0 : unsigned(10 downto 0);
    signal sum_r1, sum_g1, sum_b1 : unsigned(10 downto 0);
    signal sum_r2, sum_g2, sum_b2 : unsigned(10 downto 0);
    signal sum_r3, sum_g3, sum_b3 : unsigned(10 downto 0);

    signal h_counter              : STD_LOGIC_VECTOR(10 downto 0);
    signal h_counter_pre          : STD_LOGIC_VECTOR(11 downto 0);
    signal hd_hcounter, hd_hcounter_pre  : STD_LOGIC_VECTOR(11 downto 0);
    signal hd_vcounter, hd_vcounter_pre  : STD_LOGIC_VECTOR(10 downto 0);   
    signal test_counter            : STD_LOGIC_VECTOR(10 downto 0);   

    -- 行缓存系统（深度1024，宽度60-bit）
    type line_buffer_type is array (0 to 1023) of STD_LOGIC_VECTOR(59 downto 0);
    signal line_buffer        : line_buffer_type := (others => (others => '0'));
    signal wr_addr, rd_addr   : integer range 0 to 1023 := 0; -- 10-bit地址
    signal rd_addr_delayed, rd_addr_d1    : integer range 0 to 1023 := 0;
--    type line_buffer_type is array (0 to 2047) of STD_LOGIC_VECTOR(59 downto 0);
--    signal line_buffer        : line_buffer_type := (others => (others => '0'));
--    signal wr_addr, rd_addr   : integer range 0 to 2047 := 0; -- 11-bit地址
--    signal wr_addr_delayed, rd_addr_delayed    : integer range 0 to 2047 := 0;
    
    signal line_parity, line_parity_d1, line_parity_d2, line_parity_d3, line_parity_d4, line_parity_d5       : STD_LOGIC := '0'; -- 奇偶行标志
    signal v_prev, v_prev_d1, v_prev_d2, v_prev_d3, v_prev_d4, v_prev_d5, v_prev_d6    : STD_LOGIC := '0'; -- 同步边沿检测
    signal h_prev, h_prev_d1, h_prev_d2, h_prev_d3, h_prev_d4, h_prev_d5, h_prev_d6    : STD_LOGIC := '0'; -- 同步边沿检测
    
    -- 垂直插值系统
    signal v_avg0_rgb, v_avg1_rgb : STD_LOGIC_VECTOR(29 downto 0) := (others => '0');
    signal cached_h0, cached_h1 : STD_LOGIC_VECTOR(29 downto 0);
    signal sum_r0_v, sum_g0_v, sum_b0_v : unsigned(10 downto 0); -- v_avg0
    signal sum_r1_v, sum_g1_v, sum_b1_v : unsigned(10 downto 0); -- v_avg1
    
    -- FIFO控制系统
    signal fifo_din          : STD_LOGIC_VECTOR(59 downto 0) := (others => '0');
    signal fifo_dout         : STD_LOGIC_VECTOR(29 downto 0) := (others => '0');
    signal fifo_wr_en        : STD_LOGIC := '0';
    signal fifo_rd_en        : STD_LOGIC := '0';
    signal fifo_full         : STD_LOGIC;
    signal fifo_empty        : STD_LOGIC;
    signal fifo_rst          : STD_LOGIC := '0';
    
    -- 同步信号延迟链（11级延迟匹配流水线）
    type fvh_pipeline_type is array (0 to 10) of STD_LOGIC_VECTOR(2 downto 0);
    signal fvh_pipeline      : fvh_pipeline_type := (others => (others => '0'));
    signal h_out    : STD_LOGIC;
    signal v_out    : STD_LOGIC;

    signal h_out_dly    : STD_LOGIC_VECTOR(2 downto 0);
    signal v_out_dly    : STD_LOGIC_VECTOR(2 downto 0);

attribute keep : string;       -- 声明keep属性类型
--attribute keep of h_avg0_rgb, h_avg1_rgb, h_avg2_rgb, h_avg3_rgb : signal is "true";  -- 应用属性到信号
--attribute keep of h_avg_rgb_d1, h_avg_rgb_d2, h_avg_rgb_d3, h_avg_rgb_d4 : signal is "true";  -- 应用属性到信号
--attribute keep of sum_r0, sum_g0, sum_b0 : signal is "true";  -- 应用属性到信号
--attribute keep of sum_r1, sum_g1, sum_b1 : signal is "true";  -- 应用属性到信号
--attribute keep of sum_r2, sum_g2, sum_b2 : signal is "true";  -- 应用属性到信号
--attribute keep of sum_r3, sum_g3, sum_b3 : signal is "true";  -- 应用属性到信号
--attribute keep of h_counter, h_counter_pre : signal is "true";  -- 应用属性到信号
--attribute keep of v_avg0_rgb, v_avg1_rgb : signal is "true";  -- 应用属性到信号
--attribute keep of cached_h0, cached_h1 : signal is "true";  -- 应用属性到信号
--attribute keep of sum_r0_v, sum_g0_v, sum_b0_v : signal is "true";  -- 应用属性到信号
--attribute keep of sum_r1_v, sum_g1_v, sum_b1_v : signal is "true";  -- 应用属性到信号
--attribute keep of pixel0, pixel1, pixel2, pixel3 : signal is "true";  -- 应用属性到信号
--attribute keep of pixel0_dly, pixel1_dly, pixel2_dly, pixel3_dly : signal is "true";  -- 应用属性到信号
--attribute keep of wr_addr, rd_addr : signal is "true";  -- 应用属性到信号
--attribute keep of line_parity, line_parity_d1, line_parity_d2, line_parity_d3, line_parity_d4, line_parity_d5 : signal is "true";  -- 应用属性到信号
--attribute keep of v_prev, v_prev_d1, v_prev_d2, v_prev_d3, v_prev_d4, v_prev_d5, v_prev_d6 : signal is "true";  -- 应用属性到信号
--attribute keep of h_prev, h_prev_d1, h_prev_d2, h_prev_d3, h_prev_d4, h_prev_d5, h_prev_d6 : signal is "true";  -- 应用属性到信号
attribute keep of fifo_din, fifo_dout, fifo_wr_en, fifo_rd_en, fifo_full, fifo_empty, fifo_rst : signal is "true";  -- 应用属性到信号
attribute keep of hd_hcounter,hd_hcounter_pre, hd_vcounter, hd_vcounter_pre, test_counter : signal is "true";  -- 应用属性到信号
attribute keep of dout_rgb_reg, h_out, v_out, din_valid_dly : signal is "true";  -- 应用属性到信号
    
-- 新增FIFO组件声明
COMPONENT fifo_generator_0
  PORT (
    clk : IN STD_LOGIC;
    srst : IN STD_LOGIC;
    din : IN STD_LOGIC_VECTOR(59 DOWNTO 0);
    wr_en : IN STD_LOGIC;
    rd_en : IN STD_LOGIC;
    dout : OUT STD_LOGIC_VECTOR(29 DOWNTO 0);
    full : OUT STD_LOGIC;
    empty : OUT STD_LOGIC;
    wr_rst_busy : OUT STD_LOGIC;
    rd_rst_busy : OUT STD_LOGIC
  );
END COMPONENT;

begin

pixel0  <= pixel0_rgb;
pixel1  <= pixel1_rgb;
pixel2  <= pixel2_rgb;
pixel3  <= pixel3_rgb;


--horizontal_counter_pre: process(clk_150MHz)
--begin
--    if rising_edge(clk_150MHz) then
        
--        if fvh_in(0) = '1' then
--            h_counter_pre <=  "000000000000";
--        elsif din_valid = '1' then
--            h_counter_pre <= h_counter_pre + 1;
--        else 
--            h_counter_pre <= h_counter_pre + 1;   
--        end if;
--    end if;
--end process;

--horizontal_counter: process(clk_150MHz)
--begin
--    if rising_edge(clk_150MHz) then
----       if fvh_in(0) = '1' then
--        if h_counter_pre = "000000000001" then
--            h_counter <=  "00000000000";
--        elsif din_valid = '1' then
--            h_counter <= h_counter + 1;
--        else 
--            h_counter <= h_counter;   
--        end if;
--    end if;
--end process;


horizontal_counter_pre: process(clk_150MHz)
begin
    if rising_edge(clk_150MHz) then
        if din_valid = '1' then
            if fvh_in(0) = '1' then
                h_counter_pre <=  "000000000000";
            else 
                h_counter_pre <= h_counter_pre + 1;   
            end if;
        else
            h_counter_pre <= h_counter_pre;   
        end if;
    end if;
end process;

horizontal_counter: process(clk_150MHz)
begin
    if rising_edge(clk_150MHz) then
        if din_valid = '1' then
            if h_counter_pre = "000000000001" then
                h_counter <=  "00000000000";
            else 
                h_counter <= h_counter + 1;
            end if;
        else 
            h_counter <= h_counter;   
        end if;
    end if;
end process;


hd_pre_horizontal_counter: process(clk_150MHz)
begin
    if rising_edge(clk_150MHz) then
        if din_valid = '1' then
            if  line_parity = '1' and line_parity_d1 = '0' then
                hd_hcounter_pre <=  "000000000000";
            else
                hd_hcounter_pre <= hd_hcounter_pre+1;
            end if;
        else
          hd_hcounter_pre  <= hd_hcounter_pre; 
        end if;
    end if;
end process;

hd_horizontal_counter: process(clk_150MHz)
begin
    if rising_edge(clk_150MHz) then
        if din_valid = '1' then
            if vid_std(1)  = '0' then
                if  hd_hcounter_pre = 1319 then
                    hd_hcounter <=  "000000000000";
                else
                    hd_hcounter <= hd_hcounter + 1;
                end if;
            else
                if  hd_hcounter_pre = 1099 then
                    hd_hcounter <=  "000000000000";
                else
                    hd_hcounter <= hd_hcounter + 1;
                end if;
            end if;
        else
                hd_hcounter <= hd_hcounter;
        end if;
    end if;
end process;

hd_pre_vertical_counter: process(clk_150MHz)
begin
    if rising_edge(clk_150MHz) then
        if din_valid = '1' then
            if v_prev = '0' and v_prev_d1 = '1' then -- 行同步上升沿
                hd_vcounter_pre <=  "00000000000";
            elsif  line_parity = '1' and line_parity_d1 = '0' then
                hd_vcounter_pre <= hd_vcounter_pre+1;
            else
                hd_vcounter_pre <= hd_vcounter_pre;
            end if;
        end if;
    end if;
end process;

hd_vertical_counter: process(clk_150MHz)
begin
    if rising_edge(clk_150MHz) then
        if din_valid = '1' then
            if hd_hcounter_pre = 1319 then 
                hd_vcounter <= hd_vcounter_pre;
            else
                hd_vcounter <= hd_vcounter;
            end if;
        else
                hd_vcounter <= hd_vcounter;            
        end if;
    end if;
end process;

test_count: process(clk_150MHz)
begin
    if rising_edge(clk_150MHz) then
        if din_valid = '1' then
            if  h_prev_d2 = '1' then
                test_counter <=  "00000000000";
            elsif line_parity_d2 = '1' then
                test_counter <= test_counter+1;
            else
                test_counter <= test_counter;
            end if;
        end if;
    end if;
end process;

wr_addr_count: process(clk_150MHz)
begin
    if rising_edge(clk_150MHz) then
        if din_valid = '1' then
            if  h_prev_d2 = '1' then
                wr_addr <=  0;
            elsif line_parity_d2 = '1' then
                if h_counter(0) = '1' then
                    line_buffer(wr_addr) <= h_avg0_rgb & h_avg1_rgb;
--                        line_buffer(wr_addr) <= h_avg0_rgb & std_logic_vector(to_unsigned (wr_addr,30));
                else 
                    line_buffer(wr_addr) <= h_avg2_rgb & h_avg3_rgb;
--                        line_buffer(wr_addr) <= h_avg2_rgb & std_logic_vector(to_unsigned (wr_addr,30));
                end if;

                wr_addr <= wr_addr+1;
            else
                wr_addr <= wr_addr;
            end if;
        end if;
    end if;
end process;

rd_addr_count: process(clk_150MHz)
begin
    if rising_edge(clk_150MHz) then
        if din_valid = '1' then
            if  h_prev_d2 = '1' then
                rd_addr <=  0;
            elsif line_parity_d2 = '0' then
                rd_addr <= rd_addr+1;
            else
                rd_addr <= rd_addr;
            end if;
        end if;
    end if;
end process;

-- 水平插值处理：每4输入像素生成2中间像素
horizontal_interpolation: process(clk_150MHz)
begin
    if rising_edge(clk_150MHz) then
        if din_valid = '1' then
            pixel0_dly <= pixel0;
            pixel1_dly <= pixel1;
            pixel2_dly <= pixel2;
            pixel3_dly <= pixel3;

            if h_counter(0) = '1' then
                -- 通道0的偶数像素和奇数像素的平均（h_avg0_rgb）
                sum_r0 <= unsigned('0' & pixel0(29 downto 20)) + unsigned('0' & pixel0_dly(29 downto 20)) + 1;
                sum_g0 <= unsigned('0' & pixel0(19 downto 10)) + unsigned('0' & pixel0_dly(19 downto 10)) + 1;
                sum_b0 <= unsigned('0' & pixel0(9 downto 0))   + unsigned('0' & pixel0_dly(9 downto 0)) + 1;
                
                -- 通道1的偶数像素和奇数像素的平均（h_avg0_rgb）
                sum_r1 <= unsigned('0' & pixel1(29 downto 20)) + unsigned('0' & pixel1_dly(29 downto 20)) + 1;
                sum_g1 <= unsigned('0' & pixel1(19 downto 10)) + unsigned('0' & pixel1_dly(19 downto 10)) + 1;
                sum_b1 <= unsigned('0' & pixel1(9 downto 0))   + unsigned('0' & pixel1_dly(9 downto 0)) + 1;
                
                -- 通道2的偶数像素和奇数像素的平均（h_avg0_rgb）
                sum_r2 <= unsigned('0' & pixel2(29 downto 20)) + unsigned('0' & pixel2_dly(29 downto 20)) + 1;
                sum_g2 <= unsigned('0' & pixel2(19 downto 10)) + unsigned('0' & pixel2_dly(19 downto 10)) + 1;
                sum_b2 <= unsigned('0' & pixel2(9 downto 0))   + unsigned('0' & pixel2_dly(9 downto 0)) + 1;
                
                -- 通道3的偶数像素和奇数像素的平均（h_avg0_rgb）
                sum_r3 <= unsigned('0' & pixel3(29 downto 20)) + unsigned('0' & pixel3_dly(29 downto 20)) + 1;
                sum_g3 <= unsigned('0' & pixel3(19 downto 10)) + unsigned('0' & pixel3_dly(19 downto 10)) + 1;
                sum_b3 <= unsigned('0' & pixel3(9 downto 0))   + unsigned('0' & pixel3_dly(9 downto 0)) + 1;
            end if;
            
            h_avg0_rgb <= std_logic_vector(sum_r0(10 downto 1)) & 
                          std_logic_vector(sum_g0(10 downto 1)) & 
                          std_logic_vector(sum_b0(10 downto 1));

            h_avg1_rgb <= std_logic_vector(sum_r1(10 downto 1)) & 
                          std_logic_vector(sum_g1(10 downto 1)) & 
                          std_logic_vector(sum_b1(10 downto 1));

            h_avg2_rgb <= std_logic_vector(sum_r2(10 downto 1)) & 
                          std_logic_vector(sum_g2(10 downto 1)) & 
                          std_logic_vector(sum_b2(10 downto 1));

            h_avg3_rgb <= std_logic_vector(sum_r3(10 downto 1)) & 
                          std_logic_vector(sum_g3(10 downto 1)) & 
                          std_logic_vector(sum_b3(10 downto 1));

            if h_counter(0) = '1' then
                h_avg_rgb_d1  <= h_avg0_rgb & h_avg1_rgb;  
            else 
                h_avg_rgb_d1  <= h_avg2_rgb & h_avg3_rgb;                    
            end if;

        end if;
    end if;
end process;

-- 行缓存控制系统
line_buffer_control: process(clk_150MHz)
begin
    if rising_edge(clk_150MHz) then
        if din_valid = '1' then

            -- 同步信号边沿检测
            h_prev <= fvh_in(0); -- H同步历史
            h_prev_d1 <= h_prev;
            h_prev_d2 <= h_prev_d1;
            h_prev_d3 <= h_prev_d2;
            h_prev_d4 <= h_prev_d3;
            h_prev_d5 <= h_prev_d4;
            h_prev_d6 <= h_prev_d5;

            v_prev <= fvh_in(1); -- V同步历史
            v_prev_d1 <= v_prev;
            v_prev_d2 <= v_prev_d1;
            v_prev_d3 <= v_prev_d2;
            v_prev_d4 <= v_prev_d3;
            v_prev_d5 <= v_prev_d4;
            v_prev_d6 <= v_prev_d5;

    
            line_parity_d1 <= line_parity;   
            line_parity_d2 <= line_parity_d1;
            line_parity_d3 <= line_parity_d2;
            line_parity_d4 <= line_parity_d3;
            line_parity_d5 <= line_parity_d4;
                   
            -- 奇偶行管理
            if fvh_in(1) = '1' and v_prev = '0' then -- 场同步复位
                line_parity <= '1';
            elsif fvh_in(0) = '1' and h_prev = '0' then -- 行同步上升沿
                line_parity <= not line_parity;
            end if;
            -- 地址延迟补偿（同步RAM读取延迟）
--            rd_addr_d1  <= rd_addr;
--            rd_addr_delayed <= rd_addr;
--            wr_addr_delayed <= wr_addr;
        end if;
    end if;
end process;

-- 垂直插值处理
vertical_interpolation: process(clk_150MHz)

begin
    if rising_edge(clk_150MHz) then
--        if line_parity = '0' and din_valid = '1' and h_prev_d2 = '0' then
        if din_valid = '1' then
            if line_parity_d2 = '0' then
                -- 从缓存读取前一行数据
                cached_h0 <= line_buffer(rd_addr)(59 downto 30); -- h_avg0历史
                cached_h1 <= line_buffer(rd_addr)(29 downto 0);  -- h_avg1历史
            else
                cached_h0 <= "000000000000000000000000000000";
                cached_h1 <= "000000000000000000000000000000";
            end if;

            if line_parity_d3 = '0' then
                -- 垂直平均计算0（当前h_avg0 + 缓存h_avg0）
                sum_r0_v <= unsigned('0' & cached_h0(29 downto 20)) + unsigned('0' & h_avg_rgb_d1(59 downto 50)) + 1;
                sum_g0_v <= unsigned('0' & cached_h0(19 downto 10)) + unsigned('0' & h_avg_rgb_d1(49 downto 40)) + 1;
                sum_b0_v <= unsigned('0' & cached_h0(9 downto 0))   + unsigned('0' & h_avg_rgb_d1(39 downto 30)) + 1;
                -- 垂直平均计算1（当前h_avg1 + 缓存h_avg1）
                sum_r1_v <= unsigned('0' & cached_h1(29 downto 20)) + unsigned('0' & h_avg_rgb_d1(29 downto 20)) + 1;
                sum_g1_v <= unsigned('0' & cached_h1(19 downto 10)) + unsigned('0' & h_avg_rgb_d1(19 downto 10)) + 1;
                sum_b1_v <= unsigned('0' & cached_h1(9 downto 0))   + unsigned('0' & h_avg_rgb_d1(9 downto 0)) + 1;
                    
           else     
                sum_r0_v <= "00000000000";
                sum_g0_v <= "00000000000";
                sum_b0_v <= "00000000000";
                
                sum_r1_v <= "00000000000";
                sum_g1_v <= "00000000000";
                sum_b1_v <= "00000000000";
            end if;
            
            
            if line_parity_d4 = '0' then
                v_avg0_rgb <=   std_logic_vector(sum_r0_v(10 downto 1)) & 
                                std_logic_vector(sum_g0_v(10 downto 1)) & 
                                std_logic_vector(sum_b0_v(10 downto 1));
                v_avg1_rgb <=   std_logic_vector(sum_r1_v(10 downto 1)) & 
                                std_logic_vector(sum_g1_v(10 downto 1)) & 
                                std_logic_vector(sum_b1_v(10 downto 1));
            else
                v_avg0_rgb <= "000000000000000000000000000000"; 
                v_avg1_rgb <= "000000000000000000000000000000"; 
            end if;


            
        end if;
    end if;
end process;

out_line_fifo : fifo_generator_0
  PORT MAP (
    clk         => clk_150MHz,
    srst        => fifo_rst,
    din         => fifo_din,
    wr_en       => fifo_wr_en,
    rd_en       => fifo_rd_en,
    dout        => fifo_dout,
    full        => fifo_full,
    empty       => fifo_empty,
    wr_rst_busy => open,
    rd_rst_busy => open
  );
  
---- FIFO写入控制
--fifo_write_control: process(clk_150MHz)
--begin
--    if rising_edge(clk_150MHz) then
--        if  din_valid = '1' then
--            if line_parity_d5 = '0' and h_prev_d5 = '0'  then
--                fifo_din <= v_avg0_rgb & v_avg1_rgb;  -- 合并双像素
--                fifo_wr_en <= '1';
--            else    
--                fifo_din <= "100000000000010000001000000000100000000000010000001000000000";  -- 合并双像素
--                fifo_wr_en <= '0';
--            end if;  
--        else
--                fifo_din <= fifo_din;--x"000000000000000";  -- 合并双像素
--                fifo_wr_en <= '0';
--        end if;            
--    end if;
--end process;

    fifo_din  <= v_avg0_rgb & v_avg1_rgb when (line_parity_d5 = '0' and h_prev_d5 = '0') else "100000000000010000001000000000100000000000010000001000000000"; 
    fifo_wr_en <= din_valid when (line_parity_d5 = '0' and h_prev_d5 = '0') else '0';
    
    fifo_rst  <= '1' when (hd_hcounter = 0) else '0';
    
    fifo_rd_en <= din_valid when (vid_std(1) = '0' and  hd_hcounter >= 367 and  hd_hcounter < 2287) 
                              or (vid_std(1) = '1' and  hd_hcounter >= 147 and  hd_hcounter < 2067) else '0';

-- FIFO读取与输出控制
fifo_read_control: process(clk_150MHz)
begin
    if rising_edge(clk_150MHz) then
    
        din_valid_dly(0)    <= din_valid;
        din_valid_dly(5 downto 1) <= din_valid_dly(4 downto 0);

        h_out_dly(0)    <= h_out;
        h_out_dly(2 downto 1)    <= h_out_dly(1 downto 0);
        
        v_out_dly(0)    <= v_out;
        v_out_dly(2 downto 1)    <= v_out_dly(1 downto 0);        

                
        if din_valid = '1'  then    
--            if hd_hcounter = 0 then
--                fifo_rst <= '1';
--            else
--                fifo_rst <= '0';
--            end if;    

--            h_out_dly(0)    <= h_out;
--            h_out_dly(2 downto 1)    <= h_out_dly(1 downto 0);
            
--            v_out_dly(0)    <= v_out;
--            v_out_dly(2 downto 1)    <= v_out_dly(1 downto 0);        

            
            if vid_std(1) = '0' then
                if hd_hcounter >= 367 and  hd_hcounter < 2287 then
--                    fifo_rd_en <= '1';
                    h_out    <=  '0';
                else 
--                    fifo_rd_en <= '0';
                    h_out   <=  '1';
                end if;
    
                if hd_vcounter = 1079 and  hd_hcounter = 2287 then
                    v_out   <=  '1';
                elsif hd_vcounter = 1124 and  hd_hcounter = 2287 then
                    v_out   <=  '0';
                else 
                    v_out   <=  v_out;
                end if;   
            else
                if hd_hcounter >= 147 and  hd_hcounter < 2067 then
--                    fifo_rd_en <= '1';
                    h_out    <=  '0';
                else 
--                    fifo_rd_en <= '0';
                    h_out   <=  '1';
                end if;
    
                if hd_vcounter = 1079 and  hd_hcounter = 2067 then
                    v_out   <=  '1';
                elsif hd_vcounter = 1124 and  hd_hcounter = 2067 then
                    v_out   <=  '0';
                else 
                    v_out   <=  v_out;
                end if;   
            end if;
--        else
--            fifo_rst <= '0';
--            fifo_rd_en <= '0';
--            h_out   <=  h_out;
--            v_out   <=  v_out;            
        end if;
    end if;
end process;

--    dout_rgb <= fifo_dout when ( h_out_dly(1) = '0') else "100000000000010000001000000000";--dout_rgb_reg;
    dout_rgb <= fifo_dout when ( h_out_dly(0) = '0') else "100000000000010000001000000000";--dout_rgb_reg;
    dout_rgb_reg <= "100000000000010000001000000000";

    fvh_out <= '0' & v_out_dly(0) & h_out_dly(0);
    
    dout_valid <= din_valid_dly(1);--din_valid;--din_valid_dly(2);-- din_valid_dly(0);--   

    oHD_STD <= '0'& vid_std(7 downto 0);
end rtl;
