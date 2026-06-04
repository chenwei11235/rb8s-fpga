
--*******************************************************************************************************************
--  Description:
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     20xx/xx/xx  ZK          First draft
--  1.2     2017/12/04  ZK          Add TestCounter Mode
--  1.3     2017/12/25  ZK          Comment tsg_line_data_pkg
--  1.4     2018/01/03  ZK          Use common black and color bars values
--  1.5     2018/01/10  ZK          Blank the data during VANC
--  1.6     2018/01/10  ZK          Add iTCNT_FRZ
--  1.7     2018/01/23  ZK          Modify the video interface to 20b/13M5 for SD standard
--  1.8     2018/01/24  ZK          Support 4K format
--  1.9     2018/12/11  ligx        Add iFORCE_BLK port
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.smpte_4k_pkg.all;
--use work.tsg_line_data_pkg.all;

entity tsg_simple is
port (
    iVID_STD    : in    std_logic_vector(8 downto 0);
    iBARS_EN    : in    std_logic;                      -- '1': color bars
    iFADE_EN    : in    std_logic;                      -- '1': enable fade feature
    iTCNT_EN    : in    std_logic;                      -- '1': enable test counter
    iTCNT_FRZ   : in    std_logic;                      -- '1': freeze the frame counter
    iFORCE_BLK  : in    std_logic;                      -- latched at rising edge of v_bit; force output black 
    
    iCLK148M    : in    std_logic;                      -- 148M clock
    iCLK_EN_SEL : in    std_logic;                      -- '0': use iCLK_EN_IN; '1': use internal freerun enable
    iCLK_EN_IN  : in    std_logic;                      -- 13.5MHz for SD
    
    iPHASE_RST  : in    std_logic;                      -- one clock high (enable) to reset phase
    iLINE_OFFSET: in    std_logic_vector(11 downto 0);
    iPXL_OFFSET : in    std_logic_vector(12 downto 0);
    
    oCLK_EN_OUT : out   std_logic;
    oVID_TSG    : out   std_logic_vector(79 downto 0)
);
end tsg_simple;

