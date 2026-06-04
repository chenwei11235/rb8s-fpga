
--*******************************************************************************************************************
--  Description:
--  Calculate ddr write address
--  64bit eth data convert to 256bit ddr write data
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2019/08/21  ligx        First draft
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity eth_strg_wr_ctrl is
Port ( 
    iRESET              : in   std_logic;
    iAXIS_CLK           : in    std_logic;
    -- HBRMP Media Payload In
    iMD_PL_VALID        : in   std_logic;
    iMD_PL_FSTART       : in   std_logic;                       -- flag for the first packet of video frame 
    iMD_PL_DATA         : in   std_logic_vector(63 downto 0);  -- the data are reverted back to normal order (b[63:56] is the first byte)
    
    -- buffer parameter    
    iBUFF_PAGE_SIZE      : in    std_logic_vector(21 downto 0);
    iBUFF_PAGE_NUM       : in    std_logic_vector(5 downto 0);
    
    oSTRG_DATA_EN       : out  std_logic;
    oSTRG_ADDR          : out  std_logic_vector(27 downto 0);
    oSTRG_DATA          : out  std_logic_vector(255 downto 0)
);
end eth_strg_wr_ctrl;

architecture Behavioral of eth_strg_wr_ctrl is

    signal cur_page_start_addr      : std_logic_vector(27 downto 0);
    signal page_offset_addr         : std_logic_vector(23 downto 0);
    signal buff_page_num            : std_logic_vector(5 downto 0);
    signal strg_data_en             : std_logic;
    signal strg_data_256b           : std_logic_vector(255 downto 0);
    signal strg_addr                : std_logic_vector(27 downto 0);
    signal pfstart_d1               : std_logic;
    signal pfstart_up               : std_logic;
    
    attribute mark_debug        : string;
--    attribute mark_debug of pfstart_up              : signal is "true";
--    attribute mark_debug of buff_page_num                : signal is "true";
    
begin

    --cur_page_start_addr     <= buff_page_num*iBUFF_PAGE_SIZE;    
    --strg_addr               <= cur_page_start_addr + page_offset_addr;
    strg_64b_to_256b_inst : entity work.strg_64b_to_256b
    Port map( 
        iRESET              => iRESET,
        iAXIS_CLK           => iAXIS_CLK,
        -- HBRMP Media Payload In
        iMD_PL_VALID        => iMD_PL_VALID,
        iMD_PL_DATA         => iMD_PL_DATA,
        
        oBUF_WR_VALID       => strg_data_en,
        oBUF_WR_DATA        => strg_data_256b
    );
    
    --calculate write address of ddr32
    process(iAXIS_CLK)
    begin
        if(iAXIS_CLK'event and iAXIS_CLK='1') then
            pfstart_d1  <= iMD_PL_FSTART;
            pfstart_up  <= (not pfstart_d1) and iMD_PL_FSTART;
            
            if(iRESET = '1') or (pfstart_up = '1')  then
                page_offset_addr   <= (others=>'0');
            elsif(strg_data_en = '1') then
                page_offset_addr   <= page_offset_addr + "1000";                              
            end if;           
            
            if(iRESET = '1')  then
                buff_page_num       <= (others=>'0');
            elsif(pfstart_up = '1') then
                buff_page_num       <= iBUFF_PAGE_NUM;
                cur_page_start_addr <= buff_page_num*iBUFF_PAGE_SIZE;                   
            end if; 
            
            oSTRG_DATA      <= strg_data_256b;
            oSTRG_DATA_EN   <= strg_data_en; 
            oSTRG_ADDR      <= cur_page_start_addr + page_offset_addr;            
        end if;
    end process;     
    
end Behavioral;
