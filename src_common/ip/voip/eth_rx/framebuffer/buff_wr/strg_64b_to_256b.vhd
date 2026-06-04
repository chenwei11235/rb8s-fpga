
--*******************************************************************************************************************
--  Description:
--  64bit eth data convert to 256bit ddr write data
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2019/08/28  ligx        First draft
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;


entity strg_64b_to_256b is
Port ( 
    iRESET              : in  std_logic;
    iAXIS_CLK           : in  std_logic;
    -- HBRMP Media Payload In
    iMD_PL_VALID        : in  std_logic;
    iMD_PL_DATA         : in  std_logic_vector(63 downto 0);  -- the data are reverted back to normal order (b[63:56] is
    
    oBUF_WR_VALID       : out std_logic;
    oBUF_WR_DATA        : out std_logic_vector(255 downto 0)
);
end strg_64b_to_256b;

architecture Behavioral of strg_64b_to_256b is
    signal md_pl_valid      : std_logic;    
    signal md_pl_data       : std_logic_vector(63 downto 0);
    signal pdata_cnt        : std_logic_vector(1 downto 0);
    signal pdata_cnt_d1     : std_logic_vector(1 downto 0);
    signal buf_wr_data      : std_logic_vector(255 downto 0);
    signal buf_wr_valid     : std_logic;    
begin
    
    process(iAXIS_CLK)
    begin
        if(iAXIS_CLK'event and iAXIS_CLK='1') then
            md_pl_valid <= iMD_PL_VALID;
            md_pl_data  <= iMD_PL_DATA;
            if(md_pl_valid='1') then
                pdata_cnt   <= pdata_cnt + '1';
            else
                pdata_cnt   <= (others=>'0');
            end if;
            
            if(md_pl_valid='1') then
                case pdata_cnt is
                when "00" => buf_wr_data(255 downto 192) <= md_pl_data;
                when "01" => buf_wr_data(191 downto 128) <= md_pl_data;
                when "10" => buf_wr_data(127 downto 64)  <= md_pl_data;
                when "11" => buf_wr_data(63 downto 0)    <= md_pl_data;
                when others =>
                end case;
            end if;
            
            pdata_cnt_d1    <= pdata_cnt;
            if(pdata_cnt_d1 = "11") then
                oBUF_WR_VALID   <= '1';
                oBUF_WR_DATA    <= buf_wr_data;
            else
                oBUF_WR_VALID   <= '0';
            end if;
        end if;
    end process;

end Behavioral;
