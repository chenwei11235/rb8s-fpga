-----------------------------------------------------------------------------------------
-- Description
--  
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  ZK      2017/12/24  Initial Draft
-- 1.2  ZK      2018/01/03  Add register buff_debug_ctrl
-- 1.3  ZK      2018/01/09  Add register err_flags
-- 1.4  ZK      2018/02/02  Add registers for quad link controls
-- 1.5  ZK      2018/02/11  Add register ql2si_phase_status
-- 1.6  ZK      2018/02/26  Add registers for format error detection function and aud_page_en,aud_tsg_mode etc
-- 1.7  ZK      2018/03/01  Change err_flags to 32b and move to the address x"064"
-- 1.8  ligx    2018/03/01  Add register proc_in_ctrl.aud_ctrl
-- 1.9  ZK      2018/03/13  Add registers vid_phase_pixel and vid_phase_line
-- 1.10 ligx    2018/03/19  Add proc_out_ctrl.aud_out_ctrl Register
--      ZK      2018/03/20  Add status feedback vid_page_num and aud_status
-- 1.11 ZK      2018/03/27  Add register vid_line_num
-- 1.12 ZK      2018/04/09  Modify frmt_err_flag to frmt_err_value
-- 1.13 ZK      2018/04/24  Add register cpu_rsps_page_num
-- 1.14 ZK      2018/06/11  Add register buff_share_en and buff_share_chan
-- 1.15 ZK      2018/07/17  Add register vid_clip_en and st352m_colorimetry
-- 1.16 ZK      2018/07/26  Add register ql2si_link_pres and ql2si_link_map_ok 
-- 1.17 ligx    2018/08/21  Add register proc_in_ctrl.aud_ctrl.aud_src_mode
-- 1.18 ZK      2018/09/19  Add generation for vid_force_black
-- 1.19 ZK      2018/09/20  Use different bits for vid_force_black register and feedback
-- 1.20 ZK      2018/12/05  Add register st352m_trsf_chrctr
-- 1.21 ZK      2019/01/23  Use BRAM mechanism for reading control registers
-- 1.22 ZK      2019/01/31  Add register color_info
-- 1.23 ZK      2019/02/28  Add register fs_lov_mode
-- 1.24 ZK      2019/03/05  Add register sig_std_match
-- 1.25 ZK      2019/03/08  Add audio mute control registers and vid_page_frozen feedback
-- 1.26 ligx    2019/04/28  Add register proc_in_ctrl.proc_source_sel_key
-- 1.27 ZK      2019/05/20  Add register vid_mix_en
-- 1.28 ZK      2019/06/03  Add register fs_vid_frm_delay
-- 1.29 ZK      2019/08/07  Add register informal_vanc (for ST2110) 
-- 1.30 ZK      2019/08/16  Add register vid_graph_mode
-- 1.31 ligx    2019/10/31  Add metadata dmx and emb related registers
-- 1.32 WYK     2019/10/14  Apply to IPAK,add the black/freeze detect,alarm,audio detect
-- 1.33 WYK     2020/03/05  Add the color_proc_top reg
-- 1.34 ligx    2020/05/12  Add st352m_follow_buf in tPROC_OUT_CTRL to payload follow register default
-----------------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

library work;
use work.vam_proc_pkg.all;

entity vam_proc_reg is
port (
    iSYS_RESET          : in    std_logic;                      -- active high
    iREG_CLK            : in    std_logic;
    iREG_WADDR          : in    std_logic_vector(11 downto 0);
    iREG_WEN            : in    std_logic;
    iREG_WEN_BE         : in    std_logic_vector(3 downto 0);
    iREG_WDATA          : in    std_logic_vector(31 downto 0);
    iREG_RADDR          : in    std_logic_vector(11 downto 0);
    iREG_REN            : in    std_logic;   
    oREG_RDATA          : out   std_logic_vector(31 downto 0);
        
    -- register in/out
    oPROC_IN_CTRL       : out   tPROC_IN_CTRL;
    iPROC_IN_STATUS     : in    tPROC_IN_STATUS;
    oPROC_OUT_CTRL      : out   tPROC_OUT_CTRL;
    iPROC_OUT_STATUS    : in    tPROC_OUT_STATUS;
    oPROC_BUFF_CTRL     : out   tPROC_BUFF_CTRL;
    iPROC_BUFF_STATUS   : in    tPROC_BUFF_STATUS
);
end vam_proc_reg;

architecture RTL of vam_proc_reg is

    signal proc_buffer_ctrl : tPROC_BUFF_CTRL;
    signal proc_in_ctrl     : tPROC_IN_CTRL;
    signal proc_out_ctrl    : tPROC_OUT_CTRL;
    
    signal reg_rdata        : std_logic_vector(31 downto 0);
    
    signal power_up_rst     : std_logic;
    signal power_up_cnt     : std_logic_vector(3 downto 0);
    signal vid_force_black  : std_logic;
    
    type tREG_BRAM is array (0 to 255) of std_logic_vector(31 downto 0);
    signal bram_readback    : tREG_BRAM;
    signal bram_wen         : std_logic;
    signal bram_waddr       : std_logic_vector(7 downto 0);
    signal bram_wdata       : std_logic_vector(31 downto 0);
    signal bram_raddr       : std_logic_vector(7 downto 0);
    signal bram_rdata       : std_logic_vector(31 downto 0);
    
    -- chroma_key_ctrl
    signal ram_raddr        : std_logic_vector(11 downto 0);
    signal ram_rdata        : std_logic_vector(15 downto 0);
    signal ram_src_sel      : std_logic_vector(2 downto 0);
    
    function addr_mapping(
            pcie_addr : std_logic_vector(11 downto 0)
        )
        return std_logic_vector is
            variable bram_addr  : std_logic_vector(7 downto 0);
        begin
            case pcie_addr is
            when x"010" => bram_addr :=x"00";
            when x"014" => bram_addr :=x"01";
            when x"020" => bram_addr :=x"02"; 
            when x"024" => bram_addr :=x"03";                          
            when x"02C" => bram_addr :=x"04";  
            when x"030" => bram_addr :=x"05";  
            when x"034" => bram_addr :=x"06";  
            when x"038" => bram_addr :=x"07"; 
            when x"03C" => bram_addr :=x"08"; 
            when x"040" => bram_addr :=x"09"; 
            when x"060" => bram_addr :=x"0A";   -- write and read
            when x"064" => bram_addr :=x"0B";   -- read-only 
            when x"100" => bram_addr :=x"10"; 
            when x"104" => bram_addr :=x"11";                   
            when x"108" => bram_addr :=x"12";
            when x"120" => bram_addr :=x"13";   -- read-only 
            when x"124" => bram_addr :=x"14";   -- read-only 
            when x"160" => bram_addr :=x"15"; 
            when x"164" => bram_addr :=x"16"; 
            when x"168" => bram_addr :=x"17";              
            when x"16C" => bram_addr :=x"18"; 
            when x"170" => bram_addr :=x"19";
            when x"174" => bram_addr :=x"1A"; 
            when x"178" => bram_addr :=x"1B";
            when x"190" => bram_addr :=x"1C";   -- read-only
            when x"1A0" => bram_addr :=x"20";
            
            -- chroma_key_ctrl num:22
            when x"200" => bram_addr :=x"30";
            when x"204" => bram_addr :=x"31";
            when x"208" => bram_addr :=x"32";
            when x"20C" => bram_addr :=x"33";
            when x"210" => bram_addr :=x"34";
            when x"214" => bram_addr :=x"35";
            when x"218" => bram_addr :=x"36";
            when x"21C" => bram_addr :=x"37";
            when x"220" => bram_addr :=x"38";
