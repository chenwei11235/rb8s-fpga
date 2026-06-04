
--*******************************************************************************************************************
-- Description:
--
-- >> Audio Fading
-- 
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2019/03/07  ZK          Initial version based on ACO's module                
--*******************************************************************************************************************

library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.std_logic_arith.all;
use IEEE.std_logic_unsigned.all;

entity audio_mute is
port (
    -- Global Control
    iFORCE_MUTE     : in    std_logic;                      -- '1' to force mute audio outputs
    iMUTE_CH_EN     : in    std_logic_vector(15 downto 0);  -- '1' to enable mute for the specified channel, otherwise always bypassed
    iFADE_CH_EN     : in    std_logic_vector(15 downto 0);  -- '1' to enable fading effects for the specified channel, otherwise mute directly
    iFADE_STEP_UP   : in    std_logic_vector(18 downto 0);  -- gain step for V-fade from low-to-high, accounted every audio sample
    iFADE_STEP_DN   : in    std_logic_vector(18 downto 0);  -- gain step for V-fade from high-to-low, accounted every audio sample
    -- Audio Clock
    iAUD_CLK        : in    std_logic;                      -- Audio Clock (49.152M)
    -- Audio Input
    iAUD_VAL_IN     : in    std_logic;
    iAUD_CHAN_IN    : in    std_logic_vector(3 downto 0);
    iAUD_DATA_IN    : in    std_logic_vector(23 downto 0);
    iAUD_CUVZ_IN    : in    std_logic_vector(3 downto 0);
    -- Audio Output
    oAUD_VAL_OUT    : out   std_logic;                      -- one iAUD_CLK high
    oAUD_CHAN_OUT   : out   std_logic_vector(3 downto 0);
    oAUD_DATA_OUT   : out   std_logic_vector(23 downto 0);
    oAUD_CUVZ_OUT   : out   std_logic_vector(3 downto 0)
);
end audio_mute;

architecture rtl of audio_mute is
    
    constant cGAIN_MUTE     : std_logic_vector(19 downto 0):=x"00000";
    constant cGAIN_UNITY    : std_logic_vector(19 downto 0):=x"80000";
    
    signal lrclk_out        : std_logic;
    signal lrclk_out_d1     : std_logic;  
    signal lrclk_out_dn     : std_logic;
    
    signal aud_valid_in_d1  : std_logic;
    signal aud_valid_in_d2  : std_logic;
    signal aud_valid_in_d3  : std_logic;
    signal aud_valid_out    : std_logic;
    signal aud_chan_out     : std_logic_vector(3 downto 0);
    signal aud_data_out     : std_logic_vector(23 downto 0);
    signal aud_cuvz_out     : std_logic_vector(3 downto 0);
    
    signal frc_mute_d1      : std_logic;
    signal frc_mute_d2      : std_logic;
    signal frc_mute_d3      : std_logic;
    signal frc_mute_up      : std_logic;
    
    type tMUTE_STATE is (GAIN_DES,MUTE,GAIN_INC,IDLE);
    signal mute_state       : tMUTE_STATE;
    signal gain_step_up     : std_logic_vector(19 downto 0);
    signal gain_step_dn     : std_logic_vector(19 downto 0);
    signal aud_gain_fd      : std_logic_vector(19 downto 0);
    signal aud_gain         : std_logic_vector(19 downto 0);
    signal fade_start       : std_logic;
    signal gain_des_done    : std_logic;
    signal gain_ins_done    : std_logic;
    
    signal aud_valid_out_pl : std_logic_vector(3 downto 0);
    signal aud_data_mul     : std_logic_vector(44 downto 0);
    signal aud_data_fade    : std_logic_vector(23 downto 0);
    signal aud_data_out_ch0 : std_logic_vector(23 downto 0);
    signal aud_data_fade_ch0: std_logic_vector(23 downto 0);
    
    component gain_sign
    generic(
        gM1_WID : integer:=8;
        gM2_WID : integer:=8
        );
    port (
        iCLK    : in    std_logic;
        iCLK_EN : in    std_logic;
        iM1     : in    std_logic_vector(gM1_WID-1 downto 0);
        iM2     : in    std_logic_vector(gM2_WID-1 downto 0);
        oMOUT   : out   std_logic_vector(gM1_WID+gM2_WID-1 downto 0)
    );
    end component;

