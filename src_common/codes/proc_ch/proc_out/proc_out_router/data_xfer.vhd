-----------------------------------------------------------------------------------------
-- Description
--     
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  ZK      2017/12/19  Initial Draft
-----------------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity data_xfer is
generic(
    gRAM_TYPE   : string:="distributed";
    gMEM_DEPTH  : integer:=3;       -- must be 3!
    gDATA_WIDTH : integer :=20);
port (
    iPTR_RST    : in    std_logic;  -- low-to-high
    iCLK_IN     : in    std_logic;
    iCLK_IN_EN  : in    std_logic;
    iDATA_IN    : in    std_logic_vector(gDATA_WIDTH-1 downto 0);
    iCLK_OUT    : in    std_logic;
    iCLK_OUT_EN : in    std_logic;
    oDATA_OUT   : out   std_logic_vector(gDATA_WIDTH-1 downto 0)
);
end data_xfer;

architecture RTL of data_xfer is
    
    type tDATA_MEM is array (2**gMEM_DEPTH-1 downto 0) of std_logic_vector(gDATA_WIDTH-1 downto 0);     
    signal xfer_memory      : tDATA_MEM;
    attribute ram_style     : string;
    attribute ram_style of xfer_memory  : signal is gRAM_TYPE;
    
    signal high_zero_wr_ptr : std_logic;
    signal high_zero_rd_ptr : std_logic;
    signal ptr_rst          : std_logic;
    signal wr_ptr_rst       : std_logic;
    signal wr_ptr_rst_d     : std_logic;
    signal wr_ptr           : std_logic_vector(gMEM_DEPTH-1 downto 0);
    signal rd_ptr_rst       : std_logic;
    signal rd_ptr_rst_d     : std_logic;
    signal rd_ptr           : std_logic_vector(gMEM_DEPTH-1 downto 0);
    constant vector0        : std_logic_vector(gMEM_DEPTH-2 downto 0):=(others=>'0');
    signal wr_ptr_start     : std_logic;
    signal wr_ptr_start_oclk    : std_logic;
    signal wr_ptr_start_oclk_1d : std_logic;
    signal wr_ptr_start_oclk_2d : std_logic;
    
begin
    
    ptr_rst <= iPTR_RST;
    
    process(iCLK_IN)
    begin
        if (iCLK_IN'event and iCLK_IN='1') then
            if (iCLK_IN_EN='1') then
                wr_ptr_rst  <= ptr_rst;
                wr_ptr_rst_d<= wr_ptr_rst;
                
                if (wr_ptr_rst='1' and wr_ptr_rst_d='0') then
                    wr_ptr  <= (others=>'0');
                else
                    wr_ptr  <= wr_ptr + '1';
                end if;
                xfer_memory(conv_integer(wr_ptr))   <= iDATA_IN;
                
                if (wr_ptr="111" or wr_ptr="000") then
                    wr_ptr_start    <= '1';
                else
                    wr_ptr_start    <= '0';
                end if;
            end if;
        end if;
    end process;
    
    
    process(iCLK_OUT)
    begin
        if (iCLK_OUT'event and iCLK_OUT='1') then
            if (iCLK_OUT_EN='1') then
                rd_ptr_rst          <= ptr_rst;
                rd_ptr_rst_d        <= rd_ptr_rst;
                wr_ptr_start_oclk   <= wr_ptr_start;
                wr_ptr_start_oclk_1d<= wr_ptr_start_oclk;
                wr_ptr_start_oclk_2d<= wr_ptr_start_oclk_1d;
                
                if (rd_ptr_rst='1' and rd_ptr_rst_d='0') then
                    rd_ptr  <= '1' & vector0;
                elsif (wr_ptr_start_oclk_1d='1' and wr_ptr_start_oclk_2d='0') then
                    if (rd_ptr="001" or rd_ptr="010") then
                        rd_ptr  <= "110";
                    else
                        rd_ptr  <= rd_ptr + '1';
                    end if;
                else
                    rd_ptr  <= rd_ptr + '1';
                end if;
                oDATA_OUT   <= xfer_memory(conv_integer(rd_ptr));
            end if;
        end if;
    end process;
        
end RTL;





