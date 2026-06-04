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

entity cmpst_top is
Port ( 
        iSYSTEM_RST             : in    std_logic;  --active high        
        iCLK_27M                : in    std_logic;        
        
        --rx video bus     
        oRX_VID_CLK             : out   std_logic;  --27m
        oRX_VID_DATA            : out   std_logic_vector(9 downto 0);
        oRX_VID_PRES            : out   std_logic;
        oRX_VID_STD             : out   std_logic_vector(8 downto 0);
        oRX_VID_FVH             : out   std_logic_vector(2 downto 0);   
        --cmpst rx external pins
        iCMPST_RX_CLK           : in    std_logic;  --27M in sd
        iCMPST_RX_DATA          : in    std_logic_vector(7 downto 0);  
        
        --tx video bus
        iTX_VID_CLK             : in    std_logic;  --27m   
        iTX_VID_STD             : in    std_logic_vector(8 downto 0);
        iTX_VID_DATA            : in    std_logic_vector(9 downto 0);--10bit sd   
        --cmpst tx external pins
        oCMPST_TX_CLK           : out   std_logic;  --27m
        oCMPST_TX_DATA          : out   std_logic_vector(7 downto 0)   --8 bit     
     );
end cmpst_top;

architecture Behavioral of cmpst_top is
    
begin    
    
    cmpst_rx_top_inst : entity work.cmpst_rx_top
    Port map( 
        iSYSTEM_RST             => iSYSTEM_RST,  --active high
        iCLK_27M                => iCLK_27M,
        
        oRX_VID_CLK             => oRX_VID_CLK,  --27m
        oRX_VID_DATA            => oRX_VID_DATA,
        oRX_VID_PRES            => oRX_VID_PRES,
        oRX_VID_STD             => oRX_VID_STD,
        oRX_VID_FVH             => oRX_VID_FVH,      
        
        iCMPST_RX_CLK           => iCMPST_RX_CLK,
        iCMPST_RX_DATA          => iCMPST_RX_DATA
     );
    
    cmpst_tx_top_inst : entity work.cmpst_tx_top
    Port map (        
        iTX_VID_CLK             => iTX_VID_CLK,
        iTX_VID_STD             => iTX_VID_STD,
        iTX_VID_DATA            => iTX_VID_DATA,--10bit sd        
        
        oCMPST_TX_CLK           => oCMPST_TX_CLK,  --27m
        oCMPST_TX_DATA          => oCMPST_TX_DATA      
     );

end Behavioral;
