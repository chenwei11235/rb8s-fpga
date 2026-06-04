
--*******************************************************************************************************************
--  Description:

--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2019/07/16  ligx        First draft
--  1.2     2019/07/24  ligx        Interrupt number increase to 8
--*******************************************************************************************************************

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

library work;
use work.smpte_4k_pkg.all;
use work.array_data_pkg.all;

entity sys_intr_gen is
    Port (
        iCLK150M        : in    std_logic;       
        iVID_CE         : in    std_logic_vector(7 downto 0);
        iVID_PPS_IN     : in    std_logic_vector(1 downto 0);
        iVID_INTR_EN    : in    std_logic_vector(7 downto 0);
        oSYS_INTR_OUT   : out   std_logic_vector(7 downto 0)    
    );
 end sys_intr_gen;   
 
architecture Behavioral of sys_intr_gen is
    signal vid_gen_ce       : std_logic;
    signal vid_std          : std_logic_vector(8 downto 0);
    signal vid_intr_out     : std_logic_vector(7 downto 0);
    signal vid_23_fps       : std_logic;
    signal vid_24_fps       : std_logic;
    signal vid_25_fps       : std_logic;
    signal vid_29_fps       : std_logic;
    signal vid_30_fps       : std_logic;
    signal vid_50_fps       : std_logic;
    signal vid_59_fps       : std_logic;
    signal vid_60_fps       : std_logic;
    
    signal vid_fps          : std_logic_vector(7 downto 0);    
    signal vid_fps_ext      : std_logic_vector(7 downto 0);
    signal vid_fps_ext_cnt  : tD4_x8;
    
begin    
    
    fps_ext:for i in 0 to 7 generate        
        process(iCLK150M)
        begin
            if(iCLK150M'event and iCLK150M='1') then
                if(vid_fps(i) = '1') then
                    vid_fps_ext_cnt(i) <= (others=>'1') ;
                elsif(vid_fps_ext_cnt(i)(vid_fps_ext_cnt(i)'high) = '1') then
                    vid_fps_ext_cnt(i) <= vid_fps_ext_cnt(i) - '1';
                end if;
            end if;
        end process;
        
        vid_fps_ext(i)      <= vid_fps_ext_cnt(i)(vid_fps_ext_cnt(i)'high);
        oSYS_INTR_OUT(i)    <= vid_fps_ext(i) and iVID_INTR_EN(i);
    end generate fps_ext;    
    
    vid_fps(0)  <= vid_23_fps;
    vid_fps(1)  <= vid_24_fps;
    vid_fps(2)  <= vid_25_fps;
    vid_fps(3)  <= vid_29_fps;
    vid_fps(4)  <= vid_30_fps;
    vid_fps(5)  <= vid_50_fps;
    vid_fps(6)  <= vid_59_fps;
    vid_fps(7)  <= vid_60_fps;         
    
    
    sys_frm_intr_gen_23fps:  entity work.sys_frm_intr_gen
    Port map(
        iCLK150M        => iCLK150M,       
        iVID_CE         => iVID_CE, 
        iVID_PPS_IN     => iVID_PPS_IN, 
        iVID_FRM_RATE   => vidStd_1080p_23, 
        
        oSYS_FRM_INTR_OUT   => vid_23_fps
    );
    
    sys_frm_intr_gen_24fps:  entity work.sys_frm_intr_gen
    Port map(
        iCLK150M        => iCLK150M,       
        iVID_CE         => iVID_CE, 
        iVID_PPS_IN     => iVID_PPS_IN, 
        iVID_FRM_RATE   => vidStd_1080p_24, 
        
        oSYS_FRM_INTR_OUT   => vid_24_fps
    );
    
    sys_frm_intr_gen_25fps:  entity work.sys_frm_intr_gen
    Port map(
        iCLK150M        => iCLK150M,       
        iVID_CE         => iVID_CE, 
        iVID_PPS_IN     => iVID_PPS_IN, 
        iVID_FRM_RATE   => vidStd_1080p_25, 
        
        oSYS_FRM_INTR_OUT   => vid_25_fps
    );
    
    sys_frm_intr_gen_29fps:  entity work.sys_frm_intr_gen
    Port map(
        iCLK150M        => iCLK150M,       
        iVID_CE         => iVID_CE, 
        iVID_PPS_IN     => iVID_PPS_IN, 
        iVID_FRM_RATE   => vidStd_1080p_29, 
        
        oSYS_FRM_INTR_OUT   => vid_29_fps
    );
    
    sys_frm_intr_gen_30fps:  entity work.sys_frm_intr_gen
    Port map(
        iCLK150M        => iCLK150M,       
        iVID_CE         => iVID_CE, 
        iVID_PPS_IN     => iVID_PPS_IN, 
        iVID_FRM_RATE   => vidStd_1080p_30, 
        
        oSYS_FRM_INTR_OUT   => vid_30_fps
    );
    
    sys_frm_intr_gen_50fps:  entity work.sys_frm_intr_gen
    Port map(
        iCLK150M        => iCLK150M,       
        iVID_CE         => iVID_CE, 
        iVID_PPS_IN     => iVID_PPS_IN, 
        iVID_FRM_RATE   => vidStd_1080p_50, 
        
        oSYS_FRM_INTR_OUT   => vid_50_fps
    );
    
    sys_frm_intr_gen_59fps:  entity work.sys_frm_intr_gen
    Port map(
        iCLK150M        => iCLK150M,       
        iVID_CE         => iVID_CE, 
        iVID_PPS_IN     => iVID_PPS_IN, 
        iVID_FRM_RATE   => vidStd_1080p_59, 
        
        oSYS_FRM_INTR_OUT   => vid_59_fps
    );
    
    sys_frm_intr_gen_60fps:  entity work.sys_frm_intr_gen
    Port map(
        iCLK150M        => iCLK150M,       
        iVID_CE         => iVID_CE, 
        iVID_PPS_IN     => iVID_PPS_IN, 
        iVID_FRM_RATE   => vidStd_1080p_60, 
        
        oSYS_FRM_INTR_OUT   => vid_60_fps
    );
end Behavioral;