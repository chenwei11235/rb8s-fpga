--*******************************************************************************************************************
-- Description:
--      RGB to YUV convert
--      Note: Cb/Cr are signed data
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/04/01  ZK          Initial version
--  1.2     2018/07/15  ZK          Change RGB inputs to 12 bit precision
--  1.3     2019/01/23  ZK          Move the clipping function to MatrixMult        
--*******************************************************************************************************************

library ieee;
use ieee.numeric_std.all;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

library work;
use work.MatrixMultPkg.all;

entity gbr2yuv is
port (
    iBYPASS     : in    std_logic;
    iCOEFF      : in    D3x3x18array;
    iVID_CLK    : in    std_logic;
    iVID_CE     : in    std_logic;
    iVID_FVH    : in    std_logic_vector(2 downto 0);
    iVID_GBR    : in    std_logic_vector(35 downto 0);
    oVID_FVH    : out   std_logic_vector(2 downto 0);
    oVID_YUV    : out   std_logic_vector(29 downto 0)
);
end gbr2yuv;

architecture RTL of gbr2yuv is 
    
    signal coeff_in     : D3x3x18array;
    signal vid_act      : std_logic;
    signal g_matrix_in  : std_logic_vector(15 downto 0);
    signal b_matrix_in  : std_logic_vector(15 downto 0);
    signal r_matrix_in  : std_logic_vector(15 downto 0);
    
    signal act_out      : std_logic;
    signal y_out        : std_logic_vector(15 downto 0);
    signal cb_out       : std_logic_vector(15 downto 0);
    signal cr_out       : std_logic_vector(15 downto 0);
    
    signal y_under      : std_logic;
    signal y_over       : std_logic;
    signal cb_under     : std_logic;
    signal cb_over      : std_logic;
    signal cr_under     : std_logic;
    signal cr_over      : std_logic;
                
    signal act_out_d    : std_logic;
    signal y_out_d      : std_logic_vector(15 downto 0);
    signal cb_out_d     : std_logic_vector(15 downto 0);
    signal cr_out_d     : std_logic_vector(15 downto 0);
    
    signal y_dout       : std_logic_vector(9 downto 0);
    signal cb_dout      : std_logic_vector(9 downto 0);
    signal cr_dout      : std_logic_vector(9 downto 0);
     
    signal vid_fvh_d1   : std_logic_vector(2 downto 0);
    signal vid_fvh_d2   : std_logic_vector(2 downto 0);
    signal vid_fvh_d3   : std_logic_vector(2 downto 0);
    signal vid_fvh_d4   : std_logic_vector(2 downto 0);
    signal vid_fvh_d5   : std_logic_vector(2 downto 0);
    signal vid_fvh_d6   : std_logic_vector(2 downto 0);
    signal vid_fvh_d7   : std_logic_vector(2 downto 0);
    signal vid_fvh_d8   : std_logic_vector(2 downto 0);
        
begin
    
    -- GBR To YCbCr Coefficients
--    coeff_in(0)(0) <= "000001001011001000" when iHD0SD1='1' else "000001011011100011";
--    coeff_in(0)(1) <= "000000001110100110" when iHD0SD1='1' else "000000001001001111";
--    coeff_in(0)(2) <= "000000100110010001" when iHD0SD1='1' else "000000011011001101";
--    coeff_in(1)(0) <= "111111010100101000" when iHD0SD1='1' else "111111001101100010";
--    coeff_in(1)(1) <= "000001000001011101" when iHD0SD1='1' else "000001000001011101";
--    coeff_in(1)(2) <= "111111101001111010" when iHD0SD1='1' else "111111110001000000";
--    coeff_in(2)(0) <= "111111001001001100" when iHD0SD1='1' else "111111000100100010";
--    coeff_in(2)(1) <= "111111110101010110" when iHD0SD1='1' else "111111111010000000";
--    coeff_in(2)(2) <= "000001000001011101" when iHD0SD1='1' else "000001000001011101";
    coeff_in    <= iCOEFF;
    
    -- GBR are all positive
    g_matrix_in <= "000" & iVID_GBR(35 downto 24) & '0';
    b_matrix_in <= "000" & iVID_GBR(23 downto 12) & '0';
    r_matrix_in <= "000" & iVID_GBR(11 downto 0)   & '0';
    vid_act     <= (not iVID_FVH(1)) and (not iVID_FVH(0));
    
    -- 6 clocks delay
    ToYUV: entity work.MatrixMult
    generic map(
        gOUT_BITS   => 10,
        gC_OUT_SIGN => '1'
        )
    port map
    (
        iClk         => iVID_CLK,
        iYCen        => iVID_CE,
        iActvVid     => vid_act,
        iBypass      => iBYPASS,
        iYdata       => g_matrix_in,
        iCBdata      => b_matrix_in,
        iCRdata      => r_matrix_in,
        iCoeff       => coeff_in,
        oActvVid     => act_out,
        oBypass      => open,
        oYdata       => y_out,
        oCBdata      => cb_out,
        oCRdata      => cr_out,
        oDbg         => open
    );
    
    -- output
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                oVID_YUV<= y_out(12 downto 3) & cb_out(12 downto 3) & cr_out(12 downto 3);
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
                vid_fvh_d8  <= vid_fvh_d7;
            end if;
        end if;
    end process;
    oVID_FVH    <= vid_fvh_d7;
        
