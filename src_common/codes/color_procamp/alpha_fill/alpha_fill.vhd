-----------------------------------------------------------------------------------------
-- Description
--      Fill Alpha data in Y channel and clip within 0x4~0x3FB   
--
-----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  KZ          2016/09/30  Initial Draft
-- 1.2  KZ          2016/10/08  Support SD
-----------------------------------------------------------------------------------------

library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.std_logic_arith.all;
use IEEE.std_logic_unsigned.all;

entity alpha_fill is
port(
    iCLK        : in    std_logic;
    iCLK_EN     : in    std_logic;                      -- 27M/74M/148M
    iHD0SD1     : in    std_logic;
    -- Input Bus
    iVID_DATA   : in    std_logic_vector(19 downto 0);  -- low 10b for SD
    iVID_ALPHA  : in    std_logic_vector(9 downto 0);
    iVID_YnC    : in    std_logic_vector(1 downto 0);
    iVID_TRS    : in    std_logic;
    iVID_FVH    : in    std_logic_vector(2 downto 0);   -- H is active video flag
    iVID_PIC    : in    std_logic;
    -- Output Bus
    oVID_DATA   : out   std_logic_vector(19 downto 0);
    oVID_ALPHA  : out   std_logic_vector(9 downto 0);
    oVID_YnC    : out   std_logic_vector(1 downto 0);   -- delayed out
    oVID_TRS    : out   std_logic;                      -- delayed out
    oVID_FVH    : out   std_logic_vector(2 downto 0);   -- delayed out
    oVID_PIC    : out   std_logic;                      -- delayed out
    -- Controls
    iALPHA_FILL : in    std_logic
);
end alpha_fill;

architecture rtl of alpha_fill is

    signal alpha_over       : std_logic;
    signal alpha_under      : std_logic;
    
    signal vid_y_out        : std_logic_vector(9 downto 0);
    signal vid_c_out        : std_logic_vector(9 downto 0);
    signal vid_a_out        : std_logic_vector(9 downto 0);
    signal vid_ync_out      : std_logic_vector(1 downto 0);
    signal vid_trs_out      : std_logic;
    signal vid_fvh_out      : std_logic_vector(2 downto 0);
    signal vid_pic_out      : std_logic;
                
begin

    -- fill alpha value in Y channel and fill 0x200 in C channel
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (iVID_ALPHA(9 downto 2)="11111111") then
                    alpha_over  <= '1';
                else
                    alpha_over  <= '0';
                end if;
                if (iVID_ALPHA(9 downto 2)="00000000") then
                    alpha_under <= '1';
                else
                    alpha_under <= '0';
                end if;
                
                -- delay
                vid_y_out   <= iVID_DATA(19 downto 10);
                vid_c_out   <= iVID_DATA(9 downto 0); 
                vid_a_out   <= iVID_ALPHA;
                vid_ync_out <= iVID_YnC;
                vid_trs_out <= iVID_TRS;
                vid_fvh_out <= iVID_FVH;
                vid_pic_out <= iVID_PIC;
            end if;
        end if;
    end process;

    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (iALPHA_FILL='1' and vid_fvh_out(0)='0') then    -- active video
                    if (iHD0SD1='0') then   -- HD
                        if (alpha_over='1') then
                            oVID_DATA(19 downto 10) <= "1111111011";-- Y Channel
                        elsif (alpha_under='1') then
                            oVID_DATA(19 downto 10) <= "0000000100";
                        else
                            oVID_DATA(19 downto 10) <= vid_a_out;
                        end if;
                        oVID_DATA(9 downto 0)   <= "1000000000";    -- C Channel
                    else                    -- SD
                        if (vid_ync_out(0)='1') then -- Y Channel
                            if (alpha_over='1') then
                                oVID_DATA(19 downto 10) <= "1111111011";
                                oVID_DATA(9 downto 0)   <= "1111111011";
                            elsif (alpha_under='1') then
                                oVID_DATA(19 downto 10) <= "0000000100";
                                oVID_DATA(9 downto 0)   <= "0000000100";
                            else
                                oVID_DATA(19 downto 10) <= vid_a_out;
                                oVID_DATA(9 downto 0)   <= vid_a_out;
                            end if;
                        else                        -- C Channel
                            oVID_DATA(19 downto 10) <= "1000000000";
                            oVID_DATA(9 downto 0)   <= "1000000000";
                        end if;
                    end if;
                else
                    oVID_DATA(19 downto 10) <= vid_y_out;
                    oVID_DATA(9 downto 0)   <= vid_c_out;
                end if;
                oVID_ALPHA  <= vid_a_out;
                oVID_YnC    <= vid_ync_out;
                oVID_TRS    <= vid_trs_out; 
                oVID_FVH    <= vid_fvh_out;
                oVID_PIC    <= vid_pic_out;
            end if;
        end if;
    end process;
                
end rtl;