architecture RTL of tsg_simple is
    
   --  -----------------------------------------
    --  -- standard category
    --  -----------------------------------------
    signal std_525i     : std_logic;
    signal std_625i     : std_logic;
    signal std_720p     : std_logic;
    signal std_1080i    : std_logic;
    signal std_1080p    : std_logic;
    signal std_3840p    : std_logic;
    signal std_4096p    : std_logic;
    signal std_i        : std_logic;
    signal std_sd       : std_logic;
    signal std_hd       : std_logic;
    signal std_3g       : std_logic;
    signal std_6g       : std_logic;
    signal std_12g      : std_logic;
    signal std_4k       : std_logic;
    
    --  -----------------------------------------
    --  -- clk_en generation
    --  -----------------------------------------
    signal clk_cnt_sd   : std_logic_vector(3 downto 0);
    signal clk_en_fr    : std_logic;
    signal clk_en       : std_logic;
    
    signal force_blk_lat: std_logic;
    signal force_blk    : std_logic;
    
    --  -----------------------------------------
    --  -- pixel cnt/line cnt
    --  -----------------------------------------
    signal pixel_cnt_top: std_logic_vector(12 downto 0);
    signal line_cnt_top : std_logic_vector(11 downto 0);
    signal pixel_cnt    : std_logic_vector(12 downto 0);
    signal line_cnt     : std_logic_vector(11 downto 0);
        
    --  -----------------------------------------
    --  -- F/V bit generation
    --  -----------------------------------------
    signal line_f_dn    : std_logic_vector(11 downto 0);
    signal line_f_up    : std_logic_vector(11 downto 0);
    signal line_v_dn_fld1:std_logic_vector(11 downto 0);
    signal line_v_up_fld1:std_logic_vector(11 downto 0);
    signal line_v_dn_fld2:std_logic_vector(11 downto 0);
    signal line_v_up_fld2:std_logic_vector(11 downto 0);
    signal f_bit        : std_logic;
    signal v_bit        : std_logic;
    signal h_bit        : std_logic;
    signal p3_bit       : std_logic;
    signal p2_bit       : std_logic;
    signal p1_bit       : std_logic;
    signal p0_bit       : std_logic;
    signal trs          : std_logic_vector(9 downto 0);
    
    signal v_bit_d1     : std_logic;
    signal v_bit_up     : std_logic;
    
    --  -----------------------------------------
    --  -- SAV/EAV position
    --  -----------------------------------------
    signal eav_pos_start: std_logic_vector(12 downto 0);
    signal eav_pos_end  : std_logic_vector(12 downto 0);
    signal sav_pos_start_i: std_logic_vector(12 downto 0);
    signal sav_pos_start: std_logic_vector(12 downto 0);
    signal sav_pos_end  : std_logic_vector(12 downto 0);
    signal eav          : std_logic;
    signal sav          : std_logic;
    signal sav_pre      : std_logic;
    signal hanc         : std_logic;

    --  -----------------------------------------
    --  -- DATA Muxing
    --  ----------------------------------------- 
    constant cTRS_3FF   : std_logic_vector(9 downto 0):= "1111111111";
    constant cTRS_000   : std_logic_vector(9 downto 0):= "0000000000";
    constant cBLANK_Y   : std_logic_vector(9 downto 0):= "00" & x"40";
    constant cBLANK_C   : std_logic_vector(9 downto 0):= "10" & x"00";
    constant cDATA_Y0   : std_logic_vector(9 downto 0):= "00" & x"40";
    constant cDATA_C0   : std_logic_vector(9 downto 0):= "10" & x"00";
    signal trs_cnt      : std_logic_vector(1 downto 0);    
    signal tsg_out      : std_logic_vector(79 downto 0);
    signal tsg_out_0    : std_logic_vector(9 downto 0);
    signal tsg_out_1    : std_logic_vector(9 downto 0);
    signal tsg_out_2    : std_logic_vector(9 downto 0);
    signal tsg_out_3    : std_logic_vector(9 downto 0);
    signal tsg_out_4    : std_logic_vector(9 downto 0);
    signal tsg_out_5    : std_logic_vector(9 downto 0);
    signal tsg_out_6    : std_logic_vector(9 downto 0);
    signal tsg_out_7    : std_logic_vector(9 downto 0);

    --  -----------------------------------------
    --  -- Fade Data
    --  -----------------------------------------
    constant cFADE_STEP     : std_logic_vector(9 downto 0):=conv_std_logic_vector(8,10);
    signal tsg_data_y       : std_logic_vector(9 downto 0);
    signal tsg_data_cb      : std_logic_vector(9 downto 0);
    signal tsg_data_cr      : std_logic_vector(9 downto 0);
    signal tsg_data_y0      : std_logic_vector(9 downto 0);
    signal tsg_data_y1      : std_logic_vector(9 downto 0);
    signal tsg_data_cb0     : std_logic_vector(9 downto 0);
    signal tsg_data_cr0     : std_logic_vector(9 downto 0);
    signal tsg_data_y2      : std_logic_vector(9 downto 0);
    signal tsg_data_y3      : std_logic_vector(9 downto 0);
    signal tsg_data_cb2     : std_logic_vector(9 downto 0);
    signal tsg_data_cr2     : std_logic_vector(9 downto 0);
    
    signal first_line       : std_logic;
    signal first_line_d1    : std_logic;
    signal first_line_d2    : std_logic;
    signal frame_start      : std_logic;

    signal fade_stage       : std_logic_vector(2 downto 0);
    signal y_value_clr      : std_logic;
    signal cb_value_clr     : std_logic;
    signal cr_value_clr     : std_logic;

    signal y_value_fade     : std_logic_vector(9 downto 0);
    signal cb_value_fade    : std_logic_vector(9 downto 0);
    signal cr_value_fade    : std_logic_vector(9 downto 0);

    --  -----------------------------------------
    -- Color Bars Value
    --  -----------------------------------------
    signal hor_act_length   : std_logic_vector(12 downto 0);
    signal color_boundary   : std_logic_vector(7 downto 0);
    signal color_smpl_rst   : std_logic;
    signal color_smpl_cnt   : std_logic_vector(7 downto 0);
    signal color_index      : integer range 0 to 7:=0;
    signal pixel_inc        : std_logic;
    signal color_bar_y      : std_logic_vector(9 downto 0);
    signal color_bar_cb     : std_logic_vector(9 downto 0);
    signal color_bar_cr     : std_logic_vector(9 downto 0);
    
    type tCOLOR_BARS_ROM is array (0 to 23) of std_logic_vector(11 downto 0);
                                                        -- Y      Cb     Cr
    constant cCOLOR_BARS75_601  : tCOLOR_BARS_ROM   := (x"EB0", x"800",x"800",  -- white
                                                        x"A10", x"2C0",x"8D0",  -- yellow
                                                        x"830", x"9C0",x"2C0",  -- cyan
                                                        x"700", x"480",x"390",  -- green
                                                        x"530", x"B70",x"C60",  -- megan
                                                        x"410", x"630",x"D40",  -- red
                                                        x"220", x"D40",x"720",  -- blue
                                                        x"6D8", x"800",x"800"   -- gray
                                                        );
    constant cCOLOR_BARS75_709  : tCOLOR_BARS_ROM   := (x"EB0", x"800",x"800",  -- white
                                                        x"A86", x"2C0",x"87B",  -- yellow
                                                        x"915", x"934",x"2C0",  -- cyan
                                                        x"858", x"3F4",x"33B",  -- green
                                                        x"3EC", x"C0C",x"CC5",  -- megan
                                                        x"32F", x"6CC",x"D40",  -- red
                                                        x"1BE", x"D40",x"785",  -- blue
                                                        x"6D8", x"800",x"800"   -- gray
                                                        );
    constant cCOLOR_BARS75_2020 : tCOLOR_BARS_ROM   := (x"EB0", x"800",x"800",  -- white
                                                        x"AA8", x"2C0",x"86C",  -- yellow
                                                        x"890", x"978",x"2C0",  -- cyan
                                                        x"7F4", x"438",x"32C",  -- green
                                                        x"450", x"BC8",x"CD4",  -- megan
                                                        x"3B4", x"688",x"D40",  -- red
                                                        x"19C", x"D40",x"794",  -- blue
                                                        x"6D8", x"800",x"800"   -- gray
                                                        );
                                                                                                                                                                    
    --  -----------------------------------------
    -- Line Buffer
    --  -----------------------------------------
    signal line_smpl_cnt    : integer range 0 to 2047;
    
    --  -----------------------------------------
    -- Test Counter
    --  ----------------------------------------- 
    signal frame_cnt        : std_logic_vector(2 downto 0);
    signal frame_cnt_latched: std_logic_vector(2 downto 0);
    signal line_cnt_latched : std_logic_vector(11 downto 0);
    signal pixel_cnt_mod128 : std_logic_vector(6 downto 0);
    signal tst_cnt_y        : std_logic_vector(9 downto 0);
    signal tst_cnt_cb       : std_logic_vector(9 downto 0);
    signal tst_cnt_cr       : std_logic_vector(9 downto 0);
             
    --  -----------------------------------------
    --  -- Debug
    --  ----------------------------------------- 
    attribute keep : string;
    attribute keep of clk_en    : signal is "true";
    attribute keep of pixel_cnt : signal is "true";
    attribute keep of line_cnt  : signal is "true";
    attribute keep of tsg_out   : signal is "true";
    
    attribute equivalent_register_removal   : string;
    attribute equivalent_register_removal of tsg_out    : signal is "false";
    
    attribute keep of sav           : signal is "true";
    attribute keep of trs_cnt       : signal is "true";
    attribute keep of color_smpl_cnt: signal is "true";
    attribute keep of color_index   : signal is "true";
    attribute keep of color_bar_y   : signal is "true";
    attribute keep of color_bar_cb  : signal is "true";
    attribute keep of color_bar_cr  : signal is "true";
    attribute keep of tsg_data_y    : signal is "true";
    attribute keep of tsg_data_cb   : signal is "true";
    attribute keep of tsg_data_cr   : signal is "true";
    
    attribute mark_debug        : string;    
