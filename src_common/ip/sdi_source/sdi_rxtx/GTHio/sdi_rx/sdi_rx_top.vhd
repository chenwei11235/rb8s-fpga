--  ----  --------------  ----------  -----------------------------------------------------------
--  Rev   Author          Date        Changes
--  ----  --------------  ----------  -------------------------------------
--  1.1   ZK              2017/02/18    Initial version
--  1.2   LGX             2019/05/31    Support Level B
--  1.3   ZK              2019/06/03    Use pRX_LEVELB_EN to enable threegb_test module
--  ----  --------------  ----------  -----------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

entity sdi_rx_top is
generic(
    pRX_LEVELB_EN   : std_logic := '1'
);
port (
    -- System Clock
    iCLK27Mref      : in    std_logic;                      -- 27M Clock for video detection
    
    -- RX GTP transceiver ports
    iRX_CLK         : in    std_logic;
    iRX_RST         : in    std_logic;                      --actie high
    iRX_DIN         : in    std_logic_vector(19 downto 0);   
    
    iRX_MODE        : in    std_logic_vector(1 downto 0);   --00=HD, 01=SD, 10=3G
    
    -- SD Oversmaple Control
    iSD_RATE        : in    std_logic;
    
    -- Outputs
    oRX_DATA_EN     : out   std_logic;                      -- 148M/74M/27M
    oRX_DATA        : out   std_logic_vector(19 downto 0);
    oRX_PRES        : out   std_logic;
    oRX_STD         : out   std_logic_vector(7 downto 0);
    oRX_LEVELB_DL   : out   std_logic
   );
end sdi_rx_top;

architecture RTL of sdi_rx_top is
	-- Video Bit Reduction
	component BitReduc
	port (
		clk        : in  std_logic;
		RefClkSel  : in  std_logic_vector(2 downto 0);
		Din        : in  std_logic_vector(19 downto 0);
		DinEn      : in  std_logic;
		Dout       : out std_logic_vector(19 downto 0);
		DoutEn     : out std_logic;
		Dbg        : out std_logic_vector(3 downto 0)
	);
	end component;
	-- Video Descrambler
	component Descramb
	port (
		clk    : in  std_logic;
		Din    : in  std_logic_vector (19 downto 0);
		DinEn  : in  std_logic;
		Dout   : out std_logic_vector (19 downto 0)
	);
	end component;
	-- Video Reframer
	component Refrm
	port (
		clk        : in  std_logic;
		Din        : in  std_logic_vector (19 downto 0);
		DinEn      : in  std_logic;
		Dout       : out std_logic_vector (19 downto 0);
		Dbg        : out std_logic_vector(3 downto 0)
	);
	end component;
    -- Video Detection
    component viddet_ip
    generic(
        gSD_RATE_27M  : boolean:=FALSE                      -- set to TRUE if DinEn is 27M for SD 
    );
    port ( 
        Ref27M        : in  std_logic;
        VidClk        : in  std_logic;
        Din           : in  std_logic_vector(19 downto 0);  -- High 10b used in SD
        DinEn         : in  std_logic;                      -- 148M/74M/27M
        Dout          : out std_logic_vector(19 downto 0);
        Std           : out std_logic_vector(7 downto 0);
        EAV           : out std_logic;
        SAV           : out std_logic;
        Vbit          : out std_logic;
        Hbit          : out std_logic;
        Fbit          : out std_logic;
        DLvid         : out std_logic;
        DLvidCh       : out std_logic;
        RefClkSel     : out std_logic_vector(2 downto 0);
        vd_pres       : out std_logic;
        Dbg           : out std_logic_vector (3 downto 0)
    );
    end component;
    
    signal sRefClkSel       : std_logic_vector(2 downto 0);
    
    signal sRXdinEn         : std_logic;
    signal sRXrdctData      : std_logic_vector(19 downto 0);
    signal sRXDescrmbOut    : std_logic_vector(19 downto 0);
    signal sRXRefrmOut      : std_logic_vector(19 downto 0);
    signal sRXRefrmOut_d    : std_logic_vector(19 downto 0);
    signal sRXClk_Cnt       : std_logic_vector(3 downto 0);
    signal sRXSdConvOut     : std_logic_vector(19 downto 0);
    signal sRXSdConvEnOut   : std_logic;

    signal sRXStd           : std_logic_vector(7 downto 0);
    signal sRXpres          : std_logic;
        
    signal sRXlvlbData      : std_logic_vector(19 downto 0);
    signal sRXlvlbEn        : std_logic; 
    signal rx_DL_flag       : std_logic;    
    signal rx_eav           : std_logic;    
    
