-----------------------------------------------------------------------------------------
-- Description
--      Proc Output Channel Side
--      1. Sync Rounter running in 150MHz clock
--      2. Clock Domain transfer to each video clock
--          if gVID_OUT_XFER_EN(i) is enabled, it only transfers 20b data
--  
-- Note
--      For simplying the interface clarication, the input and output bus are defined as 96b width.
--      The practical bus width is defined inside.
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  ZK      2017/12/19  Initial Draft
-- 1.2  ZK      2018/01/19  Adopt new vid_clk_xfer_thres module for the clock domain transfer
-- 1.3  ZK      2018/02/08  Update to 32 sources router
-----------------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

library work;
use work.array_data_pkg.all;

entity proc_out_router is
generic(
    gVID_IN_CH_EN       : std_logic_vector(31 downto 0):=x"FFFFFFFF";
    gVID_OUT_CH_EN      : std_logic_vector(31 downto 0):=x"00007FFF";
    gVID_OUT_XFER_EN    : std_logic_vector(31 downto 0):=x"FFFFBFFF"
    );
port (
    -- Proc Input
    iCLK150M            : in    std_logic;
    iPROC_CLK_EN        : in    tD1_x32;
    iPROC_DATA          : in    tD96_x32;
    iPROC_FVH           : in    tD3_x32;
    iPROC_STD           : in    tD9_x32;
    -- Video Outputs
    iVID_SRC            : in    tD5_x32;        -- source selection
    iVID_CLK            : in    tD1_x32;
    iVID_CLK_EN         : in    tD1_x32;
    oVID_CLK_EN         : out   tD1_x32;        -- bypass from iPROC_CLK_EN when clock xfer is disabled
    oVID_DATA           : out   tD96_x32;
    oVID_FVH            : out   tD3_x32;
    oVID_STD            : out   tD9_x32
);
end proc_out_router;

architecture RTL of proc_out_router is
    
    signal mux_data_in      : tD128_x32;
    signal mux_data_out     : tD128_x32;
    signal mux_src_sel      : tD5_x32;
    signal xfer_clk_en_xin  : tD1_x32;
    signal xfer_data_xin    : tD99_x32;
    signal xfer_data_xout   : tD99_x32;
    signal vid_out_std      : tD9_x32;
         
begin
    
    mux_in_assign: for i in 0 to 31 generate
        mux_data_in(i)(0)           <= iPROC_CLK_EN(i);
        mux_data_in(i)(3 downto 1)  <= iPROC_FVH(i);
        mux_data_in(i)(99 downto 4) <= iPROC_DATA(i);
    end generate mux_in_assign;
    
    sync_vid_mux_32x32_inst: entity work.sync_vid_mux_32x32
    generic map(
        gRX_CH_EN   => gVID_IN_CH_EN,
        gTX_CH_EN   => gVID_OUT_CH_EN
    )
    port map (
        iSRC_SEL    => mux_src_sel,
        iVID_CLK    => iCLK150M,
        iRX_DATA    => mux_data_in,
        oTX_DATA    => mux_data_out
    );
    
    -- Clock Domain Transfer
    output_groups: for i in 0 to 31 generate
    output_channel: if (gVID_OUT_CH_EN(i)='1') generate
    
        mux_src_sel(i)  <= iVID_SRC(i);
        vid_out_std(i)  <= iPROC_STD(conv_integer(iVID_SRC(i)));
        oVID_STD(i)     <= vid_out_std(i);
        
        xfer_disabled: if (gVID_OUT_XFER_EN(i)='0') generate
            oVID_CLK_EN(i)  <= mux_data_out(i)(0);
            oVID_FVH(i)     <= mux_data_out(i)(3 downto 1);
            oVID_DATA(i)    <= mux_data_out(i)(99 downto 4);
        end generate xfer_disabled;
    
        xfer_enabled: if (gVID_OUT_XFER_EN(i)='1') generate
            xfer_clk_en_xin(i)  <= mux_data_out(i)(0);
            xfer_data_xin(i)(19 downto 0)   <= mux_data_out(i)(23 downto 4);    -- Video Data
               
            vid_rxtx_xfer_inst: entity work.vid_clk_xfer_thres
            generic map(
                gSTD_WIDTH  => 9,
                gDATA_WIDTH => 20
                )
            port map (
                iVID_STD    => vid_out_std(i),   -- standard change to reset the buffer
                iRX_CLK     => iCLK150M,
                iRX_CLK_EN  => xfer_clk_en_xin(i),
                iRX_DATA    => xfer_data_xin(i)(19 downto 0),
                iTX_CLK     => iVID_CLK(i),
                iTX_CLK_EN  => iVID_CLK_EN(i),
                oTX_DATA    => xfer_data_xout(i)(19 downto 0)
            );
            oVID_CLK_EN(i)  <= '0';
            oVID_FVH(i)     <= (others=>'0');
            oVID_DATA(i)    <= conv_std_logic_vector(0,96-20) & xfer_data_xout(i)(19 downto 0);
        end generate xfer_enabled;

    end generate output_channel;
    end generate output_groups;
        
end RTL;