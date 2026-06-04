--*******************************************************************************************************************
-- Description:
--
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/01/25  ZK          Initial version
--  1.2     2018/02/01  ZK          Correct vid_pixel_cnt_top 
--  1.3     2019/04/16  LIGX		alpha use low 40bit          
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity map512b_for_yuva10b is
port (
    -- Clock
    iVID_CLK        : in    std_logic;
    -- Inputs
    iVID_CLK_EN     : in    std_logic;                      -- 74M for 4K30fps or lower, 148M for 4K50fps or higher
    iVID_DATA       : in    std_logic_vector(95 downto 0);  -- Y0/Cb0/Y1/Cr0/Y2/Cb2/Y3/Cr2
    iVID_ALPHA      : in    std_logic_vector(47 downto 0);  -- Alpha Value
    iVID_FVH        : in    std_logic_vector(2 downto 0);   -- FVH timing. H=0 only convers horizontal active pixel
    iVID_PRES       : in    std_logic;                      -- video presence
    iVID_STD        : in    std_logic_vector(8 downto 0);   -- video standard
    -- Controls
    iALPHA_EN       : in    std_logic;                      -- '0': yuv output; '1':yuva output; 
    -- Outputs
    oMAP512b_DVALID : out   std_logic;
    oMAP512b_DATA   : out   std_logic_vector(511 downto 0);
    oMAP512b_FVH    : out   std_logic_vector(2 downto 0)
);
end map512b_for_yuva10b;

architecture rtl of map512b_for_yuva10b is
                      
    signal vid_data_y0      : std_logic_vector(9 downto 0);
    signal vid_data_cb0     : std_logic_vector(9 downto 0);
    signal vid_data_y1      : std_logic_vector(9 downto 0);
    signal vid_data_cr0     : std_logic_vector(9 downto 0);
    signal vid_data_y2      : std_logic_vector(9 downto 0);
    signal vid_data_cb2     : std_logic_vector(9 downto 0);
    signal vid_data_y3      : std_logic_vector(9 downto 0);
    signal vid_data_cr2     : std_logic_vector(9 downto 0);
    signal vid_alpha_0      : std_logic_vector(9 downto 0);
    signal vid_alpha_1      : std_logic_vector(9 downto 0);
    signal vid_alpha_2      : std_logic_vector(9 downto 0);
    signal vid_alpha_3      : std_logic_vector(9 downto 0);
    signal vid_data_in      : std_logic_vector(79 downto 0);
    signal vid_alpha_in     : std_logic_vector(39 downto 0);
    signal vid_fvh_in       : std_logic_vector(2 downto 0);
    
    signal vid_res4096      : std_logic;
    signal h_d1             : std_logic;
    signal h_d2             : std_logic;
    signal v_d1             : std_logic;
    signal v_d2             : std_logic;
    signal h_act_ext        : std_logic;
    signal v_act_ext        : std_logic;
        
    signal vid_pixel_cnt_top: std_logic_vector(3 downto 0);
    signal vid_pixel_cnt    : std_logic_vector(3 downto 0);
    
    signal tmp_data_60b     : std_logic_vector(59 downto 0);
    signal tmp_alpha1_40b   : std_logic_vector(39 downto 0);
    signal tmp_alpha2_40b   : std_logic_vector(39 downto 0);
    
    signal map512b_fvh      : std_logic_vector(2 downto 0);
    signal map512b_dvalid   : std_logic;
    signal map512b_data     : std_logic_vector(511 downto 0);
    signal map480b_data     : std_logic_vector(479 downto 0);
    
--    attribute mark_debug    : string;
--    attribute mark_debug of vid_fvh_in      : signal is "true";
--    attribute mark_debug of h_act_ext       : signal is "true";
--    attribute mark_debug of v_act_ext       : signal is "true";
--    attribute mark_debug of vid_pixel_cnt   : signal is "true";
--    attribute mark_debug of map512b_fvh     : signal is "true";
--    attribute mark_debug of map512b_dvalid  : signal is "true";
                                            
