--*******************************************************************************************************************
-- Description:
--      
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2021/02/05  WJX         Initial version
--*******************************************************************************************************************
library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;
use IEEE.NUMERIC_STD.ALL;
library UNISIM;
use UNISIM.VComponents.all;

entity sdr_o2e is
port (
    iVID_CLK    : in    std_logic;
    iVID_CE     : in    std_logic;
    iVID_FVH    : in    std_logic_vector(2 downto 0);
    iVID_GBR    : in    std_logic_vector(35 downto 0);
    
    oVID_FVH    : out   std_logic_vector(2 downto 0); 
    oVID_GBR    : out   std_logic_vector(35 downto 0)
);
end sdr_o2e;

architecture Behavioral of sdr_o2e is

    type tD11_x3 is array (0 to 2) of std_logic_vector(10 downto 0);
    type tD12_x3 is array (0 to 2) of std_logic_vector(11 downto 0);
    signal  lut_ram_raddr  :   tD11_x3;
    signal  lut_ram_rdata  :   tD12_x3;
    
    signal  lut_ram_rdata_2  :   std_logic_vector(11 downto 0);
    signal  lut_ram_rdata_1  :   std_logic_vector(11 downto 0);
    signal  lut_ram_rdata_0  :   std_logic_vector(11 downto 0);
    
    signal  vid_fvh_d1     :   std_logic_vector(2 downto 0);
    signal  vid_fvh_d2     :   std_logic_vector(2 downto 0);
    signal  vid_fvh_d3     :   std_logic_vector(2 downto 0);
    signal  vid_fvh_d4     :   std_logic_vector(2 downto 0);
    
    COMPONENT sdr_o2e_lut
    PORT (
        clka    : IN STD_LOGIC;
        ena     : IN STD_LOGIC;
        addra   : IN STD_LOGIC_VECTOR(10 DOWNTO 0);
        douta   : OUT STD_LOGIC_VECTOR(11 DOWNTO 0)
    );
    END COMPONENT;
    
begin
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                lut_ram_raddr(0) <= iVID_GBR(11 downto 1);
                lut_ram_raddr(1) <= iVID_GBR(23 downto 13);
                lut_ram_raddr(2) <= iVID_GBR(35 downto 25);
            end if;
        end if;    
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                vid_fvh_d1  <= iVID_FVH;
                vid_fvh_d2  <= vid_fvh_d1;
                vid_fvh_d3  <= vid_fvh_d2;
                vid_fvh_d4  <= vid_fvh_d3;
                oVID_FVH    <= vid_fvh_d4;
            end if;
        end if;    
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                lut_ram_rdata_2 <= lut_ram_rdata(2);
                lut_ram_rdata_1 <= lut_ram_rdata(1);
                lut_ram_rdata_0 <= lut_ram_rdata(0);
                
                oVID_GBR    <= lut_ram_rdata_2 & lut_ram_rdata_1 & lut_ram_rdata_0;
            end if;
        end if;    
    end process;

    ----------------------------------------------
    --  EOTF : hlg1000 convert elect to optical
    ----------------------------------------------
    --  Green
    sdr_o2e_lut_g : sdr_o2e_lut
    PORT MAP (
        clka    => iVID_CLK,
        ena     => iVID_CE,
        addra   => lut_ram_raddr(2),
        douta   => lut_ram_rdata(2)
    );
    --  Blue
    sdr_o2e_lut_b : sdr_o2e_lut
    PORT MAP (
        clka    => iVID_CLK,
        ena     => iVID_CE,
        addra   => lut_ram_raddr(1),
        douta   => lut_ram_rdata(1)
    );
    --  Red
    sdr_o2e_lut_r : sdr_o2e_lut
    PORT MAP (
        clka    => iVID_CLK,
        ena     => iVID_CE,
        addra   => lut_ram_raddr(0),
        douta   => lut_ram_rdata(0)
    );


end Behavioral;
