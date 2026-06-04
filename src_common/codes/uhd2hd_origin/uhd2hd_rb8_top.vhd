--*******************************************************************************************************************
-- Description:
--      Top file for UHD2HD converter used for RB8/RB8S platform
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/10/03  ZK          Initial version
--  1.2     2019/01/15  ZK          Support converting to 1080i format
--  1.3     2019/02/22  ZK          Support half frame rate conversion
--*******************************************************************************************************************

library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

library work;
use work.array_data_pkg.all;

entity uhd2hd_rb8_top is
generic(
    gUHD2HD_EN          : std_logic_vector(1 downto 0):="11"
    );
port(
    iVID_CLK            : in    std_logic;                      -- all channels share the same master clock
    iPROC_IN0_OUT1      : in    std_logic_vector(2 downto 0);   -- direction for proc channel 1(b0),4(b1) and 9(b2)
    -- Proc Channels
    iPROC_IN1_SQD_MODE  : in    std_logic;
    iPROC_IN1_VID_PRES  : in    tD1_x4;
    iPROC_IN1_VID_STD   : in    tD9_x4;
    iPROC_IN1_VID_CE    : in    tD1_x4;
    iPROC_IN1_VID_DATA  : in    tD20_x4;
    
    iPROC_IN5_SQD_MODE  : in    std_logic;
    iPROC_IN5_VID_PRES  : in    tD1_x4;
    iPROC_IN5_VID_STD   : in    tD9_x4;
    iPROC_IN5_VID_CE    : in    tD1_x4;
    iPROC_IN5_VID_DATA  : in    tD20_x4;
    
    iPROC_IN9_SQD_MODE  : in    std_logic;
    iPROC_IN9_VID_PRES  : in    tD1_x4;
    iPROC_IN9_VID_STD   : in    tD9_x4;
    iPROC_IN9_VID_CE    : in    tD1_x4;
    iPROC_IN9_VID_DATA  : in    tD20_x4;
    
    iPROC_OUT1_SQD_MODE : in    std_logic;
    iPROC_OUT1_VID_PRES : in    tD1_x4;
    iPROC_OUT1_VID_STD  : in    tD9_x4;
    iPROC_OUT1_VID_CE   : in    tD1_x4;
    iPROC_OUT1_VID_DATA : in    tD20_x4;
    
    iPROC_OUT5_SQD_MODE : in    std_logic;
    iPROC_OUT5_VID_PRES : in    tD1_x4;
    iPROC_OUT5_VID_STD  : in    tD9_x4;
    iPROC_OUT5_VID_CE   : in    tD1_x4;
    iPROC_OUT5_VID_DATA : in    tD20_x4;
    
    iPROC_OUT9_SQD_MODE : in    std_logic;
    iPROC_OUT9_VID_PRES : in    tD1_x4;
    iPROC_OUT9_VID_STD  : in    tD9_x4;
    iPROC_OUT9_VID_CE   : in    tD1_x4;
    iPROC_OUT9_VID_DATA : in    tD20_x4;
    
    -- Converster 1
    iHD1_SRC_SEL        : in    std_logic_vector(1 downto 0);
    iHD1_P2I_EN         : in    std_logic;
    iHD1_HALF_FR        : in    std_logic;
    oHD1_PRES           : out   std_logic;
    oHD1_STD            : out   std_logic_vector(8 downto 0);
    oHD1_CE             : out   std_logic;
    oHD1_DATA           : out   std_logic_vector(19 downto 0);
    
     -- Converster 2
    iHD2_SRC_SEL        : in    std_logic_vector(1 downto 0);
    iHD2_P2I_EN         : in    std_logic;
    iHD2_HALF_FR        : in    std_logic;
    oHD2_PRES           : out   std_logic;
    oHD2_STD            : out   std_logic_vector(8 downto 0);
    oHD2_CE             : out   std_logic;
    oHD2_DATA           : out   std_logic_vector(19 downto 0)
);
end uhd2hd_rb8_top;

architecture rtl of uhd2hd_rb8_top is
    
    type tD1_x4_x2  is array (0 to 1) of tD1_x4;
    type tD9_x4_x2  is array (0 to 1) of tD9_x4;
    type tD20_x4_x2 is array (0 to 1) of tD20_x4;
    signal sqd_mode     : tD1_x2;
    signal uhd_pres     : tD1_x4_x2;
    signal uhd_std      : tD9_x4_x2;
    signal uhd_ce       : tD1_x4_x2;
    signal uhd_data     : tD20_x4_x2;
    
    signal hd_src_sel   : tD3_x2;
    signal hd_pres      : tD1_x2;
    signal hd_std       : tD9_x2;
    signal hd_ce        : tD1_x2;
    signal hd_data      : tD20_x2;
    signal hd_p2i_en    : tD1_x2;
    signal hd_half_fr   : tD1_x2;
    
