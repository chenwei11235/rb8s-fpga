--*******************************************************************************************************************
--  Description:
--  swap video data bit order
-- convert bus format : video bus format 
-----------------------iVID_DATA format------------------------
----------------------------------------------------------------------------------
----YUV422 12bit; 4k 96bits: 
--                96bit  84   72    60   48    36   24    12  0           | 
--                   Y0   Cb0   Y1   Cr0   Y2   Cb2   Y3   Cr2            | 4k 96bits
----RGB 8bit BYPASS: 
--                96bit                             24    16     8        | 
    --                                                R0    B0    G0      | RGB 24bits 
-----------------------------------------------------------------------------------
----YUV422 10bit in tx; sd, hd, 3g 20 bits: 
--                96bit                                20      10    0
--                                                      Y0      Cb0        
--                                                      Y1      Cr0
--                                                      Y2      Cb2        
--                                                      Y3      Cr2

----YUV422 12bit in rx; sd, hd, 3g 20 bits: 
--                96bit                                24      12    0
--                                                      Y0      Cb0        
--                                                      Y1      Cr0
--                                                      Y2      Cb2        
--                                                      Y3      Cr2
-----------------------oHDMI_VID_DATA format------------------------
--YUV422 12bit: 
--                  96bit  84   72    60   48    36   24    12  0  | 
--                     Cr2   Y3   Cb2   Y2   Cr0   Y1   Cb0   Y0   | 4k 96bits
--                     --    --   --    --   --    --   C0    Y0   | sd,hd,3g ; 24 bits in tx; 20 bits in rx

--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/10/30  LIGX          First draft
--  1.2     2018/01/03  ligx        add iVID_DIR_R0T1
--  1.3     2019/02/12  ligx        Add port iBYPASS
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

library work;
use work.smpte_4k_pkg.all;

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;


entity video_bus_swap is
    Port (
        iVID_CLK        : in    std_logic; 
        iVID_EN         : in    std_logic;
        iBYPASS         : in    std_logic;
        iVID_DIR_R0T1   : in    std_logic;              --data direction;0:receive  1:transmit
        iVID_DATA       : in    std_logic_vector(95 downto 0);
        iVID_FVH        : in    std_logic_vector(2 downto 0);  --aligned to  iTX_VID_DATA
        iVID_STD        : in    std_logic_vector(8 downto 0);
       
        oHDMI_VID_CLKEN : out   std_logic;
        oHDMI_VID_DATA  : out   std_logic_vector(95 downto 0);
        oHDMI_VID_FVH   : out   std_logic_vector(2 downto 0)
        );
end video_bus_swap;

architecture Behavioral of video_bus_swap is
    signal hdmi_vid_data    : std_logic_vector(95 downto 0);
    signal hdmi_vid_fvh     : std_logic_vector(2 downto 0);  
    signal vid_std_4K       : std_logic;
    
begin

    process(iVID_CLK)
    begin
        if(iVID_CLK'event and iVID_CLK = '1') then
            if(iVID_EN = '1') then
                oHDMI_VID_FVH   <= iVID_FVH;
            end if;
        end if;
    end process;
    
    vid_std_4K  <= vidStd_is_rate_12Gb(iVID_STD) or vidStd_is_rate_6Gb(iVID_STD);
    process(iVID_CLK)
    begin
        if(iVID_CLK'event and iVID_CLK = '1') then
            oHDMI_VID_CLKEN <= iVID_EN;
            if(iVID_EN = '1') then
                if(iBYPASS = '1') then
                    oHDMI_VID_DATA <= iVID_DATA;
                elsif(vid_std_4K = '1') then
                    oHDMI_VID_DATA(11 downto 0) <= iVID_DATA(95 downto 84);
                    oHDMI_VID_DATA(23 downto 12) <= iVID_DATA(83 downto 72);
                    oHDMI_VID_DATA(35 downto 24) <= iVID_DATA(71 downto 60);
                    oHDMI_VID_DATA(47 downto 36) <= iVID_DATA(59 downto 48);
                    oHDMI_VID_DATA(59 downto 48) <= iVID_DATA(47 downto 36);
                    oHDMI_VID_DATA(71 downto 60) <= iVID_DATA(35 downto 24);
                    oHDMI_VID_DATA(83 downto 72) <= iVID_DATA(23 downto 12);
                    oHDMI_VID_DATA(95 downto 84) <= iVID_DATA(11 downto 0);                                   
                elsif(iVID_DIR_R0T1 = '1') then  --sd,hd,3g
                    oHDMI_VID_DATA(11 downto 0)  <= iVID_DATA(19 downto 10) & "00";
                    oHDMI_VID_DATA(23 downto 12) <= iVID_DATA(9 downto 0) & "00";
                elsif(iVID_DIR_R0T1 = '0') then
                    oHDMI_VID_DATA(9 downto 0)   <= iVID_DATA(23 downto 14);
                    oHDMI_VID_DATA(19 downto 10) <= iVID_DATA(11 downto 2);
                end if;            
            end if;
        end if;
    end process;
    
end Behavioral;
