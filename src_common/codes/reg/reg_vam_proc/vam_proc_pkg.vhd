-----------------------------------------------------------------------------------------
-- Description
--  
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  ZK      2017/12/24  Refer to the descriptions in vam_proc_reg
-- 1.2  WYK     2019/11/23  Apply to IPAK,add the black/freeze detect,alarm,audio detect
-- 1.3  WYK     2020/02/17  Add the function chroma_key_ctrl
-----------------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

use work.audio_proc_pkg.all;
use work.meta_proc_pkg.all;
use work.alarm_proc_pkg.all;

use work.proc_rgb_pkg.all;
use work.proc_hsv_pkg.all;
use work.chroma_key_top_pkg.all;

package vam_proc_pkg is
    
    type tPROC_BUFF_CTRL is record
        buff_mode           : std_logic_vector(1 downto 0);
        buff_share_en       : std_logic;
        buff_share_chan     : std_logic_vector(3 downto 0);
        buffer_rst          : std_logic; 
        buff_max_page       : std_logic_vector(3 downto 0);     -- max page number (frame or field)
        buff_seq_length     : std_logic_vector(3 downto 0);     -- delay number for read side (host side), used as video delay and sequency length
        buff_i_mode         : std_logic_vector(1 downto 0);     -- 00:Interleave, 01:Block, 10:Field
        buff_quad_sq        : std_logic;                         -- '1' quad link SQ format
        buff_quad_2si       : std_logic;                         -- '1' quad link 2SI format
        strg_format         : std_logic_vector(3 downto 0);      -- storage color format. 0000:YUV_422,0001:YUVA_4224,0010:RGB_444,0011:RGBA_4444
        strg_depth          : std_logic_vector(1 downto 0);      -- storage bit depth. 00:8-bit,01:10-bit,10:12-bit,11:16-bit
        buff_start_addr     : std_logic_vector(27 downto 0); 
        buff_page_size      : std_logic_vector(23 downto 0);
        vid_page_size       : std_logic_vector(23 downto 0);
        vid_line_size       : std_logic_vector(11 downto 0);
        vid_line_num        : std_logic_vector(10 downto 0);
        aud_page_en         : std_logic;
        aud_page_size       : std_logic_vector(15 downto 0);
        meta_page_en        : std_logic;
        meta_page_size      : std_logic_vector(15 downto 0);
        aud_smpl_num        : std_logic_vector(11 downto 0);
        buff_debug_ctrl     : std_logic_vector(31 downto 0);
        cpu_rsps_page_num   : std_logic_vector(3 downto 0);
        host_interrupt_en   : std_logic;
        vid_force_black     : std_logic;
        fs_lov_mode         : std_logic_vector(1 downto 0);
        fs_vid_frm_delay    : std_logic_vector(3 downto 0);
        vanc_ext_en         : std_logic;
    end record;
    
    type tPROC_BUFF_STATUS is record
        host_interrupt      : std_logic;
        vid_page_frozen     : std_logic;
        host_page_num       : std_logic_vector(3 downto 0);
        vid_page_num        : std_logic_vector(3 downto 0);
        err_flags           : std_logic_vector(31 downto 0);
    end record;

    type tPROC_IN_CTRL is record
        vid_clip_en         : std_logic;
        vid_std             : std_logic_vector(8 downto 0);
        proc_source_sel     : std_logic_vector(4 downto 0);
        proc_source_sel_key : std_logic_vector(4 downto 0);
        quad_link_enable    : std_logic;
        quad_link_sq0si1    : std_logic;
        
        frmt_err_mask       : std_logic_vector(3 downto 0);
        frmt_err_clr        : std_logic;
        
        aud_ctrl            : tAUDIO_PROC_IN_CTRL;
        aud_tsg_mode        : std_logic_vector(1 downto 0);
        proc_alarm_ctrl     : tPROC_ALARM_CTRL;
        meta_dmx_ctrl       : tMETA_DMX_CTRL;

        -- chroma_key_ctrl
        cp_bypass           : std_logic;        -- bypass all the processings
        gamma_corr_en       : std_logic;        -- gamma correction enable
        alpha_fill_en       : std_logic;        -- alpha fill in Y channel enable
        dbg_bypass          : std_logic_vector(7 downto 0);
        
        rx_rgb_ctrl         : tPROC_RGB_CTRL;
        rx_hsv_ctrl         : tPROC_HSV_CTRL;
            
        chroma_key_ctrl     : tCHROMA_KEY_CTRL;
        
        tx_rgb_ctrl         : tPROC_RGB_CTRL;
        tx_hsv_ctrl         : tPROC_HSV_CTRL;

    end record;

    type tPROC_IN_STATUS is record
        sig_pres            : std_logic;
        sig_std_match       : std_logic;
        sig_std             : std_logic_vector(8 downto 0);
        sig_fvh             : std_logic_vector(2 downto 0);
        frmt_err_cnt        : std_logic_vector(15 downto 0);
        frmt_err_value      : std_logic_vector(3 downto 0);
        frmt_err_flag       : std_logic;
        ql2si_phase_status  : std_logic_vector(7 downto 0);
        ql2si_link_pres     : std_logic_vector(3 downto 0);
        ql2si_link_map_ok   : std_logic_vector(3 downto 0);
        color_info          : std_logic_vector(3 downto 0);
        aud_status          : std_logic_vector(31 downto 0);
        cust_anc_pres       : std_logic;
        informal_vanc       : std_logic;        -- report whether informal VANC status in IPG product
        proc_alarm_status   : tPROC_ALARM_STATUS;
        
        -- chroma_key_ctrl
        chroma_key_status   : tCHROMA_KEY_STATUS;
        
    end record;

    type tPROC_OUT_CTRL is record
        st352m_trsf_chrctr  : std_logic_vector(1 downto 0);
        st352m_colorimetry  : std_logic_vector(1 downto 0);
        st352m_follow_buf   : std_logic;
        vid_clip_en         : std_logic;
        vid_mix_en          : std_logic;
        vid_graph_mode      : std_logic;
        vid_std             : std_logic_vector(8 downto 0);
        vid_phase_line      : std_logic_vector(11 downto 0);
        vid_phase_pixel     : std_logic_vector(12 downto 0);
        quad_link_enable    : std_logic;
        quad_link_sq0si1    : std_logic;
        
        aud_out_ctrl        : tAUDIO_PROC_OUT_CTRL;
        
        meta_emb_ctrl       : tMETA_EMB_CTRL;
    end record;
        
    type tPROC_OUT_STATUS is record
        undefine            : std_logic_vector(15 downto 0);
    end record;
    
    -- array
    type tPROC_BUFF_CTRL_x16    is array (0 to 15) of tPROC_BUFF_CTRL;
    type tPROC_BUFF_STATUS_x16  is array (0 to 15) of tPROC_BUFF_STATUS;
    type tPROC_IN_CTRL_x16      is array (0 to 15) of tPROC_IN_CTRL;
    type tPROC_IN_STATUS_x16    is array (0 to 15) of tPROC_IN_STATUS;
    type tPROC_OUT_CTRL_x16     is array (0 to 15) of tPROC_OUT_CTRL;
    type tPROC_OUT_STATUS_x16   is array (0 to 15) of tPROC_OUT_STATUS;

end package;