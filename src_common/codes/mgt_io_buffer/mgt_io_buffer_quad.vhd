-----------------------------------------------------------------------------------------
-- Description
--  
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  ZK      2017/12/12  Initial Draft
-- 1.2  ZK      2017/12/15  Add oMGTREFCLK_O
-----------------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

library UNISIM;
use UNISIM.VComponents.all;

entity mgt_io_buffer_quad is
generic(
    gBUFIO_MGT_CLK  : std_logic_vector(1 downto 0):="00";
    gBUFIO_MGT_RX   : std_logic_vector(3 downto 0):="0000";
    gBUFIO_MGT_TX   : std_logic_vector(3 downto 0):="0000"
    );
port (
    iMGTREFCLKP     : in    std_logic_vector(1 downto 0);
    iMGTREFCLKN     : in    std_logic_vector(1 downto 0);
    iMGTHRXP        : in    std_logic_vector(3 downto 0);
    iMGTHRXN        : in    std_logic_vector(3 downto 0);
    oMGTHTXP        : out   std_logic_vector(3 downto 0);
    oMGTHTXN        : out   std_logic_vector(3 downto 0);
    -- reference clock bufds output
    oMGTREFCLK_O    : out   std_logic_vector(1 downto 0)
);
end mgt_io_buffer_quad;

