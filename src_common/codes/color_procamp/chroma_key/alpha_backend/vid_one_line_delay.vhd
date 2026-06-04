-----------------------------------------------------------------------------------------
-- Description:
--
--      Delay Video based on line and pixel
--      Delay = 1 Line + iPIXEL_DELAY
--      Support to delay maximum (2^gMAX_DELAY) pixels
--
-----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  KZ          2016/09/26  Initial Draft
-- 1.2  WYK         2020/02/25  Add the port oTOTAL_DELAY
-----------------------------------------------------------------------------------------
library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

entity vid_one_line_delay is
generic(
    gLINE_MSR_EN    : boolean:=TRUE;    -- enable line measurement based on iACT flag
    gDATA_WIDTH     : integer:=20;
    gMAX_DELAY      : integer:=12       -- buffer depth, 2^n
    );
port (
    iCLK            : in    std_logic;
    iCLK_EN         : in    std_logic;
    -- Info
    iACT            : in    std_logic;                                  -- active flag, used for line measurement when gLINE_MSR_EN=TRUE
    iLINE_SIZE      : in    std_logic_vector(gMAX_DELAY-1 downto 0);    -- pixel number of 1 line, used for line measurement  when gLINE_MSR_EN=FALSE
    -- Controls
    iPIXEL_DELAY    : in    std_logic_vector(gMAX_DELAY-1 downto 0);    -- pixel number to delay
    -- Inputs/Outputs
    iDATA_IN        : in    std_logic_vector(gDATA_WIDTH-1 downto 0);
    oDATA_OUT       : out   std_logic_vector(gDATA_WIDTH-1 downto 0);
    -- total_delay
    oTOTAL_DELAY    : out   std_logic_vector(gMAX_DELAY-1 downto 0)
);
end vid_one_line_delay;

architecture rtl of vid_one_line_delay is

    signal act_d        : std_logic;
    signal act_up       : std_logic;
    
    signal pixel_cnt    : std_logic_vector(gMAX_DELAY   downto 0);
    signal line_size    : std_logic_vector(gMAX_DELAY-1 downto 0);
    signal line_size_q  : std_logic_vector(gMAX_DELAY-1 downto 0);
    signal total_delay  : std_logic_vector(gMAX_DELAY-1 downto 0);
    
    signal buf_raddr    : std_logic_vector(gMAX_DELAY-1 downto 0);
    signal buf_waddr    : std_logic_vector(gMAX_DELAY-1 downto 0);
    type tDELAY_MEM is array (0 to (2**gMAX_DELAY-1)) of std_logic_vector(gDATA_WIDTH-1 downto 0);
    signal buf_mem      : tDELAY_MEM;
    
    attribute mark_debug     : string;
    attribute mark_debug of act_d         : signal is "true";
    attribute mark_debug of act_up         : signal is "true";
    attribute mark_debug of pixel_cnt         : signal is "true";
    attribute mark_debug of line_size         : signal is "true";
    attribute mark_debug of line_size_q         : signal is "true";
    attribute mark_debug of total_delay         : signal is "true";
    attribute mark_debug of buf_raddr         : signal is "true";
    attribute mark_debug of buf_waddr         : signal is "true";

begin

    ------------------------------------------
    -- Line Measurement
    ------------------------------------------
    -- edge of active flag
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                act_d   <= iACT;
                act_up  <= iACT and (not act_d);
            end if;
        end if;
    end process;

    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (act_up='1') then
                    pixel_cnt   <= conv_std_logic_vector(1,gMAX_DELAY+1);
                    if (pixel_cnt(pixel_cnt'high)='0') then -- within range, to handle iACT is not asserted during VANC
                        line_size   <= pixel_cnt(pixel_cnt'high-1 downto 0);
                    end if;
                elsif (pixel_cnt(pixel_cnt'high)='0') then
                    pixel_cnt   <= pixel_cnt + '1';
                end if;
            end if;
        end if;
    end process;
    
    line_size_q <= line_size when gLINE_MSR_EN=TRUE else iLINE_SIZE;
    
    ------------------------------------------
    -- Delay Control
    ------------------------------------------
    total_delay     <= line_size_q + iPIXEL_DELAY;
    oTOTAL_DELAY    <= total_delay;
    
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                buf_raddr   <= buf_raddr + '1';
                buf_waddr   <= buf_raddr + total_delay;
            end if;
        end if;
    end process;
    
    ------------------------------------------
    -- Buffer
    ------------------------------------------
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                buf_mem(conv_integer(buf_waddr))    <= iDATA_IN;
                oDATA_OUT   <= buf_mem(conv_integer(buf_raddr));
            end if;
        end if;
    end process;
            
end rtl;
