--*******************************************************************************************************************
--  Description:
--      SPI WRITE FIFO 32bit convert to 8bit 
--      SPI READ FIFO 8bit convert to 32bit  
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2019/08/07  WYK         First draft
--*******************************************************************************************************************
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

entity bit_width_convert is
port 
( 
    iREG_CLK                    : in    std_logic;
    iSPI_WRITE_TYPE             : in    std_logic; 
    
    iBUFF_WEN                   : in    std_logic;
    iBUFF_WDATA                 : in    std_logic_vector(7 downto 0);
    iBUFF_FLASH_WDATA           : in    std_logic_vector(31 downto 0);    
    
    oBUFFER_WEN_REG             : out   std_logic;
    oBUFFER_WDATA_REG           : out   std_logic_vector(7 downto 0)
    
);
end bit_width_convert;

architecture Behavioral of bit_width_convert is    
  
    signal buff_wen_latch_d1        : std_logic;
    signal buff_wen_latch_d2        : std_logic;
    signal buff_wen_latch_d3        : std_logic;
    signal buffer_wen_reg           : std_logic;
    signal buffer_wdata_reg         : std_logic_vector(7 downto 0);

begin  
    ---------------------------------------------------------------
    --  write fifo 32bit to 8bit
    ---------------------------------------------------------------   
    process(iREG_CLK)
    begin
        if(iREG_CLK'event and iREG_CLK = '1')then
            if(iSPI_WRITE_TYPE='1')then
                buff_wen_latch_d1 <= iBUFF_WEN;
                buff_wen_latch_d2 <= buff_wen_latch_d1;
                buff_wen_latch_d3 <= buff_wen_latch_d2;
                buffer_wen_reg <= iBUFF_WEN or buff_wen_latch_d1 or buff_wen_latch_d2 or buff_wen_latch_d3;
            end if;
        end if;
    end process;  

    process(iREG_CLK)
    begin
        if(iREG_CLK'event and iREG_CLK = '1')then
            if(iSPI_WRITE_TYPE='1')then
                oBUFFER_WEN_REG <=  buffer_wen_reg;
            else
                oBUFFER_WEN_REG <=  iBUFF_WEN;
            end if;   
        end if;
    end process;                  
                
    --  buffer_wdata_reg
    process(iREG_CLK)
    begin
        if(iREG_CLK'event and iREG_CLK = '1')then
            if(iSPI_WRITE_TYPE='1')then
                if(iBUFF_WEN='1')then
                    buffer_wdata_reg <= iBUFF_FLASH_WDATA(31 downto 24);
                elsif(buff_wen_latch_d1='1')then
                    buffer_wdata_reg <= iBUFF_FLASH_WDATA(23 downto 16);
                elsif(buff_wen_latch_d2='1')then
                    buffer_wdata_reg <= iBUFF_FLASH_WDATA(15 downto 8);
                elsif(buff_wen_latch_d3='1')then
                    buffer_wdata_reg <= iBUFF_FLASH_WDATA(7 downto 0);
                end if;
            end if;
        end if;
    end process;

    process(iREG_CLK)
    begin
        if(iREG_CLK'event and iREG_CLK = '1')then
            if(iSPI_WRITE_TYPE='1')then
                oBUFFER_WDATA_REG <=  buffer_wdata_reg;
            else
                oBUFFER_WDATA_REG <=  iBUFF_WDATA;
            end if;   
        end if;
    end process;   

end Behavioral;
