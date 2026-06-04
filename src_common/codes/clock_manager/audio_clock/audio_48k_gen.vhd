
--*****************************************************************************************
-- Description:
-- 
-- >> Generate 48K L/R clock and enable pulse for audio processing
-- >> The frequency of iVID_CLK+iVID_CLK_EN should be 148M/74M/27M
--
--*****************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2016/11/01  ZK          Initial version                      
--*****************************************************************************************

library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.std_logic_arith.all;
use IEEE.std_logic_unsigned.all;

entity audio_48k_gen is 
port (
    iVID_CLK    : in    std_logic; 
    iVID_CLK_EN : in    std_logic;    
    iVID_STD    : in    std_logic_vector(7 downto 0);
    oCLK_48K    : out   std_logic;
    oCLK_48K_EN : out   std_logic       -- one iVID_CLK high
);
end audio_48k_gen;

architecture rtl of audio_48k_gen is

    component dto_mbp_clken
    generic (
        B        : integer := 11
    );
    port (
        M               : in    std_logic_vector(B downto 0);
        P               : in    std_logic_vector(B downto 0);
        
        RESET           : in    std_logic;
        
        CLK_REF         : in    std_logic;
        CLK_REF_EN      : in    std_logic;
        CLK_OUT         : out   std_logic;
        CLK_OUT_EN      : out   std_logic        -- Enable to use CLK_REF as Master clock
    );
    end component;

    signal vid_std_3g       : std_logic;
    signal vid_std_fps25    : std_logic;
    signal vid_std_sd       : std_logic;
    signal vid_clk_div      : std_logic;
    signal vid_clk_en       : std_logic;
    
    signal clk48k_sd_cnt    : std_logic_vector(10 downto 0);
    signal clk48k_sd        : std_logic;
    signal clk48k_en_sd     : std_logic;
    signal clk48k_fps25     : std_logic;
    signal clk48k_en_fps25  : std_logic;
    signal clk48k_fps29     : std_logic;
    signal clk48k_en_fps29  : std_logic;
        
begin

    vid_std_3g      <= iVID_STD(6);
    vid_std_fps25   <= iVID_STD(0);    
    vid_std_sd      <= '1' when (iVID_STD=x"10" or iVID_STD=x"11") else '0';
    
    -- we need to consider iVID_CLK is not 148M but like 150M+iVID_CLK_EN for 3G 
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                vid_clk_div <= not vid_clk_div;
            end if;
            if (vid_std_3g='1') then
                vid_clk_en  <= vid_clk_div and iVID_CLK_EN; -- 74M enable when 3G
            else
                vid_clk_en  <= iVID_CLK_EN;
            end if;
        end if;
    end process;
    
    -- Fo/Fr = M/(2^b+M-P), Fr > Fo * 2,
    -- 48K/27M = 2/1125 = 2/(2^11 + 2 - 925)
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (vid_clk_en='1') then
                if (clk48k_sd_cnt=conv_std_logic_vector(1124,11)) then
                    clk48k_sd_cnt   <= (others=>'0');
                else
                    clk48k_sd_cnt   <= clk48k_sd_cnt + '1';
                end if;
            end if;
        end if;
    end process;
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            clk48k_en_sd    <= '0';
            if (vid_clk_en='1') then
                if (clk48k_sd_cnt=conv_std_logic_vector(281,11)) then
                    clk48k_sd   <= '1';
                    clk48k_en_sd<= '1';
                elsif (clk48k_sd_cnt=conv_std_logic_vector(562,11)) then
                    clk48k_sd   <= '0';
                elsif (clk48k_sd_cnt=conv_std_logic_vector(843,11)) then
                    clk48k_sd   <= '1';
                    clk48k_en_sd<= '1';
                elsif (clk48k_sd_cnt=conv_std_logic_vector(1124,11)) then
                    clk48k_sd   <= '0';
                end if;
            end if;
        end if;
    end process;
    
    -- Fo/Fr = M/(2^b+M-P), Fr > Fo * 2,
    -- 48K/74.25M = 8/12375 = 8/(2^14 + 8 - 4017)
    dto_48k_fps25:dto_mbp_clken
    generic map(
        B       => 14
    )
    port map(
        M           => conv_std_logic_vector(8,15),
        P           => conv_std_logic_vector(4017,15),
        
        RESET       => '0',
        
        CLK_REF     => iVID_CLK,
        CLK_REF_EN  => vid_clk_en,
        CLK_OUT     => clk48k_fps25,
        CLK_OUT_EN  => clk48k_en_fps25
    );

    -- Fo/Fr = M/(2^b+M-P), Fr > Fo * 2,
    -- 48K/74.18M = 1001/1546875 = 1001/(2^21 + 1001 - 551278)
    dto_48k_fps29:dto_mbp_clken
    generic map(
        B       => 21
    )
    port map(
        M           => conv_std_logic_vector(1001,22),
        P           => conv_std_logic_vector(551278,22),
        
        RESET       => '0',
        
        CLK_REF     => iVID_CLK,
        CLK_REF_EN  => vid_clk_en,
        CLK_OUT     => clk48k_fps29,
        CLK_OUT_EN  => clk48k_en_fps29
    );
    
    vid_std_3g      <= iVID_STD(6);
    vid_std_fps25   <= iVID_STD(0);    
    vid_std_sd      <= '1' when (iVID_STD=x"10" or iVID_STD=x"11") else '0';

    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (vid_std_sd='1') then
                oCLK_48K    <= clk48k_sd;
                oCLK_48K_EN <= clk48k_en_sd;
            elsif (vid_std_fps25='1') then
                oCLK_48K    <= clk48k_fps25;
                oCLK_48K_EN <= clk48k_en_fps25;
            else
                oCLK_48K    <= clk48k_fps29;
                oCLK_48K_EN <= clk48k_en_fps29;
            end if;
        end if;
    end process;
    
end rtl;

