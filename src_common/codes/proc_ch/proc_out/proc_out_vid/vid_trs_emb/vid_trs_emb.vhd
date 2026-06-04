--*******************************************************************************************************************
-- Description:
-- 
--      Embed TRS signal in the video data
--          for HD/3G:  b[19:10]: 0x3FF, 0x000, 0x000, XYZ
--                      b[9:0]  : 0x3FF, 0x000, 0x000, XYZ
--          for SD   :  b[19:10]: 0x000, XYZ,
--                      b[9:0]  : 0x3FF, 0x000,
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/12/21  ZK          Initial version
--  1.2     2018/01/10  ZK          Fix the TRS wasn't embedded at EAV
--  1.3     2018/01/16  ZK          Correct the EAV was embedded 2/4 clocks ahead   
--  1.4     2018/03/09  ligx        Support 4K mode ; Add iVID_STD_4K port
--  1.5     2018/04/13  ZK          Add generic parameter gSD_BUS_20b   
--  1.6     2019/04/15  ligx        Embeded trs in alpha channel and don't embeded in UHD(96bit) format.Only support sd 20b mode.  
--                                  Cb/Cr firm to x"200"
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.smpte_4k_pkg.all;
use work.smpte_pkg_conv.all;

entity vid_trs_emb is
generic(
    gSD_BUS_20b     : std_logic:='1'    -- '0': 27MHz with 10b; '1':13.5MHz with 20b
    );
port (
    iVID_CLK        : in    std_logic;
    iVID_CE         : in    std_logic;                          -- 13.5M or 27M/74M/148M
    iVID_DATA       : in    std_logic_vector(95 downto 0);      -- 20b bus in none 4K
    iVID_ALPHA      : in    std_logic_vector(47 downto 0);
    iVID_FVH        : in    std_logic_vector(2 downto 0);       -- H: active low for active video pixel
    iVID_STD_4K     : in    std_logic;
    iVID_STD_SD     : in    std_logic;
    oVID_DATA       : out   std_logic_vector(95 downto 0);
    oVID_ALPHA      : out   std_logic_vector(47 downto 0); 
    oVID_FVH        : out   std_logic_vector(2 downto 0)
);
end vid_trs_emb;

architecture rtl of vid_trs_emb is

    signal vid_din_d0       : std_logic_vector(19 downto 0);
    signal alpha_din_d0     : std_logic_vector(9 downto 0);    
    signal vid_h_d0         : std_logic;
    signal vid_h_d1         : std_logic;
    signal trs_sav          : std_logic;
    signal trs_eav          : std_logic;
    signal trs_flag         : std_logic;
    signal trs_f_bit        : std_logic;
    signal trs_v_bit        : std_logic;
    signal trs_h_bit        : std_logic;
    signal p3_bit           : std_logic;
    signal p2_bit           : std_logic;
    signal p1_bit           : std_logic;
    signal p0_bit           : std_logic;
    signal trs_xyz          : std_logic_vector(9 downto 0);
    
    signal trs_eav_d1       : std_logic;
    signal trs_eav_d2       : std_logic;
    signal trs_eav_d3       : std_logic;
    signal trs_eav_d4       : std_logic;
    signal trs_flag_d1      : std_logic;
    signal trs_flag_d2      : std_logic;
    signal trs_flag_d3      : std_logic;
    signal vid_data_dly_d1  : std_logic_vector(95 downto 0);
    signal vid_data_dly_d2  : std_logic_vector(95 downto 0);
    signal vid_data_dly_d3  : std_logic_vector(19 downto 0);
    signal vid_data_dly_d4  : std_logic_vector(19 downto 0);
    signal vid_alpha_dly_d1 : std_logic_vector(47 downto 0);
    signal vid_alpha_dly_d2 : std_logic_vector(47 downto 0);
    signal vid_alpha_dly_d3 : std_logic_vector(9 downto 0);
    signal vid_alpha_dly_d4 : std_logic_vector(9 downto 0);
    signal vid_fvh_dly_d1   : std_logic_vector(2 downto 0);
    signal vid_fvh_dly_d2   : std_logic_vector(2 downto 0);
    signal vid_fvh_dly_d3   : std_logic_vector(2 downto 0);
    signal vid_fvh_dly_d4   : std_logic_vector(2 downto 0);
    
    signal vid_data_out     : std_logic_vector(95 downto 0);
    signal vid_alpha_out    : std_logic_vector(47 downto 0);
    signal vid_fvh_out      : std_logic_vector(2 downto 0);
    
    attribute mark_debug    : string;
--    attribute mark_debug of iVID_FVH     : signal is "true";
--    attribute mark_debug of iVID_CE     : signal is "true"; 
--    attribute mark_debug of iVID_DATA   : signal is "true";        
--    attribute mark_debug of trs_sav     : signal is "true";  
--    attribute mark_debug of trs_eav     : signal is "true"; 
--    attribute mark_debug of trs_xyz     : signal is "true"; 
--    attribute mark_debug of trs_flag    : signal is "true"; 
--    attribute mark_debug of vid_data_out     : signal is "true"; 
--    attribute mark_debug of vid_fvh_out     : signal is "true"; 

