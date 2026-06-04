
--*******************************************************************************************************************
--  Description:
--      RTP timestamp: video running based on 90KHz; audio running based on 48KHz
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2019/08/09  ZK          First draft
--  1.2     2019/09/30  ligx        Add timestamp counted by 27M clock for ST2022-6
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity rtp_timestamp_gen is
port (
    iSYS_RST        : in    std_logic;  -- system reset
    iTS_RESET       : in    std_logic;  -- low-to-high to reset to init value
    -- Video Timestamp
    iCLK27M         : in    std_logic;
    iTS_INIT_VID    : in    std_logic_vector(31 downto 0);
    oRTP_TS_VID_27M : out   std_logic_vector(31 downto 0);
    oRTP_TS_VID_90K : out   std_logic_vector(31 downto 0);
    -- Audio Timestamp
    iCLK48M         : in    std_logic;
    iTS_INIT_AUD    : in    std_logic_vector(31 downto 0);
    oRTP_TS_AUD     : out   std_logic_vector(31 downto 0)
);
end rtp_timestamp_gen;

architecture RTL of rtp_timestamp_gen is

    signal rtp_ts_clk_vid       : std_logic;
    signal rtp_ts_value_vid     : std_logic_vector(31 downto 0);
    signal rtp_ts_value_vid_27m : std_logic_vector(31 downto 0);
    signal vid_90k_cnt          : std_logic_vector(8 downto 0);
    signal rtp_ts_clk_aud       : std_logic;
    signal rtp_ts_value_aud     : std_logic_vector(31 downto 0);
    signal aud_48k_cnt          : std_logic_vector(9 downto 0);
    signal ts_rst               : std_logic;
    signal ts_rst_vid_d1        : std_logic;
    signal ts_rst_vid_d2        : std_logic;
    signal ts_rst_vid_up        : std_logic;
    signal ts_init_value_vid    : std_logic_vector(31 downto 0);
    signal ts_rst_aud_d1        : std_logic;
    signal ts_rst_aud_d2        : std_logic;
    signal ts_rst_aud_up        : std_logic;
    signal ts_init_value_aud    : std_logic_vector(31 downto 0);
                    
begin

    -- RTP timestamp: video running based on 90KHz; audio running based on 48KHz
    rtp_ts_clk_vid      <= iCLK27M;
    
    ts_rst              <= iTS_RESET;
    ts_init_value_vid   <= iTS_INIT_VID;
    ts_init_value_aud   <= iTS_INIT_AUD;
    
    process(iSYS_RST,rtp_ts_clk_vid)
    begin
        if (iSYS_RST='1') then
            vid_90k_cnt         <= (others=>'0');
            rtp_ts_value_vid    <= (others=>'0');
            rtp_ts_value_vid_27m    <= (others=>'0');
        elsif (rtp_ts_clk_vid'event and rtp_ts_clk_vid='1') then
            ts_rst_vid_d1       <= ts_rst;
            ts_rst_vid_d2       <= ts_rst_vid_d1;
            ts_rst_vid_up       <= ts_rst_vid_d1 and (not ts_rst_vid_d2);
            if (ts_rst_vid_up='1') then
                vid_90k_cnt     <= (others=>'0');
                rtp_ts_value_vid<= ts_init_value_vid;                
            elsif (vid_90k_cnt=conv_std_logic_vector(300-1,9)) then
                vid_90k_cnt     <= (others=>'0');
                rtp_ts_value_vid<= rtp_ts_value_vid + '1';
            else
                vid_90k_cnt     <= vid_90k_cnt + '1';
            end if;
            
            if (ts_rst_vid_up='1') then
                rtp_ts_value_vid_27m    <= ts_init_value_vid;
            else
                rtp_ts_value_vid_27m    <= rtp_ts_value_vid_27m + '1';
            end if;
        end if;
    end process;
    oRTP_TS_VID_90K <= rtp_ts_value_vid;   
    oRTP_TS_VID_27M <= rtp_ts_value_vid_27m;
    
    rtp_ts_clk_aud  <= iCLK48M;
    process(iSYS_RST,rtp_ts_clk_aud)
    begin
        if (iSYS_RST='1') then
            aud_48k_cnt         <= (others=>'0');
            rtp_ts_value_aud    <= (others=>'0');
        elsif (rtp_ts_clk_aud'event and rtp_ts_clk_aud='1') then
            aud_48k_cnt         <= aud_48k_cnt + '1';
            ts_rst_aud_d1       <= ts_rst;
            ts_rst_aud_d2       <= ts_rst_aud_d1;
            ts_rst_aud_up       <= ts_rst_aud_d1 and (not ts_rst_aud_d2);
            if (ts_rst_aud_up='1') then
                aud_48k_cnt     <= (others=>'0');
                rtp_ts_value_aud<= ts_init_value_aud;
            elsif (aud_48k_cnt="1111111111") then
                rtp_ts_value_aud<= rtp_ts_value_aud + '1';
            end if;
        end if;
    end process;
    oRTP_TS_AUD <= rtp_ts_value_aud;
    
end RTL;





