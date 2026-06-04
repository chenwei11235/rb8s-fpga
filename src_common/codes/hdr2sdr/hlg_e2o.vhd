--*******************************************************************************************************************
-- Description:
--      
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2021/02/05  WJX         Initial version
--  1.2     2021/02/08  WJX         Opt logic and timing align
--  1.3     2021/02/24  WJX         Opt ROM LUT delay 2 clock and adjust ce and fvh
--*******************************************************************************************************************
library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;
use IEEE.NUMERIC_STD.ALL;
library UNISIM;
use UNISIM.VComponents.all;

entity hlg_e2o is
port (
    iVID_CLK    : in    std_logic;
    iVID_CE     : in    std_logic;
    iVID_FVH    : in    std_logic_vector(2 downto 0);
    iVID_GBR    : in    std_logic_vector(35 downto 0);
    
    oVID_CE     : out   std_logic;
    oVID_FVH    : out   std_logic_vector(2 downto 0); 
    oVID_HLG_E2O: out   std_logic_vector(35 downto 0)
);
end hlg_e2o;

architecture Behavioral of hlg_e2o is

    type tD12_x3 is array (0 to 2) of std_logic_vector(11 downto 0);
    signal  lut_ram_raddr  :   tD12_x3;
    signal  lut_ram_rdata  :   tD12_x3;
    
    signal  lut_ram_rdata_2  :   std_logic_vector(11 downto 0);
    signal  lut_ram_rdata_1  :   std_logic_vector(11 downto 0);
    signal  lut_ram_rdata_0  :   std_logic_vector(11 downto 0);
    
    signal  vid_fvh_d1     :   std_logic_vector(2 downto 0);
    signal  vid_fvh_d2     :   std_logic_vector(2 downto 0);
    signal  vid_fvh_d3     :   std_logic_vector(2 downto 0);
    signal  vid_fvh_d4     :   std_logic_vector(2 downto 0);
    
    signal  iVID_CE_d1     :   std_logic;
    signal  iVID_CE_d2     :   std_logic;
    signal  iVID_CE_d3     :   std_logic;
    signal  iVID_CE_d4     :   std_logic;

    COMPONENT hlg1000_e2o_lut
    PORT (
        clka    : IN STD_LOGIC;
        ena     : IN STD_LOGIC;
        addra   : IN STD_LOGIC_VECTOR(11 DOWNTO 0);
        douta   : OUT STD_LOGIC_VECTOR(11 DOWNTO 0)
    );
    END COMPONENT;
    
begin
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            iVID_CE_d1 <= iVID_CE;
            iVID_CE_d2 <= iVID_CE_d1;  
            iVID_CE_d3 <= iVID_CE_d2;
            iVID_CE_d4 <= iVID_CE_d3;
            oVID_CE    <= iVID_CE_d4;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            lut_ram_raddr(0) <= iVID_GBR(11 downto 0);
            lut_ram_raddr(1) <= iVID_GBR(23 downto 12);
            lut_ram_raddr(2) <= iVID_GBR(35 downto 24);
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            vid_fvh_d1  <= iVID_FVH;
            vid_fvh_d2  <= vid_fvh_d1;
            vid_fvh_d3  <= vid_fvh_d2;
            vid_fvh_d4  <= vid_fvh_d3;
            oVID_FVH    <= vid_fvh_d4;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            lut_ram_rdata_2     <= lut_ram_rdata(2);
            lut_ram_rdata_1     <= lut_ram_rdata(1);
            lut_ram_rdata_0     <= lut_ram_rdata(0);
            
            oVID_HLG_E2O(35 downto 24)  <= lut_ram_rdata_2;
            oVID_HLG_E2O(23 downto 12)  <= lut_ram_rdata_1;
            oVID_HLG_E2O(11 downto 0)   <= lut_ram_rdata_0;
        end if;
    end process;

    ----------------------------------------------
    --  EOTF : hlg1000 convert elect to optical
    ----------------------------------------------
    --  Green
    hlg1000_e2o_lut_g : hlg1000_e2o_lut
    PORT MAP (
        clka    => iVID_CLK,
        ena     => '1',
        addra   => lut_ram_raddr(2),
        douta   => lut_ram_rdata(2)
    );
    --  Blue
    hlg1000_e2o_lut_b : hlg1000_e2o_lut
    PORT MAP (
        clka    => iVID_CLK,
        ena     => '1',
        addra   => lut_ram_raddr(1),
        douta   => lut_ram_rdata(1)
    );
    --  Red
    hlg1000_e2o_lut_r : hlg1000_e2o_lut
    PORT MAP (
        clka    => iVID_CLK,
        ena     => '1',
        addra   => lut_ram_raddr(0),
        douta   => lut_ram_rdata(0)
    );


end Behavioral;
