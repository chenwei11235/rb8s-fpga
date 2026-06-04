library iEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.smpte_4k_pkg.all;

package st2022_6_pkg is
              
    function get_packet_num_per_frame   ( vid_std : std_logic_vector(8 downto 0)) return std_logic_vector;
    function get_last_packet_size_byte  ( vid_std : std_logic_vector(8 downto 0)) return std_logic_vector;
    function get_last_packet_data_num   ( vid_std : std_logic_vector(8 downto 0)) return std_logic_vector;
    function get_st2022_frame           ( vid_std : std_logic_vector(8 downto 0)) return std_logic_vector;
    function get_st2022_frate           ( vid_std : std_logic_vector(8 downto 0)) return std_logic_vector;
    function get_st2022_clock_freq      ( vid_std : std_logic_vector(8 downto 0)) return std_logic_vector;
    function get_smpte_std              ( st2022_std: std_logic_vector(11 downto 0)) return std_logic_vector;

end st2022_6_pkg;

-- ----------------------------------------------------------------------
--  Functions are delcared above but get defined here
-- ----------------------------------------------------------------------
package body st2022_6_pkg is
    
    -- normal packet length is 1376(Byte)x8= 11008 bits
    -- packet number for one video frame = roundup (full size /normal packet length)
    function get_packet_num_per_frame( 
        vid_std : std_logic_vector(8 downto 0)
    )
    return std_logic_vector is
        variable packet_num_per_frame   : std_logic_vector(12 downto 0);
    begin
        case vid_std is
        when vidStd_SD_625      => packet_num_per_frame := conv_std_logic_vector(982,13);
        when vidStd_SD_525      => packet_num_per_frame := conv_std_logic_vector(819,13);
        when vidStd_720p_23     => packet_num_per_frame := conv_std_logic_vector(5621,13);
        when vidStd_720p_24     => packet_num_per_frame := conv_std_logic_vector(5621,13);
        when vidStd_720p_25     => packet_num_per_frame := conv_std_logic_vector(5397,13);
        when vidStd_720p_29     => packet_num_per_frame := conv_std_logic_vector(4497,13);
        when vidStd_720p_30     => packet_num_per_frame := conv_std_logic_vector(4497,13);
        when vidStd_720p_50     => packet_num_per_frame := conv_std_logic_vector(2699,13);
        when vidStd_720p_59     => packet_num_per_frame := conv_std_logic_vector(2249,13);
        when vidStd_720p_60     => packet_num_per_frame := conv_std_logic_vector(2249,13);
        when vidStd_1080i_50    => packet_num_per_frame := conv_std_logic_vector(5397,13);
        when vidStd_1080i_59    => packet_num_per_frame := conv_std_logic_vector(4497,13);
        when vidStd_1080i_60    => packet_num_per_frame := conv_std_logic_vector(4497,13);
        when vidStd_1080psf_23  => packet_num_per_frame := conv_std_logic_vector(5621,13);
        when vidStd_1080psf_24  => packet_num_per_frame := conv_std_logic_vector(5621,13);
        when vidStd_1080p_23    => packet_num_per_frame := conv_std_logic_vector(5621,13);
        when vidStd_1080p_24    => packet_num_per_frame := conv_std_logic_vector(5621,13);
        when vidStd_1080p_25    => packet_num_per_frame := conv_std_logic_vector(5397,13);
        when vidStd_1080p_29    => packet_num_per_frame := conv_std_logic_vector(4497,13);
        when vidStd_1080p_30    => packet_num_per_frame := conv_std_logic_vector(4497,13);
        when vidStd_1080p_50    => packet_num_per_frame := conv_std_logic_vector(5397,13);
        when vidStd_1080p_59    => packet_num_per_frame := conv_std_logic_vector(4497,13);
        when vidStd_1080p_60    => packet_num_per_frame := conv_std_logic_vector(4497,13);
        when others             => packet_num_per_frame := conv_std_logic_vector(0,13);
        end case;
        return packet_num_per_frame;
    end get_packet_num_per_frame;
    
    -- byte number for the last packet of one video frame (should be integer of 4 to aligned to 32b)
    function get_last_packet_size_byte( 
        vid_std : std_logic_vector(8 downto 0)
    )
        return std_logic_vector is
        variable last_packet_size_bytes   : std_logic_vector(10 downto 0);
        begin
        case vid_std is
        when vidStd_SD_625      => last_packet_size_bytes := conv_std_logic_vector(144,11);
        when vidStd_SD_525      => last_packet_size_bytes := conv_std_logic_vector(556,11);
        when vidStd_720p_23     => last_packet_size_bytes := conv_std_logic_vector(1256,11);
        when vidStd_720p_24     => last_packet_size_bytes := conv_std_logic_vector(1256,11);
        when vidStd_720p_25     => last_packet_size_bytes := conv_std_logic_vector(104,11);
        when vidStd_720p_29     => last_packet_size_bytes := conv_std_logic_vector(1004,11);
        when vidStd_720p_30     => last_packet_size_bytes := conv_std_logic_vector(1004,11);
        when vidStd_720p_50     => last_packet_size_bytes := conv_std_logic_vector(52,11);
        when vidStd_720p_59     => last_packet_size_bytes := conv_std_logic_vector(504,11);
        when vidStd_720p_60     => last_packet_size_bytes := conv_std_logic_vector(504,11);
        when vidStd_1080i_50    => last_packet_size_bytes := conv_std_logic_vector(104,11);
        when vidStd_1080i_59    => last_packet_size_bytes := conv_std_logic_vector(1004,11);
        when vidStd_1080i_60    => last_packet_size_bytes := conv_std_logic_vector(1004,11);
        when vidStd_1080psf_23  => last_packet_size_bytes := conv_std_logic_vector(1256,11);
        when vidStd_1080psf_24  => last_packet_size_bytes := conv_std_logic_vector(1256,11);
        when vidStd_1080p_23    => last_packet_size_bytes := conv_std_logic_vector(1256,11);
        when vidStd_1080p_24    => last_packet_size_bytes := conv_std_logic_vector(1256,11);
        when vidStd_1080p_25    => last_packet_size_bytes := conv_std_logic_vector(104,11);
        when vidStd_1080p_29    => last_packet_size_bytes := conv_std_logic_vector(1004,11);
        when vidStd_1080p_30    => last_packet_size_bytes := conv_std_logic_vector(1004,11);
        when vidStd_1080p_50    => last_packet_size_bytes := conv_std_logic_vector(104,11);
        when vidStd_1080p_59    => last_packet_size_bytes := conv_std_logic_vector(1004,11);
        when vidStd_1080p_60    => last_packet_size_bytes := conv_std_logic_vector(1004,11);
        when others             => last_packet_size_bytes := conv_std_logic_vector(0,11);
        end case;
        return last_packet_size_bytes;
    end get_last_packet_size_byte;    
    
    -- data (64b) number for the last packet of one video frame
    function get_last_packet_data_num( 
        vid_std : std_logic_vector(8 downto 0)
    )
        return std_logic_vector is
        variable last_packet_data_num   : std_logic_vector(7 downto 0);
        begin
        case vid_std is
        when vidStd_SD_625      => last_packet_data_num := conv_std_logic_vector(18,8);
        when vidStd_SD_525      => last_packet_data_num := conv_std_logic_vector(70,8);
        when vidStd_720p_23     => last_packet_data_num := conv_std_logic_vector(157,8);
        when vidStd_720p_24     => last_packet_data_num := conv_std_logic_vector(157,8);
        when vidStd_720p_25     => last_packet_data_num := conv_std_logic_vector(13,8);
        when vidStd_720p_29     => last_packet_data_num := conv_std_logic_vector(126,8);
        when vidStd_720p_30     => last_packet_data_num := conv_std_logic_vector(126,8);
        when vidStd_720p_50     => last_packet_data_num := conv_std_logic_vector(7,8);
        when vidStd_720p_59     => last_packet_data_num := conv_std_logic_vector(63,8);
        when vidStd_720p_60     => last_packet_data_num := conv_std_logic_vector(63,8);
        when vidStd_1080i_50    => last_packet_data_num := conv_std_logic_vector(13,8);
        when vidStd_1080i_59    => last_packet_data_num := conv_std_logic_vector(126,8);
        when vidStd_1080i_60    => last_packet_data_num := conv_std_logic_vector(126,8);
        when vidStd_1080psf_23  => last_packet_data_num := conv_std_logic_vector(157,8);
        when vidStd_1080psf_24  => last_packet_data_num := conv_std_logic_vector(157,8);
        when vidStd_1080p_23    => last_packet_data_num := conv_std_logic_vector(157,8);
        when vidStd_1080p_24    => last_packet_data_num := conv_std_logic_vector(157,8);
        when vidStd_1080p_25    => last_packet_data_num := conv_std_logic_vector(13,8);
        when vidStd_1080p_29    => last_packet_data_num := conv_std_logic_vector(126,8);
        when vidStd_1080p_30    => last_packet_data_num := conv_std_logic_vector(126,8);
        when vidStd_1080p_50    => last_packet_data_num := conv_std_logic_vector(13,8);
        when vidStd_1080p_59    => last_packet_data_num := conv_std_logic_vector(126,8);
        when vidStd_1080p_60    => last_packet_data_num := conv_std_logic_vector(126,8);
        when others             => last_packet_data_num := conv_std_logic_vector(0,8);
        end case;
        return last_packet_data_num;
    end get_last_packet_data_num;

    -- st2022-6 frame code
    function get_st2022_frame( 
        vid_std : std_logic_vector(8 downto 0)
    )
        return std_logic_vector is
        variable frame   : std_logic_vector(7 downto 0);
        begin
        case vid_std is
        when vidStd_SD_625      => frame := x"10";
        when vidStd_SD_525      => frame := x"11";
        when vidStd_720p_23     => frame := x"30";
        when vidStd_720p_24     => frame := x"30";
        when vidStd_720p_25     => frame := x"30";
        when vidStd_720p_29     => frame := x"30";
        when vidStd_720p_30     => frame := x"30";
        when vidStd_720p_50     => frame := x"30";
        when vidStd_720p_59     => frame := x"30";
        when vidStd_720p_60     => frame := x"30";
        when vidStd_1080i_50    => frame := x"20";
        when vidStd_1080i_59    => frame := x"20";
        when vidStd_1080i_60    => frame := x"20";
        when vidStd_1080psf_23  => frame := x"22";
        when vidStd_1080psf_24  => frame := x"22";
        when vidStd_1080p_23    => frame := x"21";
        when vidStd_1080p_24    => frame := x"21";
        when vidStd_1080p_25    => frame := x"21";
        when vidStd_1080p_29    => frame := x"21";
        when vidStd_1080p_30    => frame := x"21";
        when vidStd_1080p_50    => frame := x"21";
        when vidStd_1080p_59    => frame := x"21";
        when vidStd_1080p_60    => frame := x"21";
        when others             => frame := x"00";
        end case;
        return frame;
    end get_st2022_frame;

    -- st2022-6 frate
    function get_st2022_frate( 
        vid_std : std_logic_vector(8 downto 0)
    )
        return std_logic_vector is
        variable frate   : std_logic_vector(7 downto 0);
        begin
        case vid_std is
        when vidStd_SD_625      => frate := x"18";
        when vidStd_SD_525      => frate := x"17";
        when vidStd_720p_23     => frate := x"1B";
        when vidStd_720p_24     => frate := x"1A";
        when vidStd_720p_25     => frate := x"18";
        when vidStd_720p_29     => frate := x"17";
        when vidStd_720p_30     => frate := x"16";
        when vidStd_720p_50     => frate := x"12";
        when vidStd_720p_59     => frate := x"11";
        when vidStd_720p_60     => frate := x"10";
        when vidStd_1080i_50    => frate := x"18";
        when vidStd_1080i_59    => frate := x"17";
        when vidStd_1080i_60    => frate := x"16";
        when vidStd_1080psf_23  => frate := x"1B";
        when vidStd_1080psf_24  => frate := x"1A";
        when vidStd_1080p_23    => frate := x"1B";
        when vidStd_1080p_24    => frate := x"1A";
        when vidStd_1080p_25    => frate := x"18";
        when vidStd_1080p_29    => frate := x"17";
        when vidStd_1080p_30    => frate := x"16";
        when vidStd_1080p_50    => frate := x"12";
        when vidStd_1080p_59    => frate := x"11";
        when vidStd_1080p_60    => frate := x"10";
        when others             => frate := x"00";
        end case;
        return frate;
    end get_st2022_frate;
    
    -- st2022-6 clock frequency
    function get_st2022_clock_freq( 
        vid_std : std_logic_vector(8 downto 0)
    )
        return std_logic_vector is
        variable clock_freq : std_logic_vector(3 downto 0);
        begin
        case vid_std is
        when vidStd_SD_625      => clock_freq := x"1";
        when vidStd_SD_525      => clock_freq := x"1";
        when vidStd_720p_23     => clock_freq := x"3";
        when vidStd_720p_24     => clock_freq := x"2";
        when vidStd_720p_25     => clock_freq := x"2";
        when vidStd_720p_29     => clock_freq := x"3";
        when vidStd_720p_30     => clock_freq := x"2";
        when vidStd_720p_50     => clock_freq := x"2";
        when vidStd_720p_59     => clock_freq := x"3";
        when vidStd_720p_60     => clock_freq := x"2";
        when vidStd_1080i_50    => clock_freq := x"2";
        when vidStd_1080i_59    => clock_freq := x"3";
        when vidStd_1080i_60    => clock_freq := x"2";
        when vidStd_1080psf_23  => clock_freq := x"3";
        when vidStd_1080psf_24  => clock_freq := x"2";
        when vidStd_1080p_23    => clock_freq := x"3";
        when vidStd_1080p_24    => clock_freq := x"2";
        when vidStd_1080p_25    => clock_freq := x"2";
        when vidStd_1080p_29    => clock_freq := x"3";
        when vidStd_1080p_30    => clock_freq := x"2";
        when vidStd_1080p_50    => clock_freq := x"4";
        when vidStd_1080p_59    => clock_freq := x"5";
        when vidStd_1080p_60    => clock_freq := x"4";
        when others             => clock_freq := x"1";
        end case;
        return clock_freq;
    end get_st2022_clock_freq;
    
    
    -- convert st2022-6 standard back to 8 bits style
    function get_smpte_std( 
        st2022_std : std_logic_vector(11 downto 0)
    )
        return std_logic_vector is
        variable smpte_std   : std_logic_vector(8 downto 0);
        begin
        case st2022_std is
        when x"108" => smpte_std := vidStd_SD_625;
        when x"117" => smpte_std := vidStd_SD_525;
        when x"30B" => smpte_std := vidStd_720p_23;
        when x"30A" => smpte_std := vidStd_720p_24;
        when x"308" => smpte_std := vidStd_720p_25;
        when x"307" => smpte_std := vidStd_720p_29;
        when x"306" => smpte_std := vidStd_720p_30;
        when x"302" => smpte_std := vidStd_720p_50;
        when x"301" => smpte_std := vidStd_720p_59;
        when x"300" => smpte_std := vidStd_720p_60;
        when x"208" => smpte_std := vidStd_1080i_50;
        when x"207" => smpte_std := vidStd_1080i_59;
        when x"206" => smpte_std := vidStd_1080i_60;
        when x"22B" => smpte_std := vidStd_1080psf_23;
        when x"22A" => smpte_std := vidStd_1080psf_24;
        when x"21B" => smpte_std := vidStd_1080p_23;
        when x"21A" => smpte_std := vidStd_1080p_24;
        when x"218" => smpte_std := vidStd_1080p_25;
        when x"217" => smpte_std := vidStd_1080p_29;
        when x"216" => smpte_std := vidStd_1080p_30;
        when x"212" => smpte_std := vidStd_1080p_50;
        when x"211" => smpte_std := vidStd_1080p_59;
        when x"210" => smpte_std := vidStd_1080p_60;
        when others  => smpte_std := "000000000";
        end case;
        return smpte_std;
    end get_smpte_std;
                                         
end st2022_6_pkg;