--    -- Luma (Add Offset and Clip)
--    -- Chroma (Clip)
--    process(iVID_CLK)
--    begin
--        if (iVID_CLK'event and iVID_CLK='1') then
--            if (iVID_CE='1') then
--                if (y_out(15)='1') then -- negative data
--                    y_under <= '1';
--                    y_over  <= '0';
--                elsif (y_out(14 downto 13)/="00") then
--                    y_under <= '0';
--                    y_over  <= '1';
--                else
--                    y_under <= '0';
--                    y_over  <= '0';
--                end if;
--                if (cb_out(15)='0' and  -- sign flag (positive)
--                   (cb_out(14 downto 12)/="000" or cb_out(11 downto 9)="111")
--                    ) then
--                    cb_over <= '1';
--                else
--                    cb_over <= '0';
--                end if;
--                if (cb_out(15)='1' and  -- sign flag (negative)
--                   (cb_out(14 downto 12)="000" and cb_out(11 downto 9)="000")
--                    ) then
--                    cb_under<= '1';
--                else
--                    cb_under<= '0';
--                end if;
--                if (cr_out(15)='0' and  -- sign flag (positive)
--                   (cr_out(14 downto 12)/="000" or cr_out(11 downto 9)="111")
--                    ) then
--                    cr_over <= '1';
--                else
--                    cr_over <= '0';
--                end if;
--                if (cr_out(15)='1' and  -- sign flag (negative)
--                   (cr_out(14 downto 12)="000" and cr_out(11 downto 9)="000")
--                    ) then
--                    cr_under<= '1';
--                else
--                    cr_under<= '0';
--                end if;             
                
--                act_out_d   <= act_out;
--                y_out_d     <= y_out;
--                cb_out_d    <= cb_out;
--                cr_out_d    <= cr_out;
--            end if;
--        end if;
--    end process;
    
--    process(iVID_CLK)
--    begin
--        if (iVID_CLK'event and iVID_CLK='1') then
--            if (iVID_CE='1') then
--                if (iBYPASS='0' and act_out_d='1') then
--                    -- luma
--                    if (y_under='1') then
--                        y_dout  <= (others=>'0');
--                    elsif (y_over='1') then
--                        y_dout  <= (others=>'1');
--                    else
--                        y_dout  <= y_out_d(12 downto 3);
--                    end if;
--                    -- chroma
--                    if (cb_under='1') then
--                        cb_dout <= "1000000001";
--                    elsif (cb_over='1') then
--                        cb_dout <= "0111111111";
--                    else
--                        cb_dout <=  cb_out_d(15) & cb_out_d(11 downto 3);
--                    end if;
--                    if (cr_under='1') then
--                        cr_dout <= "1000000001";
--                    elsif (cr_over='1') then
--                        cr_dout <= "0111111111";
--                    else
--                        cr_dout <=  cr_out_d(15) & cr_out_d(11 downto 3);
--                    end if;
--                else
--                    y_dout  <= y_out_d(12 downto 3);
--                    cb_dout <= cb_out_d(12 downto 3);
--                    cr_dout <= cr_out_d(12 downto 3);
--                end if;
--            end if;
--        end if;
--    end process;
--    oVID_YUV    <= y_dout & cb_dout & cr_dout;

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
                  
end RTL;