begin
    vid_din_d0      <= iVID_DATA(19 downto 0);
    alpha_din_d0    <= iVID_ALPHA(9 downto 0);
    vid_h_d0        <= iVID_FVH(0);
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                vid_h_d1    <= vid_h_d0;
            end if;
        end if;
    end process;
    trs_sav <= (not vid_h_d0) and vid_h_d1;
    trs_eav <= vid_h_d0 and (not vid_h_d1);
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                if (trs_eav='1') then
                    trs_f_bit   <= iVID_FVH(2);
                    trs_v_bit   <= iVID_FVH(1);
                    trs_h_bit   <= '1';
                elsif (trs_sav='1') then
                    trs_h_bit   <= '0';
                end if;
            end if;
        end if;
    end process;
    -- the following info is one-clock delayed to trs_flag
    p3_bit  <= trs_v_bit xor trs_h_bit;
    p2_bit  <= trs_f_bit xor trs_h_bit;
    p1_bit  <= trs_f_bit xor trs_v_bit;
    p0_bit  <= trs_f_bit xor trs_v_bit xor trs_h_bit;
    trs_xyz <= '1' & trs_f_bit & trs_v_bit & trs_h_bit & p3_bit & p2_bit & p1_bit & p0_bit & '0' & '0';
    
    trs_flag<=  (trs_sav or trs_eav_d1 ) when iVID_STD_4K='1' else
                (trs_sav or trs_eav_d2) when (iVID_STD_SD='1' and gSD_BUS_20b='1') else
                (trs_sav or trs_eav_d4);               
                
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                trs_eav_d1      <= trs_eav;
                trs_eav_d2      <= trs_eav_d1;
                trs_eav_d3      <= trs_eav_d2;
                trs_eav_d4      <= trs_eav_d3;
                trs_flag_d1     <= trs_flag;
                trs_flag_d2     <= trs_flag_d1;
                trs_flag_d3     <= trs_flag_d2;
                vid_data_dly_d1 <= iVID_DATA;
                vid_data_dly_d2 <= vid_data_dly_d1;
                vid_data_dly_d3 <= vid_data_dly_d2(19 downto 0);
                vid_data_dly_d4 <= vid_data_dly_d3;
                vid_alpha_dly_d1<= iVID_ALPHA;
                vid_alpha_dly_d2<= vid_alpha_dly_d1;
                vid_alpha_dly_d3<= vid_alpha_dly_d2(9 downto 0);
                vid_alpha_dly_d4<= vid_alpha_dly_d3;
                vid_fvh_dly_d1  <= iVID_FVH;
                vid_fvh_dly_d2  <= vid_fvh_dly_d1;
                vid_fvh_dly_d3  <= vid_fvh_dly_d2;
                vid_fvh_dly_d4  <= vid_fvh_dly_d3;
            end if;
        end if;
    end process;
       
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                if (iVID_STD_4K='1') then
                    if (trs_flag_d1='1') then
                        vid_data_out    <= x"FFF" & x"FFF" & 
                                           x"000" & x"000" &
                                           x"000" & x"000" & 
                                           trs_xyz & "00" & trs_xyz & "00" ;
                    else
                        vid_data_out    <= vid_data_dly_d2;
                        vid_alpha_out   <= vid_alpha_dly_d2;
                    end if;
                   
                    vid_fvh_out     <= vid_fvh_dly_d2;
                elsif (iVID_STD_SD='1' and gSD_BUS_20b='1') then
                    if (trs_flag='1') then
                        vid_data_out(19 downto 0)    <= "0000000000" & "1111111111";
                        vid_alpha_out(19 downto 0)   <= "0000000000" & "1111111111";
                    elsif (trs_flag_d1='1') then
                        vid_data_out(19 downto 0)    <= trs_xyz & "0000000000";
                        vid_alpha_out(19 downto 0)   <= trs_xyz & "0000000000";
                    else
                        vid_data_out(19 downto 0)    <= vid_data_dly_d2(19 downto 0);
                        vid_alpha_out(19 downto 0)   <= vid_alpha_dly_d2(9 downto 0) & "10"&x"00";
                    end if;
                    --vid_alpha_out(9 downto 0)   <= vid_alpha_dly_d2(9 downto 0);
                    vid_fvh_out     <= vid_fvh_dly_d2;
                else
                    if (trs_flag='1') then
                        vid_data_out(19 downto 0)    <= "1111111111" & "1111111111";
                        vid_alpha_out(19 downto 0)   <= "1111111111" & "1111111111";
                        
                    elsif (trs_flag_d1='1') then
                        vid_data_out(19 downto 0)    <= "0000000000" & "0000000000";
                        vid_alpha_out(19 downto 0)   <= "0000000000" & "0000000000";
                    elsif (trs_flag_d2='1') then
                        vid_data_out(19 downto 0)    <= "0000000000" & "0000000000";
                        vid_alpha_out(19 downto 0)   <= "0000000000" & "0000000000";
                    elsif (trs_flag_d3='1') then
                        vid_data_out(19 downto 0)    <= trs_xyz & trs_xyz;
                        vid_alpha_out(19 downto 0)   <= trs_xyz & trs_xyz;
                    else
                        vid_data_out(19 downto 0)    <= vid_data_dly_d4;
                        if(iVID_STD_SD='0') then
                            vid_alpha_out(19 downto 0)   <= vid_alpha_dly_d4 & "10"&x"00";
                        else
                            vid_alpha_out(19 downto 0)   <= vid_alpha_dly_d4 & vid_alpha_dly_d4;
                        end if;
                    end if;
                    vid_fvh_out     <= vid_fvh_dly_d4;
                end if;
            end if;
        end if;
    end process;
    oVID_DATA   <= vid_data_out;
    oVID_ALPHA  <= vid_alpha_out;
    oVID_FVH    <= vid_fvh_out;
                             
end rtl;
