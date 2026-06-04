-----------------------------------------------------------------------------------------
-- Description
--      Convert SD 27MHz 10b bus (C/Y alternative) to SD 13.5MHz 20b bus      
-----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  ZK          2016/08/17  Initial Draft
-- 1.2  ZK          2017/10/17  Add alpha channel to follow Y
-- 1.3  ZK          2018/10/23  Use 8 bits for TRS detection
-----------------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;

entity SD10TO20BIT is
  port
  (
    iCLK_VID  : in std_logic;
    iDATA_EN  : in std_logic;
    iVID_DATA : in std_logic_vector(9 downto 0);
    iVID_ALPHA: in std_logic_vector(9 downto 0);
    oCLK_EN   : out std_logic;
    oVID_DATA : out std_logic_vector(19 downto 0);
    oVID_ALPHA: out std_logic_vector(9 downto 0)
  );
end SD10TO20BIT;

architecture rtl of SD10TO20BIT is
  signal word_3FF     : std_logic := '0'; 
  signal word_3FF_1d  : std_logic := '0'; 
  signal word_3FF_2d  : std_logic := '0'; 
  signal word_000     : std_logic := '0'; 
  signal word_000_1d  : std_logic := '0'; 
  signal y1c0         : std_logic := '0';
  signal c_data       : std_logic_vector(9 downto 0) := (others => '0');
  signal y_data       : std_logic_vector(9 downto 0) := (others => '0');
  signal yc_data      : std_logic_vector(19 downto 0) := (others => '0');
  signal a_data       : std_logic_vector(9 downto 0);
  signal al_data      : std_logic_vector(9 downto 0);
  
begin
  word_3FF <= '1' when iVID_DATA(9 downto 2) = x"FF" else '0';
  word_000 <= '1' when iVID_DATA(9 downto 2) = x"00" else '0';

  process(iCLK_VID)
  begin
    if rising_edge(iCLK_VID) then
      if (iDATA_EN = '1') then
        word_3FF_1d <= word_3FF;
        word_3FF_2d <= word_3FF_1d;
        word_000_1d <= word_000;
        if (word_3FF_2d = '1') and (word_000_1d = '1') and (word_000 = '1') then
          y1c0 <= '1';
        else
          y1c0 <= not y1c0;
        end if;
      end if;
    end if;
  end process;

  process(iCLK_VID)
  begin
    if rising_edge(iCLK_VID) then
      if (iDATA_EN = '1') and (y1c0 = '1') then
        y_data <= iVID_DATA;
        a_data <= iVID_ALPHA;
      end if;
    end if;
  end process;

  process(iCLK_VID)
  begin
    if rising_edge(iCLK_VID) then
      if (iDATA_EN = '1') and (y1c0 = '0') then
        c_data <= iVID_DATA;
        yc_data <= y_data & c_data;
        al_data <= a_data;
        oCLK_EN <= '1';
      else
        oCLK_EN <= '0';
      end if;
    end if;
  end process;

  process(iCLK_VID)
  begin
    if rising_edge(iCLK_VID) then
      oVID_DATA <= yc_data;
      oVID_ALPHA<= al_data;
    end if;
  end process;
end rtl;
