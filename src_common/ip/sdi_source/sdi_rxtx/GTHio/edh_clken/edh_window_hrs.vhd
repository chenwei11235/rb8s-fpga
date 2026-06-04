
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;


entity edh_window_hrs is
port(     
    clk27           : in std_logic;
    clk_en          : in std_logic;
    p1n0            : in std_logic;        
    hcount_d2       : in std_logic_vector(10 downto 0);
    vcount_d2       : in std_logic_vector(9 downto 0);
    acount_d2       : out std_logic_vector(4 downto 0);
    acount_d2_eq3   : out std_logic;             
    ff_window_d2    : out std_logic;
    ap_window_d2    : out std_logic;
    crc_reset       : out std_logic
    );
end edh_window_hrs;

architecture a of edh_window_hrs is

    signal acount_i     : std_logic_vector(4 downto 0);
    signal h244         : std_logic;
    signal h256         : std_logic;
    signal h271         : std_logic;
    signal h283         : std_logic;
    signal h1711        : std_logic;
    signal h1715        : std_logic;
    signal h1723        : std_logic;
    signal h1727        : std_logic;
    signal acnt_strt_h  : std_logic;
    signal v8_271       : std_logic;
    signal v9_272       : std_logic;
    signal v6_319       : std_logic;
    signal v10_273      : std_logic;
    signal v7_320       : std_logic;
    signal v8_321       : std_logic;
    signal v7_270       : std_logic;
    signal v5_318       : std_logic;
    signal v20_283      : std_logic;
    signal v25_337      : std_logic;
    signal v262_000     : std_logic;
    signal v312_624     : std_logic;
    signal acnt_v       : std_logic;
    signal top_acount   : std_logic;
    signal ff_strt_h    : std_logic;
    signal ff_end_h     : std_logic;
    signal ff_strt_v    : std_logic;
    signal ff_end_v     : std_logic;
    signal ap_strt_h    : std_logic;
    signal ap_strt_v    : std_logic;
    signal ap_end_v     : std_logic;
    signal ap_vwindow   : std_logic;

begin

--********************************************************
--            acount
--********************************************************

    h244 <='1' when hcount_d2 ="00011110100" else '0';
    h256 <='1' when hcount_d2 ="00100000000" else '0';
    acnt_strt_h <= h244 when p1n0 ='0' else h256;

    v8_271 <='1' when (vcount_d2="0000001000" or vcount_d2="0100001111") else '0';
    v6_319 <='1' when (vcount_d2="0000000110" or vcount_d2="0100111111") else '0';
    acnt_v <= v8_271 when p1n0 = '0' else v6_319;    -- video line 9/272 (525) or line 5/318 (625)

    top_acount <= '1' when acount_i ="11111" else '0';

    process
    begin
    wait until clk27'event and clk27='1';
        if clk_en='1' then
            if (acnt_v and acnt_strt_h)='1' then
                   acount_i <= (others =>'0');
              elsif top_acount ='0' then
                   acount_i <= acount_i + 1;
              end if;
              
              if acount_i = "00010" then
                  acount_d2_eq3 <= '1';
              else
                  acount_d2_eq3 <= '0';
              end if;
        end if;
    end process;
   
   acount_d2 <= acount_i;


--********************************************************
--            ff_enable
--********************************************************
    h1711 <='1' when hcount_d2="11010101111" else '0';
    h1715 <='1' when hcount_d2="11010110011" else '0';
    h1723 <='1' when hcount_d2="11010111011" else '0';
    h1727 <='1' when hcount_d2="11010111111" else '0';
    v10_273 <='1' when (vcount_d2="0000001010" or vcount_d2="0100010001") else '0';
    v8_321 <='1' when (vcount_d2="0000001000" or vcount_d2="0101000001") else '0';
    v7_270 <='1' when (vcount_d2="0000000111" or vcount_d2="0100001110") else '0';
    v5_318 <='1' when (vcount_d2="0000000101" or vcount_d2="0100111110") else '0';

    ff_strt_h <= h1715 when p1n0 ='0' else h1727;
    ff_end_h <= h1711 when p1n0 = '0' else h1723;
    ff_strt_v <= v10_273 when p1n0 = '0'else v8_321;
    ff_end_v <= v7_270 when p1n0 = '0' else v5_318;

    process
    begin
    wait until clk27'event and clk27='1';
        if clk_en='1' then
            if (ff_strt_h and ff_strt_v) ='1' then
                    ff_window_d2 <= '1' ;
            elsif (ff_end_h and ff_end_v) = '1' then
                    ff_window_d2 <= '0';
            end if;
        end if;
    end process;   

--********************************************************
--            ap_enable
--********************************************************
    h271 <='1' when hcount_d2="00100001111" else '0';
    h283 <='1' when hcount_d2="00100011011" else '0';
    v20_283 <='1' when (vcount_d2="0000010100" or vcount_d2="0100011011") else '0';
    v25_337 <='1' when (vcount_d2="0000011001" or vcount_d2="0101010001") else '0';
    v262_000 <='1' when (vcount_d2="0100000110" or vcount_d2="0000000000") else '0';
    v312_624 <='1' when (vcount_d2="0100111000" or vcount_d2="1001110000") else '0';

    ap_strt_h <= h271 when p1n0 ='0' else h283;
    ap_strt_v <= v20_283 when p1n0 = '0'else v25_337;
    ap_end_v <= v262_000 when p1n0 = '0' else v312_624;

    process
    begin
    wait until clk27'event and clk27='1';
        if clk_en='1' then
            if ap_strt_v ='1' then
                    ap_vwindow <= '1';
            elsif ap_end_v ='1' then
                    ap_vwindow <= '0';
            end if;
            
            if (ap_strt_h and ap_vwindow) ='1' then
                    ap_window_d2 <= '1' ;
            elsif ff_end_h  = '1' then
                    ap_window_d2 <= '0';
            end if;
        end if;
    end process;   

--********************************************************
--            crc_reset
--********************************************************
    v9_272 <='1' when (vcount_d2="0000001001" or vcount_d2="0100010000") else '0';
    v7_320 <='1' when (vcount_d2="0000000111" or vcount_d2="0101000000") else '0';
    process
    begin
    wait until clk27'event and clk27='1';
        if clk_en='1' then
            if p1n0 ='0' then
                    crc_reset <= v9_272 ;
            else
                    crc_reset <= v7_320;
            end if;
        end if;
    end process;   

end a;
