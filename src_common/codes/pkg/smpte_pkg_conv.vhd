library iEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.smpte_4k_pkg.all;

package smpte_pkg_conv is

    function std_conv_3g_to_4k      ( vid_std : std_logic_vector(7 downto 0) ) return std_logic_vector;
    function std_conv_4k_to_3g      ( vid_std : std_logic_vector(8 downto 0) ) return std_logic_vector;
    
    function std_conv_xilinx_to_4k  ( rx_mode_det   : std_logic_vector(4 downto 0); 
                                      rx_t_family   : std_logic_vector(3 downto 0);
                                      rx_t_rate     : std_logic_vector(3 downto 0);
                                      rx_t_scan     : std_logic
                                      ) return std_logic_vector;

end smpte_pkg_conv;

-- ----------------------------------------------------------------------
--  Functions are delcared above but get defined here
-- ----------------------------------------------------------------------
package body smpte_pkg_conv is
    
    function std_conv_3g_to_4k(
        vid_std : std_logic_vector(7 downto 0)
    )
    return std_logic_vector is
        variable vid_std_out   : std_logic_vector(8 downto 0);
    begin
        case vid_std is
        when "11001111" =>  vid_std_out:= vidStd_1080p_60;  --Dual link
        when "11001110" =>  vid_std_out:= vidStd_1080p_59;  --Dual link
        when "11001001" =>  vid_std_out:= vidStd_1080p_50;  --Dual link
        when "01000111" =>  vid_std_out:= vidStd_1080p_60;
        when "01000110" =>  vid_std_out:= vidStd_1080p_59;
        when "01000001" =>  vid_std_out:= vidStd_1080p_50;
        when "00001111" =>  vid_std_out:= vidStd_1080i_60;
        when "00001110" =>  vid_std_out:= vidStd_1080i_59;
        when "00001001" =>  vid_std_out:= vidStd_1080i_50;
        when "00000111" =>  vid_std_out:= vidStd_1080p_30;
        when "00000110" =>  vid_std_out:= vidStd_1080p_29;
        when "00000001" =>  vid_std_out:= vidStd_1080p_25;
        when "00000101" =>  vid_std_out:= vidStd_1080p_24;
        when "00000100" =>  vid_std_out:= vidStd_1080p_23;
        when "00011101" =>  vid_std_out:= vidStd_1080i_60;
        when "00011100" =>  vid_std_out:= vidStd_1080i_59;
        when "00011111" =>  vid_std_out:= vidStd_1080i_50;
        when "00010101" =>  vid_std_out:= vidStd_1080psf_24;
        when "00010100" =>  vid_std_out:= vidStd_1080psf_23;
        when "00000011" =>  vid_std_out:= vidStd_720p_60;
        when "00000010" =>  vid_std_out:= vidStd_720p_59;
        when "00010011" =>  vid_std_out:= vidStd_720p_50;
        when "00010111" =>  vid_std_out:= vidStd_720p_30;
        when "00010110" =>  vid_std_out:= vidStd_720p_29;
        when "00011001" =>  vid_std_out:= vidStd_720p_25;
        when "00011011" =>  vid_std_out:= vidStd_720p_24;
        when "00011010" =>  vid_std_out:= vidStd_720p_23;
        when "00010000" =>  vid_std_out:= vidStd_SD_525;
        when "00010001" =>  vid_std_out:= vidStd_SD_625;
        when others      =>  vid_std_out:= (others=>'0');
        end case;
        return vid_std_out;
    end std_conv_3g_to_4k;
 
    function std_conv_4k_to_3g(
        vid_std   : std_logic_vector(8 downto 0)
    )
    return std_logic_vector is
        variable vid_std_out   : std_logic_vector(7 downto 0);
    begin
        case vid_std is
        when vidStd_2160p_60    =>  vid_std_out:="01000111";
        when vidStd_2160p_59    =>  vid_std_out:="01000110";
        when vidStd_2160p_50    =>  vid_std_out:="01000001";
        when vidStd_2160p_30    =>  vid_std_out:="00000111";
        when vidStd_2160p_29    =>  vid_std_out:="00000110";
        when vidStd_2160p_25    =>  vid_std_out:="00000001";
        when vidStd_2160p_24    =>  vid_std_out:="00000101";
        when vidStd_2160p_23    =>  vid_std_out:="00000100";
        when vidStd_1080p_60    =>  vid_std_out:="01000111";
        when vidStd_1080p_59    =>  vid_std_out:="01000110";
        when vidStd_1080p_50    =>  vid_std_out:="01000001";
        when vidStd_1080i_60    =>  vid_std_out:="00001111";
        when vidStd_1080i_59    =>  vid_std_out:="00001110";
        when vidStd_1080i_50    =>  vid_std_out:="00001001";
        when vidStd_1080p_30    =>  vid_std_out:="00000111";
        when vidStd_1080p_29    =>  vid_std_out:="00000110";
        when vidStd_1080p_25    =>  vid_std_out:="00000001";
        when vidStd_1080p_24    =>  vid_std_out:="00000101";
        when vidStd_1080p_23    =>  vid_std_out:="00000100";
        when vidStd_1080psf_24  =>  vid_std_out:="00010101";
        when vidStd_1080psf_23  =>  vid_std_out:="00010100";
        when vidStd_720p_60     =>  vid_std_out:="00000011";
        when vidStd_720p_59     =>  vid_std_out:="00000010";
        when vidStd_720p_50     =>  vid_std_out:="00010011";
        when vidStd_720p_30     =>  vid_std_out:="00010111";
        when vidStd_720p_29     =>  vid_std_out:="00010110";
        when vidStd_720p_25     =>  vid_std_out:="00011001";
        when vidStd_720p_24     =>  vid_std_out:="00011011";
        when vidStd_720p_23     =>  vid_std_out:="00011010";
        when vidStd_SD_525      =>  vid_std_out:="00010000";
        when vidStd_SD_625      =>  vid_std_out:="00010001";
        when others             =>  vid_std_out:= (others=>'0');
        end case;
        return vid_std_out;
    end std_conv_4k_to_3g;
    
    function std_conv_xilinx_to_4k(
        rx_mode_det   : std_logic_vector(4 downto 0); 
        rx_t_family   : std_logic_vector(3 downto 0);
        rx_t_rate     : std_logic_vector(3 downto 0);
        rx_t_scan     : std_logic
    )
    return std_logic_vector is
        variable vid_std_out   : std_logic_vector(8 downto 0);
    begin
        if (rx_mode_det(0)='1') then    -- SD
            if (rx_t_family="1001" and rx_t_rate="0101") then
                vid_std_out := vidStd_SD_625;
            elsif (rx_t_family="1000" and rx_t_rate="0110") then
                vid_std_out := vidStd_SD_525;
            else
                vid_std_out := (others=>'0');
            end if;
        elsif (rx_mode_det(1)='1') then    -- HD
            if (rx_t_scan='0') then -- interleave
                if (rx_t_family="0000" and rx_t_rate="0010") then
                    vid_std_out := vidStd_1080psf_23;
                elsif (rx_t_family="0000" and rx_t_rate="0011") then
                    vid_std_out := vidStd_1080psf_24;
                elsif (rx_t_family="0000" and rx_t_rate="0101") then
                    vid_std_out := vidStd_1080i_50;
                elsif (rx_t_family="0000" and rx_t_rate="0110") then
                    vid_std_out := vidStd_1080i_59;
                elsif (rx_t_family="0000" and rx_t_rate="0111") then
                    vid_std_out := vidStd_1080i_60;
                else
                    vid_std_out := (others=>'0');
                end if;
            elsif (rx_t_family="0000") then -- 1080p
                if (rx_t_rate="0010") then
                    vid_std_out := vidStd_1080p_23;
                elsif (rx_t_rate="0011") then
                    vid_std_out := vidStd_1080p_24;
                elsif (rx_t_rate="0101") then
                    vid_std_out := vidStd_1080p_25;
                elsif (rx_t_rate="0110") then
                    vid_std_out := vidStd_1080p_29;
                elsif (rx_t_rate="0111") then
                    vid_std_out := vidStd_1080p_30;
                else
                    vid_std_out := (others=>'0');
                end if;
            elsif (rx_t_family="0001") then -- 720p
                if (rx_t_rate="0010") then
                    vid_std_out := vidStd_720p_23;
                elsif (rx_t_rate="0011") then
                    vid_std_out := vidStd_720p_24;
                elsif (rx_t_rate="0101") then
                    vid_std_out := vidStd_720p_25;
                elsif (rx_t_rate="0110") then
                    vid_std_out := vidStd_720p_29;
                elsif (rx_t_rate="0111") then
                    vid_std_out := vidStd_720p_30;
                elsif (rx_t_rate="1001") then
                    vid_std_out := vidStd_720p_50;
                elsif (rx_t_rate="1010") then
                    vid_std_out := vidStd_720p_59;
                elsif (rx_t_rate="1011") then
                    vid_std_out := vidStd_720p_60;
                else
                    vid_std_out := (others=>'0');
                end if;
            else
                vid_std_out := (others=>'0');
            end if;
        elsif (rx_mode_det(2)='1') then    -- 3G
            if (rx_t_family="0000" and rx_t_rate="1001") then
                vid_std_out := vidStd_1080p_50;
            elsif (rx_t_family="0000" and rx_t_rate="1010") then
                vid_std_out := vidStd_1080p_59;
            elsif (rx_t_family="0000" and rx_t_rate="1011") then
                vid_std_out := vidStd_1080p_60;
            else
                vid_std_out := (others=>'0');
            end if;
        elsif (rx_mode_det(3)='1') then    -- 6G
            if (rx_t_family="0000" and rx_t_rate="0010") then
                vid_std_out := vidStd_2160p_23;
            elsif (rx_t_family="0000" and rx_t_rate="0011") then
                vid_std_out := vidStd_2160p_24;
            elsif (rx_t_family="0000" and rx_t_rate="0101") then
                vid_std_out := vidStd_2160p_25;
            elsif (rx_t_family="0000" and rx_t_rate="0110") then
                vid_std_out := vidStd_2160p_29;
            elsif (rx_t_family="0000" and rx_t_rate="0111") then
                vid_std_out := vidStd_2160p_30;
            else
                vid_std_out := (others=>'0');
            end if;
        elsif (rx_mode_det(4)='1') then    -- 12G
            if (rx_t_family="0000" and rx_t_rate="1001") then
                vid_std_out := vidStd_2160p_50;
            elsif (rx_t_family="0000" and rx_t_rate="1010") then
                vid_std_out := vidStd_2160p_59;
            elsif (rx_t_family="0000" and rx_t_rate="1011") then
                vid_std_out := vidStd_2160p_60;
            else
                vid_std_out := (others=>'0');
            end if;
        else
            vid_std_out := (others=>'0');
        end if;
        return vid_std_out;
    end std_conv_xilinx_to_4k;
      
end smpte_pkg_conv;
