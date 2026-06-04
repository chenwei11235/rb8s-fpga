
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

package AudEmb3Gpkg is

    -- Input Embedder Control Record
    type AudEmb3GctrlRec is record
        EmbChEn          : std_logic_vector(1 downto 0);   -- d1=AES2 enable; d0=AES1 enable ( 00 disables group embedding) 
        EmbMode          : std_logic_vector(1 downto 0);   -- 00=Off / 01=Append / 10=Overwrite / 11=Auto
        EmbExtd          : std_logic;                      -- 0=Disable/1=Enable Extended Packet for 270 Mb/s
        EmbdlyEn         : std_logic;                      -- Ctrl Packet Audio Delay Enabled (Control Packet not inserted for 270 Mb/s)
        EmbCh0dly        : std_logic_vector(25 downto 0);  -- Ctrl Packet AES 0 Audio Delay wrt Video
        EmbCh1dly        : std_logic_vector(25 downto 0);  -- Ctrl Packet AES 1 Audio Delay wrt Video
    end record;

    -- Output Embedder Status Record
    type AudEmb3GstatRec is record
        EmbPres          : std_logic_vector(2 downto 0);   -- d2=data pkt; d1=extnd pkt; d0=ctrl pkt present at input
        EmbDlbyEch0Line  : std_logic_vector(10 downto 0);  -- Dolby E Packet Start Line Number, AES1
        EmbDlbyEch1Line  : std_logic_vector(10 downto 0);  -- Dolby E Packet Start Line Number, AES2
        AppErr           : std_logic;                      -- Append Error
        OvrWrErr         : std_logic;                      -- OverWrite Error
        RdBuffErr        : std_logic;                      -- Audio Output Buffer Error
    end record;

    -- Input/Output Array Definintions
    type audemb3GctrlArray  is array (0 to 3) of AudEmb3GctrlRec;
    type audemb3GstatArray  is array (0 to 3) of AudEmb3GstatRec;


end AudEmb3Gpkg;



