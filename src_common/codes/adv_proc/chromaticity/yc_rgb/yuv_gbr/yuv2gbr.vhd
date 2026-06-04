--*******************************************************************************************************************
-- Description:
--      YUV 444 to GBR 444 Conversion
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/03/27  ZK          Initial version
--  1.2     2018/07/15  ZK          Update to 12 bit precision
--  1.3     2018/07/15  ZK          Append the sign flag to the LSB
--  1.4     2019/01/23  ZK          Move the clipping function to MatrixMult     
--  1.5     2020/03/06  WYK         Add the port oACT_OUT 
--*******************************************************************************************************************

library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

library work;
use work.MatrixMultPkg.all;

entity yuv2gbr is
generic(
    gUV_SIGNED  : std_logic:='1'    -- signed for UV matrix; unsigned for normal matrix
    );
port(
    iBYPASS     : in    std_logic;
    iCOEFF      : in    D3x3x18array;
    iVID_CLK    : in    std_logic;
    iVID_CE     : in    std_logic;
    iVID_FVH    : in    std_logic_vector(2 downto 0);
    iVID_YUV    : in    std_logic_vector(35 downto 0);   -- no offset, the 2 lsb of each component is the fraction
    oVID_FVH    : out   std_logic_vector(2 downto 0);
    oACT_OUT    : out   std_logic;
    oVID_GBR    : out   std_logic_vector(35 downto 0)    -- the 2 lsb of each component is the fraction
);
end yuv2gbr;

architecture rtl of yuv2gbr is

    signal coeff_in     : D3x3x18array;
    signal y_norm       : std_logic_vector(11 downto 0);
    signal u_norm       : std_logic_vector(11 downto 0);
    signal v_norm       : std_logic_vector(11 downto 0);
    signal vid_act      : std_logic;
    signal y_matrix_in  : std_logic_vector(15 downto 0);
    signal u_matrix_in  : std_logic_vector(15 downto 0);
    signal v_matrix_in  : std_logic_vector(15 downto 0);
    
    signal g_out        : std_logic_vector(15 downto 0);
    signal b_out        : std_logic_vector(15 downto 0);
    signal r_out        : std_logic_vector(15 downto 0);
    signal act_out      : std_logic;
    
    signal g_under      : std_logic;
    signal g_over       : std_logic;
    signal b_under      : std_logic;
    signal b_over       : std_logic;
    signal r_under      : std_logic;
    signal r_over       : std_logic;
    signal act_out_d    : std_logic;
    signal g_out_d      : std_logic_vector(15 downto 0);
    signal b_out_d      : std_logic_vector(15 downto 0);
    signal r_out_d      : std_logic_vector(15 downto 0); 
    
    signal vid_fvh_d1   : std_logic_vector(2 downto 0);
    signal vid_fvh_d2   : std_logic_vector(2 downto 0);
    signal vid_fvh_d3   : std_logic_vector(2 downto 0);
    signal vid_fvh_d4   : std_logic_vector(2 downto 0);
    signal vid_fvh_d5   : std_logic_vector(2 downto 0);
    signal vid_fvh_d6   : std_logic_vector(2 downto 0);
    signal vid_fvh_d7   : std_logic_vector(2 downto 0);
    signal vid_fvh_d8   : std_logic_vector(2 downto 0);
                    
begin
    
    -- YCbCr To GBR Coefficients
--    coeff_in(0)(0)  <= "000010000000000000" when iHD0SD1='1' else "000010000000000000";
--    coeff_in(0)(1)  <= "111111010100111100" when iHD0SD1='1' else "111111101000100100";
--    coeff_in(0)(2)  <= "111110100110101001" when iHD0SD1='1' else "111111000101011011";
--    coeff_in(1)(0)  <= "000010000000000000" when iHD0SD1='1' else "000010000000000000";
--    coeff_in(1)(1)  <= "000011011101110000" when iHD0SD1='1' else "000011101000001110";
--    coeff_in(1)(2)  <= "000000000000000000" when iHD0SD1='1' else "000000000000000000";
--    coeff_in(2)(0)  <= "000010000000000000" when iHD0SD1='1' else "000010000000000000";
--    coeff_in(2)(1)  <= "000000000000000000" when iHD0SD1='1' else "000000000000000000";
--    coeff_in(2)(2)  <= "000010101111011100" when iHD0SD1='1' else "000011000101000101";
    coeff_in    <= iCOEFF;
    
    vid_act     <= (not iVID_FVH(1)) and (not iVID_FVH(0));
    y_norm      <= iVID_YUV(35 downto 24);
    u_norm      <= iVID_YUV(23 downto 12);
    v_norm      <= iVID_YUV(11 downto 0);
    
    y_matrix_in <= "000" & y_norm & '0';                              -- Luma is always positive
    
    uv_matrix: if (gUV_SIGNED='1') generate
        u_matrix_in <= u_norm(11) & u_norm(11) & u_norm(11) & u_norm & u_norm(11);  -- Chroma is signed
        v_matrix_in <= v_norm(11) & v_norm(11) & v_norm(11) & v_norm & v_norm(11);  -- Chroma is signed
    end generate uv_matrix;
    
    normal_matrix: if (gUV_SIGNED='0') generate
        u_matrix_in <= "000" & u_norm & '0';    -- Chroma is unsigned
        v_matrix_in <= "000" & v_norm & '0';    -- Chroma is unsigned
    end generate normal_matrix;
    
    -- 6 clocks delay
    ToGBR: entity work.MatrixMult
    generic map(
        gOUT_BITS   => 12,
        gC_OUT_SIGN => '0'
        )
    port map
    (
        iClk         => iVID_CLK,
        iYCen        => iVID_CE,
        iActvVid     => vid_act,
        iBypass      => iBYPASS,
        iYdata       => y_matrix_in,
        iCBdata      => u_matrix_in,
        iCRdata      => v_matrix_in,
        iCoeff       => coeff_in,
        oActvVid     => act_out,
        oBypass      => open,
        oYdata       => g_out,
        oCBdata      => b_out,
        oCRdata      => r_out,
        oDbg         => open
    );
    -- output
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                oVID_GBR    <= g_out(12 downto 1) & b_out(12 downto 1) & r_out(12 downto 1);
                oACT_OUT    <= act_out;
            end if;
        end if;
    end process;

    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then    
                vid_fvh_d1  <= iVID_FVH;
                vid_fvh_d2  <= vid_fvh_d1;
                vid_fvh_d3  <= vid_fvh_d2;
                vid_fvh_d4  <= vid_fvh_d3;
                vid_fvh_d5  <= vid_fvh_d4;
                vid_fvh_d6  <= vid_fvh_d5;
                vid_fvh_d7  <= vid_fvh_d6;
            end if;
        end if;
    end process;
    oVID_FVH    <= vid_fvh_d7;
        
