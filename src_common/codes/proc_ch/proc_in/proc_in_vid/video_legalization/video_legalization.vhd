-----------------------------------------------------------------------------------------
-- Description  
-----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  ZK          2018/07/16      Initial Draft
-- 1.2  ZK          2018/08/06      Fix incorrect bus assignment for non-4K format
-- 1.3  ZK          2019/03/05      Support filtering out illegal data when iCLIP_EN='0'
-- 1.4  ligx        2019/11/13      Add port iSE_CHECK_FAIL
-- 1.5  ligx        2019/11/20      Corrected Cb,Cr order in UHD
-----------------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.smpte_4k_pkg.all;

entity video_legalization is
port (
    iCLIP_EN    : in    std_logic;
    iSTD_4K     : in    std_logic;
    iCLK        : in    std_logic;
    iCLK_EN     : in    std_logic;                      -- 13.5M/74M/148M
    iVID_FVH    : in    std_logic_vector(2 downto 0);
    iVID_IN     : in    std_logic_vector(95 downto 0);
    iALPHA_IN   : in    std_logic_vector(47 downto 0);
    iSE_CHECK_FAIL    : in    std_logic;                      -- licensed
    oVID_FVH    : out   std_logic_vector(2 downto 0);
    oVID_OUT    : out   std_logic_vector(95 downto 0);
    oALPHA_OUT  : out   std_logic_vector(47 downto 0)
    );
end video_legalization;

architecture RTL of video_legalization is
    
    constant cMAX_Y     : std_logic_vector(11 downto 0):=x"EB0";
    constant cMIN_Y     : std_logic_vector(11 downto 0):=x"100";
    constant cMAX_C     : std_logic_vector(11 downto 0):=x"F00";
    constant cMIN_C     : std_logic_vector(11 downto 0):=x"100";

    signal vid_fvh      : std_logic_vector(2 downto 0);
    signal vid_fvh_d1   : std_logic_vector(2 downto 0);
    signal vid_fvh_d2   : std_logic_vector(2 downto 0);
    signal vid_alpha    : std_logic_vector(47 downto 0);
    signal vid_alpha_d1 : std_logic_vector(47 downto 0);
    signal vid_alpha_d2 : std_logic_vector(47 downto 0);
    signal vid_act      : std_logic;
    signal vid_data_y10b: std_logic_vector(9 downto 0);
    signal vid_data_c10b: std_logic_vector(9 downto 0);
    signal vid_clip_y10b: std_logic_vector(9 downto 0);
    signal vid_clip_c10b: std_logic_vector(9 downto 0);
    
    signal vid_cbcr_cnt : std_logic_vector(1 downto 0);
    signal vid_out      : std_logic_vector(95 downto 0);
    
    type tD12_x4 is array (0 to 3) of std_logic_vector(11 downto 0);
    signal vid_data_y   : tD12_x4;
    signal vid_data_c   : tD12_x4;
    signal vid_clip_y   : tD12_x4;
    signal vid_clip_c   : tD12_x4;
    signal vid_out_y    : tD12_x4;
    signal vid_out_c    : tD12_x4;
    
--    attribute mark_debug    : string;
--    attribute mark_debug of vid_fvh         : signal is "true";
--    attribute mark_debug of vid_act         : signal is "true";
--    attribute mark_debug of vid_data_y10b   : signal is "true";
--    attribute mark_debug of vid_data_c10b   : signal is "true";
        