--    attribute mark_debug of tsg_out_1       : signal is "true";
--    attribute mark_debug of tsg_out_2       : signal is "true";
--    attribute mark_debug of tsg_out_3       : signal is "true";
--    attribute mark_debug of tsg_out_4       : signal is "true";
--    attribute mark_debug of tsg_out_5       : signal is "true";
--    attribute mark_debug of tsg_out_6       : signal is "true";
--    attribute mark_debug of tsg_out_7       : signal is "true";
--    attribute mark_debug of pixel_cnt       : signal is "true";
--    attribute mark_debug of line_cnt        : signal is "true";
--    attribute mark_debug of f_bit           : signal is "true";
--    attribute mark_debug of v_bit           : signal is "true";
--    attribute mark_debug of sav             : signal is "true";
--    attribute mark_debug of eav             : signal is "true";
--    attribute mark_debug of trs_cnt         : signal is "true";
--    attribute mark_debug of color_smpl_rst  : signal is "true";
                
begin

    --  -----------------------------------------
    --  -- standard category
    --  -----------------------------------------
    std_525i    <= get_vid_std_resolution(iVID_STD)(0);
    std_625i    <= get_vid_std_resolution(iVID_STD)(1);
    std_720p    <= get_vid_std_resolution(iVID_STD)(2);
    std_1080i   <= get_vid_std_resolution(iVID_STD)(3);
    std_1080p   <= get_vid_std_resolution(iVID_STD)(4);
    std_3840p   <= get_vid_std_resolution(iVID_STD)(5);
    std_4096p   <= get_vid_std_resolution(iVID_STD)(6);
   
    std_i       <= get_vid_std_i(iVID_STD);
    
    std_sd      <= vidStd_is_rate_SD(iVID_STD);
    std_hd      <= vidStd_is_rate_HD(iVID_STD);
    std_3g      <= vidStd_is_rate_3Gb(iVID_STD);
    std_6g      <= vidStd_is_rate_6Gb(iVID_STD);
    std_12g     <= vidStd_is_rate_12Gb(iVID_STD);
    std_4k      <= std_6g or std_12g;   
    
    --  -----------------------------------------
    --  -- clk_en generation
    --  -----------------------------------------
    process(iCLK148M)
    begin
        if (iCLK148M'event and iCLK148M='1') then
            if (clk_cnt_sd="0000") then
                clk_cnt_sd  <= "1010";
            else
                clk_cnt_sd  <= clk_cnt_sd - '1';
            end if;
            
            if (std_sd='1') then
                if (clk_cnt_sd="0000") then
                    clk_en_fr   <= '1';
                else
                    clk_en_fr   <= '0';
                end if;
            elsif (std_hd='1' or std_6g='1') then
                clk_en_fr   <= not clk_en_fr;
            else
                clk_en_fr   <= '1';
            end if;
        end if;
    end process;
    clk_en  <= (clk_en_fr and iCLK_EN_SEL) or (iCLK_EN_IN and (not iCLK_EN_SEL));
    
    --  -----------------------------------------
    --  -- pixel cnt/line cnt
    --  -----------------------------------------
    pixel_cnt_top   <= (("00" & get_line_smpl_num(iVID_STD)(12 downto 2)) - '1') when std_4k='1' else   -- four samples per clock
                       (('0' & get_line_smpl_num(iVID_STD)(12 downto 1)) - '1') when std_sd='1' else    -- two samples per clock
                       (get_line_smpl_num(iVID_STD)-'1');                                               -- one sample per clock
                       
    line_cnt_top    <= get_frame_line_num(iVID_STD);
                       
    process(iCLK148M)
    begin
        if (iCLK148M'event and iCLK148M='1') then
            if (clk_en='1') then
                if (iPHASE_RST='1') then
                    pixel_cnt   <= iPXL_OFFSET;
                else
                    if (pixel_cnt=pixel_cnt_top) then
                        pixel_cnt   <= (others=>'0');
                    else
                        pixel_cnt   <= pixel_cnt + '1';
                    end if;
                end if;

                if (iPHASE_RST='1') then
                    line_cnt    <= iLINE_OFFSET;
                else
                    if (pixel_cnt=pixel_cnt_top - "10") then    -- line_cnt is calculated in advanced, to generate proper f/v bit before latching at eav/sav
                        if (line_cnt=line_cnt_top) then
                            line_cnt    <= conv_std_logic_vector(1,12);
                        else
                            line_cnt    <= line_cnt + '1';
                        end if;
                    end if;
                end if;
            end if;
        end if;
    end process;

    --  -----------------------------------------
    --  -- F/V bit generation
    --  -----------------------------------------
    line_f_dn       <= get_frame_f_dn_line(iVID_STD);
    line_f_up       <= get_frame_f_up_line(iVID_STD);         
    line_v_dn_fld1  <= get_field1_v_dn_line(iVID_STD);                    
    line_v_up_fld1  <= get_field1_v_up_line(iVID_STD);                    
    line_v_dn_fld2  <= get_field2_v_dn_line(iVID_STD);                     
    line_v_up_fld2  <= get_field2_v_up_line(iVID_STD);
                           
    process(iCLK148M)
    begin
        if (iCLK148M'event and iCLK148M='1') then
            if (clk_en='1') then
                if (line_cnt=line_f_dn) then
                    f_bit   <= '0';
                elsif (line_cnt=line_f_up) then
                    f_bit   <= '1';
                end if;
                
                if (line_cnt=line_v_dn_fld1 or line_cnt=line_v_dn_fld2) then
                    v_bit   <= '0';
                elsif (line_cnt=line_v_up_fld1 or line_cnt=line_v_up_fld2) then
                    v_bit   <= '1';
                end if;
            end if;
        end if;
    end process;

    --  -----------------------------------------
    --  -- SAV/EAV position
    --  -----------------------------------------
    eav_pos_start   <= pixel_cnt_top - conv_std_logic_vector(1,13);
    eav_pos_end     <= pixel_cnt_top                  when std_4k='1' else    -- UHD: 4 pixels (parallel) for TRS
                       conv_std_logic_vector(0,13) when std_sd='1' else    -- SD: two pixels for TRS
                       conv_std_logic_vector(2,13);                        -- HD: four pixels for TRS
    
    sav_pos_start_i <= get_line_smpl_num(iVID_STD) - get_act_smpl_num(iVID_STD) - conv_std_logic_vector(4,13);
    sav_pos_start   <= (("00" & sav_pos_start_i(12 downto 2)) - "10") when std_4k='1' else
                       (('0' & sav_pos_start_i(12 downto 1)) - "10")  when std_sd='1' else
                       (sav_pos_start_i - "10");
    sav_pos_end     <= sav_pos_start + conv_std_logic_vector(1,13) when std_4k='1' else     -- UHD: 4 pixels (parallel) for TRS
                       sav_pos_start + conv_std_logic_vector(2,13) when std_sd='1' else     -- SD: two pixels for TRS
                       sav_pos_start + conv_std_logic_vector(4,13);                         -- HD: four pixels for TRS
                       
    process(iCLK148M)
    begin
        if (iCLK148M'event and iCLK148M='1') then
            if (clk_en='1') then
                if (pixel_cnt=eav_pos_start) then
                    eav     <= '1';
                elsif (pixel_cnt=eav_pos_end) then
                    eav     <= '0';
                end if;
                
                if (pixel_cnt=sav_pos_start) then
                    sav     <= '1';
                elsif (pixel_cnt=sav_pos_end) then
                    sav     <= '0';
                end if;
                
                -- for 4k
                if (pixel_cnt=(sav_pos_start-"01")) then
                    sav_pre <= '1';
                elsif (pixel_cnt=sav_pos_start) then
                    sav_pre <= '0';
                end if;
                
                if (eav='1') then
                    hanc    <= '1';
                elsif (sav='1') then
                    hanc    <= '0';
                end if;
            end if;
        end if;
    end process;
    h_bit   <= eav;

    p3_bit  <= v_bit xor h_bit;
    p2_bit  <= f_bit xor h_bit;
    p1_bit  <= f_bit xor v_bit;
    p0_bit  <= f_bit xor v_bit xor h_bit;
    
    trs     <= '1' & f_bit & v_bit & h_bit & p3_bit & p2_bit & p1_bit & p0_bit & '0' & '0';
    
    --  -----------------------------------------
    --  -- DATA Muxing
    --  ----------------------------------------- 
    process(iCLK148M)
    begin
        if (iCLK148M'event and iCLK148M='1') then
            if (clk_en='1') then
                if (eav='1' or sav='1') then
                    trs_cnt <= trs_cnt + "01";
                    if (std_4k='1') then
                        tsg_out     <= cTRS_3FF & cTRS_3FF & cTRS_000 & cTRS_000 & cTRS_000 & cTRS_000 & trs & trs;
                    elsif (std_sd='1') then
                        if (trs_cnt="00") then
                            tsg_out <= cTRS_000 & cTRS_3FF & cTRS_000 & cTRS_3FF & cTRS_000 & cTRS_3FF & cTRS_000 & cTRS_3FF;
                        else
                            tsg_out <= trs & cTRS_000 & trs & cTRS_000 & trs & cTRS_000 & trs & cTRS_000;
                        end if;
                    else
                        if (trs_cnt="00") then
                            tsg_out <= conv_std_logic_vector(0,80-20) & cTRS_3FF & cTRS_3FF;
                        elsif (trs_cnt="01") then
                            tsg_out <= conv_std_logic_vector(0,80-20) & cTRS_000 & cTRS_000;
                        elsif (trs_cnt="10") then
                            tsg_out <= conv_std_logic_vector(0,80-20) & cTRS_000 & cTRS_000;
                        elsif (trs_cnt="11") then
                            tsg_out <= conv_std_logic_vector(0,80-20) & trs & trs;
                        end if;
                    end if; 
                elsif ((hanc='1' or v_bit='1') and iTCNT_EN='0') then  -- still insert the counter during HANC and VANC
                    trs_cnt <= "00";
                    tsg_out <= cBLANK_Y & cBLANK_C & cBLANK_Y & cBLANK_C & cBLANK_Y & cBLANK_C & cBLANK_Y & cBLANK_C;
                else
                    trs_cnt <= "00";
                    if (std_4k='1') then
                        tsg_out <= tsg_data_y0 & tsg_data_cb0 & tsg_data_y1 & tsg_data_cr0 & tsg_data_y2 & tsg_data_cb2 & tsg_data_y3 & tsg_data_cr2; 
                    else
                        if (pixel_cnt(0)='1') then
                            tsg_out <= conv_std_logic_vector(0,80-20) & tsg_data_y & tsg_data_cb;
                        else
                            tsg_out <= conv_std_logic_vector(0,80-20) & tsg_data_y & tsg_data_cr;
                        end if;
                    end if;
                end if;
            end if;
        end if;
    end process; 
    oCLK_EN_OUT <= clk_en;
    oVID_TSG    <= tsg_out;
    tsg_out_0   <= tsg_out(9 downto 0);
    tsg_out_1   <= tsg_out(19 downto 10);
    tsg_out_2   <= tsg_out(29 downto 20);
    tsg_out_3   <= tsg_out(39 downto 30);
    tsg_out_4   <= tsg_out(49 downto 40);
    tsg_out_5   <= tsg_out(59 downto 50);
    tsg_out_6   <= tsg_out(69 downto 60);
    tsg_out_7   <= tsg_out(79 downto 70);
    
    --  -----------------------------------------
    --  -- latch force black flag at rising edge of v_bit
    --  -----------------------------------------    
    
    process(iCLK148M)
    begin
        if (iCLK148M'event and iCLK148M='1') then
            if (clk_en='1') then
                v_bit_d1    <= v_bit;
                v_bit_up    <= v_bit and (not v_bit_d1);    
                if(iFORCE_BLK='1') then
                    force_blk_lat   <= '1';                
                elsif(v_bit_up = '1') then
                    force_blk_lat   <= '0';
                    force_blk       <= force_blk_lat;
                end if;
            end if;
        end if;
    end process;
    
    --  -----------------------------------------
    --  -- Pattern Selection
    --  -----------------------------------------
    process(iCLK148M)
    begin
        if (iCLK148M'event and iCLK148M='1') then
            if (clk_en='1') then
                if (force_blk='1') then
                    tsg_data_y  <= cDATA_Y0;
                    tsg_data_cb <= cDATA_C0;
                    tsg_data_cr <= cDATA_C0;
                elsif (iBARS_EN='1') then 
                    tsg_data_y  <= color_bar_y;
                    tsg_data_cb <= color_bar_cb;
                    tsg_data_cr <= color_bar_cr;
                elsif (iFADE_EN='1') then
                    tsg_data_y  <= y_value_fade;
                    tsg_data_cb <= cb_value_fade;
                    tsg_data_cr <= cr_value_fade;
                elsif (iTCNT_EN='1') then
                    tsg_data_y  <= tst_cnt_y;
                    tsg_data_cb <= tst_cnt_cb;
                    tsg_data_cr <= tst_cnt_cr;  
                else
                    tsg_data_y  <= cDATA_Y0;
                    tsg_data_cb <= cDATA_C0;
                    tsg_data_cr <= cDATA_C0;
                end if;
            end if;
        end if;
    end process;
    tsg_data_y0 <= tsg_data_y when iTCNT_EN='0' else ((not tsg_data_y(6)) & tsg_data_y(6 downto 2) & "00" & "00");
    tsg_data_y1 <= tsg_data_y when iTCNT_EN='0' else ((not tsg_data_y(6)) & tsg_data_y(6 downto 2) & "01" & "00");
    tsg_data_cb0<= tsg_data_cb;
    tsg_data_cr0<= tsg_data_cr;
    tsg_data_y2 <= tsg_data_y when iTCNT_EN='0' else ((not tsg_data_y(6)) & tsg_data_y(6 downto 2) & "10" & "00");
    tsg_data_y3 <= tsg_data_y when iTCNT_EN='0' else ((not tsg_data_y(6)) & tsg_data_y(6 downto 2) & "11" & "00");
    tsg_data_cb2<= tsg_data_cb;
    tsg_data_cr2<= tsg_data_cr;
    
    --  -----------------------------------------
    --  -- Fade Data
    --  -----------------------------------------
    first_line  <= '1' when line_cnt=conv_std_logic_vector(1,12) else '0';
    process(iCLK148M)
    begin
        if (iCLK148M'event and iCLK148M='1') then
            first_line_d1   <= first_line;
            first_line_d2   <= first_line_d1;
            frame_start     <= first_line_d1 and (not first_line_d2);
        end if;
    end process;
    
    process(iCLK148M)
    begin
        if (iCLK148M'event and iCLK148M='1') then
            if (frame_start='1') then
                if (iFADE_EN='0') then
                    fade_stage  <= "000";
                else
                    case fade_stage is
                    when "000"  =>  fade_stage  <= "010";
                                    y_value_clr <= '1';
                                    cb_value_clr<= '0';
                                    cr_value_clr<= '0';
                    when "010"  =>  -- increase Y
                                    y_value_clr <= '0';
                                    if (y_value_fade>="1110101100") then
                                        fade_stage  <= "011";
                                    end if;
                    when "011"  =>  -- decrease Y
                                    if (y_value_fade(9 downto 6)="0000") then   -- <= 0x040
                                        fade_stage  <= "100";
                                        cb_value_clr<= '1';
                                    end if;
                    when "100"  =>  -- increase Cb
                                    cb_value_clr<= '0';
                                    if (cb_value_fade(9 downto 6)="1111") then  -- >=0x3C0
                                        fade_stage  <= "101";
                                    end if;
                    when "101"  =>  -- decrease Cb
                                    if (cb_value_fade(9 downto 6)="0000") then   -- <= 0x040
                                        fade_stage  <= "110";
                                        cr_value_clr<= '1';
                                    end if;
                    when "110"  =>  -- increase Cr
                                    cr_value_clr<= '0';
                                    if (cr_value_fade(9 downto 6)="1111") then  -- >=0x3C0
                                        fade_stage  <= "111";
                                    end if;
                    when "111"  =>  -- decrease Cr
                                    if (cr_value_fade(9 downto 6)="0000") then   -- <= 0x040
                                        fade_stage  <= "010";
                                        y_value_clr <= '1';
                                    end if;
                    when others =>  fade_stage  <= "000";
                    end case;
                end if;
            end if;
        end if;
    end process;
    
    process(iCLK148M)
    begin
        if (iCLK148M'event and iCLK148M='1') then
            if (y_value_clr='1') then
                y_value_fade    <= cBLANK_Y;
            elsif (frame_start='1') then
                if (fade_stage="010") then      -- increase Y
                    y_value_fade    <= y_value_fade + cFADE_STEP;
                elsif (fade_stage="011") then   -- decrease Y
                    y_value_fade    <= y_value_fade - cFADE_STEP;
                else
                    y_value_fade    <= "1110101100";
                end if;
            end if;
            
            if (cb_value_clr='1') then
                cb_value_fade   <= cBLANK_Y;
            elsif (frame_start='1') then
                if (fade_stage="100") then      -- increase Cb
                    cb_value_fade   <= cb_value_fade + cFADE_STEP;
                elsif (fade_stage="101") then   -- decrease Cb
                    cb_value_fade   <= cb_value_fade - cFADE_STEP;
                else
                    cb_value_fade   <= cBLANK_C;
                end if;
            end if;
            
            if (cr_value_clr='1') then
                cr_value_fade   <= cBLANK_Y;
            elsif (frame_start='1') then
                if (fade_stage="110") then      -- increase Cr
                    cr_value_fade   <= cr_value_fade + cFADE_STEP;
                elsif (fade_stage="111") then   -- decrease Cr
                    cr_value_fade   <= cr_value_fade - cFADE_STEP;
                else
                    cr_value_fade   <= cBLANK_C;
                end if;
            end if;
        end if;
    end process;
    
    --  -----------------------------------------
    --  -- Color Bar Data
    --  -----------------------------------------
    hor_act_length  <= ("00" & get_act_smpl_num(iVID_STD)(12 downto 2)) when std_4k='1' else
                       ('0' & get_act_smpl_num(iVID_STD)(12 downto 1)) when std_sd='1' else
                       get_act_smpl_num(iVID_STD);
    color_boundary  <= hor_act_length(10 downto 3);
    pixel_inc       <= '1';
    
    -- Color Bars (for all standards)
    color_smpl_rst  <= '1' when (std_4k='1' and sav_pre='1') else
                       '1' when (std_sd='1' and sav='1' and trs_cnt="00") else
                       '1' when (sav='1' and trs_cnt="10") else
                       '0';
    process(iCLK148M)
    begin
        if (iCLK148M'event and iCLK148M='1') then
            if (clk_en='1') then
                if (color_smpl_rst='1') then            -- reset 2 clocks in advance
                    color_smpl_cnt  <= (others=>'0');
                    color_index     <= 0;
                elsif (pixel_inc='1') then
                    if (color_smpl_cnt=(color_boundary-'1')) then
                        color_smpl_cnt  <= (others=>'0');
                        if (color_index=7) then
                            color_index <= 0;
                        else
                            color_index <= color_index + 1;
                        end if;
                    else
                        color_smpl_cnt  <= color_smpl_cnt + '1';
                    end if;
                end if;
            end if;
        end if;
    end process;
    color_bar_y <= cCOLOR_BARS75_2020(3*color_index+0)(11 downto 2) when std_4k='1' else
                   cCOLOR_BARS75_601(3*color_index+0)(11 downto 2) when std_sd='1' else
                   cCOLOR_BARS75_709(3*color_index+0)(11 downto 2);
    color_bar_cb<= cCOLOR_BARS75_2020(3*color_index+1)(11 downto 2) when std_4k='1' else
                   cCOLOR_BARS75_601(3*color_index+1)(11 downto 2) when std_sd='1' else
                   cCOLOR_BARS75_709(3*color_index+1)(11 downto 2);
    color_bar_cr<= cCOLOR_BARS75_2020(3*color_index+2)(11 downto 2) when std_4k='1' else
                   cCOLOR_BARS75_601(3*color_index+2)(11 downto 2) when std_sd='1' else
                   cCOLOR_BARS75_709(3*color_index+2)(11 downto 2);
    
--    -- Line Buffer (for 1080 only)
--    process(iCLK148M)
--    begin
--        if (iCLK148M'event and iCLK148M='1') then
--            if (clk_en='1') then
--                if (sav='1' and trs_cnt(2 downto 1)="01") then  -- reset two clocks in advance
--                    line_smpl_cnt   <= 0;
--                elsif (pixel_inc='1') then
--                    line_smpl_cnt   <= line_smpl_cnt + 1;
--                end if;
--            end if;
--        end if;
--    end process;
    
--    process(iCLK148M)
--    begin
--        if (iCLK148M'event and iCLK148M='1') then
--            if (clk_en='1') then
--                color_bar_y <= cLINE_DATA_1080(3*line_smpl_cnt+0)(9 downto 0);
--                color_bar_cb<= cLINE_DATA_1080(3*line_smpl_cnt+1)(9 downto 0);
--                color_bar_cr<= cLINE_DATA_1080(3*line_smpl_cnt+2)(9 downto 0);
--            end if;
--        end if;
--    end process; 

    --  -----------------------------------------
    --  Test Counter
    --  -----------------------------------------
    --  Y:  b9=not b8
    --      b[8:2]= pixel_cnt_mod128
    --      b[1:0]= 00b
    --  Cb: b9=not b8
    --      b[8:2]= line counter (LSB 7b)
    --      b[1:0]= 00b
    --  Cr: b9=not b8
    --      b[8:6]= frame_cnt_mod8
    --      b[5:2]= line counter (MSB 4b)
    --      b[1:0]= 00b
    
    process(iCLK148M)
    begin
        if (iCLK148M'event and iCLK148M='1') then
            if (iTCNT_FRZ='1') then
                frame_cnt   <= (others=>'0');
            elsif (frame_start='1') then    -- note: frame_start is asserted without clk_en
                frame_cnt   <= frame_cnt + '1';
            end if;
            if (clk_en='1') then
                if (eav='1') then
                    frame_cnt_latched   <= frame_cnt;
                    line_cnt_latched    <= line_cnt;
                end if;
                
                if (color_smpl_rst='1') then
                    pixel_cnt_mod128    <= (others=>'0');
                elsif (pixel_inc='1') then
                    pixel_cnt_mod128    <= pixel_cnt_mod128 + '1';
                end if;
            end if;
        end if;
    end process;
    tst_cnt_y(9)            <= not tst_cnt_y(8);
    tst_cnt_y(8 downto 2)   <= pixel_cnt_mod128;
    tst_cnt_y(1 downto 0)   <= "00";
    tst_cnt_cb(9)           <= not tst_cnt_cb(8);
    tst_cnt_cb(8 downto 2)  <= line_cnt_latched(6 downto 0);
    tst_cnt_cb(1 downto 0)  <= "00";
    tst_cnt_cr(9)           <= not tst_cnt_cr(8);
    tst_cnt_cr(8 downto 6)  <= frame_cnt_latched;
    tst_cnt_cr(5 downto 2)  <= line_cnt_latched(10 downto 7);
    tst_cnt_cr(1 downto 0)  <= "00";
    
end RTL;