--          when x"224" => bram_addr :=x"39";
            when x"228" => bram_addr :=x"3A";
            when x"22C" => bram_addr :=x"3B";
            when x"230" => bram_addr :=x"3C";
            when x"234" => bram_addr :=x"3D";
            when x"238" => bram_addr :=x"3E";
            when x"23C" => bram_addr :=x"3F";            
            when x"240" => bram_addr :=x"40";
            when x"244" => bram_addr :=x"41";
            when x"248" => bram_addr :=x"42";
--          when x"24C" => bram_addr :=x"43";
            when x"250" => bram_addr :=x"44";
            when x"254" => bram_addr :=x"45";
            when x"258" => bram_addr :=x"46";
            when x"25C" => bram_addr :=x"47";            

            when x"400" => bram_addr :=x"80";
            when x"404" => bram_addr :=x"81"; 
            when x"408" => bram_addr :=x"82";                                                                                                                                                                                                                                                                                                                                                                              
            when x"40C" => bram_addr :=x"83";
            when x"440" => bram_addr :=x"84";
            when x"444" => bram_addr :=x"85";
                                         
            when x"480" => bram_addr :=x"8A";
            when x"484" => bram_addr :=x"8B";
            when x"488" => bram_addr :=x"8C";
            
            when x"500" => bram_addr :=x"90";
            when x"504" => bram_addr :=x"91"; 
            when x"508" => bram_addr :=x"92";                                                                                                                                                                                                                                                                                                                                                                              
            when x"50C" => bram_addr :=x"93";
            when x"510" => bram_addr :=x"94";
            when x"520" => bram_addr :=x"95";            
            when x"524" => bram_addr :=x"96"; 
            when x"528" => bram_addr :=x"97";                                                                                                                                                                                                                                                                                                                                                                              
            when x"52C" => bram_addr :=x"98";
            when x"530" => bram_addr :=x"99";            
            when x"540" => bram_addr :=x"9A";   -- read-only       
            when x"544" => bram_addr :=x"9B";   -- read-only 
            when x"548" => bram_addr :=x"9C";                                                                                                                                                                                                                                                                                                                                                                              
            when x"54C" => bram_addr :=x"9D";            
            when x"550" => bram_addr :=x"9E";            
            when x"554" => bram_addr :=x"9F"; 
            when x"558" => bram_addr :=x"A0";                                                                                                                                                                                                                                                                                                                                                                              
            when x"55C" => bram_addr :=x"A1";               
            when x"560" => bram_addr :=x"A2";            
            when x"564" => bram_addr :=x"A3"; 
            when x"568" => bram_addr :=x"A4";                                                                                                                                                                                                                                                                                                                                                                              
            when x"56C" => bram_addr :=x"A5";            
            when x"570" => bram_addr :=x"A6";            
            when x"574" => bram_addr :=x"A7"; 
            when x"578" => bram_addr :=x"A8";                                                                                                                                                                                                                                                                                                                                                                              
            when x"57C" => bram_addr :=x"A9";               

            when others => bram_addr :=x"FF";
            end case;
            return bram_addr;
    end addr_mapping;
    
--    attribute mark_debug        : string;
--    attribute mark_debug of bram_wen    : signal is "true";
--    attribute mark_debug of bram_waddr  : signal is "true";
--    attribute mark_debug of bram_wdata  : signal is "true";
--    attribute mark_debug of bram_raddr  : signal is "true";
--    attribute mark_debug of bram_rdata  : signal is "true"; 
    
