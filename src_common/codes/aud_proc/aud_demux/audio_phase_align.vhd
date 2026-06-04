
--*****************************************************************************************
-- Description:
-- 
-- >> This block is used to algin the demux audio data for each channel based on Z bit
-- >> Meanwhile, the output audio samples are averaged to LRCLK (around 48K) 
--
--*****************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2016/11/01  KZ          Initial version                      
--*****************************************************************************************

library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.std_logic_arith.all;
use IEEE.std_logic_unsigned.all;

entity audio_phase_align is 
port (
    iCLK        : in    std_logic;
    iLRCLK      : in    std_logic;
    -- Audio Inputs
    iAUD_VALID  : in    std_logic;
    iAUD_CHAN   : in    std_logic_vector(3 downto 0);
    iAUD_DATA   : in    std_logic_vector(23 downto 0);
    iAUD_CUVZ   : in    std_logic_vector(3 downto 0);
    iAUD_PRES   : in    std_logic_vector(15 downto 0);
    -- Audio Outputs
    oAUD_VALID  : out   std_logic;
    oAUD_CHAN   : out   std_logic_vector(3 downto 0);
    oAUD_DATA   : out   std_logic_vector(23 downto 0);
    oAUD_CUVZ   : out   std_logic_vector(3 downto 0)
);
end audio_phase_align;

architecture rtl of audio_phase_align is

    -------------------------------------------------------
    -- Input Side
    -------------------------------------------------------
    signal z_bit            : std_logic_vector(15 downto 0);
    signal aud_valid_in     : std_logic_vector(2 downto 0);
    signal aud_chan_i       : integer range 0 to 15;
    signal z_bit_in         : std_logic;

    -------------------------------------------------------
    -- Output Side
    -------------------------------------------------------
    signal lrclk            : std_logic;
    signal lrclk_dn         : std_logic;
    signal lrclk_up         : std_logic;
    signal interval_cnt     : std_logic_vector(5 downto 0);
    
    signal aud_chan_out     : std_logic_vector(3 downto 0);
    signal aud_valid_out    : std_logic;
    signal aud_valid_out_d  : std_logic;
    signal z_bit_out        : std_logic;
    signal z_bit_out_d1     : std_logic;
    signal z_bit_out_up     : std_logic;

    -------------------------------------------------------
    -- Block RAM
    -------------------------------------------------------
    signal ram_wrptr_addr   : std_logic_vector(3 downto 0);
    signal ram_wrptr_wen    : std_logic;
    signal ram_wrptr_wdata  : std_logic_vector(5 downto 0);
    signal ram_wrptr_ren    : std_logic;
    signal ram_wrptr_rdata  : std_logic_vector(5 downto 0);
    
    signal ram_smpl_wen     : std_logic;
    signal ram_smpl_waddr   : std_logic_vector(9 downto 0);
    signal ram_smpl_wdata   : std_logic_vector(27 downto 0);
    signal ram_smpl_ren     : std_logic;
    signal ram_smpl_raddr   : std_logic_vector(9 downto 0);
    signal ram_smpl_rdata   : std_logic_vector(27 downto 0);

    component DualRam
    generic(
        RAM_TYPE        : string;
        DEPTH_LOG2      : integer;
        WIDTH           : integer
    );
    port (
        iWR_CLK         : in    std_logic;
        iWR_EN          : in    std_logic;
        iWR_ADDR        : in    std_logic_vector((DEPTH_LOG2-1) downto 0);
        iWR_DATA        : in    std_logic_vector((WIDTH-1) downto 0);
        
        iRD_CLK         : in    std_logic;
        iRD_EN          : in    std_logic;
        iRD_ADDR        : in    std_logic_vector((DEPTH_LOG2-1) downto 0);
        oRD_DATA        : out   std_logic_vector((WIDTH-1) downto 0)
    );
    end component;
    
    attribute keep      : string;
    attribute keep of z_bit_in          : signal is "true"; -- trigger
    attribute keep of ram_wrptr_addr    : signal is "true";
    attribute keep of ram_wrptr_wen     : signal is "true";
    attribute keep of ram_wrptr_wdata   : signal is "true";
    attribute keep of ram_wrptr_ren     : signal is "true";
    attribute keep of ram_wrptr_rdata   : signal is "true";
    
    attribute keep of interval_cnt      : signal is "true";
    attribute keep of aud_chan_out      : signal is "true";
    attribute keep of aud_valid_out     : signal is "true";
    attribute keep of z_bit_out_up      : signal is "true"; -- trigger
    attribute keep of ram_smpl_wen      : signal is "true";
    attribute keep of ram_smpl_waddr    : signal is "true"; -- trigger
    attribute keep of ram_smpl_ren      : signal is "true";
    attribute keep of ram_smpl_raddr    : signal is "true"; -- trigger
    