--    attribute mark_debug    : string;
--    attribute mark_debug of frc_mute_up         : signal is "true";
--    attribute mark_debug of mute_state          : signal is "true";
--    attribute mark_debug of aud_gain            : signal is "true";
--    attribute mark_debug of aud_valid_out_pl    : signal is "true";
--    attribute mark_debug of aud_valid_out       : signal is "true";
--    attribute mark_debug of aud_chan_out        : signal is "true";
--    attribute mark_debug of aud_data_out        : signal is "true";
--    attribute mark_debug of aud_data_mul        : signal is "true";
--    attribute mark_debug of aud_data_fade       : signal is "true";
--    attribute mark_debug of aud_data_out_ch0    : signal is "true";
--    attribute mark_debug of aud_data_fade_ch0   : signal is "true";
        
begin
    
    lrclk_out   <= iAUD_CHAN_IN(iAUD_CHAN_IN'high);
    process(iAUD_CLK)
    begin
        if (iAUD_CLK'event and iAUD_CLK='1') then
            lrclk_out_d1    <= lrclk_out;
            lrclk_out_dn    <= (not lrclk_out) and lrclk_out_d1;
            -- delay iAUD_VAL_IN several clocks, to make sure aud_valid_out is later than lrclk_out_dn
            aud_valid_in_d1 <= iAUD_VAL_IN;
            aud_valid_in_d2 <= aud_valid_in_d1;
            aud_valid_in_d3 <= aud_valid_in_d2;
        end if;
    end process;
    
    process(iAUD_CLK)
    begin
        if (iAUD_CLK'event and iAUD_CLK='1') then
            if (aud_valid_in_d3='1') then
                aud_valid_out   <= '1';
                aud_chan_out    <= iAUD_CHAN_IN;
                aud_data_out    <= iAUD_DATA_IN;
                aud_cuvz_out    <= iAUD_CUVZ_IN;
            else
                aud_valid_out   <= '0';
            end if;
        end if;
    end process;
    
    -------------------------------------------------------
    -- Audio Fading State Control
    -------------------------------------------------------
    process(iAUD_CLK)
    begin
        if (iAUD_CLK'event and iAUD_CLK='1') then
            frc_mute_d1     <= iFORCE_MUTE;
            frc_mute_d2     <= frc_mute_d1;
            frc_mute_d3     <= frc_mute_d2;
            frc_mute_up     <= frc_mute_d2 and (not frc_mute_d3);
        end if;
    end process;
    
    -- calculate the gain with fading effects
    -- decreasing or increasing every audio sample clock                                 
    gain_step_up<= x"00444" when iFADE_STEP_UP=("000" & x"0000") else  -- default 10ms fading duration
                  ('0' & iFADE_STEP_UP);
    gain_step_dn<= x"00444" when iFADE_STEP_DN=("000" & x"0000") else  -- default 10ms fading duration
                  ('0' & iFADE_STEP_DN);              
    process(iAUD_CLK)
    begin
        if (iAUD_CLK'event and iAUD_CLK='1') then
            if (frc_mute_up='1') then
                fade_start  <= '1';
                mute_state  <= GAIN_DES;
                
                if (fade_start='1') then    -- the last fading operation isn't done, use previous gain value
                    aud_gain_fd <= aud_gain_fd;
                else
                    aud_gain_fd <= cGAIN_UNITY;
                end if;
            else
                case mute_state is
                when GAIN_DES   =>  if (lrclk_out_dn='1') then
                                        if (gain_des_done='1') then
                                            aud_gain_fd <= (others=>'0');
                                            mute_state  <= MUTE;
                                        else
                                            aud_gain_fd <= aud_gain_fd - gain_step_dn;
                                        end if;
                                    end if;
                when MUTE       =>  if (frc_mute_d2='1') then   -- force mute, stay here
                                        mute_state  <= MUTE;
                                    elsif (lrclk_out_dn='1') then
                                        mute_state  <= GAIN_INC;
                                    end if;
                                    aud_gain_fd    <= (others=>'0');
                when GAIN_INC   =>  if (lrclk_out_dn='1') then
                                        if (gain_ins_done='1') then
                                            mute_state  <= IDLE;
                                            aud_gain_fd <= cGAIN_UNITY;
                                        else
                                            aud_gain_fd <= aud_gain_fd + gain_step_up;
                                        end if;
                                    end if;
                when IDLE       =>  aud_gain_fd <= cGAIN_UNITY;
                                    fade_start  <= '0';
                when others     =>
                end case;
            end if;
        end if;
    end process;
    
    -- gain threshold comparator
    process(iAUD_CLK)
    begin
        if (iAUD_CLK'event and iAUD_CLK='1') then
            if (aud_gain_fd<=gain_step_dn) then
                gain_des_done   <= '1';
            else
                gain_des_done   <= '0';
            end if;
            if (aud_gain_fd>= (cGAIN_UNITY - gain_step_up)) then
                gain_ins_done   <= '1';
            else
                gain_ins_done   <= '0';
            end if;
        end if;
    end process;
    
    -- Gain Value Selection
    process(iAUD_CLK)
    begin
        if (iAUD_CLK'event and iAUD_CLK='1') then
            -- no mute for this channel
            if (iMUTE_CH_EN(conv_integer(aud_chan_out))='0') then   
                aud_gain    <= cGAIN_UNITY;
            -- no fading effects for this channel
            elsif (iFADE_CH_EN(conv_integer(aud_chan_out))='0' and mute_state/=IDLE) then   
                aud_gain    <= cGAIN_MUTE;
            -- fading effects
            else                                        
                aud_gain    <= aud_gain_fd;
            end if;
        end if;
    end process;
    
    -------------------------------------------------------
    -- Pipe Line for Fading Calculation
    -------------------------------------------------------
    -- because the all the data are stable within the interval,
    -- therefore it is not necessary to latch again along with the pipelines
    process(iAUD_CLK)
    begin
        if (iAUD_CLK'event and iAUD_CLK='1') then
            aud_valid_out_pl    <= aud_valid_out_pl(2 downto 0) & aud_valid_out;
        end if;
    end process;
    
    gain_sign_inst: gain_sign
    generic map(
        gM1_WID => 24,
        gM2_WID => 21
        )
    port map(
        iCLK    => iAUD_CLK,
        iCLK_EN => aud_valid_out_pl(1),
        iM1     => aud_data_out,
        iM2     => ('0' & aud_gain),
        oMOUT   => aud_data_mul
    );
    
    process(iAUD_CLK)
    begin
        if (iAUD_CLK'event and iAUD_CLK='1') then
            if (aud_valid_out_pl(2)='1') then
                -- because the max value of aud_gain is only 0dB, therefore it is not necessary to care about overflow scenario
                aud_data_fade   <= aud_data_mul(44) & aud_data_mul(41 downto 19);
            end if;
        end if;
    end process;
    
    process(iAUD_CLK)
    begin
        if (iAUD_CLK'event and iAUD_CLK='1') then
            if (aud_valid_out_pl(3)='1') then
                oAUD_VAL_OUT    <= '1';
                oAUD_CHAN_OUT   <= aud_chan_out;
                oAUD_CUVZ_OUT   <= aud_cuvz_out;
                oAUD_DATA_OUT   <= aud_data_fade;
            else
                oAUD_VAL_OUT    <= '0';
            end if;
        end if;
    end process;
    
    -------------------------------------------------------
    -- Debug
    -------------------------------------------------------
    process(iAUD_CLK)
    begin
        if (iAUD_CLK'event and iAUD_CLK='1') then
            if (aud_valid_out='1' and aud_chan_out="0000") then
                aud_data_out_ch0    <= aud_data_out;
            end if;
        end if;
    end process;
    
    process(iAUD_CLK)
    begin
        if (iAUD_CLK'event and iAUD_CLK='1') then
            if (aud_valid_out_pl(3)='1' and aud_chan_out="0000") then
                aud_data_fade_ch0   <= aud_data_fade;
            end if;
        end if;
    end process;
    
end rtl;

--*************************************************************************************
--      Module gain_sign
--*************************************************************************************
library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.std_logic_arith.all;
use IEEE.std_logic_signed.all;

entity gain_sign is
generic(
    gM1_WID : integer:=8;
    gM2_WID : integer:=8
    );
port (
    iCLK    : in    std_logic;
    iCLK_EN : in    std_logic;
    iM1     : in    std_logic_vector(gM1_WID-1 downto 0);
    iM2     : in    std_logic_vector(gM2_WID-1 downto 0);
    oMOUT   : out   std_logic_vector(gM1_WID+gM2_WID-1 downto 0)
);
end gain_sign;

architecture rtl of gain_sign is
        
begin
    
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                oMOUT   <= iM1 * iM2;
            end if;
        end if;
    end process;
    
end rtl;

