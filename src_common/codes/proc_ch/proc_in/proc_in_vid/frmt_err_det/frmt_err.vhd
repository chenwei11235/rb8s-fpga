-----------------------------------------------------------------------------------------
-- Description  
-----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  ZK          2018/02/26  Copy from RB6B project, modify the iVID_STD to 9b and include smpte_4k_pkg
-- 1.2  ZK          2018/04/09  Add port oERR_FLAG
-- 1.3  ZK          2019/08/07  Simplify the mechanism to detect active video area only
-----------------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.smpte_4k_pkg.all;

entity frmt_err is
generic(
    gERR_EXT_WID    : integer:=3    -- 2^(n-1) for extending error pulse
    );
port (
    iVID_CLK        : in    std_logic;
    iVID_CLK_EN     : in    std_logic;
    iVID_DATA       : in    std_logic_vector(19 downto 0);
    iVID_STD        : in    std_logic_vector(8 downto 0);
    iERR_MASK       : in    std_logic_vector(3 downto 0);   -- '1' to mask error flag
    iERR_CNT_RST    : in    std_logic;
    oERR_CNT        : out   std_logic_vector(15 downto 0);
    oERR_VALUE      : out   std_logic_vector(3 downto 0);   -- Errors for F/V/SAV/EAV
    oERR_FLAG       : out   std_logic;                      -- active high to indicate error asserted
    -- Error Pulse Extension
    iREF_CLK        : in    std_logic;
    iTIMER_1MS      : in    std_logic;                      -- one iREF_CLK clock high
    oERR_EXT        : out   std_logic_vector(3 downto 0)    -- Error extended
    );
end frmt_err;

----------------------------------------------------------------------------------------------
-- The following module is used to check Horizontal Active Video Area only
----------------------------------------------------------------------------------------------
architecture RTL of frmt_err is

    component Timing_Slicer
    port (
        iVid_Clk        : in    std_logic;
        iVid_din_en     : in    std_logic;
        iVid_din        : in    std_logic_vector (9 downto 0);    -- Y/C for HD
        oY1C0           : out   std_logic;
        oCb0Cr1         : out   std_logic;
        oTRS_F          : out   std_logic;
        oTRS_V          : out   std_logic;
        oTRS_H          : out   std_logic;
        oDL_Ch          : out   std_logic   -- aligned with input, '0':Link_B; '1':Link_A
    );
    end component;
    
    signal f_bit                : std_logic;
    signal v_bit                : std_logic;
    signal h_bit                : std_logic;
    signal v_bit_d1             : std_logic;
    signal h_bit_d1             : std_logic;
    signal f_bit_d1             : std_logic;
    signal v_bit_dn             : std_logic;
    signal v_bit_up             : std_logic;
    signal h_bit_dn             : std_logic;
    signal h_bit_up             : std_logic;
    signal f_bit_dn             : std_logic;
    signal f_bit_up             : std_logic;

    signal eav_durtn_cnt        : std_logic_vector(12 downto 0);
    signal eav_durtn            : std_logic_vector(12 downto 0);
    signal eav_durtn_good       : std_logic_vector(12 downto 0);
    signal eav_error            : std_logic;
    
    signal acth_durtn_cnt       : std_logic_vector(12 downto 0);
    signal acth_durtn           : std_logic_vector(12 downto 0);
    signal acth_durtn_good      : std_logic_vector(12 downto 0);
    signal acth_error           : std_logic;
    
    signal vid_std_i            : std_logic;
    signal vid_frm_header       : std_logic;
    signal frame_start_line     : std_logic_vector(11 downto 0);
    signal line_cnt_top         : std_logic_vector(11 downto 0);
    signal line_cnt             : std_logic_vector(11 downto 0);

    signal field1_v_up_line     : std_logic_vector(11 downto 0);
    signal field2_v_up_line     : std_logic_vector(11 downto 0);
    signal field1_v_dn_line     : std_logic_vector(11 downto 0);
    signal field2_v_dn_line     : std_logic_vector(11 downto 0);
    signal v_bit_up_d1          : std_logic;
    signal v_bit_dn_d1          : std_logic;
    signal v_bit_error          : std_logic;

    signal frame_f_up_line      : std_logic_vector(11 downto 0);
    signal frame_f_dn_line      : std_logic_vector(11 downto 0);
    signal f_bit_up_d1          : std_logic;
    signal f_bit_dn_d1          : std_logic;
    signal f_bit_error          : std_logic;
    
    signal f_bit_error_d1       : std_logic;
    signal v_bit_error_d1       : std_logic;
    signal acth_error_d1        : std_logic;
    signal eav_error_d1         : std_logic;
    signal error_assert         : std_logic;
    signal error_cnt            : std_logic_vector(15 downto 0);
    signal error_cnt_rst        : std_logic;
    
    signal error_out            : std_logic_vector(3 downto 0);
    signal err_out_d1           : std_logic_vector(3 downto 0);
    type tERR_EXT_CNT is array (0 to 3) of std_logic_vector(gERR_EXT_WID downto 0);
    signal err_ext_cnt          : tERR_EXT_CNT;

