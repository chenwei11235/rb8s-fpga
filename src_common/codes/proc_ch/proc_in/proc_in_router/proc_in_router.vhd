-----------------------------------------------------------------------------------------
-- Description
--      Proc Input Channel Side
--      1. Clock Domain transfer to 150MHz clock
--      2. Bus Router (max 32x16)
--  
-- Note
--      For simplying the interface clarication, the input and output bus are defined as 96b width.
--      The practical bus width is defined inside.
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  ZK      2017/10/10  Initial Draft
-- 1.2  ZK      2017/12/26  Revise iVID_STD to 9 bits and remove iVID_STD_4K
--                          Use sync_vid_mux_32x32 instead of sync_vid_mux_32x16
-- 1.3  ZK      2018/01/03  Latch oMUX_PRES/oMUX_STD by iCLK150M
-- 1.4  ZK      2018/04/23  Add parameter gMUX_CH_4K
-- 1.5  ZK      2018/06/27  Assign bus 16 to 27 for SFP streaming
-- 1.6  ZK      2018/09/11  Assign bus 28-31 for UHD-SDI
-- 1.7  ZK      2018/12/13  Add cXFER_BUS_WIDTH to narrow bit width of vid_clk_xfer
-- 1.8  ZK      2019/07/04  Add oMUX_STATUS and iVID_STATUS
-----------------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

library work;
use work.array_data_pkg.all;

entity proc_in_router is
generic(
    gVID_CH_EN          : std_logic_vector(31 downto 0):=x"00007FFF";
    gMUX_CH_EN          : std_logic_vector(15 downto 0):=x"03FF";
    gMUX_CH_4K          : std_logic_vector(15 downto 0):=x"FFFF"
    );
port (
    -- Video Inputs
    iVID_CLK            : in    tD1_x32;
    iVID_CLK_EN         : in    tD1_x32;
    iVID_DATA           : in    tD96_x32;
    iVID_FVH            : in    tD3_x32;
    iVID_PRES           : in    tD1_x32;
    iVID_STD            : in    tD9_x32;
    iVID_STATUS         : in    tD32_x32;
    -- Mux Output
    iCLK150M            : in    std_logic;
    iMUX_SRC            : in    tD5_x16;        -- source selection
    oMUX_CLK_EN         : out   tD1_x16;
    oMUX_DATA           : out   tD96_x16;
    oMUX_FVH            : out   tD3_x16;
    oMUX_PRES           : out   tD1_x16;
    oMUX_STD            : out   tD9_x16;
    oMUX_STATUS         : out   tD32_x16
);
end proc_in_router;

architecture RTL of proc_in_router is
    
    -- input channel 14 & 15 are intact 4K bus and should be 99b, others are 23b only
    constant cBIT_WIDTH_4K      : integer:=99;
    constant cBIT_WIDTH_n4K     : integer:=23;
    type tXFER_BUS_WIDTH is array (31 downto 0) of integer;
    constant cXFER_BUS_WIDTH    : tXFER_BUS_WIDTH:=(cBIT_WIDTH_n4K,cBIT_WIDTH_n4K,cBIT_WIDTH_n4K,cBIT_WIDTH_n4K,
                                                    cBIT_WIDTH_n4K,cBIT_WIDTH_n4K,cBIT_WIDTH_n4K,cBIT_WIDTH_n4K,
                                                    cBIT_WIDTH_n4K,cBIT_WIDTH_n4K,cBIT_WIDTH_n4K,cBIT_WIDTH_n4K,
                                                    cBIT_WIDTH_n4K,cBIT_WIDTH_n4K,cBIT_WIDTH_n4K,cBIT_WIDTH_n4K,
                                                    cBIT_WIDTH_4K, cBIT_WIDTH_4K, cBIT_WIDTH_n4K,cBIT_WIDTH_n4K,
                                                    cBIT_WIDTH_n4K,cBIT_WIDTH_n4K,cBIT_WIDTH_n4K,cBIT_WIDTH_n4K,
                                                    cBIT_WIDTH_n4K,cBIT_WIDTH_n4K,cBIT_WIDTH_n4K,cBIT_WIDTH_n4K,
                                                    cBIT_WIDTH_n4K,cBIT_WIDTH_n4K,cBIT_WIDTH_n4K,cBIT_WIDTH_n4K);
    
    signal xfer_data_xin        : tD128_x32;
    signal xfer_clk_en_xout     : tD1_x32;
    signal xfer_data_xout       : tD128_x32;
    signal mux_src_sel          : tD5_x32;
    signal mux_data_in          : tD128_x32;
    signal mux_data_out         : tD128_x32;
                  
