-----------------------------------------------------------------------------------------
-- Description
--
--      Alpha Morphology Processing
--      Outside, to align the processed alpha value, the other data should be delayed by 1 line + 10 pixels
--
--      Currently, only decaying processing is supported
--  
-----------------------------------------------------------------------------------------
-- Rev  Author      Date        Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  KZ          2016/09/22  Initial Draft
-- 1.2  KZ          2017/02/13  Revise matrix_data22_dxx to match the actual timing delay
--                              Change the alpha protect logic (not used now)
-----------------------------------------------------------------------------------------

library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

entity alp_morphology is
generic(
    gLINE_BUF_SIZE  : integer:=11     -- line buffer size of 2^n
    );
port(
    iCLK            : in    std_logic;
    iCLK_EN         : in    std_logic;                      -- 13M for SD
    -- Inputs
    iACT            : in    std_logic;                      -- active flag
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
end alp_morphology;

architecture rtl of alp_morphology is

    -----------------------------------------------------
    -- Pipe Line Delay
    -----------------------------------------------------
    signal alpha_d1             : std_logic_vector(9 downto 0);
    signal alpha_d2             : std_logic_vector(9 downto 0);
    signal alpha_d3             : std_logic_vector(9 downto 0);
    signal act_d1               : std_logic;
    signal act_d2               : std_logic;
    signal act_d3               : std_logic;
    signal act_d4               : std_logic;
    signal act_d5               : std_logic;
    signal act_d6               : std_logic;
    signal act_d7               : std_logic;
    signal act_d8               : std_logic;
    signal act_d9               : std_logic;
    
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
    signal ln_buf3_rdata        : std_logic_vector(9 downto 0);
    signal ln_buf3_mem          : tLINE_BUFFER;
    
    -----------------------------------------------------
    -- Data Table
    -----------------------------------------------------
    type tD10_x4 is array (0 to 3) of std_logic_vector(9 downto 0);
    type tD10_x4_x4 is array (0 to 3) of tD10_x4;
    signal matrix_data          : tD10_x4_x4;
    
    constant cALPHA_MIN         : std_logic_vector(9 downto 0):=(others=>'0');
    constant cALPHA_MAX         : std_logic_vector(9 downto 0):=(others=>'1');
    
    -----------------------------------------------------
    -- Comparator Table
    -----------------------------------------------------
    signal comparator_data      : tD10_x4_x4;
    
    signal comparator_00_01     : std_logic_vector(9 downto 0);
    signal comparator_02_03     : std_logic_vector(9 downto 0);
    signal comparator_10_11     : std_logic_vector(9 downto 0);
    signal comparator_12_13     : std_logic_vector(9 downto 0);
    signal comparator_20_21     : std_logic_vector(9 downto 0);
    signal comparator_22_23     : std_logic_vector(9 downto 0);
    signal comparator_30_31     : std_logic_vector(9 downto 0);
    signal comparator_32_33     : std_logic_vector(9 downto 0);
    
    signal comparator_row0      : std_logic_vector(9 downto 0);
    signal comparator_row1      : std_logic_vector(9 downto 0);
    signal comparator_row2      : std_logic_vector(9 downto 0);
    signal comparator_row3      : std_logic_vector(9 downto 0);
    
    signal comparator_row_01    : std_logic_vector(9 downto 0);
    signal comparator_row_23    : std_logic_vector(9 downto 0);
    
    signal comparator_result    : std_logic_vector(9 downto 0);
    
    -----------------------------------------------------
    -- Output
    -----------------------------------------------------
    signal matrix_data22_d4     : std_logic_vector(9 downto 0);
    signal matrix_data22_d5     : std_logic_vector(9 downto 0);
    signal matrix_data22_d6     : std_logic_vector(9 downto 0);
    signal matrix_data22_d7     : std_logic_vector(9 downto 0);
    signal matrix_data22_d8     : std_logic_vector(9 downto 0);
    signal alpha_pure           : std_logic;
    signal alpha_out            : std_logic_vector(10 downto 0);
    
    -----------------------------------------------------
    -- Debug
    -----------------------------------------------------
    attribute keep      : string;
    attribute keep of matrix_data       : signal is "true";
    attribute keep of comparator_result : signal is "true";
    attribute keep of matrix_data22_d8  : signal is "true";
    attribute keep of act_d2            : signal is "true";
    attribute keep of act_d9            : signal is "true";
    
begin

    -----------------------------------------------------
    -- Pipe Line Delay
    -----------------------------------------------------
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                alpha_d1    <= iALPHA;
                alpha_d2    <= alpha_d1;
                alpha_d3    <= alpha_d2;
                act_d1      <= iACT;
                act_d2      <= act_d1;
                act_d3      <= act_d2;
                act_d4      <= act_d3;
                act_d5      <= act_d4;
                act_d6      <= act_d5;
                act_d7      <= act_d6;
                act_d8      <= act_d7;
                act_d9      <= act_d8;
            end if;
        end if;
    end process;
    
    -----------------------------------------------------
    -- Line Buffers
    -----------------------------------------------------
    -- three line buffers
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                -- Read Side
                if (iACT='0') then
                    ln_buf_raddr    <= (others=>'0');
                else
                    ln_buf_raddr    <= ln_buf_raddr + '1';
                    ln_buf1_rdata   <= ln_buf1_mem(conv_integer(ln_buf_raddr));
                    ln_buf2_rdata   <= ln_buf2_mem(conv_integer(ln_buf_raddr));
                    ln_buf3_rdata   <= ln_buf3_mem(conv_integer(ln_buf_raddr));
                end if;
                -- Write Side
                if (act_d1='0') then
                    ln_buf_waddr    <= (others=>'0');
                else
                    ln_buf_waddr    <= ln_buf_waddr + '1';
                    ln_buf1_mem(conv_integer(ln_buf_waddr)) <= alpha_d1;
                    ln_buf2_mem(conv_integer(ln_buf_waddr)) <= ln_buf1_rdata;
                    ln_buf3_mem(conv_integer(ln_buf_waddr)) <= ln_buf2_rdata;
                end if;
            end if;
        end if;
    end process;
    
    -----------------------------------------------------
    -- Data Table
    -----------------------------------------------------
    ------------------------
    -- D00, D01, D02, D03
    -- D10, D11, D12, D13
    -- D20, D21, D22, D23
    -- D30, D31, D32, D33
    ------------------------
--    process(iCLK)
--    begin
--        if (iCLK'event and iCLK='1') then
--            if (iCLK_EN='1') then
--                if (act_d1='1') then
--                    matrix_data(0)(0)   <= ln_buf3_rdata;
--                    matrix_data(1)(0)   <= ln_buf2_rdata;
--                    matrix_data(2)(0)   <= ln_buf1_rdata;
--                    matrix_data(3)(0)   <= alpha_d1;
--                else
--                    matrix_data(0)(0)   <= cALPHA_MIN;
--                    matrix_data(1)(0)   <= cALPHA_MIN;
--                    matrix_data(2)(0)   <= cALPHA_MIN;
--                    matrix_data(3)(0)   <= cALPHA_MIN;
--                end if;
--                matrix_data(0)(1)   <= matrix_data(0)(0);
--                matrix_data(0)(2)   <= matrix_data(0)(1);
--                matrix_data(0)(3)   <= matrix_data(0)(2);
--                matrix_data(1)(1)   <= matrix_data(1)(0);
--                matrix_data(1)(2)   <= matrix_data(1)(1);
--                matrix_data(1)(3)   <= matrix_data(1)(2);
--                matrix_data(2)(1)   <= matrix_data(2)(0);
--                matrix_data(2)(2)   <= matrix_data(2)(1);
--                matrix_data(2)(3)   <= matrix_data(2)(2);
--                matrix_data(3)(1)   <= matrix_data(3)(0);
--                matrix_data(3)(2)   <= matrix_data(3)(1);
--                matrix_data(3)(3)   <= matrix_data(3)(2);
--            end if;
--        end if;
--    end process;
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (act_d1='1') then
                    matrix_data(0)(3)   <= ln_buf3_rdata;
                    matrix_data(1)(3)   <= ln_buf2_rdata;
                    matrix_data(2)(3)   <= ln_buf1_rdata;
                    matrix_data(3)(3)   <= alpha_d1;
                else
                    matrix_data(0)(3)   <= cALPHA_MIN;
                    matrix_data(1)(3)   <= cALPHA_MIN;
                    matrix_data(2)(3)   <= cALPHA_MIN;
                    matrix_data(3)(3)   <= cALPHA_MIN;
                end if;
                matrix_data(0)(2)   <= matrix_data(0)(3);
                matrix_data(0)(1)   <= matrix_data(0)(2);
                matrix_data(0)(0)   <= matrix_data(0)(1);
                matrix_data(1)(2)   <= matrix_data(1)(3);
                matrix_data(1)(1)   <= matrix_data(1)(2);
                matrix_data(1)(0)   <= matrix_data(1)(1);
                matrix_data(2)(2)   <= matrix_data(2)(3);
                matrix_data(2)(1)   <= matrix_data(2)(2);
                matrix_data(2)(0)   <= matrix_data(2)(1);
                matrix_data(3)(2)   <= matrix_data(3)(3);
                matrix_data(3)(1)   <= matrix_data(3)(2);
                matrix_data(3)(0)   <= matrix_data(3)(1);
            end if;
        end if;
    end process;
    
    -----------------------------------------------------
    -- Comparator Table
    -----------------------------------------------------
    -- fill values based on the morphology
    -- for decaying processing, all unused pixels should be filled with maximum values
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (iALP_MRPH_MODEL="00") then
                    comparator_data(0)(0)   <= cALPHA_MAX;
                    comparator_data(0)(1)   <= cALPHA_MAX;
                    comparator_data(0)(2)   <= cALPHA_MAX;
                    comparator_data(0)(3)   <= cALPHA_MAX;
                    comparator_data(1)(0)   <= cALPHA_MAX;
                    comparator_data(1)(1)   <= cALPHA_MAX;
                    comparator_data(1)(2)   <= matrix_data(1)(2);
                    comparator_data(1)(3)   <= cALPHA_MAX;
                    comparator_data(2)(0)   <= cALPHA_MAX;
                    comparator_data(2)(1)   <= matrix_data(2)(1);
                    comparator_data(2)(2)   <= matrix_data(2)(2);
                    comparator_data(2)(3)   <= cALPHA_MAX;
                    comparator_data(3)(0)   <= cALPHA_MAX;
                    comparator_data(3)(1)   <= cALPHA_MAX;
                    comparator_data(3)(2)   <= cALPHA_MAX;
                    comparator_data(3)(3)   <= cALPHA_MAX;
                elsif (iALP_MRPH_MODEL="01") then
                    comparator_data(0)(0)   <= cALPHA_MAX;
                    comparator_data(0)(1)   <= cALPHA_MAX;
                    comparator_data(0)(2)   <= cALPHA_MAX;
                    comparator_data(0)(3)   <= cALPHA_MAX;
                    comparator_data(1)(0)   <= cALPHA_MAX;
                    comparator_data(1)(1)   <= cALPHA_MAX;
                    comparator_data(1)(2)   <= matrix_data(1)(2);
                    comparator_data(1)(3)   <= cALPHA_MAX;
                    comparator_data(2)(0)   <= cALPHA_MAX;
                    comparator_data(2)(1)   <= matrix_data(2)(1);
                    comparator_data(2)(2)   <= matrix_data(2)(2);
                    comparator_data(2)(3)   <= matrix_data(2)(3);
                    comparator_data(3)(0)   <= cALPHA_MAX;
                    comparator_data(3)(1)   <= cALPHA_MAX;
                    comparator_data(3)(2)   <= matrix_data(3)(2);
                    comparator_data(3)(3)   <= cALPHA_MAX;
                elsif (iALP_MRPH_MODEL="10") then
                    comparator_data(0)(0)   <= cALPHA_MAX;
                    comparator_data(0)(1)   <= cALPHA_MAX;
                    comparator_data(0)(2)   <= matrix_data(0)(2);
                    comparator_data(0)(3)   <= cALPHA_MAX;
                    comparator_data(1)(0)   <= cALPHA_MAX;
                    comparator_data(1)(1)   <= matrix_data(1)(1);
                    comparator_data(1)(2)   <= matrix_data(1)(2);
                    comparator_data(1)(3)   <= matrix_data(1)(3);
                    comparator_data(2)(0)   <= matrix_data(2)(0);
                    comparator_data(2)(1)   <= matrix_data(2)(1);
                    comparator_data(2)(2)   <= matrix_data(2)(2);
                    comparator_data(2)(3)   <= matrix_data(2)(3);
                    comparator_data(3)(0)   <= cALPHA_MAX;
                    comparator_data(3)(1)   <= matrix_data(3)(1);
                    comparator_data(3)(2)   <= matrix_data(3)(2);
                    comparator_data(3)(3)   <= matrix_data(3)(3);
                else    -- test mode, all pixels are included
                    comparator_data(0)(0)   <= matrix_data(0)(0);
                    comparator_data(0)(1)   <= matrix_data(0)(1);
                    comparator_data(0)(2)   <= matrix_data(0)(2);
                    comparator_data(0)(3)   <= matrix_data(0)(3);
                    comparator_data(1)(0)   <= matrix_data(1)(0);
                    comparator_data(1)(1)   <= matrix_data(1)(1);
                    comparator_data(1)(2)   <= matrix_data(1)(2);
                    comparator_data(1)(3)   <= matrix_data(1)(3);
                    comparator_data(2)(0)   <= matrix_data(2)(0);
                    comparator_data(2)(1)   <= matrix_data(2)(1);
                    comparator_data(2)(2)   <= matrix_data(2)(2);
                    comparator_data(2)(3)   <= matrix_data(2)(3);
                    comparator_data(3)(0)   <= matrix_data(3)(0);
                    comparator_data(3)(1)   <= matrix_data(3)(1);
                    comparator_data(3)(2)   <= matrix_data(3)(2);
                    comparator_data(3)(3)   <= matrix_data(3)(3);
                end if;
            end if;
        end if;
    end process;
    
    -- Comparators
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                -- Step 1: 8 comparators
                if (comparator_data(0)(0)<=comparator_data(0)(1)) then
                    comparator_00_01    <= comparator_data(0)(0);
                else
                    comparator_00_01    <= comparator_data(0)(1);
                end if;
                if (comparator_data(0)(2)<=comparator_data(0)(3)) then
                    comparator_02_03    <= comparator_data(0)(2);
                else
                    comparator_02_03    <= comparator_data(0)(3);
                end if;
                if (comparator_data(1)(0)<=comparator_data(1)(1)) then
                    comparator_10_11    <= comparator_data(1)(0);
                else
                    comparator_10_11    <= comparator_data(1)(1);
                end if;
                if (comparator_data(1)(2)<=comparator_data(1)(3)) then
                    comparator_12_13    <= comparator_data(1)(2);
                else
                    comparator_12_13    <= comparator_data(1)(3);
                end if;
                if (comparator_data(2)(0)<=comparator_data(2)(1)) then
                    comparator_20_21    <= comparator_data(2)(0);
                else
                    comparator_20_21    <= comparator_data(2)(1);
                end if;
                if (comparator_data(2)(2)<=comparator_data(2)(3)) then
                    comparator_22_23    <= comparator_data(2)(2);
                else
                    comparator_22_23    <= comparator_data(2)(3);
                end if;
                if (comparator_data(3)(0)<=comparator_data(3)(1)) then
                    comparator_30_31    <= comparator_data(3)(0);
                else
                    comparator_30_31    <= comparator_data(3)(1);
                end if;
                if (comparator_data(3)(2)<=comparator_data(3)(3)) then
                    comparator_32_33    <= comparator_data(3)(2);
                else
                    comparator_32_33    <= comparator_data(3)(3);
                end if;
                -- Step 2: 4 comparators
                if (comparator_00_01<=comparator_02_03) then
                    comparator_row0     <= comparator_00_01;
                else
                    comparator_row0     <= comparator_02_03;
                end if;
                if (comparator_10_11<=comparator_12_13) then
                    comparator_row1     <= comparator_10_11;
                else
                    comparator_row1     <= comparator_12_13;
                end if;
                if (comparator_20_21<=comparator_22_23) then
                    comparator_row2     <= comparator_20_21;
                else
                    comparator_row2     <= comparator_22_23;
                end if;
                if (comparator_30_31<=comparator_32_33) then
                    comparator_row3     <= comparator_30_31;
                else
                    comparator_row3     <= comparator_32_33;
                end if;
                -- Step 3: 2 comparators
                if (comparator_row0<=comparator_row1) then
                    comparator_row_01   <= comparator_row0;
                else
                    comparator_row_01   <= comparator_row1;
                end if;
                if (comparator_row2<=comparator_row3) then
                    comparator_row_23   <= comparator_row2;
                else
                    comparator_row_23   <= comparator_row3;
                end if;
                -- Step 4: 1 comparator
                if (comparator_row_01<=comparator_row_23) then
                    comparator_result   <= comparator_row_01;
                else
                    comparator_result   <= comparator_row_23;
                end if;
            end if;
        end if;
    end process;
    
    -----------------------------------------------------
    -- Pipe Line Delay
    -----------------------------------------------------
    -- Matrix Data(2)(2) is the center data
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                matrix_data22_d4    <= matrix_data(2)(2);   -- matrix_data(2)(2) should be aligned with alpha_d3 (with extra 1 line)
                matrix_data22_d5    <= matrix_data22_d4;
                matrix_data22_d6    <= matrix_data22_d5;
                matrix_data22_d7    <= matrix_data22_d6;
                matrix_data22_d8    <= matrix_data22_d7;
            end if;
        end if;
    end process;

    -----------------------------------------------------
    -- Pure Alpha
    -----------------------------------------------------
    -- pure alpha threshold: >= 1008/1023 (98.53%)
    --                       <= 15/1023   (1.46%)
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (matrix_data22_d7(9 downto 4)="111111" or 
                    matrix_data22_d7(9 downto 4)="000000") then
                    alpha_pure  <= '1';
                else
                    alpha_pure  <= '0';
                end if;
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
                if (iALP_MRPH_EN='1') then
--                    if (iALP_PURE_PRTCT='1' and alpha_pure='1') then    -- pure alpha, protected
--                        alpha_out   <= '0' & matrix_data22_d7;
                    if (iALP_PURE_PRTCT='0') then
                        alpha_out   <= '0' & comparator_result;
                    else
                        alpha_out   <= ("00" & comparator_result(9 downto 1)) + 
                                       ("0000000000" & comparator_result(0)) + 
                                       ("00" & matrix_data22_d8(9 downto 1)) +
                                       ("0000000000" & matrix_data22_d8(0));
                    end if;
                else
                    alpha_out   <= '0' & matrix_data22_d8;
                end if;
            end if;
        end if;
    end process;
    
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (alpha_out(10)='1') then -- overflow
                    oALPHA  <= (others=>'1');
                else
                    oALPHA  <= alpha_out(9 downto 0);
                end if;
                oACT    <= act_d9;
            end if;
        end if;
    end process;
    
--    -----------------------------------------------------
--    -- Output
--    -----------------------------------------------------           
--    process(iCLK)
--    begin
--        if (iCLK'event and iCLK='1') then
--            if (iCLK_EN='1') then
--                if (iALP_MRPH_EN='1') then
--                    if (iALP_PURE_PRTCT='1' and alpha_pure='1') then    -- pure alpha, protected
--                        oALPHA  <= matrix_data22_d8;
--                    else
--                        oALPHA  <= comparator_result;
--                    end if;
--                else
--                    oALPHA  <= matrix_data22_d8;
--                end if;
--                oACT    <= act_d8;
--            end if;
--        end if;
--    end process;
    
end rtl;