begin
    
    hd_src_sel(0)(1 downto 0)   <= iHD1_SRC_SEL;
    hd_src_sel(0)(2)            <= iPROC_IN0_OUT1(0) when iHD1_SRC_SEL="00" else
                                   iPROC_IN0_OUT1(1) when iHD1_SRC_SEL="01" else
                                   iPROC_IN0_OUT1(2) when iHD1_SRC_SEL="10" else
                                   iPROC_IN0_OUT1(0);
    hd_src_sel(1)(1 downto 0)   <= iHD2_SRC_SEL;
    hd_src_sel(1)(2)            <= iPROC_IN0_OUT1(0) when iHD2_SRC_SEL="00" else
                                   iPROC_IN0_OUT1(1) when iHD2_SRC_SEL="01" else
                                   iPROC_IN0_OUT1(2) when iHD2_SRC_SEL="10" else
                                   iPROC_IN0_OUT1(0);
                       
    oHD1_PRES       <= hd_pres(0);
    oHD1_STD        <= hd_std(0);
    oHD1_CE         <= hd_ce(0);
    oHD1_DATA       <= hd_data(0);
    hd_p2i_en(0)    <= iHD1_P2I_EN;
    hd_half_fr(0)   <= iHD1_HALF_FR;
    
    oHD2_PRES       <= hd_pres(1);
    oHD2_STD        <= hd_std(1);
    oHD2_CE         <= hd_ce(1);
    oHD2_DATA       <= hd_data(1);
    hd_p2i_en(1)    <= iHD2_P2I_EN;
    hd_half_fr(1)   <= iHD2_HALF_FR;
    
    uhd2hd_grp: for i in 0 to 1 generate
    uhd2hd_ch: if (gUHD2HD_EN(i)='1') generate
    
        process(iVID_CLK)
        begin
            if (iVID_CLK'event and iVID_CLK='1') then
                case hd_src_sel(i) is
                when "000"  =>  
                                sqd_mode(i) <= iPROC_IN1_SQD_MODE;
                                uhd_pres(i) <= iPROC_IN1_VID_PRES;
                                uhd_std(i)  <= iPROC_IN1_VID_STD;
                                uhd_ce(i)   <= iPROC_IN1_VID_CE;
                                uhd_data(i) <= iPROC_IN1_VID_DATA;
                when "001"  =>  
                                sqd_mode(i) <= iPROC_IN5_SQD_MODE;
                                uhd_pres(i) <= iPROC_IN5_VID_PRES;
                                uhd_std(i)  <= iPROC_IN5_VID_STD;
                                uhd_ce(i)   <= iPROC_IN5_VID_CE;
                                uhd_data(i) <= iPROC_IN5_VID_DATA;    
                when "010"  =>  
                                sqd_mode(i) <= iPROC_IN9_SQD_MODE;
                                uhd_pres(i) <= iPROC_IN9_VID_PRES;
                                uhd_std(i)  <= iPROC_IN9_VID_STD;
                                uhd_ce(i)   <= iPROC_IN9_VID_CE;
                                uhd_data(i) <= iPROC_IN9_VID_DATA;
                when "100"  =>  
                                sqd_mode(i) <= iPROC_OUT1_SQD_MODE;
                                uhd_pres(i) <= iPROC_OUT1_VID_PRES;
                                uhd_std(i)  <= iPROC_OUT1_VID_STD;
                                uhd_ce(i)   <= iPROC_OUT1_VID_CE;
                                uhd_data(i) <= iPROC_OUT1_VID_DATA;
                when "101"  =>  
                                sqd_mode(i) <= iPROC_OUT5_SQD_MODE;
                                uhd_pres(i) <= iPROC_OUT5_VID_PRES;
                                uhd_std(i)  <= iPROC_OUT5_VID_STD;
                                uhd_ce(i)   <= iPROC_OUT5_VID_CE;
                                uhd_data(i) <= iPROC_OUT5_VID_DATA;    
                when "110"  =>  
                                sqd_mode(i) <= iPROC_OUT9_SQD_MODE;
                                uhd_pres(i) <= iPROC_OUT9_VID_PRES;
                                uhd_std(i)  <= iPROC_OUT9_VID_STD;
                                uhd_ce(i)   <= iPROC_OUT9_VID_CE;
                                uhd_data(i) <= iPROC_OUT9_VID_DATA;
                when others =>
                end case;
            end if;
        end process;
       
        uhd2hd_inst: entity work.uhd2hd
        port map(
            iVID_CLK    => iVID_CLK,
            iSQD_MODE   => sqd_mode(i),
            iUHD_PRES   => uhd_pres(i),
            iUHD_STD    => uhd_std(i),
            iUHD_CE     => uhd_ce(i),
            iUHD_DATA   => uhd_data(i),
            iHD_P2I_EN  => hd_p2i_en(i),
            iHD_HALF_FR => hd_half_fr(i),
            oHD_PRES    => hd_pres(i),
            oHD_STD     => hd_std(i),
            oHD_CE      => hd_ce(i),
            oHD_DATA    => hd_data(i)
        );
                                                                
    end generate uhd2hd_ch;
    end generate uhd2hd_grp;
          
end rtl;

