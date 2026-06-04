-----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  KZ          2017/07/11  Create based on threegb_test.v
--                              Support 3G-Level B to Level A conversion
-- 1.2  KZ          2017/11/13  Support single link output for 3G level B
----------------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

entity threegb_test is
generic(
    pRX_LEVELB_EN   : std_logic:='1'
    );
port (
    vid_clk         : in    std_logic;
    vid_rst         : in    std_logic;
    rx_datain_valid : in    std_logic;
    rx_datain       : in    std_logic_vector(19 downto 0);
    rx_datain_eav   : in    std_logic;
    rx_std_phy      : in    std_logic_vector(1 downto 0);
    rx_align_locked : in    std_logic;          
    rx_trs_locked   : in    std_logic;      
    
    iDL_SEL_MODE    : in    std_logic_vector(1 downto 0);   -- "00": Link A only; "01": Link B only; "1x" both links
    vid_out         : out   std_logic_vector(19 downto 0);
    vid_out_en      : out   std_logic;
    rx_audio_data   : out   std_logic_vector(19 downto 0);
    rx_audio_ce     : out   std_logic;
    rx_level_b      : out   std_logic 
    
);
end threegb_test;

architecture RTL of threegb_test is
    
    component level_b_link_merge
    port (
        vid_clk         : in  std_logic;
        vid_reset       : in  std_logic;
        
        rx_level_b      : in  std_logic;
        rx_eav          : in  std_logic;
        rx_std          : in  std_logic_vector(31 downto 0);
        rx_en           : in  std_logic;
        rx_ds_a         : in  std_logic_vector(19 downto 0);
        rx_ds_b         : in  std_logic_vector(19 downto 0);
        
        vid_out         : OUT std_logic_vector(19 downto 0)
    );
    end component;
    
    component threegb_demux 
    port (
        vid_clk         : in    std_logic;
        vid_rst         : in    std_logic;
    
        rx_datain_valid : in    std_logic;
        rx_datain       : in    std_logic_vector(19 downto 0);
        rx_datain_eav   : in    std_logic;
        rx_std          : in    std_logic_vector(1 downto 0);
        rx_align_locked : in    std_logic;          
        rx_trs_locked   : in    std_logic;         
    
        rx_dataout_a    : out   std_logic_vector(19 downto 0);
        rx_dataout_b    : out   std_logic_vector(19 downto 0);
        rx_dataout_en   : out   std_logic;
        rx_dataout_eav  : out   std_logic;
        rx_level_b      : out   std_logic
    );
    end component;
    
    component smpte372btoa
    port (
        iVclk           : in  std_logic;
        iBtoAen         : in  std_logic;
        iVidEn          : in  std_logic;
        iVid            : in  std_logic_vector(19 downto 0);
        oVid            : out std_logic_vector(19 downto 0);
        oDebug          : out std_logic_vector(9 downto 0)
    );
    end component;

    component DLswap
    port ( 
        iVclk           : in  std_logic;
        iData           : in  std_logic_vector(19 downto 0);
        iDataEn         : in  std_logic;
        oData           : out std_logic_vector(19 downto 0);
        oDLch           : out std_logic;
        Dbg             : out std_logic_vector(3 downto 0)
    );
    end component;
    
    component DL_select
    port (
        iVID_CLK        : in    std_logic;
        iVID_CLK_EN     : in    std_logic;
        iVID_DATA       : in    std_logic_vector(19 downto 0);
        iLINK_SEL_A1B0  : in    std_logic;      -- Link Selection 
        oVID_CLK_EN     : out   std_logic;
        oVID_DATA       : out   std_logic_vector(19 downto 0)
    );
    end component;

    signal rx_dataout_a     : std_logic_vector(19 downto 0);
    signal rx_dataout_b     : std_logic_vector(19 downto 0);
    signal rx_dataout_en    : std_logic;
    signal rx_dataout_eav   : std_logic;
    signal rx_level_b_i     : std_logic;
    
    signal rx_datain_swap   : std_logic_vector(19 downto 0);
    signal level_b_vid_out  : std_logic_vector(19 downto 0);
    signal dl_rx_den        : std_logic;
    signal dl_rx_data       : std_logic_vector(19 downto 0);
    signal rx_level_b_r     : std_logic;
    
begin
    
    threegb_demux_inst: threegb_demux
    port map(
        vid_clk         => vid_clk,
        vid_rst         => vid_rst,

        rx_datain_valid => rx_datain_valid,
        rx_datain       => rx_datain,
        rx_datain_eav   => rx_datain_eav,
        rx_std          => rx_std_phy,
        rx_align_locked => rx_align_locked,          
        rx_trs_locked   => rx_trs_locked,          

        rx_dataout_a    => rx_dataout_a,
        rx_dataout_b    => rx_dataout_b,
        rx_dataout_en   => rx_dataout_en,
        rx_dataout_eav  => rx_dataout_eav,
        rx_level_b      => rx_level_b_i
    );
    rx_audio_ce     <= rx_dataout_en;
    rx_audio_data   <= rx_dataout_a;
--    rx_level_b      <= rx_level_b_i;
    
    vid_b2a_conv: if pRX_LEVELB_EN='1' generate
    
--      // the below module consumes too many block rams and can't be fit in this device for 16 channels
--        level_b_link_merge_inst: level_b_link_merge
--        port map(
--            vid_clk     => vid_clk,            
--            vid_reset   => vid_rst,             
--
--            rx_level_b  => rx_level_b_i,            
--            rx_eav      => rx_dataout_eav,              
--            rx_std      => rx_std, 
--            rx_en       => rx_dataout_en,
--            rx_ds_a     => rx_dataout_a, 
--            rx_ds_b     => rx_dataout_b,
--
--            vid_out     => level_b_vid_out
--        );
        
        DLswap_inst: DLswap
        port map( 
            iVclk       => vid_clk,
            iData       => rx_datain,
            iDataEn     => '1',
            oData       => rx_datain_swap,
            oDLch       => open,
            Dbg         => open
        );
    
        smpte372btoa_inst: smpte372btoa
        port map(
            iVclk       => vid_clk,
            iBtoAen     => '1',
            iVidEn      => '1',
            iVid        => rx_datain_swap,
            oVid        => level_b_vid_out,
            oDebug      => open
        );
        
        DL_select_inst: component DL_select
        port map(
            iVID_CLK        => vid_clk,
            iVID_CLK_EN     => '1',
            iVID_DATA       => rx_datain_swap,
            iLINK_SEL_A1B0  => (not iDL_SEL_MODE(0)),
            oVID_CLK_EN     => dl_rx_den,
            oVID_DATA       => dl_rx_data
        );
    
    end generate;
    
    -- video mux
    process(vid_rst,vid_clk)
    begin
        if (vid_rst='1') then
            rx_level_b_r    <= '0';
        elsif (vid_clk'event and vid_clk='1') then
            rx_level_b_r    <= rx_level_b_i;
        end if;
    end process;
    
    process(vid_clk)
    begin
        if (vid_clk'event and vid_clk='1') then
            if (rx_level_b_r='0') then
                vid_out_en  <= rx_datain_valid;
                vid_out     <= rx_datain;
            else    -- for 3G Level B
                if (iDL_SEL_MODE(1)='1') then -- both link converted to 3G Level A
                    vid_out_en  <= '1';
                    vid_out     <= level_b_vid_out;
                else
                    vid_out_en  <= dl_rx_den;
                    vid_out     <= dl_rx_data;
                end if;
            end if;
        end if;
    end process;
    rx_level_b      <= rx_level_b_r and iDL_SEL_MODE(1);
        
end RTL;