architecture RTL of mgt_io_buffer_quad is
    
    signal mgtrefclk    : std_logic_vector(1 downto 0);
    signal mgtrx        : std_logic_vector(3 downto 0);
    
    component GTHE3_CHANNEL
    port (
        CFGRESET            : in    std_logic;
        CLKRSVD0            : in    std_logic;
        CLKRSVD1            : in    std_logic;
        CPLLLOCKDETCLK      : out   std_logic;
        CPLLLOCKEN          : in    std_logic;
        CPLLPD              : out   std_logic;
        CPLLREFCLKSEL       : in    std_logic_vector(2 downto 0);
        CPLLRESET           : out   std_logic;
        DMONFIFORESET       : out   std_logic;
        DMONITORCLK         : out   std_logic;
        DRPADDR             : in    std_logic_vector(8 downto 0);
        DRPCLK              : in    std_logic;
        DRPDI               : in    std_logic_vector(15 downto 0);
        DRPEN               : in    std_logic;
        DRPWE               : in    std_logic;
        EVODDPHICALDONE     : out   std_logic;
        EVODDPHICALSTART    : in    std_logic;
        EVODDPHIDRDEN       : in    std_logic;
        EVODDPHIDWREN       : in    std_logic;
        EVODDPHIXRDEN       : in    std_logic;
        EVODDPHIXWREN       : in    std_logic;
        EYESCANMODE         : in    std_logic;
        EYESCANRESET        : in    std_logic;
        EYESCANTRIGGER      : in    std_logic;
        GTGREFCLK           : in    std_logic;
        GTHRXN              : in    std_logic;
        GTHRXP              : in    std_logic;
        GTNORTHREFCLK0      : in    std_logic;
        GTNORTHREFCLK1      : in    std_logic;
        GTREFCLK0           : in    std_logic;
        GTREFCLK1           : in    std_logic;
        GTRESETSEL          : in    std_logic;
        GTRSVD              : in    std_logic_vector(15 downto 0);
        GTRXRESET           : in    std_logic;
        GTSOUTHREFCLK0      : in    std_logic;
        GTSOUTHREFCLK1      : in    std_logic;
        GTTXRESET           : in    std_logic;
        LOOPBACK            : in    std_logic_vector(2 downto 0);
        LPBKRXTXSEREN       : in    std_logic;
        LPBKTXRXSEREN       : in    std_logic;
        PCIEEQRXEQADAPTDONE : out   std_logic;
        PCIERSTIDLE         : out   std_logic;
        PCIERSTTXSYNCSTART  : in    std_logic;
        PCIEUSERRATEDONE    : out   std_logic;
        PCSRSVDIN           : in    std_logic_vector(15 downto 0);
        PCSRSVDIN2          : in    std_logic_vector(4 downto 0);
        PMARSVDIN           : in    std_logic_vector(4 downto 0);
        QPLL0CLK            : out   std_logic;
        QPLL0REFCLK         : out   std_logic;
        QPLL1CLK            : out   std_logic;
        QPLL1REFCLK         : out   std_logic;
        RESETOVRD           : out   std_logic;
        RSTCLKENTX          : out   std_logic;
        RX8B10BEN           : in    std_logic;
        RXBUFRESET          : in    std_logic;
        RXCDRFREQRESET      : in    std_logic;
        RXCDRHOLD           : in    std_logic;
        RXCDROVRDEN         : in    std_logic;
        RXCDRRESET          : in    std_logic;
        RXCDRRESETRSV       : in    std_logic;
        RXCHBONDEN          : in    std_logic;
        RXCHBONDI           : in    std_logic_vector(4 downto 0);
        RXCHBONDLEVEL       : in    std_logic_vector(2 downto 0);
        RXCHBONDMASTER      : in    std_logic;
        RXCHBONDSLAVE       : in    std_logic;
        RXCOMMADETEN        : in    std_logic;
        RXDFEAGCCTRL        : in    std_logic_vector(1 downto 0);
        RXDFEAGCHOLD        : in    std_logic;
        RXDFEAGCOVRDEN      : in    std_logic;
        RXDFELFHOLD         : in    std_logic;
        RXDFELFOVRDEN       : in    std_logic;
        RXDFELPMRESET       : in    std_logic;
        RXDFETAP10HOLD      : in    std_logic;
        RXDFETAP10OVRDEN    : in    std_logic;
        RXDFETAP11HOLD      : in    std_logic;
        RXDFETAP11OVRDEN    : in    std_logic;
        RXDFETAP12HOLD      : in    std_logic;
        RXDFETAP12OVRDEN    : in    std_logic;
        RXDFETAP13HOLD      : in    std_logic;
        RXDFETAP13OVRDEN    : in    std_logic;
        RXDFETAP14HOLD      : in    std_logic;
        RXDFETAP14OVRDEN    : in    std_logic;
        RXDFETAP15HOLD      : in    std_logic;
        RXDFETAP15OVRDEN    : in    std_logic;
        RXDFETAP2HOLD       : in    std_logic;
        RXDFETAP2OVRDEN     : in    std_logic;
        RXDFETAP3HOLD       : in    std_logic;
        RXDFETAP3OVRDEN     : in    std_logic;
        RXDFETAP4HOLD       : in    std_logic;
        RXDFETAP4OVRDEN     : in    std_logic;
        RXDFETAP5HOLD       : in    std_logic;
        RXDFETAP5OVRDEN     : in    std_logic;
        RXDFETAP6HOLD       : in    std_logic;
        RXDFETAP6OVRDEN     : in    std_logic;
        RXDFETAP7HOLD       : in    std_logic;
        RXDFETAP7OVRDEN     : in    std_logic;
        RXDFETAP8HOLD       : in    std_logic;
        RXDFETAP8OVRDEN     : in    std_logic;
        RXDFETAP9HOLD       : in    std_logic;
        RXDFETAP9OVRDEN     : in    std_logic;
        RXDFEUTHOLD         : in    std_logic;
        RXDFEUTOVRDEN       : in    std_logic;
        RXDFEVPHOLD         : in    std_logic;
        RXDFEVPOVRDEN       : in    std_logic;
        RXDFEVSEN           : in    std_logic;
        RXDFEXYDEN          : in    std_logic;
        RXDLYBYPASS         : in    std_logic;
        RXDLYEN             : in    std_logic;
        RXDLYOVRDEN         : in    std_logic;
        RXDLYSRESET         : in    std_logic;
        RXELECIDLEMODE      : out   std_logic_vector(1 downto 0);
        RXGEARBOXSLIP       : out   std_logic;
        RXLATCLK            : out   std_logic;
        RXLPMEN             : in    std_logic;
        RXLPMGCHOLD         : in    std_logic;
        RXLPMGCOVRDEN       : in    std_logic;
        RXLPMHFHOLD         : in    std_logic;
        RXLPMHFOVRDEN       : in    std_logic;
        RXLPMLFHOLD         : in    std_logic;
        RXLPMLFKLOVRDEN     : in    std_logic;
        RXLPMOSHOLD         : in    std_logic;
        RXLPMOSOVRDEN       : in    std_logic;
        RXMCOMMAALIGNEN     : in    std_logic;
        RXMONITORSEL        : in    std_logic_vector(1 downto 0);
        RXOOBRESET          : in    std_logic;
        RXOSCALRESET        : in    std_logic;
        RXOSHOLD            : in    std_logic;
        RXOSINTCFG          : in    std_logic_vector(3 downto 0);
        RXOSINTEN           : in    std_logic;
        RXOSINTHOLD         : in    std_logic;
        RXOSINTOVRDEN       : in    std_logic;
        RXOSINTSTROBE       : in    std_logic;
        RXOSINTTESTOVRDEN   : in    std_logic;
        RXOSOVRDEN          : in    std_logic;
        RXOUTCLKSEL         : in    std_logic_vector(2 downto 0);
        RXPCOMMAALIGNEN     : in    std_logic;
        RXPCSRESET          : in    std_logic;
        RXPD                : in    std_logic_vector(1 downto 0);
        RXPHALIGN           : in    std_logic;
        RXPHALIGNEN         : in    std_logic;
        RXPHDLYPD           : in    std_logic;
        RXPHDLYRESET        : in    std_logic;
        RXPHOVRDEN          : in    std_logic;
        RXPLLCLKSEL         : in    std_logic_vector(1 downto 0);
        RXPMARESET          : in    std_logic;
        RXPOLARITY          : in    std_logic;
        RXPRBSCNTRESET      : in    std_logic;
        RXPRBSSEL           : in    std_logic_vector(3 downto 0);
        RXPROGDIVRESET      : in    std_logic;
        RXQPIEN             : in    std_logic;
        RXRATE              : in    std_logic_vector(2 downto 0);
        RXRATEMODE          : out   std_logic;
        RXSLIDE             : out   std_logic;
        RXSLIPOUTCLK        : out   std_logic;
        RXSLIPPMA           : out   std_logic;
        RXSYNCALLIN         : out   std_logic;
        RXSYNCIN            : out   std_logic;
        RXSYNCMODE          : out   std_logic;
        RXSYSCLKSEL         : in    std_logic_vector(1 downto 0);
        RXUSERRDY           : out   std_logic;
        RXUSRCLK            : out   std_logic;
        RXUSRCLK2           : out   std_logic;
        SIGVALIDCLK         : out   std_logic;
        TSTIN               : in    std_logic_vector(19 downto 0);
        TX8B10BBYPASS       : in    std_logic_vector(7 downto 0);
        TX8B10BEN           : in    std_logic;
        TXBUFDIFFCTRL       : in    std_logic_vector(2 downto 0);
        TXCOMINIT           : out   std_logic;
        TXCOMSAS            : out   std_logic;
        TXCOMWAKE           : out   std_logic;
        TXCTRL0             : in    std_logic_vector(15 downto 0);
        TXCTRL1             : in    std_logic_vector(15 downto 0);
        TXCTRL2             : in    std_logic_vector(7 downto 0);
        TXDATA              : in    std_logic_vector(127 downto 0);
        TXDATAEXTENDRSVD    : in    std_logic_vector(7 downto 0);
        TXDEEMPH            : out   std_logic;
        TXDETECTRX          : out   std_logic;
        TXDIFFCTRL          : in    std_logic_vector(3 downto 0);
        TXDIFFPD            : in    std_logic;
        TXDLYBYPASS         : in    std_logic;
        TXDLYEN             : in    std_logic;
        TXDLYHOLD           : in    std_logic;
        TXDLYOVRDEN         : in    std_logic;
        TXDLYSRESET         : in    std_logic;
        TXDLYUPDOWN         : out   std_logic;
        TXELECIDLE          : out   std_logic;
        TXHEADER            : in    std_logic_vector(5 downto 0);
        TXINHIBIT           : out   std_logic;
        TXLATCLK            : out   std_logic;
        TXMAINCURSOR        : in    std_logic_vector(6 downto 0);
        TXMARGIN            : in    std_logic_vector(2 downto 0);
        TXOUTCLKSEL         : in    std_logic_vector(2 downto 0);
        TXPCSRESET          : in    std_logic;
        TXPD                : in    std_logic_vector(1 downto 0);
        TXPDELECIDLEMODE    : out   std_logic;
        TXPHALIGN           : out   std_logic;
        TXPHALIGNEN         : in    std_logic;
        TXPHDLYPD           : out   std_logic;
        TXPHDLYRESET        : in    std_logic;
        TXPHDLYTSTCLK       : out   std_logic;
        TXPHINIT            : out   std_logic;
        TXPHOVRDEN          : in    std_logic;
        TXPIPPMEN           : in    std_logic;
        TXPIPPMOVRDEN       : in    std_logic;
        TXPIPPMPD           : out   std_logic;
        TXPIPPMSEL          : out   std_logic;
        TXPIPPMSTEPSIZE     : in    std_logic_vector(4 downto 0);
        TXPISOPD            : in    std_logic;
        TXPLLCLKSEL         : in    std_logic_vector(1 downto 0);
        TXPMARESET          : in    std_logic;
        TXPOLARITY          : in    std_logic;
        TXPOSTCURSOR        : in    std_logic_vector(4 downto 0);
        TXPOSTCURSORINV     : out   std_logic;
        TXPRBSFORCEERR      : out   std_logic;
        TXPRBSSEL           : in    std_logic_vector(3 downto 0);
        TXPRECURSOR         : in    std_logic_vector(4 downto 0);
        TXPRECURSORINV      : in    std_logic;
        TXPROGDIVRESET      : in    std_logic;
        TXQPIBIASEN         : in    std_logic;
        TXQPISTRONGPDOWN    : in    std_logic;
        TXQPIWEAKPUP        : out   std_logic;
        TXRATE              : in    std_logic_vector(2 downto 0);
        TXRATEMODE          : out   std_logic;
        TXSEQUENCE          : in    std_logic_vector(6 downto 0);
        TXSWING             : in    std_logic;
        TXSYNCALLIN         : in    std_logic;
        TXSYNCIN            : in    std_logic;
        TXSYNCMODE          : in    std_logic;
        TXSYSCLKSEL         : in    std_logic_vector(1 downto 0);
        TXUSERRDY           : out   std_logic;
        TXUSRCLK            : in    std_logic;
        TXUSRCLK2           : in    std_logic;
        
        BUFGTCE             : out   std_logic_vector(2 downto 0);
        BUFGTCEMASK         : out   std_logic_vector(2 downto 0);
        BUFGTDIV            : out   std_logic_vector(8 downto 0);
        BUFGTRESET          : out   std_logic_vector(2 downto 0);
        BUFGTRSTMASK        : out   std_logic_vector(2 downto 0);
        CPLLFBCLKLOST       : out   std_logic;
        CPLLLOCK            : out   std_logic;
        CPLLREFCLKLOST      : out   std_logic;
        DMONITOROUT         : out   std_logic_vector(16 downto 0);
        DRPDO               : out   std_logic_vector(15 downto 0);
        DRPRDY              : out   std_logic;
        EYESCANDATAERROR    : out   std_logic;
        GTHTXN              : out   std_logic;
        GTHTXP              : out   std_logic;
        GTPOWERGOOD         : out   std_logic;
        GTREFCLKMONITOR     : out   std_logic;
        PCIERATEGEN3        : out   std_logic;
        PCIERATEIDLE        : out   std_logic;
        PCIERATEQPLLPD      : out   std_logic_vector(1 downto 0);
        PCIERATEQPLLRESET   : out   std_logic_vector(1 downto 0);
        PCIESYNCTXSYNCDONE  : out   std_logic;
        PCIEUSERGEN3RDY     : out   std_logic;
        PCIEUSERPHYSTATUSRST: out   std_logic;
        PCIEUSERRATESTART   : out   std_logic;
        PCSRSVDOUT          : out   std_logic_vector(11 downto 0);
        PHYSTATUS           : out   std_logic;
        PINRSRVDAS          : out   std_logic_vector(7 downto 0);
        RESETEXCEPTION      : out   std_logic;
        RXBUFSTATUS         : out   std_logic_vector(2 downto 0);
        RXBYTEISALIGNED     : out   std_logic;
        RXBYTEREALIGN       : out   std_logic;
        RXCDRLOCK           : out   std_logic;
        RXCDRPHDONE         : out   std_logic;
        RXCHANBONDSEQ       : out   std_logic;
        RXCHANISALIGNED     : out   std_logic;
        RXCHANREALIGN       : out   std_logic;
        RXCHBONDO           : out   std_logic_vector(4 downto 0);
        RXCLKCORCNT         : out   std_logic_vector(1 downto 0);
        RXCOMINITDET        : out   std_logic;
        RXCOMMADET          : out   std_logic;
        RXCOMSASDET         : out   std_logic;
        RXCOMWAKEDET        : out   std_logic;
        RXCTRL0             : out   std_logic_vector(15 downto 0);
        RXCTRL1             : out   std_logic_vector(15 downto 0);
        RXCTRL2             : out   std_logic_vector(7 downto 0);
        RXCTRL3             : out   std_logic_vector(7 downto 0);
        RXDATA              : out   std_logic_vector(127 downto 0);
        RXDATAEXTENDRSVD    : in    std_logic_vector(7 downto 0);
        RXDATAVALID         : out   std_logic_vector(1 downto 0);
        RXDLYSRESETDONE     : out   std_logic;
        RXELECIDLE          : out   std_logic;
        RXHEADER            : out   std_logic_vector(5 downto 0);
        RXHEADERVALID       : out   std_logic_vector(1 downto 0);
        RXMONITOROUT        : out   std_logic_vector(6 downto 0);
        RXOSINTDONE         : out   std_logic;
        RXOSINTSTARTED      : out   std_logic;
        RXOSINTSTROBEDONE   : out   std_logic;
        RXOSINTSTROBESTARTED: out   std_logic;
        RXOUTCLK            : out   std_logic;
        RXOUTCLKFABRIC      : out   std_logic;
        RXOUTCLKPCS         : out   std_logic;
        RXPHALIGNDONE       : out   std_logic;
        RXPHALIGNERR        : out   std_logic;
        RXPMARESETDONE      : out   std_logic;
        RXPRBSERR           : out   std_logic;
        RXPRBSLOCKED        : out   std_logic;
        RXPRGDIVRESETDONE   : out   std_logic;
        RXQPISENN           : out   std_logic;
        RXQPISENP           : out   std_logic;
        RXRATEDONE          : out   std_logic;
        RXRECCLKOUT         : out   std_logic;
        RXRESETDONE         : out   std_logic;
        RXSLIDERDY          : out   std_logic;
        RXSLIPDONE          : out   std_logic;
        RXSLIPOUTCLKRDY     : out   std_logic;
        RXSLIPPMARDY        : out   std_logic;
        RXSTARTOFSEQ        : out   std_logic_vector(1 downto 0);
        RXSTATUS            : out   std_logic_vector(2 downto 0);
        RXSYNCDONE          : out   std_logic;
        RXSYNCOUT           : out   std_logic;
        RXVALID             : out   std_logic;
        TXBUFSTATUS         : out   std_logic_vector(1 downto 0);
        TXCOMFINISH         : out   std_logic;
        TXDLYSRESETDONE     : out   std_logic;
        TXOUTCLK            : out   std_logic;
        TXOUTCLKFABRIC      : out   std_logic;
        TXOUTCLKPCS         : out   std_logic;
        TXPHALIGNDONE       : out   std_logic;
        TXPHINITDONE        : out   std_logic;
        TXPMARESETDONE      : out   std_logic;
        TXPRGDIVRESETDONE   : out   std_logic;
        TXQPISENN           : out   std_logic;
        TXQPISENP           : out   std_logic;
        TXRATEDONE          : out   std_logic;
        TXRESETDONE         : out   std_logic;
        TXSYNCDONE          : out   std_logic;
        TXSYNCOUT           : out   std_logic
    );
    end component;
            
