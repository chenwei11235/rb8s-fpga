--*******************************************************************************************************************
-- Description:
--
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/02/22  ZK          Initial version
--  1.2     2018/03/29  ZK          Re-map aud_data_32b which benifits for CPU processing         
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity audio_storage_mapping is
port (
    -- Clock
    iVID_CLK        : in    std_logic;
    -- Inputs
    iAUD_VALID      : in    std_logic;
    iAUD_CHAN       : in    std_logic_vector(3 downto 0);
    iAUD_DATA       : in    std_logic_vector(23 downto 0);
    iAUD_CUVZ       : in    std_logic_vector(3 downto 0);
    -- Outputs
    oSTRG_DVALID    : out   std_logic;                      -- storage data valid
    oSTRG_DATA      : out   std_logic_vector(511 downto 0)
);
end audio_storage_mapping;

architecture rtl of audio_storage_mapping is

    signal aud_valid        : std_logic;
    signal aud_chan         : std_logic_vector(3 downto 0);
    signal aud_data         : std_logic_vector(23 downto 0);
    signal aud_cuvz         : std_logic_vector(3 downto 0);
        
    signal aud_data_32b     : std_logic_vector(31 downto 0);
    signal aud_data_512b    : std_logic_vector(511 downto 0);
    signal aud_valid_d1     : std_logic;
    signal aud_chan_d1      : std_logic_vector(3 downto 0);
                             
begin
    
    -- LR data re-order
    -- in FPGA logic, chan(3) is for L/R channel. While for storing, chan(0) is for L/R channel
    aud_chan_LR_inst: entity work.aud_chan_LR
    generic map(
        gMODE           => '0'
        )
    port map(
        -- Clock
        iAUD_CLK        => iVID_CLK,
        -- Inputs
        iAUD_VALID      => iAUD_VALID,
        iAUD_CHAN       => iAUD_CHAN,
        iAUD_DATA       => iAUD_DATA,
        iAUD_CUVZ       => iAUD_CUVZ,
        -- Outputs
        oAUD_VALID      => aud_valid,
        oAUD_CHAN       => aud_chan,
        oAUD_DATA       => aud_data,
        oAUD_CUVZ       => aud_cuvz
    );
   
    aud_data_32b    <= aud_data & aud_cuvz & aud_chan;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (aud_valid='1') then
                aud_data_512b   <= aud_data_32b & aud_data_512b(511 downto 32);
            end if;
            aud_valid_d1    <= aud_valid;
            aud_chan_d1     <= aud_chan;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (aud_valid_d1='1' and aud_chan_d1="1111") then
                oSTRG_DVALID    <= '1';
                oSTRG_DATA      <= aud_data_512b;
            else
                oSTRG_DVALID    <= '0';
            end if;
        end if;
    end process;
            
end rtl;