begin

    -- !!!! the register space starts from 0x10 because the 0x00~0x0F is occupied by the capability header

    -------------------------------------------------
    -- write access (Parallel, 32 bits)
    -------------------------------------------------
    process(iSYS_RESET,iREG_CLK)
    begin
        if (iSYS_RESET = '1') then
            proc_in_ctrl.chroma_key_ctrl.hue_sft_ram_wen    <= '0';
            proc_in_ctrl.chroma_key_ctrl.sat_cmpr_ram_wen   <= '0';
            proc_in_ctrl.chroma_key_ctrl.alpha_map_wen(0)   <= '0';
            proc_in_ctrl.chroma_key_ctrl.alpha_map_wen(1)   <= '0';
            proc_in_ctrl.chroma_key_ctrl.alpha_map_wen(2)   <= '0';
        elsif (iREG_CLK'event and iREG_CLK='1') then
            proc_in_ctrl.chroma_key_ctrl.hue_sft_ram_wen    <= '0';
            proc_in_ctrl.chroma_key_ctrl.sat_cmpr_ram_wen   <= '0';
            proc_in_ctrl.chroma_key_ctrl.alpha_map_wen(0)   <= '0';
            proc_in_ctrl.chroma_key_ctrl.alpha_map_wen(1)   <= '0';
            proc_in_ctrl.chroma_key_ctrl.alpha_map_wen(2)   <= '0';
            if (iREG_WEN = '1') then
                case iREG_WADDR is
                
                -- Buffer
                when x"010" => if (iREG_WEN_BE(0)='1') then
                                    proc_buffer_ctrl.buff_mode              <= iREG_WDATA(1 downto 0);
                                    proc_buffer_ctrl.buff_share_en          <= iREG_WDATA(2);
                                    proc_buffer_ctrl.buffer_rst             <= iREG_WDATA(4);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    proc_buffer_ctrl.aud_page_en            <= iREG_WDATA(8);
                                    proc_buffer_ctrl.meta_page_en           <= iREG_WDATA(9);
                                    proc_buffer_ctrl.buff_share_chan        <= iREG_WDATA(15 downto 12);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    proc_buffer_ctrl.host_interrupt_en      <= iREG_WDATA(16);
                                    vid_force_black                         <= iREG_WDATA(17);
                                    proc_buffer_ctrl.fs_lov_mode            <= iREG_WDATA(21 downto 20);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    proc_buffer_ctrl.fs_vid_frm_delay       <= iREG_WDATA(27 downto 24);
                                end if;
                when x"014" => if (iREG_WEN_BE(0)='1') then
                                    proc_buffer_ctrl.buff_debug_ctrl(7 downto 0)    <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    proc_buffer_ctrl.buff_debug_ctrl(15 downto 8)   <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    proc_buffer_ctrl.buff_debug_ctrl(23 downto 16)  <= iREG_WDATA(23 downto 16);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    proc_buffer_ctrl.buff_debug_ctrl(31 downto 24)  <= iREG_WDATA(31 downto 24);
                                end if;                                   
                when x"020" => if (iREG_WEN_BE(0)='1') then
                                    proc_buffer_ctrl.buff_max_page          <= iREG_WDATA(3 downto 0);
                                    proc_buffer_ctrl.buff_seq_length        <= iREG_WDATA(7 downto 4);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    proc_buffer_ctrl.buff_i_mode            <= iREG_WDATA(9 downto 8);
                                    proc_buffer_ctrl.buff_quad_sq           <= iREG_WDATA(10);
                                    proc_buffer_ctrl.buff_quad_2si          <= iREG_WDATA(11);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    proc_buffer_ctrl.strg_format            <= iREG_WDATA(19 downto 16);
                                    proc_buffer_ctrl.strg_depth             <= iREG_WDATA(21 downto 20);
                                end if;
                when x"024" => if (iREG_WEN_BE(0)='1') then
                                    proc_buffer_ctrl.buff_start_addr(7 downto 0)    <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    proc_buffer_ctrl.buff_start_addr(15 downto 8)   <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    proc_buffer_ctrl.buff_start_addr(23 downto 16)  <= iREG_WDATA(23 downto 16);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    proc_buffer_ctrl.buff_start_addr(27 downto 24)  <= iREG_WDATA(27 downto 24);
                                end if;                             
                when x"02C" => if (iREG_WEN_BE(0)='1') then
                                    proc_buffer_ctrl.buff_page_size(7 downto 0)     <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    proc_buffer_ctrl.buff_page_size(15 downto 8)    <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    proc_buffer_ctrl.buff_page_size(23 downto 16)   <= iREG_WDATA(23 downto 16);
                                end if;
                when x"030" => if (iREG_WEN_BE(0)='1') then
                                    proc_buffer_ctrl.vid_page_size(7 downto 0)      <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    proc_buffer_ctrl.vid_page_size(15 downto 8)     <= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    proc_buffer_ctrl.vid_page_size(23 downto 16)    <= iREG_WDATA(23 downto 16);
                                end if;
                when x"034" => if (iREG_WEN_BE(0)='1') then
                                    proc_buffer_ctrl.vid_line_size(7 downto 0)      <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    proc_buffer_ctrl.vid_line_size(11 downto 8)     <= iREG_WDATA(11 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    proc_buffer_ctrl.vid_line_num(7 downto 0)       <= iREG_WDATA(23 downto 16);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    proc_buffer_ctrl.vid_line_num(10 downto 8)      <= iREG_WDATA(26 downto 24);
                                end if;
                when x"038" => if (iREG_WEN_BE(0)='1') then
                                    proc_buffer_ctrl.aud_page_size(7 downto 0)      <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    proc_buffer_ctrl.aud_page_size(15 downto 8)     <= iREG_WDATA(15 downto 8);
                                end if;
                when x"03C" => if (iREG_WEN_BE(0)='1') then
                                    proc_buffer_ctrl.meta_page_size(7 downto 0)     <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    proc_buffer_ctrl.meta_page_size(15 downto 8)    <= iREG_WDATA(15 downto 8);
                                end if;
                when x"040" => if (iREG_WEN_BE(0)='1') then
                                    proc_buffer_ctrl.aud_smpl_num(7 downto 0)       <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    proc_buffer_ctrl.aud_smpl_num(11 downto 8)      <= iREG_WDATA(11 downto 8);
                                end if;
                when x"060" =>  if (iREG_WEN_BE(1)='1') then
                                    proc_buffer_ctrl.cpu_rsps_page_num              <= iREG_WDATA(11 downto 8);
                                end if; 
                -- Proc Input
                when x"100" => if (iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.vid_clip_en                <= iREG_WDATA(8);
                                end if; 
                when x"104" => if (iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.vid_std(7 downto 0)        <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.vid_std(8)                 <= iREG_WDATA(8);
                                end if;                             
                when x"108" => if (iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.proc_source_sel            <= iREG_WDATA(4 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.quad_link_enable           <= iREG_WDATA(8);
                                    proc_in_ctrl.quad_link_sq0si1           <= iREG_WDATA(9);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.frmt_err_mask              <= iREG_WDATA(19 downto 16);
                                    proc_in_ctrl.frmt_err_clr               <= iREG_WDATA(20);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    proc_in_ctrl.proc_source_sel_key        <= iREG_WDATA(28 downto 24);
                                end if;
                                
                when x"160"  => if (iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.aud_ctrl.aud_src_sel(0)    <= iREG_WDATA(6 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.aud_ctrl.aud_src_sel(1)    <= iREG_WDATA(14 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.aud_ctrl.aud_src_sel(2)    <= iREG_WDATA(22 downto 16);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    proc_in_ctrl.aud_ctrl.aud_src_sel(3)    <= iREG_WDATA(30 downto 24);
                                end if;
               when x"164"  => if (iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.aud_ctrl.aud_src_sel(4)    <= iREG_WDATA(6 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.aud_ctrl.aud_src_sel(5)    <= iREG_WDATA(14 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.aud_ctrl.aud_src_sel(6)    <= iREG_WDATA(22 downto 16);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    proc_in_ctrl.aud_ctrl.aud_src_sel(7)    <= iREG_WDATA(30 downto 24);
                                end if;
               when x"168"  => if (iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.aud_ctrl.aud_src_sel(8)    <= iREG_WDATA(6 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.aud_ctrl.aud_src_sel(9)    <= iREG_WDATA(14 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.aud_ctrl.aud_src_sel(10)   <= iREG_WDATA(22 downto 16);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    proc_in_ctrl.aud_ctrl.aud_src_sel(11)   <= iREG_WDATA(30 downto 24);
                                end if;               
               when x"16c"  => if (iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.aud_ctrl.aud_src_sel(12)   <= iREG_WDATA(6 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.aud_ctrl.aud_src_sel(13)   <= iREG_WDATA(14 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.aud_ctrl.aud_src_sel(14)   <= iREG_WDATA(22 downto 16);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    proc_in_ctrl.aud_ctrl.aud_src_sel(15)   <= iREG_WDATA(30 downto 24);
                                end if; 
                when x"170" => if (iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.aud_ctrl.emb_aud_src_sel   <= iREG_WDATA(2 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.aud_ctrl.aud_src_tsg_en    <= iREG_WDATA(15 downto 8);
                                end if;
                when x"174" => if (iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.aud_tsg_mode               <= iREG_WDATA(1 downto 0);
                                end if;
                when x"178" => if (iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.aud_ctrl.aud_src_mode(0)   <= iREG_WDATA(1 downto 0);
                                    proc_in_ctrl.aud_ctrl.aud_src_mode(1)   <= iREG_WDATA(3 downto 2);
                                    proc_in_ctrl.aud_ctrl.aud_src_mode(2)   <= iREG_WDATA(5 downto 4);
                                    proc_in_ctrl.aud_ctrl.aud_src_mode(3)   <= iREG_WDATA(7 downto 6);
                                end if; 
                                if (iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.aud_ctrl.aud_src_mode(4)   <= iREG_WDATA(9 downto 8);
                                    proc_in_ctrl.aud_ctrl.aud_src_mode(5)   <= iREG_WDATA(11 downto 10);
                                    proc_in_ctrl.aud_ctrl.aud_src_mode(6)   <= iREG_WDATA(13 downto 12);
                                    proc_in_ctrl.aud_ctrl.aud_src_mode(7)   <= iREG_WDATA(15 downto 14);
                                end if; 
                                if (iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.aud_ctrl.aud_src_mode(8)   <= iREG_WDATA(17 downto 16);
                                    proc_in_ctrl.aud_ctrl.aud_src_mode(9)   <= iREG_WDATA(19 downto 18);
                                    proc_in_ctrl.aud_ctrl.aud_src_mode(10)   <= iREG_WDATA(21 downto 20);
                                    proc_in_ctrl.aud_ctrl.aud_src_mode(11)   <= iREG_WDATA(23 downto 22);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    proc_in_ctrl.aud_ctrl.aud_src_mode(12)   <= iREG_WDATA(25 downto 24);
                                    proc_in_ctrl.aud_ctrl.aud_src_mode(13)   <= iREG_WDATA(27 downto 26);
                                    proc_in_ctrl.aud_ctrl.aud_src_mode(14)   <= iREG_WDATA(29 downto 28);
                                    proc_in_ctrl.aud_ctrl.aud_src_mode(15)   <= iREG_WDATA(31 downto 30);
                                end if;                                                                                                                          
                
                when x"1A0" => if (iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.meta_dmx_ctrl.cust_anc_dmx_sdid    <= iREG_WDATA(7 downto 0);
                                end if; 
                                if (iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.meta_dmx_ctrl.cust_anc_dmx_did     <= iREG_WDATA(15 downto 8);
                                end if; 
                                if (iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.meta_dmx_ctrl.cust_anc_dmx_field   <= iREG_WDATA(16);
                                end if;
                                
                -- chroma_key_ctrl
                when x"200"  => -- procamp enable
                                if (iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.rx_hsv_ctrl.hsv_s_gain_en      <= iREG_WDATA(0);
                                    proc_in_ctrl.rx_hsv_ctrl.hsv_s_offset_en    <= iREG_WDATA(1);
                                    proc_in_ctrl.rx_hsv_ctrl.hsv_v_gain_en      <= iREG_WDATA(2);
                                    proc_in_ctrl.rx_hsv_ctrl.hsv_v_offset_en    <= iREG_WDATA(3);
                                    proc_in_ctrl.rx_hsv_ctrl.hsv_h_adj_en       <= iREG_WDATA(4);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.rx_rgb_ctrl.rgb_r_gain_en      <= iREG_WDATA(8);
                                    proc_in_ctrl.rx_rgb_ctrl.rgb_r_offset_en    <= iREG_WDATA(9);
                                    proc_in_ctrl.rx_rgb_ctrl.rgb_g_gain_en      <= iREG_WDATA(10);
                                    proc_in_ctrl.rx_rgb_ctrl.rgb_g_offset_en    <= iREG_WDATA(11);
                                    proc_in_ctrl.rx_rgb_ctrl.rgb_b_gain_en      <= iREG_WDATA(12);
                                    proc_in_ctrl.rx_rgb_ctrl.rgb_b_offset_en    <= iREG_WDATA(13);
                                    proc_in_ctrl.tx_rgb_ctrl.rgba_mixer_en      <= iREG_WDATA(15);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.chroma_key_en  <= iREG_WDATA(16);
                                    proc_in_ctrl.chroma_key_ctrl.hue_shf_en     <= iREG_WDATA(17);
                                    proc_in_ctrl.chroma_key_ctrl.sat_cmpr_en    <= iREG_WDATA(18);
--                                    proc_in_ctrl.chroma_key_ctrl.alp_ers_en     <= iREG_WDATA(19);
                                    proc_in_ctrl.chroma_key_ctrl.alp_mrph_en    <= iREG_WDATA(20);
--                                    proc_in_ctrl.chroma_key_ctrl.alp_eha_en     <= iREG_WDATA(21);
                                    proc_in_ctrl.chroma_key_ctrl.alp_blur_en_n  <= iREG_WDATA(22);
                                    proc_in_ctrl.chroma_key_ctrl.fg_bypass      <= iREG_WDATA(23); 
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.alpha_map_en(0)<= iREG_WDATA(24); 
                                    proc_in_ctrl.chroma_key_ctrl.alpha_map_en(1)<= iREG_WDATA(25); 
                                    proc_in_ctrl.chroma_key_ctrl.alpha_map_en(2)<= iREG_WDATA(26);
                                    proc_in_ctrl.chroma_key_ctrl.alpha_ol_disp  <= iREG_WDATA(27);
                                    proc_in_ctrl.gamma_corr_en                  <= iREG_WDATA(29);
                                    proc_in_ctrl.alpha_fill_en                  <= iREG_WDATA(30);
                                    proc_in_ctrl.cp_bypass                      <= iREG_WDATA(31);
                                end if;
                when x"204" =>  -- debug bypass
                                if (iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.dbg_bypass                     <= iREG_WDATA(7 downto 0);
                                end if;
                ----------------------------------------------------------
                -- Chroma Key Processing
                ----------------------------------------------------------
                when x"208" =>  if (iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.hiMIN(7 downto 0)      <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.hiMIN(11 downto 8)     <= iREG_WDATA(11 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.hiMAX(7 downto 0)      <= iREG_WDATA(23 downto 16);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.hiMAX(11 downto 8)     <= iREG_WDATA(27 downto 24);
                                end if;
                when x"20C" =>  if (iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.siMIN(7 downto 0)      <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.siMIN(11 downto 8)     <= iREG_WDATA(11 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.siMAX(7 downto 0)      <= iREG_WDATA(23 downto 16);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.siMAX(11 downto 8)     <= iREG_WDATA(27 downto 24);
                                end if;
                when x"210" =>  if (iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.viMIN(7 downto 0)      <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.viMIN(11 downto 8)     <= iREG_WDATA(11 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.viMAX(7 downto 0)      <= iREG_WDATA(23 downto 16);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.viMAX(11 downto 8)     <= iREG_WDATA(27 downto 24);
                                end if;               
                when x"214" =>  if (iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.hKL(7 downto 0)        <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.hKL(11 downto 8)       <= iREG_WDATA(11 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.hKH(7 downto 0)        <= iREG_WDATA(23 downto 16);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.hKH(11 downto 8)       <= iREG_WDATA(27 downto 24);
                                end if; 
                when x"218" =>  if (iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.hSL(7 downto 0)        <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.hSL(11 downto 8)       <= iREG_WDATA(11 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.hSH(7 downto 0)        <= iREG_WDATA(23 downto 16);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.hSH(11 downto 8)       <= iREG_WDATA(27 downto 24);
                                end if; 
                when x"21C" =>  if (iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.sKL(7 downto 0)        <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.sKL(11 downto 8)       <= iREG_WDATA(11 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.vKL(7 downto 0)        <= iREG_WDATA(23 downto 16);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.vKL(11 downto 8)       <= iREG_WDATA(27 downto 24);
                                end if; 
                when x"220" =>  if (iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.alp_mrph_model         <= iREG_WDATA(1 downto 0);
                                    proc_in_ctrl.chroma_key_ctrl.alp_mrph_mode          <= iREG_WDATA(2);
                                    proc_in_ctrl.chroma_key_ctrl.alp_pure_prtct         <= iREG_WDATA(3);
                                    proc_in_ctrl.chroma_key_ctrl.alp_blur_mode          <= iREG_WDATA(5 downto 4);
                                end if;
                when x"224" =>  -- reserved
                when x"228" =>  if (iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.hue_sft_ram_wdata(7 downto 0)  <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.hue_sft_ram_wdata(10 downto 8) <= iREG_WDATA(10 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.hue_sft_ram_waddr(7 downto 0)  <= iREG_WDATA(23 downto 16);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.hue_sft_ram_waddr(10 downto 8) <= iREG_WDATA(26 downto 24);
                                end if; 
                                proc_in_ctrl.chroma_key_ctrl.hue_sft_ram_wen    <= iREG_WEN_BE(0) or iREG_WEN_BE(1) or iREG_WEN_BE(2) or iREG_WEN_BE(3);
                when x"22C" =>  if (iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.sat_cmpr_ram_wdata(7 downto 0) <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.sat_cmpr_ram_wdata(10 downto 8)<= iREG_WDATA(10 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.sat_cmpr_ram_waddr(7 downto 0) <= iREG_WDATA(23 downto 16);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.sat_cmpr_ram_waddr(10 downto 8)<= iREG_WDATA(26 downto 24);
                                end if;
                                proc_in_ctrl.chroma_key_ctrl.sat_cmpr_ram_wen    <= iREG_WEN_BE(0) or iREG_WEN_BE(1) or iREG_WEN_BE(2) or iREG_WEN_BE(3);
                when x"230" =>  if (iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.alpha_map_wdata(0)(7 downto 0) <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.alpha_map_wdata(0)(9 downto 8) <= iREG_WDATA(9 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.alpha_map_waddr(0)(7 downto 0) <= iREG_WDATA(23 downto 16);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.alpha_map_waddr(0)(9 downto 8) <= iREG_WDATA(25 downto 24);
                                end if;
                                proc_in_ctrl.chroma_key_ctrl.alpha_map_wen(0)    <= iREG_WEN_BE(0) or iREG_WEN_BE(1) or iREG_WEN_BE(2) or iREG_WEN_BE(3);
                when x"234" =>  if (iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.alpha_map_wdata(1)(7 downto 0) <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.alpha_map_wdata(1)(9 downto 8) <= iREG_WDATA(9 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.alpha_map_waddr(1)(7 downto 0) <= iREG_WDATA(23 downto 16);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.alpha_map_waddr(1)(9 downto 8) <= iREG_WDATA(25 downto 24);
                                end if;
                                proc_in_ctrl.chroma_key_ctrl.alpha_map_wen(1)   <= iREG_WEN_BE(0) or iREG_WEN_BE(1) or iREG_WEN_BE(2) or iREG_WEN_BE(3);
                when x"238" =>  if (iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.alpha_map_wdata(2)(7 downto 0) <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.alpha_map_wdata(2)(9 downto 8) <= iREG_WDATA(9 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.alpha_map_waddr(2)(7 downto 0) <= iREG_WDATA(23 downto 16);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    proc_in_ctrl.chroma_key_ctrl.alpha_map_waddr(2)(9 downto 8) <= iREG_WDATA(25 downto 24);
                                end if;
                                proc_in_ctrl.chroma_key_ctrl.alpha_map_wen(2)   <= iREG_WEN_BE(0) or iREG_WEN_BE(1) or iREG_WEN_BE(2) or iREG_WEN_BE(3);
                when x"23C" =>  -- RAM Data Out
                                if (iREG_WEN_BE(2)='1') then
                                    ram_raddr(7 downto 0)       <= iREG_WDATA(23 downto 16);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    ram_raddr(11 downto 8)      <= iREG_WDATA(27 downto 24);
                                    ram_src_sel                 <= iREG_WDATA(30 downto 28);
                                end if;
                ----------------------------------------------------------
                -- HSV Processing
                ----------------------------------------------------------
                when x"240" =>  if (iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.rx_hsv_ctrl.s_gain(7 downto 0)     <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.rx_hsv_ctrl.s_gain(10 downto 8)    <= iREG_WDATA(10 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.rx_hsv_ctrl.s_offset(7 downto 0)   <= iREG_WDATA(23 downto 16);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    proc_in_ctrl.rx_hsv_ctrl.s_offset(10 downto 8)  <= iREG_WDATA(26 downto 24);
                                end if;
                when x"244" =>  if (iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.rx_hsv_ctrl.v_gain(7 downto 0)     <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.rx_hsv_ctrl.v_gain(10 downto 8)    <= iREG_WDATA(10 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.rx_hsv_ctrl.v_offset(7 downto 0)   <= iREG_WDATA(23 downto 16);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    proc_in_ctrl.rx_hsv_ctrl.v_offset(10 downto 8)  <= iREG_WDATA(26 downto 24);
                                end if;
                when x"248" =>  if (iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.rx_hsv_ctrl.hue_offset(7 downto 0) <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.rx_hsv_ctrl.hue_offset(8)          <= iREG_WDATA(8);
                                end if;
                when x"24C" =>  -- reserved
                ----------------------------------------------------------
                -- RGB Processing
                ----------------------------------------------------------
                when x"250" =>  if (iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.rx_rgb_ctrl.r_gain(7 downto 0)     <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.rx_rgb_ctrl.r_gain(10 downto 8)    <= iREG_WDATA(10 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.rx_rgb_ctrl.r_offset(7 downto 0)   <= iREG_WDATA(23 downto 16);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    proc_in_ctrl.rx_rgb_ctrl.r_offset(10 downto 8)  <= iREG_WDATA(26 downto 24);
                                end if;
                when x"254" =>  if (iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.rx_rgb_ctrl.g_gain(7 downto 0)     <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.rx_rgb_ctrl.g_gain(10 downto 8)    <= iREG_WDATA(10 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.rx_rgb_ctrl.g_offset(7 downto 0)   <= iREG_WDATA(23 downto 16);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    proc_in_ctrl.rx_rgb_ctrl.g_offset(10 downto 8)  <= iREG_WDATA(26 downto 24);
                                end if;
                when x"258" =>  if (iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.rx_rgb_ctrl.b_gain(7 downto 0)     <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.rx_rgb_ctrl.b_gain(10 downto 8)    <= iREG_WDATA(10 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.rx_rgb_ctrl.b_offset(7 downto 0)   <= iREG_WDATA(23 downto 16);
                                end if;
                                if (iREG_WEN_BE(3)='1') then
                                    proc_in_ctrl.rx_rgb_ctrl.b_offset(10 downto 8)  <= iREG_WDATA(26 downto 24);
                                end if;
                when x"25C" =>  if (iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.tx_rgb_ctrl.rgba_mixer_bg(9 downto 2)  <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.tx_rgb_ctrl.rgba_mixer_bg(19 downto 12)<= iREG_WDATA(15 downto 8);
                                end if;
                                if (iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.tx_rgb_ctrl.rgba_mixer_bg(29 downto 22)<= iREG_WDATA(23 downto 16);
                                end if;

                -- Proc Output
                when x"400" => if (iREG_WEN_BE(0)='1') then
                                    proc_out_ctrl.st352m_trsf_chrctr        <= iREG_WDATA(5 downto 4);
                                    proc_out_ctrl.st352m_colorimetry        <= iREG_WDATA(7 downto 6);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    proc_out_ctrl.vid_clip_en               <= iREG_WDATA(8);
                                    proc_out_ctrl.vid_mix_en                <= iREG_WDATA(9);
                                    proc_out_ctrl.vid_graph_mode            <= iREG_WDATA(10);
                                    proc_out_ctrl.st352m_follow_buf         <= iREG_WDATA(12);
                                end if;
                when x"404" => if (iREG_WEN_BE(0)='1') then
                                    proc_out_ctrl.vid_std(7 downto 0)       <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    proc_out_ctrl.vid_std(8)                <= iREG_WDATA(8);
                                end if;
                when x"408" => if (iREG_WEN_BE(0)='1') then
                                    proc_out_ctrl.quad_link_enable          <= iREG_WDATA(0);
                                    proc_out_ctrl.quad_link_sq0si1          <= iREG_WDATA(1);
                                end if;                                                                                                                                                                                                                                                                                                                                                                              
                when x"40C" => if (iREG_WEN_BE(0)='1') then
                                    proc_out_ctrl.vid_phase_pixel(7 downto 0)   <= iREG_WDATA(7 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    proc_out_ctrl.vid_phase_pixel(12 downto 8)  <= iREG_WDATA(12 downto 8);
                                end if; 
                                if (iREG_WEN_BE(2)='1') then
                                    proc_out_ctrl.vid_phase_line(7 downto 0)    <= iREG_WDATA(23 downto 16);
                                end if; 
                                if (iREG_WEN_BE(3)='1') then
                                    proc_out_ctrl.vid_phase_line(11 downto 8)   <= iREG_WDATA(27 downto 24);
                                end if; 
                when x"440" => if(iREG_WEN_BE(0)='1') then
                                    proc_out_ctrl.aud_out_ctrl.aud_emb_en       <= iREG_WDATA(3 downto 0);
                                end if;
                                if(iREG_WEN_BE(1)='1') then
                                    proc_out_ctrl.aud_out_ctrl.aud_force_mute   <= iREG_WDATA(8);
                                    proc_out_ctrl.aud_out_ctrl.vid_switch_cut   <= iREG_WDATA(9);
                                    proc_out_ctrl.aud_out_ctrl.aud_fade_disable <= iREG_WDATA(10);
                                end if;
                when x"444" => if(iREG_WEN_BE(0)='1') then
                                    proc_out_ctrl.aud_out_ctrl.aud_emb_nonPCM_bit   <= iREG_WDATA(7 downto 0);
                                end if;   
                                if(iREG_WEN_BE(2)='1') then
                                    proc_out_ctrl.aud_out_ctrl.aud_emb_Vbit         <= iREG_WDATA(23 downto 16);
                                end if; 
--                when x"448" => if(iREG_WEN_BE(0)='1') then
--                                    proc_out_ctrl.aud_out_ctrl.aud_fade_step_up     <= iREG_WDATA(18 downto 0);
--                                end if;
--                when x"44C" => if(iREG_WEN_BE(0)='1') then
--                                    proc_out_ctrl.aud_out_ctrl.aud_fade_step_dn     <= iREG_WDATA(18 downto 0);
--                                end if;
                
                when x"488" =>  if (iREG_WEN_BE(0)='1') then
                                    proc_out_ctrl.meta_emb_ctrl.cust_anc_emb_line   <= iREG_WDATA(5 downto 0);
                                end if;
                                if (iREG_WEN_BE(1)='1') then
                                    proc_out_ctrl.meta_emb_ctrl.cust_anc_emb_en     <= iREG_WDATA(12);
                                    proc_out_ctrl.meta_emb_ctrl.cust_anc_emb_field  <= iREG_WDATA(13);
                                end if; 
                                if (iREG_WEN_BE(2)='1') then
                                    proc_out_ctrl.meta_emb_ctrl.cust_anc_emb_sdid   <= iREG_WDATA(23 downto 16);
                                end if; 
                                if (iREG_WEN_BE(3)='1') then
                                    proc_out_ctrl.meta_emb_ctrl.cust_anc_emb_did    <= iREG_WDATA(31 downto 24);
                                end if;    
                                
                -- black detect
                when x"500" =>  if(iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.black_threshold_low(7 downto 0)      <= iREG_WDATA(7 downto 0);
                                end if;   
                                if(iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.black_threshold_low(9 downto 8)      <= iREG_WDATA(9 downto 8);
                                end if;  
                                if(iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.black_threshold_high(7 downto 0)     <= iREG_WDATA(23 downto 16);
                                end if;   
                                if(iREG_WEN_BE(3)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.black_threshold_high(9 downto 8)     <= iREG_WDATA(25 downto 24);
                                end if;
                when x"504" =>  if(iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.black_noise_tolerance(7 downto 0)    <= iREG_WDATA(7 downto 0);
                                end if;   
                                if(iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.black_noise_tolerance(9 downto 8)    <= iREG_WDATA(9 downto 8);
                                end if;  
                when x"508" =>  if(iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.black_region_x0(7 downto 0)          <= iREG_WDATA(7 downto 0);
                                end if;   
                                if(iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.black_region_x0(10 downto 8)         <= iREG_WDATA(10 downto 8);
                                end if;  
                                if(iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.black_region_y0(7 downto 0)          <= iREG_WDATA(23 downto 16);
                                end if;   
                                if(iREG_WEN_BE(3)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.black_region_y0(10 downto 8)         <= iREG_WDATA(26 downto 24);
                                end if;
                when x"50C" =>  if(iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.black_region_x1(7 downto 0)          <= iREG_WDATA(7 downto 0);
                                end if;   
                                if(iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.black_region_x1(10 downto 8)         <= iREG_WDATA(10 downto 8);
                                end if;  
                                if(iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.black_region_y1(7 downto 0)          <= iREG_WDATA(23 downto 16);
                                end if;   
                                if(iREG_WEN_BE(3)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.black_region_y1(10 downto 8)         <= iREG_WDATA(26 downto 24);
                                end if;
                when x"510" =>  if(iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.black_region_en                      <= iREG_WDATA(0);
                                    proc_in_ctrl.proc_alarm_ctrl.black_region_inv                     <= iREG_WDATA(1);
                                end if; 
                                
                -- freeze detect                
                when x"520" =>  if(iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.freeze_lgate                         <= iREG_WDATA(4 downto 0);
                                end if;   
                                if(iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.freeze_ngate                         <= iREG_WDATA(15 downto 8);
                                end if;
                when x"524" =>  if(iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.freeze_region_x0(7 downto 0)         <= iREG_WDATA(7 downto 0);
                                end if;   
                                if(iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.freeze_region_x0(10 downto 8)        <= iREG_WDATA(10 downto 8);
                                end if;  
                                if(iREG_WEN_BE(2)='1') then 
                                    proc_in_ctrl.proc_alarm_ctrl.freeze_region_y0(7 downto 0)         <= iREG_WDATA(23 downto 16);
                                end if;   
                                if(iREG_WEN_BE(3)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.freeze_region_y0(10 downto 8)        <= iREG_WDATA(26 downto 24);
                                end if;
                when x"528" =>  if(iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.freeze_region_x1(7 downto 0)         <= iREG_WDATA(7 downto 0);
                                end if;   
                                if(iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.freeze_region_x1(10 downto 8)        <= iREG_WDATA(10 downto 8);
                                end if;  
                                if(iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.freeze_region_y1(7 downto 0)         <= iREG_WDATA(23 downto 16);
                                end if;   
                                if(iREG_WEN_BE(3)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.freeze_region_y1(10 downto 8)        <= iREG_WDATA(26 downto 24);
                                end if;
                when x"52C" =>  if(iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.freeze_region_en                     <= iREG_WDATA(0);
                                    proc_in_ctrl.proc_alarm_ctrl.freeze_region_inv                    <= iREG_WDATA(1);
                                end if; 
                                
                -- audio_silence_threshold                
                when x"530" =>  if(iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.silence_threshold(7 downto 0)        <= iREG_WDATA(7 downto 0);
                                end if;   
                                if(iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.silence_threshold(10 downto 8)       <= iREG_WDATA(10 downto 8);
                                end if;
    
                -- video_alarm_enable
                when x"548" =>  if(iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.video_lost_alarm_en                  <= iREG_WDATA(0);
                                    proc_in_ctrl.proc_alarm_ctrl.video_format_err_alarm_en            <= iREG_WDATA(1);
                                    proc_in_ctrl.proc_alarm_ctrl.video_black_alarm_en                 <= iREG_WDATA(2);
                                    proc_in_ctrl.proc_alarm_ctrl.video_freeze_alarm_en                <= iREG_WDATA(3);
                                end if;
                
                -- audio_alarm_enable
                when x"54C" =>  if(iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.audio_lost_alarm_ch_en(7 downto 0)         <= iREG_WDATA(7 downto 0);
                                end if;   
                                if(iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.audio_lost_alarm_ch_en(15 downto 8)        <= iREG_WDATA(15 downto 8);
                                end if;                
                                if(iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.audio_silence_alarm_ch_en(7 downto 0)      <= iREG_WDATA(23 downto 16);
                                end if;   
                                if(iREG_WEN_BE(3)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.audio_silence_alarm_ch_en(15 downto 8)     <= iREG_WDATA(31 downto 24);
                                end if; 
                
                -- trigger time and clear time
                when x"550" =>  if(iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.video_lost_alarm_trigger_time(7 downto 0)          <= iREG_WDATA(7 downto 0);
                                end if;   
                                if(iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.video_lost_alarm_trigger_time(15 downto 8)         <= iREG_WDATA(15 downto 8);
                                end if;  
                                if(iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.video_lost_alarm_trigger_time(19 downto 16)        <= iREG_WDATA(19 downto 16);
                                end if;                 
                when x"554" =>  if(iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.video_lost_alarm_clear_time(7 downto 0)            <= iREG_WDATA(7 downto 0);
                                end if;   
                                if(iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.video_lost_alarm_clear_time(15 downto 8)           <= iREG_WDATA(15 downto 8);
                                end if;  
                                if(iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.video_lost_alarm_clear_time(19 downto 16)          <= iREG_WDATA(19 downto 16);
                                end if;   
                when x"558" =>  if(iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.video_format_err_alarm_trigger_time(7 downto 0)    <= iREG_WDATA(7 downto 0);
                                end if;   
                                if(iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.video_format_err_alarm_trigger_time(15 downto 8)   <= iREG_WDATA(15 downto 8);
                                end if;  
                                if(iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.video_format_err_alarm_trigger_time(19 downto 16)  <= iREG_WDATA(19 downto 16);
                                end if;                 
                when x"55C" =>  if(iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.video_format_err_alarm_clear_time(7 downto 0)          <= iREG_WDATA(7 downto 0);
                                end if;   
                                if(iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.video_format_err_alarm_clear_time(15 downto 8)         <= iREG_WDATA(15 downto 8);
                                end if;  
                                if(iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.video_format_err_alarm_clear_time(19 downto 16)        <= iREG_WDATA(19 downto 16);
                                end if;   
                when x"560" =>  if(iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.video_black_alarm_trigger_time(7 downto 0)         <= iREG_WDATA(7 downto 0);
                                end if;   
                                if(iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.video_black_alarm_trigger_time(15 downto 8)        <= iREG_WDATA(15 downto 8);
                                end if;  
                                if(iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.video_black_alarm_trigger_time(19 downto 16)       <= iREG_WDATA(19 downto 16);
                                end if;                 
                when x"564" =>  if(iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.video_black_alarm_clear_time(7 downto 0)           <= iREG_WDATA(7 downto 0);
                                end if;   
                                if(iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.video_black_alarm_clear_time(15 downto 8)          <= iREG_WDATA(15 downto 8);
                                end if;  
                                if(iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.video_black_alarm_clear_time(19 downto 16)         <= iREG_WDATA(19 downto 16);
                                end if;   
                when x"568" =>  if(iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.video_freeze_alarm_trigger_time(7 downto 0)        <= iREG_WDATA(7 downto 0);
                                end if;   
                                if(iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.video_freeze_alarm_trigger_time(15 downto 8)       <= iREG_WDATA(15 downto 8);
                                end if;  
                                if(iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.video_freeze_alarm_trigger_time(19 downto 16)      <= iREG_WDATA(19 downto 16);
                                end if;                 
                when x"56C" =>  if(iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.video_freeze_alarm_clear_time(7 downto 0)          <= iREG_WDATA(7 downto 0);
                                end if;   
                                if(iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.video_freeze_alarm_clear_time(15 downto 8)         <= iREG_WDATA(15 downto 8);
                                end if;  
                                if(iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.video_freeze_alarm_clear_time(19 downto 16)        <= iREG_WDATA(19 downto 16);
                                end if;
                when x"570" =>  if(iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.audio_silence_alarm_trigger_time(7 downto 0)       <= iREG_WDATA(7 downto 0);
                                end if;   
                                if(iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.audio_silence_alarm_trigger_time(15 downto 8)      <= iREG_WDATA(15 downto 8);
                                end if;  
                                if(iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.audio_silence_alarm_trigger_time(19 downto 16)     <= iREG_WDATA(19 downto 16);
                                end if;                 
                when x"574" =>  if(iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.audio_silence_alarm_clear_time(7 downto 0)         <= iREG_WDATA(7 downto 0);
                                end if;   
                                if(iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.audio_silence_alarm_clear_time(15 downto 8)        <= iREG_WDATA(15 downto 8);
                                end if;  
                                if(iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.audio_silence_alarm_clear_time(19 downto 16)       <= iREG_WDATA(19 downto 16);
                                end if;   
                when x"578" =>  if(iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.audio_lost_alarm_trigger_time(7 downto 0)          <= iREG_WDATA(7 downto 0);
                                end if;   
                                if(iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.audio_lost_alarm_trigger_time(15 downto 8)         <= iREG_WDATA(15 downto 8);
                                end if;  
                                if(iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.audio_lost_alarm_trigger_time(19 downto 16)        <= iREG_WDATA(19 downto 16);
                                end if;                 
                when x"57C" =>  if(iREG_WEN_BE(0)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.audio_lost_alarm_clear_time(7 downto 0)            <= iREG_WDATA(7 downto 0);
                                end if;   
                                if(iREG_WEN_BE(1)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.audio_lost_alarm_clear_time(15 downto 8)           <= iREG_WDATA(15 downto 8);
                                end if;  
                                if(iREG_WEN_BE(2)='1') then
                                    proc_in_ctrl.proc_alarm_ctrl.audio_lost_alarm_clear_time(19 downto 16)          <= iREG_WDATA(19 downto 16);
                                end if;                                
                                
                                          
                -- Undefined
                when others => null;
                end case;
            end if;
        end if;
    end process;
    
    ------------------------------------------------
    -- chroma_key_ctrl
    ------------------------------------------------
    proc_in_ctrl.chroma_key_ctrl.hue_sft_ram_raddr  <= ram_raddr(10 downto 0);
    proc_in_ctrl.chroma_key_ctrl.sat_cmpr_ram_raddr <= ram_raddr(10 downto 0);
    proc_in_ctrl.chroma_key_ctrl.alpha_map_raddr(0) <= ram_raddr(9 downto 0);
    proc_in_ctrl.chroma_key_ctrl.alpha_map_raddr(1) <= ram_raddr(9 downto 0);
    proc_in_ctrl.chroma_key_ctrl.alpha_map_raddr(2) <= ram_raddr(9 downto 0);
    
    ram_rdata   <= ("00000" & iPROC_IN_STATUS.chroma_key_status.hue_sft_ram_rdata)   when ram_src_sel="000" else
                   ("00000" & iPROC_IN_STATUS.chroma_key_status.sat_cmpr_ram_rdata)  when ram_src_sel="001" else
                   ("000000" & iPROC_IN_STATUS.chroma_key_status.alpha_map_rdata(0)) when ram_src_sel="100" else
                   ("000000" & iPROC_IN_STATUS.chroma_key_status.alpha_map_rdata(1)) when ram_src_sel="101" else
                   ("000000" & iPROC_IN_STATUS.chroma_key_status.alpha_map_rdata(2)) when ram_src_sel="110" else
                   (others=>'0');
    
    
    oPROC_IN_CTRL       <= proc_in_ctrl;
    oPROC_OUT_CTRL      <= proc_out_ctrl;
    oPROC_BUFF_CTRL     <= proc_buffer_ctrl;
               
--    ------------------------------------------------
--    -- read access (Parallel, 32 bits)
--    ------------------------------------------------
    bram_wen    <= iREG_WEN and (iREG_WEN_BE(0) or iREG_WEN_BE(1) or iREG_WEN_BE(2) or iREG_WEN_BE(3));
    bram_wdata  <= iREG_WDATA;
    bram_waddr  <= addr_mapping(iREG_WADDR);
    bram_raddr  <= addr_mapping(iREG_RADDR);
                      
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            if (bram_wen='1') then
                bram_readback(conv_integer(bram_waddr)) <= bram_wdata;
            end if;
        end if;
    end process;
    
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            bram_rdata   <= bram_readback(conv_integer(bram_raddr));
        end if;
    end process;
    
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            case iREG_RADDR is
            when x"060" =>  reg_rdata               <= (others=>'0');
                            reg_rdata(3 downto 0)   <= iPROC_BUFF_STATUS.host_page_num;
                            reg_rdata(7 downto 4)   <= iPROC_BUFF_STATUS.vid_page_num;
                            reg_rdata(11 downto 8)  <= proc_buffer_ctrl.cpu_rsps_page_num;
                            reg_rdata(12)           <= iPROC_BUFF_STATUS.vid_page_frozen;
            when x"064" =>  reg_rdata               <= iPROC_BUFF_STATUS.err_flags;
                                                     
            -- Proc Input
            when x"120" =>  reg_rdata               <= (others=>'0');
                            reg_rdata(8 downto 0)   <= iPROC_IN_STATUS.sig_std;
                            reg_rdata(9)            <= iPROC_IN_STATUS.informal_vanc;
                            reg_rdata(10)           <= iPROC_IN_STATUS.sig_std_match;
                            reg_rdata(11)           <= iPROC_IN_STATUS.sig_pres;
                            reg_rdata(15 downto 12) <= iPROC_IN_STATUS.frmt_err_value;
                            reg_rdata(31 downto 16) <= iPROC_IN_STATUS.frmt_err_cnt;
            when x"124" =>  reg_rdata               <= (others=>'0');
                            reg_rdata(7 downto 0)   <= iPROC_IN_STATUS.ql2si_phase_status;
                            reg_rdata(11 downto 8)  <= iPROC_IN_STATUS.ql2si_link_pres;
                            reg_rdata(15 downto 12) <= iPROC_IN_STATUS.ql2si_link_map_ok;
                            reg_rdata(19 downto 16) <= iPROC_IN_STATUS.color_info;
            when x"190" =>  reg_rdata               <= iPROC_IN_STATUS.aud_status;
            when x"1C0" =>  reg_rdata               <= (others=>'0');
                            reg_rdata(0)            <= iPROC_IN_STATUS.cust_anc_pres;
            
            -- chroma_key_ctrl
            when x"23C" =>  reg_rdata               <= (others=>'0');
                            reg_rdata(15 downto 0)  <= iPROC_IN_STATUS.chroma_key_status.ram_rdata;
            
            -- black detect
            when x"510" =>  reg_rdata               <= (others=>'0');
                            reg_rdata(0)            <= proc_in_ctrl.proc_alarm_ctrl.black_region_en;
                            reg_rdata(1)            <= proc_in_ctrl.proc_alarm_ctrl.black_region_inv;
                            reg_rdata(4)            <= iPROC_IN_STATUS.proc_alarm_status.black_frame;
                            reg_rdata(5)            <= iPROC_IN_STATUS.proc_alarm_status.video_black;

            -- freeze detect
            when x"52C" =>  reg_rdata               <= (others=>'0');
                            reg_rdata(0)            <= proc_in_ctrl.proc_alarm_ctrl.freeze_region_en;
                            reg_rdata(1)            <= proc_in_ctrl.proc_alarm_ctrl.freeze_region_inv;
                            reg_rdata(4)            <= iPROC_IN_STATUS.proc_alarm_status.vid_frozen;

            when x"534" =>  reg_rdata               <= (others=>'0');
                            reg_rdata(3 downto 0)   <= iPROC_IN_STATUS.proc_alarm_status.aud_grp_pres;
            when x"538" =>  reg_rdata               <= (others=>'0');
                            reg_rdata(15 downto 0)  <= iPROC_IN_STATUS.proc_alarm_status.aud_ch_pres;
            when x"53C" =>  reg_rdata               <= (others=>'0');
                            reg_rdata(15 downto 0)  <= iPROC_IN_STATUS.proc_alarm_status.aud_ch_silence;

            -- video_alarm_status
            when x"540" =>  reg_rdata               <= (others=>'0');
                            reg_rdata(0)            <= iPROC_IN_STATUS.proc_alarm_status.video_lost_alarm;
                            reg_rdata(1)            <= iPROC_IN_STATUS.proc_alarm_status.video_format_err_alarm;
                            reg_rdata(2)            <= iPROC_IN_STATUS.proc_alarm_status.video_black_alarm;            
                            reg_rdata(3)            <= iPROC_IN_STATUS.proc_alarm_status.video_freeze_alarm; 

            -- audio_alarm_status
            when x"544" =>  reg_rdata               <= (others=>'0');
                            reg_rdata(15 downto 0)  <= iPROC_IN_STATUS.proc_alarm_status.audio_lost_ch_alarm;
                            reg_rdata(31 downto 16) <= iPROC_IN_STATUS.proc_alarm_status.audio_silence_ch_alarm;
 
            -- control registers
            when others =>  reg_rdata               <= bram_rdata;   
            end case;
        end if;
    end process;
    oREG_RDATA  <= reg_rdata;

    ------------------------------------------------
    -- Special Processing
    ------------------------------------------------
    -- assert force_black flag after power up, to avoid noisy pixels on outputs when the driver doesn't control the buffer
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            if (power_up_rst='1') then
                power_up_cnt    <= power_up_cnt + '1';
            end if;
        end if;
    end process;
    power_up_rst    <= '1' when power_up_cnt/="1001" else '0';
    
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            if (power_up_rst='1' or vid_force_black='1') then
                proc_buffer_ctrl.vid_force_black    <= '1';
            elsif (proc_buffer_ctrl.host_interrupt_en='1' and proc_buffer_ctrl.buff_mode(0)='1') then  -- buffer is bi-dir or output, and interrupt is enabled
                proc_buffer_ctrl.vid_force_black    <= '0';
            end if;
        end if;
    end process;
         
end RTL;
