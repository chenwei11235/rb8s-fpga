--*******************************************************************************************************************
-- Description:
--          mix out = fill * alpha + bg * (1-alpha)
--      
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2019/05/17  ZK          Initial version
--*******************************************************************************************************************

library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_signed.all;

entity vid_mixer is
port(
    iVID_CLK        : in    std_logic;
    iVID_CE         : in    std_logic;
    iVID_FVH_IN     : in    std_logic_vector(2 downto 0);
    iVID_BG_IN      : in    std_logic_vector(29 downto 0);  -- y/cb/cr (cb/cr are signed)
    iVID_FILL_IN    : in    std_logic_vector(29 downto 0);  -- y/cb/cr (cb/cr are signed)
    iVID_KEY_IN     : in    std_logic_vector(9 downto 0);
    oVID_FVH_OUT    : out   std_logic_vector(2 downto 0);
    oVID_MIX_OUT    : out   std_logic_vector(29 downto 0)  -- y/cb/cr (cb/cr are signed)
);
end vid_mixer;

architecture rtl of vid_mixer is

    signal vid_act_in       : std_logic;
    signal vid_fvh_d1       : std_logic_vector(2 downto 0);
    signal coff_fill        : std_logic_vector(11 downto 0);
    signal coff_bg          : std_logic_vector(11 downto 0);
    signal vid_bg_y         : std_logic_vector(10 downto 0);
    signal vid_bg_cb        : std_logic_vector(10 downto 0);
    signal vid_bg_cr        : std_logic_vector(10 downto 0);
    signal vid_fill_y       : std_logic_vector(10 downto 0);
    signal vid_fill_cb      : std_logic_vector(10 downto 0);
    signal vid_fill_cr      : std_logic_vector(10 downto 0);
        
    signal vid_fvh_d2       : std_logic_vector(2 downto 0);
    signal vid_bg_y_mul     : std_logic_vector(22 downto 0);
    signal vid_bg_cb_mul    : std_logic_vector(22 downto 0);
    signal vid_bg_cr_mul    : std_logic_vector(22 downto 0);
    signal vid_fill_y_mul   : std_logic_vector(22 downto 0);
    signal vid_fill_cb_mul  : std_logic_vector(22 downto 0);
    signal vid_fill_cr_mul  : std_logic_vector(22 downto 0);
    
    signal vid_fvh_d3       : std_logic_vector(2 downto 0);
    signal vid_mix_y        : std_logic_vector(22 downto 0);
    signal vid_mix_cb       : std_logic_vector(22 downto 0);
    signal vid_mix_cr       : std_logic_vector(22 downto 0);
     
begin
    
    vid_act_in  <= not (iVID_FVH_IN(1) or iVID_FVH_IN(0));
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                vid_fvh_d1  <= iVID_FVH_IN;
                if (vid_act_in='1') then
                    if (iVID_KEY_IN="1111111111") then
                        coff_fill   <= "010000000000";
                    else
                        coff_fill   <= ("00" & iVID_KEY_IN);
                    end if;
                else
                    coff_fill   <= (others=>'0');   -- in blanking area, always use BG source for video timing
                end if;
                -- luma is un-signed while chroma is signed
                vid_bg_y    <= '0' & iVID_BG_IN(29 downto 20);
                vid_bg_cb   <= iVID_BG_IN(19) & iVID_BG_IN(19 downto 10);
                vid_bg_cr   <= iVID_BG_IN(9) & iVID_BG_IN(9 downto 0);
                
                vid_fill_y  <= '0' & iVID_FILL_IN(29 downto 20);
                vid_fill_cb <= iVID_FILL_IN(19) & iVID_FILL_IN(19 downto 10);
                vid_fill_cr <= iVID_FILL_IN(9) & iVID_FILL_IN(9 downto 0);
            end if;
        end if;
    end process;
    coff_bg     <= ("010000000000" - coff_fill);
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                vid_fvh_d2      <= vid_fvh_d1;

                vid_bg_y_mul    <= vid_bg_y * coff_bg;
                vid_bg_cb_mul   <= vid_bg_cb * coff_bg;
                vid_bg_cr_mul   <= vid_bg_cr * coff_bg;
                
                vid_fill_y_mul  <= vid_fill_y * coff_fill;
                vid_fill_cb_mul <= vid_fill_cb * coff_fill;
                vid_fill_cr_mul <= vid_fill_cr * coff_fill;
            end if;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                vid_fvh_d3  <= vid_fvh_d2;
                vid_mix_y   <= vid_bg_y_mul + vid_fill_y_mul;
                vid_mix_cb  <= vid_bg_cb_mul + vid_fill_cb_mul;
                vid_mix_cr  <= vid_bg_cr_mul + vid_fill_cr_mul;
            end if;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                oVID_FVH_OUT    <= vid_fvh_d3;
                oVID_MIX_OUT(29 downto 20)  <= vid_mix_y(19 downto 10);
                oVID_MIX_OUT(19 downto 10)  <= vid_mix_cb(22) & vid_mix_cb(18 downto 10);
                oVID_MIX_OUT(9 downto 0)    <= vid_mix_cr(22) & vid_mix_cr(18 downto 10);
            end if;
        end if;
    end process;
                                        
end rtl;
