--*******************************************************************************************************************
-- Description:
--
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/10/17  ZK          Initial version   
--  1.2     2019/04/16  ligx        alpha use low 40bit            
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity map512b_for_yuva8b is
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
end map512b_for_yuva8b;

architecture rtl of map512b_for_yuva8b is
                      
    signal vid_data_y0      : std_logic_vector(7 downto 0);
    signal vid_data_cb0     : std_logic_vector(7 downto 0);
    signal vid_data_y1      : std_logic_vector(7 downto 0);
    signal vid_data_cr0     : std_logic_vector(7 downto 0);
    signal vid_data_y2      : std_logic_vector(7 downto 0);
    signal vid_data_cb2     : std_logic_vector(7 downto 0);
    signal vid_data_y3      : std_logic_vector(7 downto 0);
    signal vid_data_cr2     : std_logic_vector(7 downto 0);
    signal vid_alpha_0      : std_logic_vector(7 downto 0);
    signal vid_alpha_1      : std_logic_vector(7 downto 0);
    signal vid_alpha_2      : std_logic_vector(7 downto 0);
    signal vid_alpha_3      : std_logic_vector(7 downto 0);
    signal vid_data_in      : std_logic_vector(63 downto 0);
    signal vid_alpha_in     : std_logic_vector(31 downto 0);
    signal vid_fvh_in       : std_logic_vector(2 downto 0);
    
    signal vid_pixel_cnt_top: std_logic_vector(3 downto 0);
    signal vid_pixel_cnt    : std_logic_vector(3 downto 0);
    
    signal tmp_data_64b     : std_logic_vector(63 downto 0);
    signal map512b_fvh      : std_logic_vector(2 downto 0);
    signal map512b_dvalid   : std_logic;
    signal map512b_data     : std_logic_vector(511 downto 0);
    
    signal vid_line_cnt     : std_logic_vector(11 downto 0);
    signal map512b_data_0   : std_logic_vector(63 downto 0);
    signal map512b_data_1   : std_logic_vector(63 downto 0);
    signal map512b_data_2   : std_logic_vector(63 downto 0);
    signal map512b_data_3   : std_logic_vector(63 downto 0);
    signal map512b_data_4   : std_logic_vector(63 downto 0);
    signal map512b_data_5   : std_logic_vector(63 downto 0);
    signal map512b_data_6   : std_logic_vector(63 downto 0);
    signal map512b_data_7   : std_logic_vector(63 downto 0);
    
--    attribute mark_debug    : string;
--    attribute mark_debug of iVID_CLK_EN     : signal is "true";
--    attribute mark_debug of iVID_FVH        : signal is "true";
--    attribute mark_debug of vid_line_cnt    : signal is "true";
--    attribute mark_debug of vid_data_y0     : signal is "true";
--    attribute mark_debug of vid_data_cb0    : signal is "true";
--    attribute mark_debug of vid_data_y1     : signal is "true";
--    attribute mark_debug of vid_data_cr0    : signal is "true";
--    attribute mark_debug of vid_data_y2     : signal is "true";
--    attribute mark_debug of vid_data_cb2    : signal is "true";
--    attribute mark_debug of vid_data_y3     : signal is "true";
--    attribute mark_debug of vid_data_cr2    : signal is "true";
--    attribute mark_debug of vid_pixel_cnt   : signal is "true";
--    attribute mark_debug of map512b_dvalid  : signal is "true";
--    attribute mark_debug of map512b_fvh     : signal is "true";
--    attribute mark_debug of map512b_data_0  : signal is "true";
--    attribute mark_debug of map512b_data_1  : signal is "true";
--    attribute mark_debug of map512b_data_2  : signal is "true";
--    attribute mark_debug of map512b_data_3  : signal is "true";
--    attribute mark_debug of map512b_data_4  : signal is "true";
--    attribute mark_debug of map512b_data_5  : signal is "true";
--    attribute mark_debug of map512b_data_6  : signal is "true";
--    attribute mark_debug of map512b_data_7  : signal is "true";
                                  