begin

    --   - RefClkSel(2 downto 1) - 00 = 1G5
    --                           - 01 = 3G0
    --                           - 1X = SD
    --   - RefClkSel(0)          - 1/0 = 148M5/148M3 
    sRefClkSel  <= iSD_RATE & "00"; -- only bit2 is used for oversampling
    
    -- Video Bit Reduction
    RX_BITRDCT: BitReduc
    port map (
    
        clk         => iRX_CLK,
        RefClkSel   => sRefClkSel,
        Din         => iRX_DIN,
        DinEn       => '1',
        Dout        => sRXrdctData,
        DoutEn      => sRXdinEn,
        Dbg         => open
    );

    -- Video Descrambler
    RX_DeScrambler: Descramb
    port map (
        clk         => iRX_CLK,
        Din         => sRXrdctData,
        DinEn       => sRXdinEn,
        Dout        => sRXDescrmbOut
    );

    -- Video Reframer
    RX_Reframer: Refrm
    port map (
        clk         => iRX_CLK,
        Din         => sRXDescrmbOut,
        DinEn       => sRXdinEn,
        Dout        => sRXRefrmOut,
        Dbg         => open
    );   
    
    -- Video Detector Component
    RX_VidDetect: viddet_ip
    generic map(
        gSD_RATE_27M=> FALSE    -- set to TRUE if DinEn is 27M for SD 
        )
    port map (
        Ref27M      => iCLK27Mref,
        VidClk      => iRX_CLK,
        Din         => sRXRefrmOut,
        DinEn       => sRXdinEn,
        Dout        => open,
        Std         => sRXStd,
        EAV         => rx_eav,
        SAV         => open,
        Vbit        => open,
        Hbit        => open,
        Fbit        => open,
        DLvid       => rx_DL_flag,
        DLvidCh     => open,
        RefClkSel   => open,
        vd_pres     => sRXpres,
        Dbg         => open
    );    
    oRX_LEVELB_DL   <= rx_DL_flag;
    
    level_b_module: if pRX_LEVELB_EN='1' generate
        threegb_test_inst : entity work.threegb_test
        generic map(
            pRX_LEVELB_EN   => '1'
        )
        port map(
            vid_clk         => iRX_CLK,
            vid_rst         => iRX_RST,
        
            rx_datain_valid => sRXdinEn,
            rx_datain       => sRXRefrmOut,
            rx_datain_eav   => rx_eav,
            rx_std_phy      => iRX_MODE,
            rx_align_locked => sRXpres,          
            rx_trs_locked   => '1',          
            
            iDL_SEL_MODE    => "10",
            vid_out         => sRXlvlbData, 
            vid_out_en      => sRXlvlbEn,
            
            rx_audio_data   => open,
            rx_audio_ce     => open,
            rx_level_b      => open
        ); 
    end generate level_b_module;
    
    -- Convert SD to 27M Rate
    process(iRX_CLK)
    begin
        if (iRX_CLK'event and iRX_CLK='1') then
            if (sRXdinEn='1') then
                sRXRefrmOut_d   <= sRXRefrmOut;
                sRXClk_Cnt      <= (others=>'0');
            else
                sRXClk_Cnt      <= sRXClk_Cnt + '1';
            end if;
            
            if (iSD_RATE='1') then
                if (sRXClk_Cnt="0001") then
                    sRXSdConvOut    <= sRXRefrmOut_d(9 downto 0) & sRXRefrmOut_d(9 downto 0);
                    sRXSdConvEnOut  <= '1';
                elsif (sRXClk_Cnt="0110") then
                    sRXSdConvOut    <= sRXRefrmOut_d(19 downto 10) & sRXRefrmOut_d(19 downto 10);
                    sRXSdConvEnOut  <= '1';
                else
                    sRXSdConvEnOut  <= '0';
                end if;
            else
                sRXSdConvOut    <= sRXRefrmOut;
                sRXSdConvEnOut  <= sRXdinEn;
            end if;
           
            -- mux out 
            if(rx_DL_flag='0') then
                oRX_DATA_EN <= sRXSdConvEnOut;
                oRX_DATA    <= sRXSdConvOut;
            else                            --level B
                oRX_DATA_EN <= sRXlvlbEn;
                oRX_DATA    <= sRXlvlbData;
            end if;
        end if;
    end process;
    oRX_PRES    <= sRXpres;
    oRX_STD     <= sRXStd;
    
    
end rtl;
