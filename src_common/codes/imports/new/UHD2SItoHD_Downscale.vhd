library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity UHD2HD_2SI is
generic(
    CHROMA_OFFSET_EN : boolean := true  -- 使能ITU色度偏置处理
);
port(
    -- 统一150MHz时钟域
    clk_150m    : in  std_logic;  
    reset_n     : in  std_logic;
    
    -- 四链路输入接口（带有效指示）
    data_linkA  : in  std_logic_vector(19 downto 0); 
    data_linkB  : in  std_logic_vector(19 downto 0);
    data_linkC  : in  std_logic_vector(19 downto 0);
    data_linkD  : in  std_logic_vector(19 downto 0);
    valid_in    : in  std_logic_vector(3 downto 0);  -- bit0:linkA, ..., bit3:linkD
    
    -- HD输出接口
    hd_data     : out std_logic_vector(19 downto 0);
    valid_out   : out std_logic;
    hsync       : out std_logic;
    vsync       : out std_logic
);
end entity;

architecture RTL of UHD2HD_2SI is
    -- 常量定义
    constant CHROMA_OFFSET   : unsigned(9 downto 0) := to_unsigned(512, 10);
    constant UHD_WIDTH       : natural := 3840;
    constant UHD_HEIGHT      : natural := 2160;
    
    -- 预处理信号（符号扩展+去偏置）
    type chroma_signed is array(0 to 3) of signed(10 downto 0);
    signal linkU_pre, linkV_pre : chroma_signed;  -- 链路A/B/C/D预处理后的色度
    
    -- 流水线寄存器
    type pipe_stage is record
        y_data   : std_logic_vector(9 downto 0);
        uv_data  : std_logic_vector(9 downto 0);
        valid    : std_logic;
        hpos     : integer range 0 to UHD_WIDTH/2-1;
        vpos     : integer range 0 to UHD_HEIGHT/2-1;
    end record;
    signal pipe_reg : pipe_stage;
    
    -- 色度累加器（两级流水）
    signal sum_stage1_U, sum_stage1_V : signed(12 downto 0);  -- 链路A+B
    signal sum_stage2_U, sum_stage2_V : signed(12 downto 0);  -- 链路A+B+C+D
    
    -- 时序计数器
    signal h_count : integer range 0 to UHD_WIDTH-1 := 0;
    signal v_count : integer range 0 to UHD_HEIGHT-1 := 0;
    signal sync_valid : std_logic;
    
begin
------------------------------------------------------------------
-- 预处理：色度分量符号扩展与偏置处理
------------------------------------------------------------------
process(clk_150m)
begin
    if rising_edge(clk_150m) then
        -- 链路A预处理
        if CHROMA_OFFSET_EN then
            linkU_pre(0) <= signed('0' & data_linkA(19 downto 10)) - signed(CHROMA_OFFSET);
            linkV_pre(0) <= signed('0' & data_linkA(19 downto 10)) - signed(CHROMA_OFFSET);
        else
            linkU_pre(0) <= signed('0' & data_linkA(19 downto 10));
            linkV_pre(0) <= signed('0' & data_linkA(19 downto 10));
        end if;
        
        -- 链路B预处理（同理）
        if CHROMA_OFFSET_EN then
            linkU_pre(1) <= signed('0' & data_linkB(19 downto 10)) - signed(CHROMA_OFFSET);
            linkV_pre(1) <= signed('0' & data_linkB(19 downto 10)) - signed(CHROMA_OFFSET);
        else
            linkU_pre(1) <= signed('0' & data_linkB(19 downto 10));
            linkV_pre(1) <= signed('0' & data_linkB(19 downto 10));
        end if;
        
        -- 链路C预处理
        if CHROMA_OFFSET_EN then
            linkU_pre(2) <= signed('0' & data_linkC(19 downto 10)) - signed(CHROMA_OFFSET);
            linkV_pre(2) <= signed('0' & data_linkC(19 downto 10)) - signed(CHROMA_OFFSET);
        else
            linkU_pre(2) <= signed('0' & data_linkC(19 downto 10));
            linkV_pre(2) <= signed('0' & data_linkC(19 downto 10));
        end if;
        
        -- 链路D预处理
        if CHROMA_OFFSET_EN then
            linkU_pre(3) <= signed('0' & data_linkD(19 downto 10)) - signed(CHROMA_OFFSET);
            linkV_pre(3) <= signed('0' & data_linkD(19 downto 10)) - signed(CHROMA_OFFSET);
        else
            linkU_pre(3) <= signed('0' & data_linkD(19 downto 10));
            linkV_pre(3) <= signed('0' & data_linkD(19 downto 10));
        end if;
    end if;