begin

    bufio_clk_grp: for i in 0 to 1 generate
    bufio_clk_set: if (gBUFIO_MGT_CLK(i)='1') generate
        ibuf_refclk : IBUFDS_GTE3 
        port map(
            O       => mgtrefclk(i),
            ODIV2   => open,
            I       => iMGTREFCLKP(i),
            IB      => iMGTREFCLKN(i),
            CEB     => '0'
        );
        oMGTREFCLK_O(i) <= mgtrefclk(i);
    end generate bufio_clk_set;
    end generate bufio_clk_grp;
    
    bufio_grp: for i in 0 to 3 generate
    bufio_channel: if (gBUFIO_MGT_RX(i)='1' or gBUFIO_MGT_TX(i)='1') generate
    
        GTHE3_CHANNEL_INST: GTHE3_CHANNEL
        port map(
            CFGRESET                => '1',
            CLKRSVD0                => '0',
            CLKRSVD1                => '0',
            CPLLLOCKDETCLK          => open,
            CPLLLOCKEN              => '0',
            CPLLPD                  => open,
            CPLLREFCLKSEL           => (others=>'0'),
            CPLLRESET               => open,
            DMONFIFORESET           => open,
            DMONITORCLK             => open,
            DRPADDR                 => (others=>'0'),
            DRPCLK                  => '0',
            DRPDI                   => (others=>'0'),
            DRPEN                   => '0',
            DRPWE                   => '0',
            EVODDPHICALDONE         => open,
            EVODDPHICALSTART        => '0',
            EVODDPHIDRDEN           => '0',
            EVODDPHIDWREN           => '0',
            EVODDPHIXRDEN           => '0',
            EVODDPHIXWREN           => '0',
            EYESCANMODE             => '0',
            EYESCANRESET            => '0',
            EYESCANTRIGGER          => '0',
            GTGREFCLK               => '0',
            GTHRXN                  => iMGTHRXN(i),
            GTHRXP                  => iMGTHRXP(i),
            GTNORTHREFCLK0          => '0',
            GTNORTHREFCLK1          => '0',
            GTREFCLK0               => mgtrefclk(0),
            GTREFCLK1               => mgtrefclk(1),
            GTRESETSEL              => '0',
            GTRSVD                  => (others=>'0'),
            GTRXRESET               => '1',
            GTSOUTHREFCLK0          => '0',
            GTSOUTHREFCLK1          => '0',
            GTTXRESET               => '1',
            LOOPBACK                => (others=>'0'),
            LPBKRXTXSEREN           => '0',
            LPBKTXRXSEREN           => '0',
            PCIEEQRXEQADAPTDONE     => open,
            PCIERSTIDLE             => open,
            PCIERSTTXSYNCSTART      => '0',
            PCIEUSERRATEDONE        => open,
            PCSRSVDIN               => (others=>'0'),
            PCSRSVDIN2              => (others=>'0'),
            PMARSVDIN               => (others=>'0'),
            QPLL0CLK                => open,
            QPLL0REFCLK             => open,
            QPLL1CLK                => open,
            QPLL1REFCLK             => open,
            RESETOVRD               => open,
            RSTCLKENTX              => open,
            RX8B10BEN               => '0',
            RXBUFRESET              => '0',
            RXCDRFREQRESET          => '0',
            RXCDRHOLD               => '0',
            RXCDROVRDEN             => '0',
            RXCDRRESET              => '0',
            RXCDRRESETRSV           => '0',
            RXCHBONDEN              => '0',
            RXCHBONDI               => (others=>'0'),
            RXCHBONDLEVEL           => (others=>'0'),
            RXCHBONDMASTER          => '0',
            RXCHBONDSLAVE           => '0',
            RXCOMMADETEN            => '0',
            RXDFEAGCCTRL            => (others=>'0'),
            RXDFEAGCHOLD            => '0',
            RXDFEAGCOVRDEN          => '0',
            RXDFELFHOLD             => '0',
            RXDFELFOVRDEN           => '0',
            RXDFELPMRESET           => '0',
            RXDFETAP10HOLD          => '0',
            RXDFETAP10OVRDEN        => '0',
            RXDFETAP11HOLD          => '0',
            RXDFETAP11OVRDEN        => '0',
            RXDFETAP12HOLD          => '0',
            RXDFETAP12OVRDEN        => '0',
            RXDFETAP13HOLD          => '0',
            RXDFETAP13OVRDEN        => '0',
            RXDFETAP14HOLD          => '0',
            RXDFETAP14OVRDEN        => '0',
            RXDFETAP15HOLD          => '0',
            RXDFETAP15OVRDEN        => '0',
            RXDFETAP2HOLD           => '0',
            RXDFETAP2OVRDEN         => '0',
            RXDFETAP3HOLD           => '0',
            RXDFETAP3OVRDEN         => '0',
            RXDFETAP4HOLD           => '0',
            RXDFETAP4OVRDEN         => '0',
            RXDFETAP5HOLD           => '0',
            RXDFETAP5OVRDEN         => '0',
            RXDFETAP6HOLD           => '0',
            RXDFETAP6OVRDEN         => '0',
            RXDFETAP7HOLD           => '0',
            RXDFETAP7OVRDEN         => '0',
            RXDFETAP8HOLD           => '0',
            RXDFETAP8OVRDEN         => '0',
            RXDFETAP9HOLD           => '0',
            RXDFETAP9OVRDEN         => '0',
            RXDFEUTHOLD             => '0',
            RXDFEUTOVRDEN           => '0',
            RXDFEVPHOLD             => '0',
            RXDFEVPOVRDEN           => '0',
            RXDFEVSEN               => '0',
            RXDFEXYDEN              => '0',
            RXDLYBYPASS             => '0',
            RXDLYEN                 => '0',
            RXDLYOVRDEN             => '0',
            RXDLYSRESET             => '0',
            RXELECIDLEMODE          => open,
            RXGEARBOXSLIP           => open,
            RXLATCLK                => open,
            RXLPMEN                 => '0',
            RXLPMGCHOLD             => '0',
            RXLPMGCOVRDEN           => '0',
            RXLPMHFHOLD             => '0',
            RXLPMHFOVRDEN           => '0',
            RXLPMLFHOLD             => '0',
            RXLPMLFKLOVRDEN         => '0',
            RXLPMOSHOLD             => '0',
            RXLPMOSOVRDEN           => '0',
            RXMCOMMAALIGNEN         => '0',
            RXMONITORSEL            => (others=>'0'),
            RXOOBRESET              => '0',
            RXOSCALRESET            => '0',
            RXOSHOLD                => '0',
            RXOSINTCFG              => (others=>'0'),
            RXOSINTEN               => '0',
            RXOSINTHOLD             => '0',
            RXOSINTOVRDEN           => '0',
            RXOSINTSTROBE           => '0',
            RXOSINTTESTOVRDEN       => '0',
            RXOSOVRDEN              => '0',
            RXOUTCLKSEL             => (others=>'0'),
            RXPCOMMAALIGNEN         => '0',
            RXPCSRESET              => '0',
            RXPD                    => (others=>'1'),
            RXPHALIGN               => '0',
            RXPHALIGNEN             => '0',
            RXPHDLYPD               => '0',
            RXPHDLYRESET            => '0',
            RXPHOVRDEN              => '0',
            RXPLLCLKSEL             => (others=>'0'),
            RXPMARESET              => '0',
            RXPOLARITY              => '0',
            RXPRBSCNTRESET          => '0',
            RXPRBSSEL               => (others=>'0'),
            RXPROGDIVRESET          => '0',
            RXQPIEN                 => '0',
            RXRATE                  => (others=>'0'),
            RXRATEMODE              => open,
            RXSLIDE                 => open,
            RXSLIPOUTCLK            => open,
            RXSLIPPMA               => open,
            RXSYNCALLIN             => open,
            RXSYNCIN                => open,
            RXSYNCMODE              => open,
            RXSYSCLKSEL             => (others=>'0'),
            RXUSERRDY               => open,
            RXUSRCLK                => open,
            RXUSRCLK2               => open,
            SIGVALIDCLK             => open,
            TSTIN                   => (others=>'0'),
            TX8B10BBYPASS           => (others=>'0'),
            TX8B10BEN               => '0',
            TXBUFDIFFCTRL           => (others=>'0'),
            TXCOMINIT               => open,
            TXCOMSAS                => open,
            TXCOMWAKE               => open,
            TXCTRL0                 => (others=>'0'),
            TXCTRL1                 => (others=>'0'),
            TXCTRL2                 => (others=>'0'),
            TXDATA                  => (others=>'0'),
            TXDATAEXTENDRSVD        => (others=>'0'),
            TXDEEMPH                => open,
            TXDETECTRX              => open,
            TXDIFFCTRL              => (others=>'0'),
            TXDIFFPD                => '0',
            TXDLYBYPASS             => '0',
            TXDLYEN                 => '0',
            TXDLYHOLD               => '0',
            TXDLYOVRDEN             => '0',
            TXDLYSRESET             => '0',
            TXDLYUPDOWN             => open,
            TXELECIDLE              => open,
            TXHEADER                => (others=>'0'),
            TXINHIBIT               => open,
            TXLATCLK                => open,
            TXMAINCURSOR            => (others=>'0'),
            TXMARGIN                => (others=>'0'),
            TXOUTCLKSEL             => (others=>'0'),
            TXPCSRESET              => '0',
            TXPD                    => (others=>'1'),
            TXPDELECIDLEMODE        => open,
            TXPHALIGN               => open,
            TXPHALIGNEN             => '0',
            TXPHDLYPD               => open,
            TXPHDLYRESET            => '0',
            TXPHDLYTSTCLK           => open,
            TXPHINIT                => open,
            TXPHOVRDEN              => '0',
            TXPIPPMEN               => '0',
            TXPIPPMOVRDEN           => '0',
            TXPIPPMPD               => open,
            TXPIPPMSEL              => open,
            TXPIPPMSTEPSIZE         => (others=>'0'),
            TXPISOPD                => '0',
            TXPLLCLKSEL             => (others=>'0'),
            TXPMARESET              => '0',
            TXPOLARITY              => '0',
            TXPOSTCURSOR            => (others=>'0'),
            TXPOSTCURSORINV         => open,
            TXPRBSFORCEERR          => open,
            TXPRBSSEL               => (others=>'0'),
            TXPRECURSOR             => (others=>'0'),
            TXPRECURSORINV          => '0',
            TXPROGDIVRESET          => '0',
            TXQPIBIASEN             => '0',
            TXQPISTRONGPDOWN        => '0',
            TXQPIWEAKPUP            => open,
            TXRATE                  => (others=>'0'),
            TXRATEMODE              => open,
            TXSEQUENCE              => (others=>'0'),
            TXSWING                 => '0',
            TXSYNCALLIN             => '0',
            TXSYNCIN                => '0',
            TXSYNCMODE              => '0',
            TXSYSCLKSEL             => (others=>'0'),
            TXUSERRDY               => open,
            TXUSRCLK                => '0',
            TXUSRCLK2               => '0',
   
            BUFGTCE                 => open,
            BUFGTCEMASK             => open,
            BUFGTDIV                => open,
            BUFGTRESET              => open,
            BUFGTRSTMASK            => open,
            CPLLFBCLKLOST           => open,
            CPLLLOCK                => open,
            CPLLREFCLKLOST          => open,
            DMONITOROUT             => open,
            DRPDO                   => open,
            DRPRDY                  => open,
            EYESCANDATAERROR        => open,
            GTHTXN                  => oMGTHTXN(i),
            GTHTXP                  => oMGTHTXP(i),
            GTPOWERGOOD             => open,
            GTREFCLKMONITOR         => open,
            PCIERATEGEN3            => open,
            PCIERATEIDLE            => open,
            PCIERATEQPLLPD          => open,
            PCIERATEQPLLRESET       => open,
            PCIESYNCTXSYNCDONE      => open,
            PCIEUSERGEN3RDY         => open,
            PCIEUSERPHYSTATUSRST    => open,
            PCIEUSERRATESTART       => open,
            PCSRSVDOUT              => open,
            PHYSTATUS               => open,
            PINRSRVDAS              => open,
            RESETEXCEPTION          => open,
            RXBUFSTATUS             => open,
            RXBYTEISALIGNED         => open,
            RXBYTEREALIGN           => open,
            RXCDRLOCK               => open,
            RXCDRPHDONE             => open,
            RXCHANBONDSEQ           => open,
            RXCHANISALIGNED         => open,
            RXCHANREALIGN           => open,
            RXCHBONDO               => open,
            RXCLKCORCNT             => open,
            RXCOMINITDET            => open,
            RXCOMMADET              => open,
            RXCOMSASDET             => open,
            RXCOMWAKEDET            => open,
            RXCTRL0                 => open,
            RXCTRL1                 => open,
            RXCTRL2                 => open,
            RXCTRL3                 => open,
            RXDATA                  => open,
            RXDATAEXTENDRSVD        => (others=>'0'),
            RXDATAVALID             => open,
            RXDLYSRESETDONE         => open,
            RXELECIDLE              => open,
            RXHEADER                => open,
            RXHEADERVALID           => open,
            RXMONITOROUT            => open,
            RXOSINTDONE             => open,
            RXOSINTSTARTED          => open,
            RXOSINTSTROBEDONE       => open,
            RXOSINTSTROBESTARTED    => open,
            RXOUTCLK                => open,
            RXOUTCLKFABRIC          => open,
            RXOUTCLKPCS             => open,
            RXPHALIGNDONE           => open,
            RXPHALIGNERR            => open,
            RXPMARESETDONE          => open,
            RXPRBSERR               => open,
            RXPRBSLOCKED            => open,
            RXPRGDIVRESETDONE       => open,
            RXQPISENN               => open,
            RXQPISENP               => open,
            RXRATEDONE              => open,
            RXRECCLKOUT             => open,
            RXRESETDONE             => open,
            RXSLIDERDY              => open,
            RXSLIPDONE              => open,
            RXSLIPOUTCLKRDY         => open,
            RXSLIPPMARDY            => open,
            RXSTARTOFSEQ            => open,
            RXSTATUS                => open,
            RXSYNCDONE              => open,
            RXSYNCOUT               => open,
            RXVALID                 => open,
            TXBUFSTATUS             => open,
            TXCOMFINISH             => open,
            TXDLYSRESETDONE         => open,
            TXOUTCLK                => open,
            TXOUTCLKFABRIC          => open,
            TXOUTCLKPCS             => open,
            TXPHALIGNDONE           => open,
            TXPHINITDONE            => open,
            TXPMARESETDONE          => open,
            TXPRGDIVRESETDONE       => open,
            TXQPISENN               => open,
            TXQPISENP               => open,
            TXRATEDONE              => open,
            TXRESETDONE             => open,
            TXSYNCDONE              => open,
            TXSYNCOUT               => open
         );
         
    end generate bufio_channel;
    end generate bufio_grp;
                  
end RTL;