-----------------------------------------------------------------------------------------
-- Description
--      Gain and then Offset Adjusting
--      Total 7 fixed clocks delay
--
-----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  KZ          2016/10/21  Initial Draft
-----------------------------------------------------------------------------------------

library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.std_logic_arith.all;
use IEEE.std_logic_unsigned.all;

entity gain_offset is
generic(
    gDATA_WIDTH     : integer:=10;      -- data width
    gGAIN_WIDTH     : integer:=11;      -- gain_in width
    gGAIN_FRAC_NUM  : integer:=7        -- the fractional bits of gain_in
    );
port(
    iCLK        : in    std_logic;
    iCLK_EN     : in    std_logic;
    iDATA       : in    std_logic_vector(gDATA_WIDTH-1 downto 0);
    iGAIN_EN    : in    std_logic;
    iGAIN       : in    std_logic_vector(gGAIN_WIDTH-1 downto 0);
    iOFFSET_EN  : in    std_logic;
    iOFFSET     : in    std_logic_vector(gDATA_WIDTH downto 0);     -- the MSB is for sign, others are the absolute value
    oDATA       : out   std_logic_vector(gDATA_WIDTH-1 downto 0)
);
end gain_offset;

architecture rtl of gain_offset is

    constant cGAIN_VECTOR1  : std_logic_vector((gDATA_WIDTH+gGAIN_FRAC_NUM-1) downto (gGAIN_FRAC_NUM-1)):=(others=>'1');

    signal gain_in          : std_logic_vector(gGAIN_WIDTH-1 downto 0);
    signal data_in          : std_logic_vector(gDATA_WIDTH-1 downto 0);

    signal data_gain        : std_logic_vector(gDATA_WIDTH+gGAIN_WIDTH-1 downto 0);
    
    signal data_gain_over   : std_logic;
    signal data_gain_d3     : std_logic_vector(gDATA_WIDTH+gGAIN_WIDTH-1 downto 0);
    type tOFFSET_DLY is array (3 downto 1) of std_logic_vector(gDATA_WIDTH downto 0);
    signal offset_en_dly    : std_logic_vector(3 downto 1);
    signal offset_dly       : tOFFSET_DLY;
    
    signal data_gain_d4     : std_logic_vector(gDATA_WIDTH-1 downto 0);
    signal offset_in        : std_logic_vector(gDATA_WIDTH downto 0);
    signal offset_sign      : std_logic;
    
    signal data_offset      : std_logic_vector(gDATA_WIDTH downto 0);
    signal offset_sign_d5   : std_logic;
    
    signal data_out         : std_logic_vector(gDATA_WIDTH-1 downto 0);
    
    attribute keep          : string;
    attribute keep of gain_in           : signal is "true";
    attribute keep of data_in           : signal is "true";
    attribute keep of data_gain         : signal is "true";
    attribute keep of data_gain_over    : signal is "true";
    attribute keep of data_gain_d3      : signal is "true";
    attribute keep of offset_en_dly     : signal is "true";
    attribute keep of data_gain_d4      : signal is "true";
    attribute keep of offset_in         : signal is "true";
    attribute keep of data_offset       : signal is "true";
    attribute keep of offset_sign_d5    : signal is "true";
    attribute keep of data_out          : signal is "true";
    
begin
    
    ---------------------------------------------------------------------------
    --  Gain Processing
    ---------------------------------------------------------------------------
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (iGAIN_EN='1') then
                    gain_in     <= iGAIN;
                else    -- unity gain_in
                    gain_in     <= (others=>'0');
                    gain_in(gGAIN_FRAC_NUM) <= '1';
                end if;
                data_in     <= iDATA;
            end if;
        end if;
    end process;
    
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                data_gain   <= data_in * gain_in;
            end if;
        end if;
    end process;
    
    -- clipping and round
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (data_gain((gDATA_WIDTH+gGAIN_WIDTH-1) downto (gDATA_WIDTH+gGAIN_FRAC_NUM))/=0) or
                   (data_gain((gDATA_WIDTH+gGAIN_FRAC_NUM-1) downto (gGAIN_FRAC_NUM-1))=cGAIN_VECTOR1) then
                    data_gain_over  <= '1';
                else
                    data_gain_over  <= '0';
                end if;
                data_gain_d3    <= data_gain;
            end if;
        end if;
    end process;
    
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (data_gain_over='1') then
                    data_gain_d4    <= (others=>'1');
                else
                    data_gain_d4    <= data_gain_d3((gDATA_WIDTH+gGAIN_FRAC_NUM-1) downto (gGAIN_FRAC_NUM)) + data_gain_d3(gGAIN_FRAC_NUM-1);
                end if;
            end if;
        end if;
    end process;
    
    ---------------------------------------------------------------------------
    --  Offset Processing
    ---------------------------------------------------------------------------
    -- pileline delay to match gain processing
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                offset_en_dly   <= offset_en_dly(2 downto 1) & iOFFSET_EN;
                offset_dly      <= offset_dly(2 downto 1) & iOFFSET;
            end if;
        end if;
    end process;
    
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (offset_en_dly(3)='1') then
                    offset_in   <= offset_dly(3);
                else
                    offset_in   <= (others=>'0');
                end if;
            end if;
        end if;
    end process;
    offset_sign <= offset_in(gDATA_WIDTH);
    
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (offset_sign='0') then   -- positive offset
                    data_offset <= ('0' & data_gain_d4) + ('0' & offset_in(gDATA_WIDTH-1 downto 0));
                else
                    data_offset <= ('0' & data_gain_d4) - ('0' & offset_in(gDATA_WIDTH-1 downto 0));
                end if;
                offset_sign_d5  <= offset_sign;
            end if;
        end if;
    end process;
    
    -- clipping
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (offset_sign_d5='0') then    -- avoid overflow
                    if (data_offset(gDATA_WIDTH)='1') then
                        data_out    <= (others=>'1');
                    else
                        data_out    <= data_offset(gDATA_WIDTH-1 downto 0);
                    end if;
                else                            -- avoid underflow
                    if (data_offset(gDATA_WIDTH)='1') then
                        data_out    <= (others=>'0');
                    else
                        data_out    <= data_offset(gDATA_WIDTH-1 downto 0);
                    end if;
                end if;
            end if;
        end if;
    end process;
    
    ---------------------------------------------------------------------------
    --  Latch Out
    ---------------------------------------------------------------------------    
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                oDATA   <= data_out;
            end if;
        end if;
    end process;

            
end rtl;

