library ieee;
use ieee.std_logic_1164.all;

entity edh_eav_hrs is 
port(    
    din_d1          : in std_logic_vector(9 downto 2);
    clk27           : in std_logic;
    clk_en          : in std_logic;
    acount_d2_eq3   : in std_logic;
    eav_d2          : out std_logic;
    fld1_strt_d2    : out std_logic;
    edh_presn       : out std_logic
    );
end edh_eav_hrs;

architecture a of edh_eav_hrs is

    signal zeros_d1     : std_logic;
    signal zeros_d2     : std_logic;
    signal zeros_d3     : std_logic;
    signal zeros_d4     : std_logic;
    signal ones_d1      : std_logic;
    signal ones_d2      : std_logic;
    signal ones_d3      : std_logic;
    signal ones_d4      : std_logic;
    signal eav_d1       : std_logic;
    signal prev_V       : std_logic;
    signal fld1_strt_d1 : std_logic;
    signal edh_id_d1    : std_logic;
    signal edh_det_d2   : std_logic;
    
begin

     zeros_d1<= '1' when din_d1 = "00000000" else '0';
     ones_d1 <= '1' when din_d1 = "11111111" else '0';

    process
    begin
    wait until clk27'event and clk27='1';
        if clk_en='1' then
           zeros_d2<=zeros_d1;
           zeros_d3<=zeros_d2;
           zeros_d4<=zeros_d3;
           ones_d2 <=ones_d1;
           ones_d3 <=ones_d2;
           ones_d4 <=ones_d3;
           if eav_d1='1' then
               prev_V <= din_d1(7);
           end if;
        end if;
    end process;

   eav_d1 <=zeros_d2 and zeros_d3 and ones_d4 and din_d1(6) and din_d1(9);   --1xx1xxxxxxx for eav

    process
    begin
    wait until clk27'event and clk27='1';
        if clk_en='1' then
          eav_d2 <= eav_d1;
          fld1_strt_d2 <= eav_d1 and din_d1(8) and din_d1(7) and not prev_V;
        end if;
    end process;

    edh_id_d1 <= '1' when din_d1(9 downto 2)= "01111101" else '0';

    process
    begin
    wait until clk27'event and clk27='1';
        if clk_en='1' then
            edh_det_d2 <= edh_id_d1 and ones_d2 and ones_d3 and zeros_d4;
            if acount_d2_eq3='1' then
                edh_presn <= not edh_det_d2;
            end if;
        end if;
    end process;

end a;