--    process(iVID_CLK)
--    begin
--        if (iVID_CLK'event and iVID_CLK='1') then
--            if (iVID_CE='1') then
--                if (g_out(15)='1') then
--                    g_under <= '1';
--                    g_over  <= '0';
--                elsif (g_out(14)='1' or g_out(13)='1') then
--                    g_under <= '0';
--                    g_over  <= '1';
--                else
--                    g_under <= '0';
--                    g_over  <= '0';
--                end if;
--                if (b_out(15)='1') then
--                    b_under <= '1';
--                    b_over  <= '0';
--                elsif (b_out(14)='1' or b_out(13)='1') then
--                    b_under <= '0';
--                    b_over  <= '1';
--                else
--                    b_under <= '0';
--                    b_over  <= '0';
--                end if;
--                if (r_out(15)='1') then
--                    r_under <= '1';
--                    r_over  <= '0';
--                elsif (r_out(14)='1' or r_out(13)='1') then
--                    r_under <= '0';
--                    r_over  <= '1';
--                else
--                    r_under <= '0';
--                    r_over  <= '0';
--                end if;
--                act_out_d   <= act_out;
--                g_out_d     <= g_out;
--                b_out_d     <= b_out;
--                r_out_d     <= r_out;
--            end if;
--        end if;
--    end process;
    
--    -- output
--    process(iVID_CLK)
--    begin
--        if (iVID_CLK'event and iVID_CLK='1') then
--            if (iVID_CE='1') then
--                if (iBYPASS='0' and act_out_d='1') then
--                    if (g_under='1') then
--                        oVID_GBR(35 downto 24)  <= (others=>'0');
--                    elsif (g_over='1') then
--                        oVID_GBR(35 downto 24)  <= (others=>'1');
--                    else
--                        oVID_GBR(35 downto 24)  <= g_out_d(12 downto 1);
--                    end if;
--                    if (b_under='1') then
--                        oVID_GBR(23 downto 12)  <= (others=>'0');
--                    elsif (b_over='1') then
--                        oVID_GBR(23 downto 12)  <= (others=>'1');
--                    else
--                        oVID_GBR(23 downto 12)  <= b_out_d(12 downto 1);
--                    end if;
--                    if (r_under='1') then
--                        oVID_GBR(11 downto 0)   <= (others=>'0');
--                    elsif (r_over='1') then
--                        oVID_GBR(11 downto 0)   <= (others=>'1');
--                    else
--                        oVID_GBR(11 downto 0)   <= r_out_d(12 downto 1);
--                    end if;
--                else
--                    oVID_GBR    <= g_out_d(12 downto 1) & b_out_d(12 downto 1) & r_out_d(12 downto 1);
--                end if;
--            end if;
--        end if;
--    end process;

--    process(iVID_CLK)
--    begin
--        if (iVID_CLK'event and iVID_CLK='1') then
--            if (iVID_CE='1') then    
--                vid_fvh_d1  <= iVID_FVH;
--                vid_fvh_d2  <= vid_fvh_d1;
--                vid_fvh_d3  <= vid_fvh_d2;
--                vid_fvh_d4  <= vid_fvh_d3;
--                vid_fvh_d5  <= vid_fvh_d4;
--                vid_fvh_d6  <= vid_fvh_d5;
--                vid_fvh_d7  <= vid_fvh_d6;
--                vid_fvh_d8  <= vid_fvh_d7;
--            end if;
--        end if;
--    end process;
--    oVID_FVH    <= vid_fvh_d8;
    
end rtl;