--    attribute keep  : string;
--    attribute keep of f_bit         : signal is "true";
--    attribute keep of v_bit         : signal is "true";
--    attribute keep of h_bit         : signal is "true";
--    attribute keep of eav_durtn     : signal is "true";
--    attribute keep of acth_durtn    : signal is "true";
--    attribute keep of acth_error    : signal is "true";
--    attribute keep of eav_error     : signal is "true";
--    attribute keep of v_bit_error   : signal is "true";
--    attribute keep of f_bit_error   : signal is "true";
--    attribute keep of line_cnt      : signal is "true";
    
--    attribute mark_debug    : string;
--    attribute mark_debug of iVID_CLK_EN : signal is "true";
--    attribute mark_debug of iVID_DATA   : signal is "true";
--    attribute mark_debug of acth_error  : signal is "true";
--    attribute mark_debug of eav_error   : signal is "true";
--    attribute mark_debug of v_bit_error : signal is "true";
--    attribute mark_debug of f_bit_error : signal is "true";
--    attribute mark_debug of line_cnt    : signal is "true";
    
begin

    --  -----------------------------------------
    --  -- Video Timing
    --  -----------------------------------------
    vid_trs: Timing_Slicer
    port map(
        iVid_Clk        => iVID_CLK,
        iVid_din_en     => iVID_CLK_EN,
        iVid_din        => iVID_DATA(9 downto 0), -- Y/C for HD
        oY1C0           => open,
        oCb0Cr1         => open,
        oTRS_F          => f_bit,
        oTRS_V          => v_bit,
        oTRS_H          => h_bit,
        oDL_Ch          => open             -- aligned with input, '0':Link_B; '1':Link_A
    );
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                v_bit_d1    <= v_bit;
                h_bit_d1    <= h_bit;
                f_bit_d1    <= f_bit;
            end if;
        end if;
    end process;
    v_bit_dn    <= (not v_bit) and v_bit_d1;
    v_bit_up    <= v_bit and (not v_bit_d1);
    h_bit_dn    <= (not h_bit) and h_bit_d1;
    h_bit_up    <= h_bit and (not h_bit_d1);
    f_bit_dn    <= (not f_bit) and f_bit_d1;
    f_bit_up    <= f_bit and (not f_bit_d1);
    
    --  -----------------------------------------
    --  Horizton Active Area
    --  -----------------------------------------
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                if (h_bit_dn='1') then
                    acth_durtn_cnt  <= (others=>'0');
                else
                    acth_durtn_cnt  <= acth_durtn_cnt + '1';
                end if;
                if (h_bit_up='1' and ((v_bit='0' and v_bit_dn='0') or v_bit_up='1')) then
                    if (acth_durtn_cnt/=acth_durtn_good) then
                        acth_error  <= '1';
                    else
                        acth_error  <= '0';
                    end if;
                end if;
            end if;
        end if;
    end process;
    acth_durtn_good <= get_act_smpl_num(iVID_STD) - '1' + "100";  -- add 4 for one TRS
    
    --  -----------------------------------------
    --  Errors Output
    --  -----------------------------------------
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            f_bit_error_d1  <= f_bit_error;
            v_bit_error_d1  <= v_bit_error;
            acth_error_d1   <= acth_error;
            eav_error_d1    <= eav_error;
        end if;
    end process;
    error_assert    <= (f_bit_error and (not f_bit_error_d1)) or
                       (v_bit_error and (not v_bit_error_d1)) or
                       (acth_error and (not acth_error_d1)) or
                       (eav_error and (not eav_error_d1));
    oERR_FLAG       <= f_bit_error or v_bit_error or acth_error or eav_error;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            error_cnt_rst   <= iERR_CNT_RST;
            if (error_cnt_rst='1') then
                error_cnt   <= (others=>'0');
            elsif (error_cnt/=x"FFFF" and error_assert='1') then
                error_cnt   <= error_cnt + '1';
            end if;
            
            if (error_cnt_rst='1') then
                error_out   <= (others=>'0');
            elsif (error_assert='1') then
                error_out   <= f_bit_error & v_bit_error & acth_error & eav_error;
            end if;
        end if;
    end process;
    oERR_CNT    <= error_cnt;
    oERR_VALUE  <= error_out;
    
    --  -----------------------------------------
    --  Error Pulse Extension
    --  -----------------------------------------
    process(iREF_CLK)
    begin
        if (iREF_CLK'event and iREF_CLK='1') then
            for i in 0 to 3 loop
                err_out_d1(i)   <= error_out(i);
                if (err_out_d1(i)='1') then
                    err_ext_cnt(i)  <= (others=>'1');
                elsif (iTIMER_1MS='1') then
                    if (err_ext_cnt(i)(err_ext_cnt(i)'high)='1') then
                        err_ext_cnt(i)  <= err_ext_cnt(i) - '1';
                    end if;
                end if;
                
                oERR_EXT(i) <= err_ext_cnt(i)(err_ext_cnt(i)'high);
            end loop;
        end if;
    end process;
    
end RTL;

----------------------------------------------------------------------------------------------
-- The following module is used to check SDI TRS timing
----------------------------------------------------------------------------------------------

--architecture RTL of frmt_err is

--    component Timing_Slicer
--    port (
--        iVid_Clk        : in    std_logic;
--        iVid_din_en     : in    std_logic;
--        iVid_din        : in    std_logic_vector (9 downto 0);    -- Y/C for HD
--        oY1C0           : out   std_logic;
--        oCb0Cr1         : out   std_logic;
--        oTRS_F          : out   std_logic;
--        oTRS_V          : out   std_logic;
--        oTRS_H          : out   std_logic;
--        oDL_Ch          : out   std_logic   -- aligned with input, '0':Link_B; '1':Link_A
--    );
--    end component;
    
--    signal f_bit                : std_logic;
--    signal v_bit                : std_logic;
--    signal h_bit                : std_logic;
--    signal v_bit_d1             : std_logic;
--    signal h_bit_d1             : std_logic;
--    signal f_bit_d1             : std_logic;
--    signal v_bit_dn             : std_logic;
--    signal v_bit_up             : std_logic;
--    signal h_bit_dn             : std_logic;
--    signal h_bit_up             : std_logic;
--    signal f_bit_dn             : std_logic;
--    signal f_bit_up             : std_logic;

--    signal eav_durtn_cnt        : std_logic_vector(12 downto 0);
--    signal eav_durtn            : std_logic_vector(12 downto 0);
--    signal eav_durtn_good       : std_logic_vector(12 downto 0);
--    signal eav_error            : std_logic;
    
--    signal acth_durtn_cnt       : std_logic_vector(12 downto 0);
--    signal acth_durtn           : std_logic_vector(12 downto 0);
--    signal acth_durtn_good      : std_logic_vector(12 downto 0);
--    signal acth_error           : std_logic;
    
--    signal vid_std_i            : std_logic;
--    signal vid_frm_header       : std_logic;
--    signal frame_start_line     : std_logic_vector(11 downto 0);
--    signal line_cnt_top         : std_logic_vector(11 downto 0);
--    signal line_cnt             : std_logic_vector(11 downto 0);

--    signal field1_v_up_line     : std_logic_vector(11 downto 0);
--    signal field2_v_up_line     : std_logic_vector(11 downto 0);
--    signal field1_v_dn_line     : std_logic_vector(11 downto 0);
--    signal field2_v_dn_line     : std_logic_vector(11 downto 0);
--    signal v_bit_up_d1          : std_logic;
--    signal v_bit_dn_d1          : std_logic;
--    signal v_bit_error          : std_logic;

--    signal frame_f_up_line      : std_logic_vector(11 downto 0);
--    signal frame_f_dn_line      : std_logic_vector(11 downto 0);
--    signal f_bit_up_d1          : std_logic;
--    signal f_bit_dn_d1          : std_logic;
--    signal f_bit_error          : std_logic;
    
--    signal f_bit_error_d1       : std_logic;
--    signal v_bit_error_d1       : std_logic;
--    signal acth_error_d1        : std_logic;
--    signal eav_error_d1         : std_logic;
--    signal error_assert         : std_logic;
--    signal error_cnt            : std_logic_vector(15 downto 0);
--    signal error_cnt_rst        : std_logic;
    
--    signal error_out            : std_logic_vector(3 downto 0);
--    signal err_out_d1           : std_logic_vector(3 downto 0);
--    type tERR_EXT_CNT is array (0 to 3) of std_logic_vector(gERR_EXT_WID downto 0);
--    signal err_ext_cnt          : tERR_EXT_CNT;

----    attribute keep  : string;
----    attribute keep of f_bit         : signal is "true";
----    attribute keep of v_bit         : signal is "true";
----    attribute keep of h_bit         : signal is "true";
----    attribute keep of eav_durtn     : signal is "true";
----    attribute keep of acth_durtn    : signal is "true";
----    attribute keep of acth_error    : signal is "true";
----    attribute keep of eav_error     : signal is "true";
----    attribute keep of v_bit_error   : signal is "true";
----    attribute keep of f_bit_error   : signal is "true";
----    attribute keep of line_cnt      : signal is "true";
    
----    attribute mark_debug    : string;
----    attribute mark_debug of iVID_CLK_EN : signal is "true";
----    attribute mark_debug of iVID_DATA   : signal is "true";
----    attribute mark_debug of acth_error  : signal is "true";
----    attribute mark_debug of eav_error   : signal is "true";
----    attribute mark_debug of v_bit_error : signal is "true";
----    attribute mark_debug of f_bit_error : signal is "true";
----    attribute mark_debug of line_cnt    : signal is "true";
    
--begin

--    --  -----------------------------------------
--    --  -- Video Timing
--    --  -----------------------------------------
--    vid_trs: Timing_Slicer
--    port map(
--        iVid_Clk        => iVID_CLK,
--        iVid_din_en     => iVID_CLK_EN,
--        iVid_din        => iVID_DATA(9 downto 0), -- Y/C for HD
--        oY1C0           => open,
--        oCb0Cr1         => open,
--        oTRS_F          => f_bit,
--        oTRS_V          => v_bit,
--        oTRS_H          => h_bit,
--        oDL_Ch          => open             -- aligned with input, '0':Link_B; '1':Link_A
--    );
--    process(iVID_CLK)
--    begin
--        if (iVID_CLK'event and iVID_CLK='1') then
--            if (iVID_CLK_EN='1') then
--                v_bit_d1    <= v_bit;
--                h_bit_d1    <= h_bit;
--                f_bit_d1    <= f_bit;
--            end if;
--        end if;
--    end process;
--    v_bit_dn    <= (not v_bit) and v_bit_d1;
--    v_bit_up    <= v_bit and (not v_bit_d1);
--    h_bit_dn    <= (not h_bit) and h_bit_d1;
--    h_bit_up    <= h_bit and (not h_bit_d1);
--    f_bit_dn    <= (not f_bit) and f_bit_d1;
--    f_bit_up    <= f_bit and (not f_bit_d1);
    
--    --  -----------------------------------------
--    --  -- EAV Duration
--    --  -----------------------------------------
--    process(iVID_CLK)
--    begin
--        if (iVID_CLK'event and iVID_CLK='1') then
--            if (iVID_CLK_EN='1') then
--                if (h_bit_up='1') then
--                    eav_durtn_cnt   <= (others=>'0');
--                    eav_durtn       <= eav_durtn_cnt;
--                else
--                    eav_durtn_cnt   <= eav_durtn_cnt + '1';
--                end if;
--                if (eav_durtn/=eav_durtn_good) then
--                    eav_error   <= not iERR_MASK(0);
--                else
--                    eav_error   <= '0';
--                end if;
--            end if;
--        end if;
--    end process;
--    eav_durtn_good  <= get_line_smpl_num(iVID_STD) - '1';
    
--    --  -----------------------------------------
--    --  -- SAV Duration
--    --  -----------------------------------------
--    process(iVID_CLK)
--    begin
--        if (iVID_CLK'event and iVID_CLK='1') then
--            if (iVID_CLK_EN='1') then
--                if (h_bit_dn='1') then
--                    acth_durtn_cnt  <= (others=>'0');
--                else
--                    acth_durtn_cnt  <= acth_durtn_cnt + '1';
--                end if;
--                if (h_bit_up='1') then
--                    acth_durtn      <= acth_durtn_cnt;
--                end if;
--                if (acth_durtn/=acth_durtn_good) then
--                    acth_error  <= not iERR_MASK(1);
--                else
--                    acth_error  <= '0';
--                end if;
--            end if;
--        end if;
--    end process;
--    acth_durtn_good <= get_act_smpl_num(iVID_STD) - '1' + "100";  -- add 4 for one TRS

--    --  -----------------------------------------
--    --  -- F/V Bit Detection
--    --  -----------------------------------------
--    -- Generate a standard video timing
--    vid_std_i           <= get_vid_std_i(iVID_STD);
--    vid_frm_header      <= v_bit_up and (not (f_bit xor vid_std_i));
--    frame_start_line    <= get_frame_start_line(iVID_STD);
--    line_cnt_top        <= get_frame_line_num(iVID_STD);
--    process(iVID_CLK)
--    begin
--        if (iVID_CLK'event and iVID_CLK='1') then
--            if (iVID_CLK_EN='1') then
--                if (vid_frm_header='1') then
--                    line_cnt    <= frame_start_line;
--                elsif (h_bit_up='1') then
--                    if (line_cnt=line_cnt_top) then
--                        line_cnt    <= conv_std_logic_vector(1,12);
--                    elsif (h_bit_up='1') then
--                        line_cnt    <= line_cnt + '1';
--                    end if;
--                end if;
--            end if;
--        end if;
--    end process;

--    field1_v_up_line    <= get_field1_v_up_line(iVID_STD);
--    field2_v_up_line    <= get_field2_v_up_line(iVID_STD);
--    field1_v_dn_line    <= get_field1_v_dn_line(iVID_STD);
--    field2_v_dn_line    <= get_field2_v_dn_line(iVID_STD);
--    process(iVID_CLK)
--    begin
--        if (iVID_CLK'event and iVID_CLK='1') then
--            if (iVID_CLK_EN='1') then
--                -- delay one clock for correct line counter values
--                v_bit_up_d1 <= v_bit_up;
--                v_bit_dn_d1 <= v_bit_dn;
--                if (v_bit_up_d1='1') then
--                    if (line_cnt=field1_v_up_line or line_cnt=field2_v_up_line) then
--                        v_bit_error <= '0';
--                    else
--                        v_bit_error <= not iERR_MASK(2);
--                    end if;
--                elsif (v_bit_dn_d1='1') then
--                    if (line_cnt=field1_v_dn_line or line_cnt=field2_v_dn_line) then
--                        v_bit_error <= '0';
--                    else
--                        v_bit_error <= not iERR_MASK(2);
--                    end if;
--                end if;
--            end if;
--        end if;
--    end process;
    
--    frame_f_up_line     <= get_frame_f_up_line(iVID_STD);
--    frame_f_dn_line     <= get_frame_f_dn_line(iVID_STD);
--    process(iVID_CLK)
--    begin
--        if (iVID_CLK'event and iVID_CLK='1') then
--            if (iVID_CLK_EN='1') then
--                -- delay one clock for correct line counter values
--                f_bit_up_d1 <= f_bit_up;
--                f_bit_dn_d1 <= f_bit_dn;
--                if (vid_std_i='0') then
--                    f_bit_error <= '0';
--                elsif (f_bit_up_d1='1') then
--                    if (line_cnt=frame_f_up_line) then
--                        f_bit_error <= '0';
--                    else
--                        f_bit_error <= not iERR_MASK(3);
--                    end if;
--                elsif (f_bit_dn_d1='1') then
--                    if (line_cnt=frame_f_dn_line) then
--                        f_bit_error <= '0';
--                    else
--                        f_bit_error <= not iERR_MASK(3);
--                    end if;
--                end if;
--            end if;
--        end if;
--    end process;
    
--    --  -----------------------------------------
--    --  Errors Output
--    --  -----------------------------------------
--    process(iVID_CLK)
--    begin
--        if (iVID_CLK'event and iVID_CLK='1') then
--            f_bit_error_d1  <= f_bit_error;
--            v_bit_error_d1  <= v_bit_error;
--            acth_error_d1   <= acth_error;
--            eav_error_d1    <= eav_error;
--        end if;
--    end process;
--    error_assert    <= (f_bit_error and (not f_bit_error_d1)) or
--                       (v_bit_error and (not v_bit_error_d1)) or
--                       (acth_error and (not acth_error_d1)) or
--                       (eav_error and (not eav_error_d1));
--    oERR_FLAG       <= f_bit_error or v_bit_error or acth_error or eav_error;
    
--    process(iVID_CLK)
--    begin
--        if (iVID_CLK'event and iVID_CLK='1') then
--            error_cnt_rst   <= iERR_CNT_RST;
--            if (error_cnt_rst='1') then
--                error_cnt   <= (others=>'0');
--            elsif (error_cnt/=x"FFFF" and error_assert='1') then
--                error_cnt   <= error_cnt + '1';
--            end if;
            
--            if (error_cnt_rst='1') then
--                error_out   <= (others=>'0');
--            elsif (error_assert='1') then
--                error_out   <= f_bit_error & v_bit_error & acth_error & eav_error;
--            end if;
--        end if;
--    end process;
--    oERR_CNT    <= error_cnt;
--    oERR_VALUE  <= error_out;
    
--    --  -----------------------------------------
--    --  Error Pulse Extension
--    --  -----------------------------------------
--    process(iREF_CLK)
--    begin
--        if (iREF_CLK'event and iREF_CLK='1') then
--            for i in 0 to 3 loop
--                err_out_d1(i)   <= error_out(i);
--                if (err_out_d1(i)='1') then
--                    err_ext_cnt(i)  <= (others=>'1');
--                elsif (iTIMER_1MS='1') then
--                    if (err_ext_cnt(i)(err_ext_cnt(i)'high)='1') then
--                        err_ext_cnt(i)  <= err_ext_cnt(i) - '1';
--                    end if;
--                end if;
                
--                oERR_EXT(i) <= err_ext_cnt(i)(err_ext_cnt(i)'high);
--            end loop;
--        end if;
--    end process;
    
--end RTL;