begin

    ----------------------------------------------------------------------------------
    -- Input Bus Assignment (trim unused bits)
    ----------------------------------------------------------------------------------
    sdi_in: for i in 0 to 11 generate
        sdi_ch: if (gVID_CH_EN(i)='1') generate
            xfer_data_xin(i)(19+3 downto 0) <= iVID_DATA(i)(19 downto 0) & iVID_FVH(i);
            mux_data_in(i)(19+3+1 downto 0) <= xfer_data_xout(i)(19+3 downto 0) & xfer_clk_en_xout(i);
        end generate sdi_ch;
    end generate sdi_in;
    
    -- Composite Input
    xfer_data_xin(12)(9+3 downto 0)     <= iVID_DATA(12)(9 downto 0) & iVID_FVH(12);
    mux_data_in(12)(9+3+1 downto 0)     <= xfer_data_xout(12)(9+3 downto 0) & xfer_clk_en_xout(12);
    -- HDMI 1.3 Input
    xfer_data_xin(13)(19+3 downto 0)    <= iVID_DATA(13)(19 downto 0) & iVID_FVH(13);
    mux_data_in(13)(19+3+1 downto 0)    <= xfer_data_xout(13)(19+3 downto 0) & xfer_clk_en_xout(13);
    -- HDMI 2.0 Input
    xfer_data_xin(14)(95+3 downto 0)    <= iVID_DATA(14)(95 downto 0) & iVID_FVH(14);
    mux_data_in(14)(95+3+1 downto 0)    <= xfer_data_xout(14)(95+3 downto 0) & xfer_clk_en_xout(14);
    -- Internal TSG
    xfer_data_xin(15)(95+3 downto 0)    <= iVID_DATA(15)(95 downto 0) & iVID_FVH(15);
    mux_data_in(15)(95+3+1 downto 0)    <= xfer_data_xout(15)(95+3 downto 0) & xfer_clk_en_xout(15);
    
    -- sfp streaming inputs for RB8 (channel 16~27), uhd sdi inputs for RB8S (channel 16~31)
    sfp_stream_in: for i in 16 to 31 generate
        sfp_stream_ch: if (gVID_CH_EN(i)='1') generate
            xfer_data_xin(i)(19+3 downto 0) <= iVID_DATA(i)(19 downto 0) & iVID_FVH(i);
            mux_data_in(i)(19+3+1 downto 0) <= xfer_data_xout(i)(19+3 downto 0) & xfer_clk_en_xout(i);
        end generate sfp_stream_ch;
    end generate sfp_stream_in;
    
    ----------------------------------------------------------------------------------
    -- Clock Domain Transfer
    ----------------------------------------------------------------------------------
    clock_xfer_groups: for i in 0 to 31 generate
    clock_xfer_set: if (gVID_CH_EN(i)='1') generate
        
        vid_clk_xfer_inst: entity work.vid_clk_xfer
        generic map(
            gBUS_WIDTH  => cXFER_BUS_WIDTH(i)
        )
        port map (
            iRX_CLK     => iVID_CLK(i),
            iRX_CLK_EN  => iVID_CLK_EN(i),
            iRX_DATA    => xfer_data_xin(i)(cXFER_BUS_WIDTH(i)-1 downto 0),
            iRX_PRES    => iVID_PRES(i),
        
            iCLK150M    => iCLK150M,
            oXFER_CLK_EN=> xfer_clk_en_xout(i),
            oXFER_DATA  => xfer_data_xout(i)(cXFER_BUS_WIDTH(i)-1 downto 0)
        );

    end generate clock_xfer_set;
    end generate clock_xfer_groups;

    ----------------------------------------------------------------------------------
    -- Video Mux
    ----------------------------------------------------------------------------------
    mux_src_assign: for i in 0 to 15 generate
        mux_src_sel(i)  <= iMUX_SRC(i);
    end generate mux_src_assign;
    
    mux_groups: entity work.sync_vid_mux_32x32
    generic map(
        gRX_CH_EN   => gVID_CH_EN,
        gTX_CH_EN   => (x"0000" & gMUX_CH_EN)
    )
    port map (
        iSRC_SEL    => mux_src_sel,
        iVID_CLK    => iCLK150M,
        iRX_DATA    => mux_data_in,
        oTX_DATA    => mux_data_out
    );
    
    tx_bus_groups: for i in 0 to 15 generate
    tx_bus_set: if (gMUX_CH_EN(i)='1') generate
    
        oMUX_CLK_EN(i)  <= mux_data_out(i)(0);
        oMUX_FVH(i)     <= mux_data_out(i)(3 downto 1);
        oMUX_DATA(i)    <= mux_data_out(i)(95+4 downto 4) when gMUX_CH_4K(i)='1' else (conv_std_logic_vector(0,96-20) & mux_data_out(i)(19+4 downto 4));
        process(iCLK150M)
        begin
            if (iCLK150M'event and iCLK150M='1') then
                oMUX_PRES(i)    <= iVID_PRES(conv_integer(iMUX_SRC(i)));
                oMUX_STD(i)     <= iVID_STD(conv_integer(iMUX_SRC(i)));
                oMUX_STATUS(i)  <= iVID_STATUS(conv_integer(iMUX_SRC(i)));
            end if;
        end process;
        
    end generate tx_bus_set;
    end generate tx_bus_groups;
        
end RTL;