begin
    
    -------------------------------------------------------
    -- Input Side
    -------------------------------------------------------
    -- capture the Z bit 
    -- Z bit is used to align the audio samples for each channel
    -- the right channel is always aligned with left channel
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            z_bit_capture: for i in 0 to 7 loop
                if (iAUD_VALID='1') then
                    if (iAUD_CHAN(3)='0' and iAUD_CHAN(2 downto 0)=conv_std_logic_vector(i,3)) then
                        z_bit(i)    <= iAUD_CUVZ(0);
                    end if;
                end if;
            end loop;
        end if;
    end process;
    z_bit(15 downto 8)  <= z_bit(7 downto 0); 
    
    -- at least, there are three clocks between each iAUD_VALID
    -- therefore we could utilize this interval for the state control
    aud_valid_in(0) <= iAUD_VALID;
    aud_chan_i      <= conv_integer(iAUD_CHAN);
    z_bit_in        <= z_bit(aud_chan_i) and iAUD_PRES(aud_chan_i);
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            aud_valid_in(1) <= aud_valid_in(0);
            aud_valid_in(2) <= aud_valid_in(1);
            
            -- state 1: prepare the address to read out the wr ptr for the last sample
            if (aud_valid_in(0)='1') then   
                ram_wrptr_ren   <= '1';
                ram_wrptr_addr  <= iAUD_CHAN;
                ram_smpl_wen    <= '0';
            -- state 2: wait for the wr ptr, also benifts for the timing of signal z_bit
            elsif (aud_valid_in(1)='1') then
                ram_wrptr_ren   <= '0';
            -- state 3: latch samples to the memory, also calculate and latch the wr_address for each channel
            elsif (aud_valid_in(2)='1') then
                ram_smpl_wen    <= '1';
                ram_smpl_wdata  <= iAUD_CUVZ & iAUD_DATA;
                ram_wrptr_wen   <= '1';
                if (z_bit_in='1') then
                    ram_smpl_waddr  <= iAUD_CHAN & "000000";
                elsif (ram_wrptr_rdata="101111") then   -- 47
                    ram_smpl_waddr  <= iAUD_CHAN & "000000";
                else
                    ram_smpl_waddr  <= iAUD_CHAN & (ram_wrptr_rdata + '1');
                end if;
            else
                ram_smpl_wen    <= '0';
            end if;
        end if;
    end process;
    ram_wrptr_wdata <= ram_smpl_waddr(5 downto 0);

    -------------------------------------------------------
    -- Output Side
    -------------------------------------------------------
    -- ideally, iLRCLK is 48K, if iCLK is 49.152M, there are 64 clocks for each channel
    -- actually, iCLK is either 74M or 148M which is much fast than 49.152M
    -- but we could still make the interval as 64 clocks, that also benifits to handle the big jitter of iLRCLK
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            lrclk   <= iLRCLK;
            lrclk_dn<= (not iLRCLK) and lrclk;  -- start of left channels
            lrclk_up<= iLRCLK and (not lrclk);  -- start of right channels

            if (lrclk_dn='1' or lrclk_up='1') then
                interval_cnt    <= "000000";
            else
                interval_cnt    <= interval_cnt + '1';
            end if;
            
            if (lrclk_dn='1') then
                aud_chan_out    <= "0000";
                aud_valid_out   <= '1';
            elsif (lrclk_up='1') then
                aud_chan_out    <= "1000";
                aud_valid_out   <= '1';
            elsif (interval_cnt="111111") then
                if (lrclk='0' and aud_chan_out/="0111") then
                    aud_chan_out    <= aud_chan_out + '1';
                    aud_valid_out   <= '1';
                elsif (lrclk='1' and aud_chan_out/="1111") then
                    aud_chan_out    <= aud_chan_out + '1';
                    aud_valid_out   <= '1';
                end if;
            else
                aud_valid_out   <= '0';
            end if;
        end if;
    end process;
    
    -- z_bit_out is used to determine whether it is necessary to reset the ram_smpl_raddr
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iAUD_PRES(0)='1') then
                z_bit_out   <= z_bit(0);
            elsif (iAUD_PRES(1)='1') then
                z_bit_out   <= z_bit(1);
            elsif (iAUD_PRES(2)='1') then
                z_bit_out   <= z_bit(2);
            elsif (iAUD_PRES(3)='1') then
                z_bit_out   <= z_bit(3);
            elsif (iAUD_PRES(4)='1') then
                z_bit_out   <= z_bit(4);
            elsif (iAUD_PRES(5)='1') then
                z_bit_out   <= z_bit(5);
            elsif (iAUD_PRES(6)='1') then
                z_bit_out   <= z_bit(6);
            elsif (iAUD_PRES(7)='1') then
                z_bit_out   <= z_bit(7);
            else
                z_bit_out   <= '0';
            end if;
            z_bit_out_d1    <= z_bit_out;
            z_bit_out_up    <= z_bit_out and (not z_bit_out_d1);
        end if;
    end process;
    
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            -- use z_bit_out_up to make the ram_smpl_raddr back to the center
            -- the ram_smpl_waddr should be at 0, ideally ram_smpl_raddr should be at 24
            if (z_bit_out_up='1') then  
                if (ram_smpl_raddr(5 downto 0)<= conv_std_logic_vector(7,6) or 
                    ram_smpl_raddr(5 downto 0)>= conv_std_logic_vector(40,6)) then
                    ram_smpl_raddr(5 downto 0)  <= conv_std_logic_vector(24,6);
                end if;
            elsif (lrclk_dn='1') then
                if (ram_smpl_raddr(5 downto 0)="101111") then   -- 47
                    ram_smpl_raddr(5 downto 0)  <= "000000";
                else
                    ram_smpl_raddr(5 downto 0)  <= ram_smpl_raddr(5 downto 0) + '1';
                end if;
            end if;
        end if;
    end process;
    ram_smpl_raddr(9 downto 6)  <= aud_chan_out;
    ram_smpl_ren                <= aud_valid_out;
    
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            aud_valid_out_d <= aud_valid_out;
            if (aud_valid_out_d='1') then
                oAUD_VALID  <= '1';
                oAUD_CHAN   <= aud_chan_out;
                if (iAUD_PRES(conv_integer(aud_chan_out))='1') then
                    oAUD_DATA   <= ram_smpl_rdata(23 downto 0);
                    oAUD_CUVZ   <= ram_smpl_rdata(27 downto 24);
                else
                    oAUD_DATA   <= (others=>'0');
                    oAUD_CUVZ   <= (others=>'0');
                end if;
            else
                oAUD_VALID  <= '0';
            end if;
        end if;
    end process;

    -------------------------------------------------------
    -- Block RAM
    -------------------------------------------------------
    ram_wrptr: DualRam
    generic map(
        RAM_TYPE    => "distributed",
        DEPTH_LOG2  => 4,
        WIDTH       => 6
    )
    port map(
        iWR_CLK     => iCLK,
        iWR_EN      => ram_wrptr_wen,
        iWR_ADDR    => ram_wrptr_addr,
        iWR_DATA    => ram_wrptr_wdata,
        
        iRD_CLK     => iCLK,
        iRD_EN      => ram_wrptr_ren,
        iRD_ADDR    => ram_wrptr_addr,
        oRD_DATA    => ram_wrptr_rdata
    );
    
    -- address (9 downto 6): channel id
    -- address (5 downto 0): samples for each channel (only use 48=192/4)
    ram_aud_smpl: DualRam
    generic map(
        RAM_TYPE    => "block",
        DEPTH_LOG2  => 10,
        WIDTH       => 28
    )
    port map(
        iWR_CLK     => iCLK,
        iWR_EN      => ram_smpl_wen,
        iWR_ADDR    => ram_smpl_waddr,
        iWR_DATA    => ram_smpl_wdata,
        
        iRD_CLK     => iCLK,
        iRD_EN      => ram_smpl_ren,
        iRD_ADDR    => ram_smpl_raddr,
        oRD_DATA    => ram_smpl_rdata
    );
    
end rtl;