begin
            
    vid_fvh         <= iVID_FVH;
    vid_alpha       <= iALPHA_IN;
    vid_act         <= (not vid_fvh(0)) and (not vid_fvh(1));
    
    vid_data_y10b   <= iVID_IN(19 downto 10);
    vid_data_c10b   <= iVID_IN(9 downto 0);
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (vid_act='0') then   -- pass data during HANC/VANC
                    vid_clip_y10b   <= vid_data_y10b;
                    vid_clip_c10b   <= vid_data_c10b;
                else
                    if (iCLIP_EN='0') then   -- when clipping is disabled, filter out the illegal data
                        if (vid_data_y10b(9 downto 2)=x"FF") then
                            vid_clip_y10b   <= x"FE" & "11";
                        elsif (vid_data_y10b(9 downto 2)=x"00") then
                            vid_clip_y10b   <= x"01" & "00";
                        else
                            vid_clip_y10b   <= vid_data_y10b;
                        end if;
                        if (vid_data_c10b(9 downto 2)=x"FF") then
                            vid_clip_c10b   <= x"FE" & "11";
                        elsif (vid_data_c10b(9 downto 2)=x"00") then
                            vid_clip_c10b   <= x"01" & "00";
                        else
                            vid_clip_c10b   <= vid_data_c10b;
                        end if;
                    else
                        if (vid_data_y10b>cMAX_Y(11 downto 2)) then
                            vid_clip_y10b   <= cMAX_Y(11 downto 2);
                        elsif (vid_data_y10b<cMIN_Y(11 downto 2)) then
                            vid_clip_y10b   <= cMIN_Y(11 downto 2);
                        else
                            vid_clip_y10b   <= vid_data_y10b;
                        end if;
                        if (vid_data_c10b>cMAX_C(11 downto 2)) then
                            vid_clip_c10b   <= cMAX_C(11 downto 2);
                        elsif (vid_data_c10b<cMIN_C(11 downto 2)) then
                            vid_clip_c10b   <= cMIN_C(11 downto 2);
                        else
                            vid_clip_c10b   <= vid_data_c10b;
                        end if;
                    end if;
                end if;
            end if;
        end if;
    end process;
    
    vid_data_y(0)   <= iVID_IN(95 downto 84);
    vid_data_c(0)   <= iVID_IN(83 downto 72);
    vid_data_y(1)   <= iVID_IN(71 downto 60);
    vid_data_c(1)   <= iVID_IN(59 downto 48);
    vid_data_y(2)   <= iVID_IN(47 downto 36);
    vid_data_c(2)   <= iVID_IN(35 downto 24);
    vid_data_y(3)   <= iVID_IN(23 downto 12);
    vid_data_c(3)   <= iVID_IN(11 downto 0);
    data_clip: for i in 0 to 3 generate
        process(iCLK)
        begin
            if (iCLK'event and iCLK='1') then
                if (iCLK_EN='1') then
                    if (vid_act='0') then
                        vid_clip_y(i)   <= vid_data_y(i);
                        vid_clip_c(i)   <= vid_data_c(i);
                    else
                        if (iCLIP_EN='0') then
                            if (vid_data_y(i)(11 downto 4)=x"FF") then
                                vid_clip_y(i)   <= x"FE" & "1111";
                            elsif (vid_data_y(i)(11 downto 4)=x"00") then
                                vid_clip_y(i)   <= x"01" & "0000";
                            else
                                vid_clip_y(i)   <= vid_data_y(i);
                            end if;
                            if (vid_data_c(i)(11 downto 4)=x"FF") then
                                vid_clip_c(i)   <= x"FE" & "1111";
                            elsif (vid_data_c(i)(11 downto 4)=x"00") then
                                vid_clip_c(i)   <= x"01" & "0000";
                            else
                                vid_clip_c(i)   <= vid_data_c(i);
                            end if;
                        else
                            if (vid_data_y(i)>cMAX_Y) then
                                vid_clip_y(i)   <= cMAX_Y;
                            elsif (vid_data_y(i)<cMIN_Y) then
                                vid_clip_y(i)   <= cMIN_Y;
                            else
                                vid_clip_y(i)   <= vid_data_y(i);
                            end if;
                            if (vid_data_c(i)>cMAX_C) then
                                vid_clip_c(i)   <= cMAX_C;
                            elsif (vid_data_c(i)<cMIN_C) then
                                vid_clip_c(i)   <= cMIN_C;
                            else
                                vid_clip_c(i)   <= vid_data_c(i);
                            end if;
                        end if;
                    end if;
                end if;
            end if;
        end process;
    end generate data_clip;
    
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (iSTD_4K='1') then
                    vid_out    <= vid_clip_y(0) & vid_clip_c(0) & vid_clip_y(1) & vid_clip_c(1) & vid_clip_y(2) & vid_clip_c(2) & vid_clip_y(3) & vid_clip_c(3);
                else
                    vid_out    <= conv_std_logic_vector(0,96-20) & vid_clip_y10b & vid_clip_c10b;
                end if;
                
                if(vid_fvh_d2(0) = '1') or (iSE_CHECK_FAIL = '0')  then
                    vid_cbcr_cnt    <= (others=>'0');
                else
                    vid_cbcr_cnt  <= vid_cbcr_cnt + '1';
                end if;
                
                if(iSE_CHECK_FAIL = '1' and vid_fvh_d2(0) = '0' and vid_fvh_d2(1) = '0')then 
                    if (iSTD_4K='1') then 
                        oVID_OUT <= X"1C" & "0000" & X"78" & "0000" & X"1C" & "0000" & X"D4" & "0000" & 
                                    X"1C" & "0000" & X"78" & "0000" & X"1C" & "0000" & X"D4" & "0000";    
                    else
                        if(vid_cbcr_cnt(0) = '0')then        
                            oVID_OUT(19 downto 0) <= X"1C" & "00" & X"D4" & "00";   -- YCb 
                        else                               
                            oVID_OUT(19 downto 0) <= X"1C" & "00" & X"78" & "00";   -- YCr 
                        end if; 
                    end if;   
                else
                    oVID_OUT <= vid_out;
                end if;
                
            end if;
        end if;
    end process;   
            
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                vid_fvh_d1  <= vid_fvh;
                vid_fvh_d2  <= vid_fvh_d1;
                vid_alpha_d1<= vid_alpha;
                vid_alpha_d2<= vid_alpha_d1;
                
                oVID_FVH    <= vid_fvh_d2;
                oALPHA_OUT  <= vid_alpha_d2;
            end if;
        end if;
    end process;  
    
end RTL;





