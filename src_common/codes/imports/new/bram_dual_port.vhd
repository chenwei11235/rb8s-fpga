library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity bram_dual_port is
  generic(
    DATA_WIDTH : integer := 30;
    ADDR_WIDTH : integer := 12
  );
  port(
    clk   : in  std_logic;
    wea   : in  std_logic_vector(0 downto 0);
    addra : in  std_logic_vector(ADDR_WIDTH-1 downto 0);
    dina  : in  std_logic_vector(DATA_WIDTH-1 downto 0);
    addrb : in  std_logic_vector(ADDR_WIDTH-1 downto 0);
    doutb : out std_logic_vector(DATA_WIDTH-1 downto 0)
  );
end bram_dual_port;

architecture Behavioral of bram_dual_port is
  type ram_type is array (0 to 2**ADDR_WIDTH-1) of std_logic_vector(DATA_WIDTH-1 downto 0);
  signal ram : ram_type := (others => (others => '0'));
begin
  process(clk)
  begin
    if rising_edge(clk) then
      if wea(0) = '1' then
        ram(to_integer(unsigned(addra))) <= dina;
      end if;
      doutb <= ram(to_integer(unsigned(addrb)));
    end if;
  end process;
end Behavioral;
