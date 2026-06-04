-----------------------------------------------------------------------------------------
-- Description
--
--      Alpha Bluring for elimating the block edge
--      Outside, to align the processed alpha value, the other data should be delayed by 1 line + 7 pixels
--
--          pixel                               weights
--      d00 d01 d02         1/4*d00+3/4*d11   1/2*d01+1/2*d11   1/4*d02+3/4*d11
--      d10 d11 d12     =>  1/2*d10+1/2*d11     (center)        1/2*d12+1/2*d11
--      d20 d21 d22         1/4*d20+3/4*d11   1/2*d21+1/2*d11   1/4*d22+3/4*d11
--
--      center pixel(d11') = 1/32*(d00+d02+d20+d22) + 1/16*(d01+d10+d12+d21) + 5/8*d11
--
-----------------------------------------------------------------------------------------
-- Rev  Author      Date        Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  KZ          2017/02/10  Initial Draft
-----------------------------------------------------------------------------------------

library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

entity alpha_blur is
generic(
    gLINE_BUF_SIZE  : integer:=11     -- line buffer size of 2^n
    );
port(
    iCLK            : in    std_logic;
    iCLK_EN         : in    std_logic;                      -- 13M for SD
    -- Inputs
    iACT            : in    std_logic;                      -- active flag
    iACT_EXT        : in    std_logic;                      -- active extended flag (asserted every line for horizontal active)
    iALPHA          : in    std_logic_vector(9 downto 0);
    -- Outputs
    oALPHA          : out   std_logic_vector(9 downto 0);   -- (it has additional 1 line delay)
    -- Controls
    iBLUR_EN        : in    std_logic;
    iBLUR_MODE      : in    std_logic_vector(1 downto 0)
);
end alpha_blur;

architecture rtl of alpha_blur is

    constant cALPHA_MIN         : std_logic_vector(9 downto 0):=(others=>'0');
    constant cALPHA_MAX         : std_logic_vector(9 downto 0):=(others=>'1');
    
    -----------------------------------------------------
    -- Alpha Clean
    -----------------------------------------------------
    signal alpha_d1             : std_logic_vector(9 downto 0);
    signal act_ext_d1           : std_logic;
    
    -----------------------------------------------------
    -- Line Buffers
    -----------------------------------------------------
    type tLINE_BUFFER is array (0 to (2**gLINE_BUF_SIZE-1)) of std_logic_vector(9 downto 0);
    signal ln_buf_waddr         : std_logic_vector(gLINE_BUF_SIZE-1 downto 0);
    signal ln_buf_raddr         : std_logic_vector(gLINE_BUF_SIZE-1 downto 0);
    signal ln_buf1_rdata        : std_logic_vector(9 downto 0);
    signal ln_buf1_mem          : tLINE_BUFFER;
    signal ln_buf2_rdata        : std_logic_vector(9 downto 0);
    signal ln_buf2_mem          : tLINE_BUFFER;
    
    -----------------------------------------------------
    -- Data Table
    -----------------------------------------------------
    type tD10_x3 is array (0 to 2) of std_logic_vector(9 downto 0);
    type tD10_x3_x3 is array (0 to 2) of tD10_x3;
    signal matrix_data          : tD10_x3_x3;

    -----------------------------------------------------
    -- Averaging
    -----------------------------------------------------
    signal avg_data_quad        : std_logic_vector(11 downto 0);
    signal avg_data_half        : std_logic_vector(12 downto 0);
    signal avg_data_cntr        : std_logic_vector(14 downto 0);
    signal avg_data_all         : std_logic_vector(14 downto 0);
    signal avg_data_out         : std_logic_vector(9 downto 0);
       
    -----------------------------------------------------
    -- Pipe Line Delay
    -----------------------------------------------------
    signal matrix_data11_d4     : std_logic_vector(9 downto 0);
    signal matrix_data11_d5     : std_logic_vector(9 downto 0);
    signal matrix_data11_d6     : std_logic_vector(9 downto 0);
    
    -----------------------------------------------------
    -- Output
    -----------------------------------------------------           
    signal alpha_out            : std_logic_vector(9 downto 0);
    
    -----------------------------------------------------
    -- Debug
    -----------------------------------------------------
    attribute keep      : string;
    
begin

    -----------------------------------------------------
    -- Alpha Clean
    -----------------------------------------------------
    -- Clean the alpha outside the active area
    -- Ideally, we should copy the pixels on the boundary, but
    -- for simplying the design, we just clean them.
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (iACT='1') then
                    alpha_d1    <= iALPHA;
                else
                    alpha_d1    <= cALPHA_MIN;
                end if;
                act_ext_d1  <= iACT_EXT;
            end if;
        end if;
    end process;
    
    -----------------------------------------------------
    -- Line Buffers
    -----------------------------------------------------
    -- two line buffers
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                -- Read Side
                if (iACT_EXT='0') then
                    ln_buf_raddr    <= (others=>'0');
                else
                    ln_buf_raddr    <= ln_buf_raddr + '1';
                    ln_buf1_rdata   <= ln_buf1_mem(conv_integer(ln_buf_raddr));
                    ln_buf2_rdata   <= ln_buf2_mem(conv_integer(ln_buf_raddr));
                end if;
                -- Write Side
                if (act_ext_d1='0') then
                    ln_buf_waddr    <= (others=>'0');
                else
                    ln_buf_waddr    <= ln_buf_waddr + '1';
                    ln_buf1_mem(conv_integer(ln_buf_waddr)) <= alpha_d1;
                    ln_buf2_mem(conv_integer(ln_buf_waddr)) <= ln_buf1_rdata;
                end if;
            end if;
        end if;
    end process;
    
    -----------------------------------------------------
    -- Data Table
    -----------------------------------------------------
    ------------------------
    -- D00, D01, D02
    -- D10, D11, D12
    -- D20, D21, D22
    ------------------------
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (act_ext_d1='1') then
                    matrix_data(0)(2)   <= ln_buf2_rdata;
                    matrix_data(1)(2)   <= ln_buf1_rdata;
                    matrix_data(2)(2)   <= alpha_d1;
                else
                    matrix_data(0)(2)   <= cALPHA_MIN;
                    matrix_data(1)(2)   <= cALPHA_MIN;
                    matrix_data(2)(2)   <= cALPHA_MIN;
                end if;
                matrix_data(0)(1)   <= matrix_data(0)(2);
                matrix_data(0)(0)   <= matrix_data(0)(1);
                matrix_data(1)(1)   <= matrix_data(1)(2);   -- delay = d3
                matrix_data(1)(0)   <= matrix_data(1)(1);
                matrix_data(2)(1)   <= matrix_data(2)(2);
                matrix_data(2)(0)   <= matrix_data(2)(1);
            end if;
        end if;
    end process;
    
    -----------------------------------------------------
    -- Averaging
    -----------------------------------------------------
    -- Mode 00
    -- center pixel(d11') = 1/4*(d01+d21+d10+d12)
    -- Mode 01
    -- center pixel(d11') = 1/32*(d00+d02+d20+d22) + 1/16*(d01+d10+d12+d21) + 5/8*d11
    --                    = 1/32*{(d00+d02+d20+d22) + 2*(d01+d10+d12+d21) + 4*d11+16*d11}
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (iBLUR_MODE="00") then
                    avg_data_quad   <= ("00" & matrix_data(0)(1)) + ("00" & matrix_data(2)(1)) +   
                                       ("00" & matrix_data(1)(0)) + ("00" & matrix_data(1)(2));                 -- 12 bits
                else
                    avg_data_quad   <= ("00" & matrix_data(0)(0)) + ("00" & matrix_data(0)(2)) +   
                                       ("00" & matrix_data(2)(0)) + ("00" & matrix_data(2)(2));                 -- 12 bits
                    avg_data_half   <= ("00" & matrix_data(0)(1) & '0') + ("00" & matrix_data(1)(0) & '0') +   
                                       ("00" & matrix_data(1)(2) & '0') + ("00" & matrix_data(2)(1) & '0');     -- 13 bits
                    avg_data_cntr   <= ("000" & matrix_data(1)(1) & "00") + ('0' & matrix_data(1)(1) & "0000"); -- 15 bits
                end if;
            end if;
        end if;
    end process;
    
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (iBLUR_MODE="00") then
                    avg_data_all    <= avg_data_quad & "000";   -- 15 bits
                else
                    avg_data_all    <= ("000" & avg_data_quad) + ("00" & avg_data_half) + avg_data_cntr;      -- 15 bits
                end if;
            end if;
        end if;
    end process;
    
    -- the maximum value of avg_data_all is 0x7FE0, therefore it could never be overflow by rounding calcualation
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                avg_data_out    <= avg_data_all(14 downto 5) + avg_data_all(4);
            end if;
        end if;
    end process;
    
    -----------------------------------------------------
    -- Pipe Line Delay
    -----------------------------------------------------
    -- Matrix Data(1)(1) is the center data
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                matrix_data11_d4    <= matrix_data(1)(1);
                matrix_data11_d5    <= matrix_data11_d4;
                matrix_data11_d6    <= matrix_data11_d5;
            end if;
        end if;
    end process;
    
    -----------------------------------------------------
    -- Output
    -----------------------------------------------------           
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (iBLUR_EN='1') then
                    alpha_out   <= avg_data_out;
                else
                    alpha_out   <= matrix_data11_d6;
                end if;
            end if;
        end if;
    end process;
    oALPHA  <= alpha_out;
    
end rtl;