begin
    
    -- swap the order
    -- MSB -> LSB
    -- input: Y0, Cb0, Y1, Cr0, Y2, Cb2, Y3, Cr2
    -- memory:Y3, Cr2, Y2, Cb2, Y1, Cr0, Y0, Cb0
    vid_data_y0 <= iVID_DATA(95 downto 86);
    vid_data_cb0<= iVID_DATA(83 downto 74);
    vid_data_y1 <= iVID_DATA(71 downto 62);
    vid_data_cr0<= iVID_DATA(59 downto 50);
    vid_data_y2 <= iVID_DATA(47 downto 38);
    vid_data_cb2<= iVID_DATA(35 downto 26);
    vid_data_y3 <= iVID_DATA(23 downto 14);
    vid_data_cr2<= iVID_DATA(11 downto 2);
    vid_alpha_0 <= iVID_ALPHA(39 downto 30);
    vid_alpha_1 <= iVID_ALPHA(29 downto 20);
    vid_alpha_2 <= iVID_ALPHA(19 downto 10);
    vid_alpha_3 <= iVID_ALPHA(9 downto 0);
    
    vid_data_in <= vid_data_y3 & vid_data_cr2 & vid_data_y2 & vid_data_cb2 & vid_data_y1 & vid_data_cr0 & vid_data_y0 & vid_data_cb0;
    vid_alpha_in<= vid_alpha_3 & vid_alpha_2 & vid_alpha_1 & vid_alpha_0;
    vid_fvh_in  <= iVID_FVH;

    vid_res4096 <= iVID_STD(8) and iVID_STD(7);
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                h_d1    <= vid_fvh_in(0);
                h_d2    <= h_d1;
                v_d1    <= vid_fvh_in(1);
                v_d2    <= v_d1;
            end if;
        end if;
    end process;
    -- extend to 4098 pixels per line for 4096 resolution (delay v two clocks to match the timing of h)
    h_act_ext   <= (vid_fvh_in(0) and h_d1 and h_d2) when vid_res4096='1' else vid_fvh_in(0);
    v_act_ext   <= (vid_fvh_in(1) and v_d1 and v_d2) when vid_res4096='1' else vid_fvh_in(1);
        
    -- For YUV10b, 6x64b(24 pixels in all) as one DDR burst
    -- For YUVA10b, 12x64b(48 pixels in all) as three DDR bursts
    vid_pixel_cnt_top   <= "0101" when iALPHA_EN='0' else "1011";
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                if (h_act_ext='1' or v_act_ext='1') then        -- reset during HANC or VANC
                    vid_pixel_cnt   <= (others=>'0');
                elsif (vid_pixel_cnt=vid_pixel_cnt_top) then
                    vid_pixel_cnt   <= (others=>'0');
                else
                    vid_pixel_cnt   <= vid_pixel_cnt + '1';
                end if;
            end if;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                map512b_fvh     <= '0' & v_act_ext & h_act_ext;
                if (iALPHA_EN='0') then -- YUV 10b
                    map480b_data    <= vid_data_in & map480b_data(479 downto 80);
                    if (vid_pixel_cnt="0101") then
                        map512b_dvalid  <= '1';                
                    else
                        map512b_dvalid  <= '0';
                    end if;
                else                    -- YUVA 10b
                    map512b_dvalid  <= '0';
                    case vid_pixel_cnt is
                    when "0000" => map480b_data(79 downto 0)    <= vid_data_in;
                                    map480b_data(159 downto 120) <= vid_alpha_in;
                    when "0001" => map480b_data(119 downto 80)  <= vid_data_in(39 downto 0);
                                    map480b_data(219 downto 180) <= vid_data_in(79 downto 40);
                                    map480b_data(179 downto 160) <= vid_alpha_in(19 downto 0);
                                    map480b_data(319 downto 300) <= vid_alpha_in(39 downto 20);
                    when "0010" => map480b_data(299 downto 220) <= vid_data_in;
                                    map480b_data(359 downto 320) <= vid_alpha_in;               
                    when "0011" => map480b_data(439 downto 360) <= vid_data_in;
                                    tmp_alpha1_40b               <= vid_alpha_in; 
                    when "0100" => map480b_data(479 downto 440) <= vid_data_in(39 downto 0);
                                    tmp_data_60b(39 downto 0)    <= vid_data_in(79 downto 40);
                                    tmp_alpha2_40b               <= vid_alpha_in;
                                    map512b_dvalid               <= '1';
                    when "0101" => map480b_data(59 downto 0)    <= tmp_alpha2_40b(19 downto 0) & tmp_alpha1_40b;
                                    map480b_data(179 downto 60)  <= vid_data_in & tmp_data_60b(39 downto 0);
                                    map480b_data(239 downto 180) <= vid_alpha_in & tmp_alpha2_40b(39 downto 20);
                    when "0110" => map480b_data(319 downto 240) <= vid_data_in;
                                    map480b_data(399 downto 360) <= vid_alpha_in;
                    when "0111" => map480b_data(359 downto 320) <= vid_data_in(39 downto 0);
                                    map480b_data(459 downto 420) <= vid_data_in(79 downto 40);
                                    map480b_data(419 downto 400) <= vid_alpha_in(19 downto 0);
                                    tmp_alpha1_40b(19 downto 0)  <= vid_alpha_in(39 downto 20);
                    when "1000" => map480b_data(479 downto 460) <= vid_data_in(19 downto 0);
                                    tmp_data_60b                 <= vid_data_in(79 downto 20);
                                    tmp_alpha2_40b               <= vid_alpha_in;
                                    map512b_dvalid               <= '1';
                    when "1001" => map480b_data(59 downto 0)    <= tmp_data_60b;
                                    map480b_data(119 downto 60)  <= tmp_alpha2_40b & tmp_alpha1_40b(19 downto 0);
                                    map480b_data(199 downto 120) <= vid_data_in;
                                    map480b_data(279 downto 240) <= vid_alpha_in;
                    when "1010" => map480b_data(239 downto 200) <= vid_data_in(39 downto 0);
                                    map480b_data(339 downto 300) <= vid_data_in(79 downto 40);
                                    map480b_data(299 downto 280) <= vid_alpha_in(19 downto 0);
                                    map480b_data(439 downto 420) <= vid_alpha_in(39 downto 20);
                    when "1011" => map480b_data(419 downto 340) <= vid_data_in;
                                    map480b_data(479 downto 440) <= vid_alpha_in;
                                    map512b_dvalid               <= '1';
                    when others =>
                    end case;
                end if;
            else
                map512b_dvalid  <= '0';
            end if;
        end if;
    end process;
    map512b_data(511 downto 510)    <= "00";
    map512b_data(509 downto 480)    <= map480b_data(479 downto 450);
    map512b_data(479 downto 478)    <= "00";
    map512b_data(477 downto 448)    <= map480b_data(449 downto 420);
    map512b_data(447 downto 446)    <= "00";
    map512b_data(445 downto 416)    <= map480b_data(419 downto 390);
    map512b_data(415 downto 414)    <= "00";
    map512b_data(413 downto 384)    <= map480b_data(389 downto 360);
    map512b_data(383 downto 382)    <= "00";
    map512b_data(381 downto 352)    <= map480b_data(359 downto 330);
    map512b_data(351 downto 350)    <= "00";
    map512b_data(349 downto 320)    <= map480b_data(329 downto 300);
    map512b_data(319 downto 318)    <= "00";
    map512b_data(317 downto 288)    <= map480b_data(299 downto 270);
    map512b_data(287 downto 286)    <= "00";
    map512b_data(285 downto 256)    <= map480b_data(269 downto 240);
    map512b_data(255 downto 254)    <= "00";
    map512b_data(253 downto 224)    <= map480b_data(239 downto 210);
    map512b_data(223 downto 222)    <= "00";
    map512b_data(221 downto 192)    <= map480b_data(209 downto 180);
    map512b_data(191 downto 190)    <= "00";
    map512b_data(189 downto 160)    <= map480b_data(179 downto 150);
    map512b_data(159 downto 158)    <= "00";
    map512b_data(157 downto 128)    <= map480b_data(149 downto 120);                        
    map512b_data(127 downto 126)    <= "00";
    map512b_data(125 downto 96)     <= map480b_data(119 downto 90);
    map512b_data(95 downto 94)      <= "00";
    map512b_data(93 downto 64)      <= map480b_data(89 downto 60);
    map512b_data(63 downto 62)      <= "00";
    map512b_data(61 downto 32)      <= map480b_data(59 downto 30);
    map512b_data(31 downto 30)      <= "00";
    map512b_data(29 downto 0)       <= map480b_data(29 downto 0);       
                            
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            oMAP512b_FVH    <= map512b_fvh;
            if (map512b_dvalid='1') then
                oMAP512b_DVALID <= '1';
                oMAP512b_DATA   <= map512b_data;
            else
                oMAP512b_DVALID <= '0';
            end if;
        end if;
    end process;
        
end rtl;
