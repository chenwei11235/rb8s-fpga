--*******************************************************************************************************************
--  Description:

--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/08/02  LIGX        First draft
--  1.2     2018/09/05  ZK          Remove unused port iTX_VID_FVH
--*******************************************************************************************************************

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

library UNISIM;
use UNISIM.vcomponents.all;

entity cmpst_tx_top is
Port (        
        iTX_VID_CLK             : in    std_logic;  --27m
        iTX_VID_STD             : in    std_logic_vector(8 downto 0);
        iTX_VID_DATA            : in    std_logic_vector(9 downto 0);--10bit sd        
        
        oCMPST_TX_CLK           : out   std_logic;  --27m
        oCMPST_TX_DATA          : out   std_logic_vector(7 downto 0)       
     );
end cmpst_tx_top;

architecture Behavioral of cmpst_tx_top is
    signal clk_oddr_d1      : std_logic;
    signal clk_oddr_d2      : std_logic;

begin 
   
    clk_oddr_d1 <= '0';
    clk_oddr_d2 <= '1';   
    clk_oddr_inst : ODDRE1
    generic map (
        IS_C_INVERTED => '0',  -- Optional inversion for C
        IS_D1_INVERTED => '0', -- Optional inversion for D1
        IS_D2_INVERTED => '0', -- Optional inversion for D2
        SRVAL => '0'           -- Initializes the ODDRE1 Flip-Flops to the specified value ('0', '1')
    )
    port map (
        Q   => oCMPST_TX_CLK,   -- 1-bit output: Data output to IOB
        C   => iTX_VID_CLK,        -- 1-bit input: High-speed clock input
        D1  => clk_oddr_d1,     -- 1-bit input: Parallel data input 1
        D2  => clk_oddr_d2,     -- 1-bit input: Parallel data input 2
        SR  => '0'              -- 1-bit input: Active High Async Reset
     );
     
     process(iTX_VID_CLK)
     begin
        if(iTX_VID_CLK'event and iTX_VID_CLK = '1') then
            oCMPST_TX_DATA  <= iTX_VID_DATA(9 downto 2);
        end if;
     end process;

end Behavioral;