begin
    
    -- swap the order
    -- MSB -> LSB
    -- input: Y0, Cb0, Y1, Cr0, Y2, Cb2, Y3, Cr2
    -- memory:Y3, Cr2, Y2, Cb2, Y1, Cr0, Y0, Cb0
    vid_data_y0 <= iVID_DATA(95 downto 88);
    vid_data_cb0<= iVID_DATA(83 downto 76);
    vid_data_y1 <= iVID_DATA(71 downto 64);
    vid_data_cr0<= iVID_DATA(59 downto 52);
    vid_data_y2 <= iVID_DATA(47 downto 40);
    vid_data_cb2<= iVID_DATA(35 downto 28);
    vid_data_y3 <= iVID_DATA(23 downto 16);
    vid_data_cr2<= iVID_DATA(11 downto 4);
    vid_alpha_0 <= iVID_ALPHA(39 downto 32);
    vid_alpha_1 <= iVID_ALPHA(29 downto 22);
    vid_alpha_2 <= iVID_ALPHA(19 downto 12);
    vid_alpha_3 <= iVID_ALPHA(9 downto 2);
    
    vid_data_in <= vid_data_y3 & vid_data_cr2 & vid_data_y2 & vid_data_cb2 & vid_data_y1 & vid_data_cr0 & vid_data_y0 & vid_data_cb0;
    vid_alpha_in<= vid_alpha_3 & vid_alpha_2 & vid_alpha_1 & vid_alpha_0;
    vid_fvh_in  <= iVID_FVH;
    
    -- For YUV8b, 8x64b(32 pixels in all) as one DDR burst
    -- For YUVA8b, 16x64b(64 pixels in all) as three DDR bursts
    vid_pixel_cnt_top   <= "1111" when iALPHA_EN='1' else "0111";
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                if (vid_fvh_in(0)='1' or vid_fvh_in(1)='1') then    -- reset during HANC or VANC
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
                map512b_fvh <= vid_fvh_in;
                if (iALPHA_EN='0') then     -- YUV 8b
                    map512b_data    <= vid_data_in & map512b_data(511 downto 64);
                    if (vid_pixel_cnt=vid_pixel_cnt_top) then
                        map512b_dvalid  <= '1';
                    else
                        map512b_dvalid  <= '0';
                    end if;
                else
                    map512b_dvalid  <= '0';
                    case vid_pixel_cnt is
                    when "0000" => map512b_data(63 downto 0)    <= vid_data_in;
                                    map512b_data(159 downto 128) <= vid_alpha_in;
                    when "0001" => map512b_data(127 downto 64)  <= vid_data_in;
                                    map512b_data(191 downto 160) <= vid_alpha_in;
                    when "0010" => map512b_data(255 downto 192) <= vid_data_in;
                                    map512b_data(351 downto 320) <= vid_alpha_in;                   
                    when "0011" => map512b_data(319 downto 256) <= vid_data_in;
                                    map512b_data(383 downto 352) <= vid_alpha_in;
                    when "0100" => map512b_data(447 downto 384) <= vid_data_in;
                                    tmp_data_64b(31 downto 0)    <= vid_alpha_in;
                    when "0101" => map512b_data(511 downto 448) <= vid_data_in;
                                    tmp_data_64b(63 downto 32)   <= vid_alpha_in;
                                    map512b_dvalid               <= '1';
                    when "0110" => map512b_data(63 downto 0)    <= tmp_data_64b;
                                    map512b_data(127 downto 64)  <= vid_data_in;
                                    map512b_data(223 downto 192) <= vid_alpha_in;
                    when "0111" => map512b_data(191 downto 128) <= vid_data_in;
                                    map512b_data(255 downto 224) <= vid_alpha_in;
                    when "1000" => map512b_data(319 downto 256) <= vid_data_in;
                                    map512b_data(415 downto 384) <= vid_alpha_in;    
                    when "1001" => map512b_data(383 downto 320) <= vid_data_in;
                                    map512b_data(447 downto 416) <= vid_alpha_in; 
                    when "1010" => map512b_data(511 downto 448) <= vid_data_in;
                                    tmp_data_64b(31 downto 0)    <= vid_alpha_in;
                                    map512b_dvalid               <= '1';
                    when "1011" => map512b_data(63 downto 0)    <= vid_data_in;
                                    map512b_data(95 downto 64)   <= tmp_data_64b(31 downto 0);
                                    map512b_data(127 downto 96)  <= vid_alpha_in;
                    when "1100" => map512b_data(191 downto 128) <= vid_data_in;
                                    map512b_data(287 downto 256) <= vid_alpha_in;
                    when "1101" => map512b_data(255 downto 192) <= vid_data_in;
                                    map512b_data(319 downto 288) <= vid_alpha_in;
                    when "1110" => map512b_data(383 downto 320) <= vid_data_in;
                                    map512b_data(479 downto 448) <= vid_alpha_in;                   
                    when "1111" => map512b_data(447 downto 384) <= vid_data_in;
                                    map512b_data(511 downto 480) <= vid_alpha_in;
                                    map512b_dvalid               <= '1';
                    when others =>
                    end case;
                end if;
            else
                map512b_dvalid  <= '0';
            end if;
        end if;
    end process;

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

    ----------------------------------------------------------
    -- Debug
    ----------------------------------------------------------
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                if (vid_fvh_in(1)='0' and map512b_fvh(1)='1') then
                    vid_line_cnt    <= conv_std_logic_vector(1,12);
                elsif (vid_fvh_in(0)='1' and map512b_fvh(0)='0') then
                    vid_line_cnt    <= vid_line_cnt + '1';
                end if;
            end if;
        end if;
    end process;
    map512b_data_0  <= map512b_data(63 downto 0);
    map512b_data_1  <= map512b_data(127 downto 64);
    map512b_data_2  <= map512b_data(191 downto 128);
    map512b_data_3  <= map512b_data(255 downto 192);
    map512b_data_4  <= map512b_data(319 downto 256);
    map512b_data_5  <= map512b_data(383 downto 320);
    map512b_data_6  <= map512b_data(447 downto 384);
    map512b_data_7  <= map512b_data(511 downto 448);
            
end rtl;