end process;

------------------------------------------------------------------
-- 色度分量流水线累加器
------------------------------------------------------------------
process(clk_150m)
begin
    if rising_edge(clk_150m) then
        -- Stage1: 链路A+B求和
        sum_stage1_U <= resize(linkU_pre(0),13) + resize(linkU_pre(1),13);
        sum_stage1_V <= resize(linkV_pre(0),13) + resize(linkV_pre(1),13);
        
        -- Stage2: 链路C+D累加（与Stage1结果相加）
        sum_stage2_U <= sum_stage1_U + resize(linkU_pre(2),13) + resize(linkU_pre(3),13);
        sum_stage2_V <= sum_stage1_V + resize(linkV_pre(2),13) + resize(linkV_pre(3),13);
    end if;
end process;

------------------------------------------------------------------
-- 亮度处理与流水线控制
------------------------------------------------------------------
process(clk_150m)
    variable Y_sum : unsigned(11 downto 0);
begin
    if rising_edge(clk_150m) then
        -- 同步有效性检查
        sync_valid <= '0';
        if valid_in = "1111" then
            sync_valid <= '1';
        end if;
        
        -- 亮度求和（Y分量）
        Y_sum := resize(unsigned(data_linkA(9 downto 0)),12) + 
                resize(unsigned(data_linkB(9 downto 0)),12) + 
                resize(unsigned(data_linkC(9 downto 0)),12) + 
                resize(unsigned(data_linkD(9 downto 0)),12);
        pipe_reg.y_data <= std_logic_vector(Y_sum(11 downto 2));  -- /4
        
        -- 色度处理（U/V分量选择与偏置恢复）
        if h_count mod 2 = 0 then  -- U分量
            if CHROMA_OFFSET_EN then
                pipe_reg.uv_data <= std_logic_vector(
                    unsigned(sum_stage2_U(11 downto 2)) + CHROMA_OFFSET
                );
            else
                pipe_reg.uv_data <= std_logic_vector(
                    unsigned(sum_stage2_U(11 downto 2))
                );
            end if;
        else                       -- V分量
            if CHROMA_OFFSET_EN then
                pipe_reg.uv_data <= std_logic_vector(
                    unsigned(sum_stage2_V(11 downto 2)) + CHROMA_OFFSET
                );
            else
                pipe_reg.uv_data <= std_logic_vector(
                    unsigned(sum_stage2_V(11 downto 2))
                );
            end if;
        end if;

        
        -- 有效信号与位置计数器
        pipe_reg.valid <= sync_valid;
        if sync_valid = '1' then
            pipe_reg.hpos <= h_count / 2;
            pipe_reg.vpos <= v_count / 2;
        end if;
    end if;
end process;

------------------------------------------------------------------
-- 时序计数器更新（严格VHDL-2002语法）
------------------------------------------------------------------
process(clk_150m, reset_n)
begin
    if reset_n = '0' then
        h_count <= 0;
        v_count <= 0;
    elsif rising_edge(clk_150m) then
        if sync_valid = '1' then
            -- 水平计数器更新
            if h_count = UHD_WIDTH-1 then
                h_count <= 0;
                -- 垂直计数器更新
                if v_count = UHD_HEIGHT-1 then
                    v_count <= 0;
                else
                    v_count <= v_count + 1;
                end if;
            else
                h_count <= h_count + 1;
            end if;
        end if;
    end if;
end process;

------------------------------------------------------------------
-- 输出接口与同步信号生成
------------------------------------------------------------------
process(clk_150m)
begin
    if rising_edge(clk_150m) then
        -- 数据输出
        valid_out <= pipe_reg.valid;
        hd_data   <= pipe_reg.uv_data & pipe_reg.y_data;
        
        -- 同步信号生成
        if reset_n = '0' then
            hsync <= '0';
            vsync <= '0';
        else
            -- 水平同步
            if pipe_reg.valid = '1' and pipe_reg.hpos = 1919 then
                hsync <= '1';
            else
                hsync <= '0';
            end if;
            
            -- 垂直同步
            if pipe_reg.valid = '1' and pipe_reg.vpos = 1079 then
                vsync <= '1';
            else
                vsync <= '0';
            end if;
        end if;
    end if;
end process;

end architecture;
