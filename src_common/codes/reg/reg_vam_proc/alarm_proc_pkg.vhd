-----------------------------------------------------------------------------------------
-- Description
--  
-----------------------------------------------------------------------------------------
-- Rev  Author  Date                Changes
-----------------------------------------------------------------------------------------
-- 1.1  WYK     2019/10/17          Initial Draft
-----------------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

package alarm_proc_pkg is
    type tPROC_ALARM_CTRL is record
        -- black detect
        black_threshold_low         : std_logic_vector(9 downto 0);
        black_threshold_high        : std_logic_vector(9 downto 0);
        black_noise_tolerance       : std_logic_vector(9 downto 0);
        black_region_x0             : std_logic_vector(10 downto 0);
        black_region_y0             : std_logic_vector(10 downto 0);
        black_region_x1             : std_logic_vector(10 downto 0);
        black_region_y1             : std_logic_vector(10 downto 0);
        black_region_en             : std_logic;
        black_region_inv            : std_logic;
        
        -- freeze detect  
        freeze_lgate                : std_logic_vector(4 downto 0);
        freeze_ngate                : std_logic_vector(7 downto 0);
        freeze_region_x0            : std_logic_vector(10 downto 0);
        freeze_region_y0            : std_logic_vector(10 downto 0);
        freeze_region_x1            : std_logic_vector(10 downto 0);    
        freeze_region_y1            : std_logic_vector(10 downto 0);
        freeze_region_en            : std_logic;
        freeze_region_inv           : std_logic;
        
        silence_threshold           : std_logic_vector(10 downto 0);
        
        -- video_alarm_enable
        video_lost_alarm_en         : std_logic;
        video_format_err_alarm_en   : std_logic;
        video_black_alarm_en        : std_logic;
        video_freeze_alarm_en       : std_logic;
        
        -- audio_alarm_enable        
        audio_lost_alarm_ch_en      : std_logic_vector(15 downto 0);
        audio_silence_alarm_ch_en   : std_logic_vector(15 downto 0);
        
        -- trigger time and clear time
        video_lost_alarm_trigger_time             : std_logic_vector(19 downto 0);
        video_lost_alarm_clear_time               : std_logic_vector(19 downto 0);
        video_format_err_alarm_trigger_time       : std_logic_vector(19 downto 0);
        video_format_err_alarm_clear_time         : std_logic_vector(19 downto 0);
        video_black_alarm_trigger_time            : std_logic_vector(19 downto 0);
        video_black_alarm_clear_time              : std_logic_vector(19 downto 0);
        video_freeze_alarm_trigger_time           : std_logic_vector(19 downto 0);
        video_freeze_alarm_clear_time             : std_logic_vector(19 downto 0);
        audio_silence_alarm_trigger_time          : std_logic_vector(19 downto 0);
        audio_silence_alarm_clear_time            : std_logic_vector(19 downto 0);
        audio_lost_alarm_trigger_time             : std_logic_vector(19 downto 0);
        audio_lost_alarm_clear_time               : std_logic_vector(19 downto 0);    
    end record;    
    
    type tPROC_ALARM_STATUS is record
        f_bit_err                   : std_logic;
        v_bit_err                   : std_logic;
        eav_err                     : std_logic;
        sav_err                     : std_logic;
    
        black_frame                 : std_logic;
        video_black                 : std_logic;
        vid_frozen                  : std_logic;
        
        aud_grp_pres                : std_logic_vector(3 downto 0);
        aud_ch_pres                 : std_logic_vector(15 downto 0);
        aud_ch_silence              : std_logic_vector(15 downto 0);           

        video_lost_alarm            : std_logic;
        video_format_err_alarm      : std_logic;
        video_black_alarm           : std_logic;
        video_freeze_alarm          : std_logic;
        audio_lost_ch_alarm         : std_logic_vector(15 downto 0);
        audio_silence_ch_alarm      : std_logic_vector(15 downto 0);      
    end record;
end package;
