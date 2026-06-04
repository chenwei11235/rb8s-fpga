-----------------------------------------------------------------------------------------
-- Description
--      Convert SD 13.5MHz 20b bus to SD 27MHz 10b bus (C/Y alternative) 
-----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  ZK          2016/08/17  Initial Draft
-- 1.2  ZK          2017/10/18  Add alpha channel to follow C (because C is ahead)
-- 1.3  ligx        2018/04/13  clk_148m_cnt hold when count to "1111"
-- 1.4  ZK          2018/04/14  Support bypassing FVH flags
-- 1.5  ligx		2019/05/07  Force C of alpha channel to x"200"
-----------------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;

entity SD20TO10BIT is
port(
    iCLK_VID    : in    std_logic;
    iCLK_EN     : in    std_logic;
    iVID_FVH    : in    std_logic_vector(2 downto 0);
    iVID_DATA   : in    std_logic_vector(19 downto 0);
    iVID_ALPHA  : in    std_logic_vector(9 downto 0);
    oDATA_EN    : out   std_logic;
    oVID_FVH    : out   std_logic_vector(2 downto 0);
    oVID_DATA   : out   std_logic_vector(9 downto 0);
    oVID_ALPHA  : out   std_logic_vector(9 downto 0)
);
end SD20TO10BIT;

architecture rtl of SD20TO10BIT is
  signal clk_148m_cnt   : std_logic_vector(3 downto 0) := (others => '0');
  signal y1c0           : std_logic := '0';
  signal output_data_en : std_logic := '0';
  signal vid_data       : std_logic_vector(19 downto 0) := (others => '0');
  signal vid_alpha      : std_logic_vector(9 downto 0); 
  signal vid_fvh        : std_logic_vector(2 downto 0);
   
begin
  process(iCLK_VID)
  begin
    if rising_edge(iCLK_VID) then
      if (iCLK_EN = '1') then
        clk_148m_cnt <= (others => '0');
      elsif(clk_148m_cnt /= "1111") then
        clk_148m_cnt <= clk_148m_cnt + '1';
      end if;
    end if;
  end process;

  process(iCLK_VID)
  begin
    if rising_edge(iCLK_VID) then
      if (clk_148m_cnt = X"4") then
        y1c0 <= '1';
      elsif (iCLK_EN = '1') then
        y1c0 <= '0';
      end if;
    end if;
  end process;

  process(iCLK_VID)
  begin
    if rising_edge(iCLK_VID) then
      if (clk_148m_cnt = X"4") or (iCLK_EN = '1') then
        output_data_en <= '1';
      else
        output_data_en <= '0';
      end if;
    end if;
  end process;

  process(iCLK_VID)
  begin
    if rising_edge(iCLK_VID) then
      if (iCLK_EN = '1') then
        vid_data <= iVID_DATA;
        vid_alpha<= iVID_ALPHA;
        vid_fvh  <= iVID_FVH;
      end if;
    end if;
  end process;

  process(iCLK_VID)
  begin
    if rising_edge(iCLK_VID) then
      if (output_data_en ='1') then
        if (y1c0 = '1') then
          oVID_DATA <= vid_data(19 downto 10);
          oVID_ALPHA<= vid_alpha;
        else
          oVID_DATA <= vid_data(9 downto 0);
          oVID_ALPHA<= "10"&x"00";
          oVID_FVH  <= vid_fvh;
        end if;
      end if;
    end if;
  end process;
  oDATA_EN <= output_data_en;
end rtl;
