
--*****************************************************************************************
-- Description:
-- 
-- >> For SD, the Extended Package is not supported. Therefore it only supports 16/20 bits
-- >> Audio Control Package is not supported, therefore it would report audio channel presence
--          as long as the group is present.
-- >> 
--
--*****************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2016/11/01  KZ          Initial version                      
--*****************************************************************************************

library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.std_logic_arith.all;
use IEEE.std_logic_unsigned.all;

entity audio_detector is 
port (
    iVID_CLK    : in    std_logic;
    iVID_CLK_EN : in    std_logic;    
    iVID_DATA   : in    std_logic_vector(9 downto 0);  
    iVID_STD    : in    std_logic_vector(7 downto 0);
    iVID_PRES   : in    std_logic;
    oAUD_VALID  : out   std_logic;                      -- one iVID_CLK high
    oAUD_CHAN   : out   std_logic_vector(3 downto 0);   -- oAUD_CHAN(3) is L/R flag
    oAUD_DATA   : out   std_logic_vector(23 downto 0);
    oAUD_CUVZ   : out   std_logic_vector(3 downto 0);
    oAUD_PRES   : out   std_logic_vector(15 downto 0)
);
end audio_detector;

architecture rtl of audio_detector is

    component audio_detector_HD
    port (
        iVID_CLK    : in    std_logic;                      -- Video Clock
        iVID_CLK_EN : in    std_logic;                      -- Video Clock Enable
        iVID_DATA   : in    std_logic_vector(9 downto 0);   -- HD chroma channel only
        oAUD_VALID  : out   std_logic;                      -- one iVID_CLK high
        oAUD_CHAN   : out   std_logic_vector(3 downto 0);   -- oAUD_CHAN(3) is L/R flag
        oAUD_DATA   : out   std_logic_vector(23 downto 0);
        oAUD_CUVZ   : out   std_logic_vector(3 downto 0)             
    );
    end component;
    
    component audio_detector_SD
    port (
        iVID_CLK    : in    std_logic;
        iVID_CLK_EN : in    std_logic;    
        iVID_DATA   : in    std_logic_vector(9 downto 0);
        oAUD_VALID  : out   std_logic;                      -- one iVID_CLK high
        oAUD_CHAN   : out   std_logic_vector(3 downto 0);   -- oAUD_CHAN(3) is L/R flag
        oAUD_DATA   : out   std_logic_vector(23 downto 0);
        oAUD_CUVZ   : out   std_logic_vector(3 downto 0)         
    );
    end component;
    
    component Timing_Slicer
    port (
        iVid_Clk    : in    std_logic;
        iVid_din_en : in    std_logic;
        iVid_din    : in    std_logic_vector (9 downto 0);    -- Y/C for HD
        oY1C0       : out   std_logic;
        oCb0Cr1     : out   std_logic;
        oTRS_F      : out   std_logic;
        oTRS_V      : out   std_logic;
        oTRS_H      : out   std_logic;
        oDL_Ch      : out   std_logic   -- aligned with input, '0':Link_B; '1':Link_A
    );
    end component;

    signal aud_val_hd   : std_logic;
    signal aud_chan_hd  : std_logic_vector(3 downto 0);
    signal aud_data_hd  : std_logic_vector(23 downto 0);
    signal aud_cuvz_hd  : std_logic_vector(3 downto 0);
    
    signal aud_val_sd   : std_logic;
    signal aud_chan_sd  : std_logic_vector(3 downto 0);
    signal aud_data_sd  : std_logic_vector(23 downto 0);
    signal aud_cuvz_sd  : std_logic_vector(3 downto 0);
    
    signal aud_val      : std_logic;
    signal aud_chan     : std_logic_vector(3 downto 0);
    signal aud_data     : std_logic_vector(23 downto 0);
    signal aud_cuvz     : std_logic_vector(3 downto 0);
    
    signal vid_std_sd   : std_logic;
    signal trs_h        : std_logic;
    signal trs_h_d1     : std_logic;
    signal eav_flag     : std_logic;
    signal line_cnt     : std_logic_vector(2 downto 0);
    signal scan_flag    : std_logic;
    signal aud_pres_i   : std_logic_vector(15 downto 0);

begin
    
    -------------------------------------------------------
    -- Audio Data Extract
    -------------------------------------------------------
    aud_det_hd: audio_detector_HD
    port map(
        iVID_CLK    => iVID_CLK,        -- Video Clock
        iVID_CLK_EN => iVID_CLK_EN,     -- Video Clock Enable
        iVID_DATA   => iVID_DATA,       -- HD chroma channel only
        oAUD_VALID  => aud_val_hd,      -- one iVID_CLK high
        oAUD_CHAN   => aud_chan_hd,     -- oAUD_CHAN(3) is L/R flag
        oAUD_DATA   => aud_data_hd,
        oAUD_CUVZ   => aud_cuvz_hd           
    );
    
    aud_det_sd: audio_detector_SD
    port map(
        iVID_CLK    => iVID_CLK,
        iVID_CLK_EN => iVID_CLK_EN,    
        iVID_DATA   => iVID_DATA,
        oAUD_VALID  => aud_val_sd,      -- one iVID_CLK high
        oAUD_CHAN   => aud_chan_sd,     -- oAUD_CHAN(3) is L/R flag
        oAUD_DATA   => aud_data_sd,
        oAUD_CUVZ   => aud_cuvz_sd    
    );
    
    vid_std_sd  <= '1' when (iVID_STD=x"10" or iVID_STD=x"11") else '0';
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (vid_std_sd='1') then
                aud_val     <= aud_val_sd;
                aud_chan    <= aud_chan_sd;
                aud_data    <= aud_data_sd;
                aud_cuvz    <= aud_cuvz_sd;
            else
                aud_val     <= aud_val_hd;
                aud_chan    <= aud_chan_hd;
                aud_data    <= aud_data_hd;
                aud_cuvz    <= aud_cuvz_hd;
            end if;
        end if;
    end process;
    oAUD_VALID  <= aud_val;
    oAUD_CHAN   <= aud_chan;
    oAUD_DATA   <= aud_data;
    oAUD_CUVZ   <= aud_cuvz;
    
    -------------------------------------------------------
    -- Audio Presence Detection
    -------------------------------------------------------
    trs_stripper: Timing_Slicer
    port map(
        iVid_Clk    => iVID_CLK,
        iVid_din_en => iVID_CLK_EN,
        iVid_din    => iVID_DATA,   -- Y/C for HD
        oY1C0       => open,
        oCb0Cr1     => open,
        oTRS_F      => open,
        oTRS_V      => open,
        oTRS_H      => trs_h,
        oDL_Ch      => open
    );

    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            trs_h_d1    <= trs_h;
            eav_flag    <= trs_h and (not trs_h_d1);
            if (eav_flag='1') then
                line_cnt    <= line_cnt + '1';
                -- scan the audio valid every eight lines
                if (line_cnt="000") then
                    scan_flag   <= '1';
                else
                    scan_flag   <= '0';
                end if;
            else
                scan_flag   <= '0';
            end if;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_PRES='0') then
                aud_pres_i  <= (others=>'0');
                oAUD_PRES   <= (others=>'0');
            elsif (scan_flag='1') then
                aud_pres_i  <= (others=>'0');
                oAUD_PRES   <= aud_pres_i;
            elsif (aud_val='1') then
                aud_pres_i(conv_integer(aud_chan))  <= '1';
            end if;
        end if;
    end process;
        
end rtl;

