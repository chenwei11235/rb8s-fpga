
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;


entity audfifoX4 is
    generic (
        VENDOR : string := "ANY"
    );
    port (
        iClkIn        : in  std_logic;
        iClkOut       : in  std_logic;
        iAddrIn       : in  std_logic_vector (10 downto 0);
        iAddrOut      : in  std_logic_vector (10 downto 0);
        iDataIn       : in  std_logic_vector (39 downto 0);
        oDataOut      : out std_logic_vector (39 downto 0);
        iWrEn         : in  std_logic;
        iRdEn         : in  std_logic
);
end audfifoX4;


architecture behav of audfifoX4 is

    type D2048x36array is array (0 to 2047) of std_logic_vector(35 downto 0);

    signal sLogic0   : std_logic;
    signal sLogic1   : std_logic;
    signal sVectr0   : std_logic_vector(8 downto 0);
    signal sDataIn   : std_logic_vector(35 downto 0);
    signal sDataOut  : std_logic_vector(35 downto 0);

    -- Generic RAM Block Component
    signal sRAMBLK   : D2048x36array;

    -- XILINX RAM Block Component
    component RAMB16_S9_S9
	port(
        dia   : in std_logic_vector(7 downto 0);
        dipa  : in std_logic_vector(0 downto 0);
        addra : in std_logic_vector(10 downto 0);
        wea   : in std_logic;
        ena   : in std_logic;
        ssra  : in std_logic;
        doa   : out std_logic_vector(7 downto 0);
        dopa  : out std_logic_vector(0 downto 0);
        clka  : in std_logic;
        dib   : in std_logic_vector(7 downto 0);
        dipb  : in std_logic_vector(0 downto 0);
        addrb : in std_logic_vector(10 downto 0);
        web   : in std_logic;
        enb   : in std_logic;
        ssrb  : in std_logic;
        dob   : out std_logic_vector(7 downto 0);
        dopb  : out std_logic_vector(0 downto 0);
        clkb  : in std_logic
    );
    end component;

begin

    -- Default Values
    sLogic0 <= '0';
    sLogic1 <= '1';
    sVectr0 <= (others=>'0');

    -- Input Data Mapping
    sDataIn <= iDataIn(38 downto 30) & iDataIn(28 downto 20) & iDataIn(18 downto 10) & iDataIn(8 downto 0);

    -- Gereric RAM Block
    GEN: if ( VENDOR = "ANY" ) generate
        -- Memory Block Input
        process (iClkIn)
        begin
            if ( iClkIn'event and iClkIn='1' ) then
                if ( iWrEn='1' ) then
                    sRAMBLK(conv_integer(iAddrIn)) <= sDataIn;
                end if;
            end if;
        end process;
        -- Memory Block Output
        process (iClkOut)
        begin
            if ( iClkOut'event and iClkOut='1' ) then
                if ( iRdEn='1' ) then
                    sDataOut <= sRAMBLK(conv_integer(iAddrOut));
                end if;
            end if;
        end process;
    end generate GEN;


    -- Xilinx RAM Block
    XIL: if ( VENDOR = "XILINX" ) generate
        MemWrd0: RAMB16_S9_S9
        port map (
            dia   => sDataIn(7 downto 0),
            dipa  => sDataIn(8 downto 8),
            addra => iAddrIn,
            wea   => iWrEn,
            ena   => sLogic1,
            ssra  => sLogic0,
            doa   => open,
            dopa  => open,
            clka  => iClkIn,
            dib   => sVectr0(7 downto 0),
            dipb  => sVectr0(8 downto 8),
            addrb => iAddrOut,
            web   => sLogic0,
            enb   => iRdEn,
            ssrb  => sLogic0,
            dob   => sDataOut(7 downto 0),
            dopb  => sDataOut(8 downto 8),
            clkb  => iClkOut
        );
        MemWrd1: RAMB16_S9_S9
        port map (
            dia   => sDataIn(16 downto 9),
            dipa  => sDataIn(17 downto 17),
            addra => iAddrIn,
            wea   => iWrEn,
            ena   => sLogic1,
            ssra  => sLogic0,
            doa   => open,
            dopa  => open,
            clka  => iClkIn,
            dib   => sVectr0(7 downto 0),
            dipb  => sVectr0(8 downto 8),
            addrb => iAddrOut,
            web   => sLogic0,
            enb   => iRdEn,
            ssrb  => sLogic0,
            dob   => sDataOut(16 downto 9),
            dopb  => sDataOut(17 downto 17),
            clkb  => iClkOut
        );
        MemWrd2: RAMB16_S9_S9
        port map (
            dia   => sDataIn(25 downto 18),
            dipa  => sDataIn(26 downto 26),
            addra => iAddrIn,
            wea   => iWrEn,
            ena   => sLogic1,
            ssra  => sLogic0,
            doa   => open,
            dopa  => open,
            clka  => iClkIn,
            dib   => sVectr0(7 downto 0),
            dipb  => sVectr0(8 downto 8),
            addrb => iAddrOut,
            web   => sLogic0,
            enb   => iRdEn,
            ssrb  => sLogic0,
            dob   => sDataOut(25 downto 18),
            dopb  => sDataOut(26 downto 26),
            clkb  => iClkOut
        );
        MemWrd3: RAMB16_S9_S9
        port map (
            dia   => sDataIn(34 downto 27),
            dipa  => sDataIn(35 downto 35),
            addra => iAddrIn,
            wea   => iWrEn,
            ena   => sLogic1,
            ssra  => sLogic0,
            doa   => open,
            dopa  => open,
            clka  => iClkIn,
            dib   => sVectr0(7 downto 0),
            dipb  => sVectr0(8 downto 8),
            addrb => iAddrOut,
            web   => sLogic0,
            enb   => iRdEn,
            ssrb  => sLogic0,
            dob   => sDataOut(34 downto 27),
            dopb  => sDataOut(35 downto 35),
            clkb  => iClkOut
        );
    end generate XIL;
    
    -- Output Data Mapping
    oDataOut(9 downto 0)    <= not(sDataOut(8)) & sDataOut(8 downto 0);
    oDataOut(19 downto 10)  <= not(sDataOut(17)) & sDataOut(17 downto 9);
    oDataOut(29 downto 20)  <= not(sDataOut(26)) & sDataOut(26 downto 18);
    oDataOut(39 downto 30)  <= not(sDataOut(35)) & sDataOut(35 downto 27);

end behav;

