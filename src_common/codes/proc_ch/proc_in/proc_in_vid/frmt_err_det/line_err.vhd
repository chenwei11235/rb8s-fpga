-----------------------------------------------------------------------------------------
-- Description  
-----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  ZK          2018/11/10  Initial Version
-----------------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.smpte_4k_pkg.all;

entity line_err is
port (
    iVID_CLK        : in    std_logic;
    iVID_CLK_EN     : in    std_logic;
    iVID_FVH        : in    std_logic_vector(2 downto 0);
    iVID_STD        : in    std_logic_vector(8 downto 0);
    oERR_FLAG       : out   std_logic   -- active high to indicate error asserted
    );
end line_err;

architecture RTL of line_err is

    signal vid_h_d1         : std_logic;
    signal vid_h_d2         : std_logic;
    signal vid_h_up         : std_logic;
    signal vid_clk_cnt      : std_logic_vector(12 downto 0);
    signal vid_clk_cnt_q    : std_logic_vector(12 downto 0);
    signal line_sample_num  : std_logic_vector(12 downto 0);
    signal vid_std_uhd      : std_logic;
    signal correct_num1     : std_logic_vector(12 downto 0);
    signal correct_num2     : std_logic_vector(12 downto 0);
    signal correct_num3     : std_logic_vector(12 downto 0);
    signal line_err         : std_logic;
    
--    attribute mark_debug    : string;
--    attribute mark_debug of iVID_FVH        : signal is "true";
--    attribute mark_debug of vid_h_up        : signal is "true";
--    attribute mark_debug of vid_clk_cnt     : signal is "true";
--    attribute mark_debug of vid_clk_cnt_q   : signal is "true";
--    attribute mark_debug of line_err        : signal is "true";
    
begin

    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                vid_h_d1    <= iVID_FVH(0);
                vid_h_d2    <= vid_h_d1;
                vid_h_up    <= vid_h_d1 and (not vid_h_d2);
            end if;
        end if;
    end process;

    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                if (vid_h_up='1') then
                    vid_clk_cnt     <= (others=>'0');
                    vid_clk_cnt_q   <= vid_clk_cnt;
                else
                    vid_clk_cnt     <= vid_clk_cnt + '1';
                end if;
            end if;
        end if;
    end process;
    
    line_sample_num <= get_line_smpl_num(iVID_STD);
    vid_std_uhd     <= vidStd_is_rate_12Gb(iVID_STD) or vidStd_is_rate_6Gb(iVID_STD);
    correct_num1    <= line_sample_num - '1';
    correct_num2    <= ('0' & line_sample_num(12 downto 1)) - '1'  when vid_std_uhd='1' else (others=>'1');
    correct_num3    <= ("00" & line_sample_num(12 downto 2)) - '1' when vid_std_uhd='1' else (others=>'1');

    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (vid_clk_cnt_q=correct_num1 or vid_clk_cnt_q=correct_num2 or vid_clk_cnt_q=correct_num3) then
                line_err    <= '0';
            else
                line_err    <= '1';
            end if;
        end if;
    end process;
    oERR_FLAG   <= line_err; 
                        
end RTL;





