--*******************************************************************************************************************
--  Description:

--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/08/02  LIGX        First draft
--	1.2		2018/08/20	ligx		replace viddet_ip module with sd_std_det module
--  1.3     2018/11/07  ligx        Add video present dectection
--  1.4     2018/12/18  ligx        bypass cmpst_rxclk_bufg to use iCMPST_RX_CLK 
--  1.5     2019/06/25  ligx        Correct clock of output signal
--*******************************************************************************************************************

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

library UNISIM;
use UNISIM.vcomponents.all;

library work;
use work.smpte_4k_pkg.all;

entity cmpst_rx_top is
Port ( 
        iSYSTEM_RST             : in    std_logic;  --active high
        iCLK_27M                : in    std_logic;
        
        oRX_VID_CLK             : out   std_logic;  --27m
        oRX_VID_DATA            : out   std_logic_vector(9 downto 0);
        oRX_VID_PRES            : out   std_logic;
        oRX_VID_STD             : out   std_logic_vector(8 downto 0);
        oRX_VID_FVH             : out   std_logic_vector(2 downto 0);        
        
        iCMPST_RX_CLK           : in    std_logic;  --27m in sd
        iCMPST_RX_DATA          : in    std_logic_vector(7 downto 0)
     );
end cmpst_rx_top;

architecture Behavioral of cmpst_rx_top is
    signal cmpst_rx_clk     : std_logic;
    signal cmpst_rx_data    : std_logic_vector(7 downto 0);
    signal sd_std_p1n0      : std_logic;
    signal sRXpres          : std_logic;
    signal sRXpres_out      : std_logic;
    signal sRXStd           : std_logic_vector(8 downto 0);
    signal sRXFVH           : std_logic_vector(2 downto 0);
    signal sRXRefrmOut      : std_logic_vector(7 downto 0);   
    
    signal sRXF_d1          : std_logic;
    signal sRXF_d2          : std_logic; 
    signal sRXpres_cnt      : std_logic_vector(23 downto 0);
    
--    attribute mark_debug    : string;
--        attribute mark_debug of  sRXpres_cnt            : signal is "true";
--        attribute mark_debug of  sRXFVH           : signal is "true";
--        attribute mark_debug of  iCMPST_RX_DATA           : signal is "true";
begin 
   cmpst_rxclk_bufg : BUFG
    port map (
       O    => cmpst_rx_clk,     -- 1-bit output: Buffer
       I    => iCMPST_RX_CLK     -- 1-bit input: Buffer
    );
    
    process(iCMPST_RX_CLK)
    begin
        if(iCMPST_RX_CLK'event and iCMPST_RX_CLK = '1') then
            cmpst_rx_data   <= iCMPST_RX_DATA;
        end if;
    end process;
    
    oRX_VID_CLK <= iCMPST_RX_CLK; 
    
    sd_std_det_inst :entity work.sd_std_det
    generic map(
        -- eav_pres will be turned on after the number of lines of consecutively 
        -- good eav are passed.
        confirm_lines => 15
    )
    port map(
        CLK             => iCMPST_RX_CLK,
        CLK_EN          => '1',
        dat_in          => cmpst_rx_data,
        eav_out         => open,
        sav_out         => open,
        fvh_out         => sRXFVH,
        vid_std_p1n0    => sd_std_p1n0,   --PAL:1;NTSC:0
        eav_pres        => sRXpres,
        vid_pres        => open,
        vid_data_out    => sRXRefrmOut
    );  
    
    sRXStd  <= vidStd_SD_625 when sd_std_p1n0 = '1' else vidStd_SD_525;
    
    process(iCLK_27M)
    begin
        if(iCLK_27M'event and iCLK_27M='1') then
            sRXF_d1 <= sRXFVH(0);
            sRXF_d2 <= sRXF_d1;
            if(sRXF_d2 /= sRXF_d1) then
                sRXpres_cnt <= (others=>'0');
            elsif(sRXpres_cnt /= x"FFFFFF") then
                sRXpres_cnt <= sRXpres_cnt + '1';
            end if;
        end if;
    end process;
    
    process(iCLK_27M)
    begin
        if(iCLK_27M'event and iCLK_27M='1') then
            if(sRXpres_cnt = x"FFFFFF") then
                sRXpres_out <= '0';
            else
                sRXpres_out <= sRXpres;
            end if;
        end if;
    end process;
    
    process(iCMPST_RX_CLK)
    begin
        if(iCMPST_RX_CLK'event and iCMPST_RX_CLK = '1') then
            oRX_VID_PRES    <= sRXpres_out;
            oRX_VID_STD     <= sRXStd;
            oRX_VID_DATA    <= sRXRefrmOut & "00";
            oRX_VID_FVH     <= sRXFVH;
        end if;
    end process;
    
end Behavioral;
