library iEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

package smpteHD3g_pkg is
    -- Define datatype to be used throughout
    subtype vidStd_type is std_logic_vector( 7 downto 0 );
    -- Video standard definitions
    -- D(0) = frame rate indication (1=M, 0=M/1.001)
    -- D(6) = 3Gb Rate indication -> (obtained by 2x the video frame rate or Dual Link)
    -- D(7) = Dual Link indication -> (obtained by 2 channels of video of Std D5..D0)  

    -- Functions to test above mentioned properties of vidStd, return True or False
    function vidStd_is_rate_3Gb        ( vid_std : vidStd_type ) return std_logic;
    function vidStd_is_rate_HD         ( vid_std : vidStd_type ) return std_logic;
    function vidStd_is_rate_SD         ( vid_std : vidStd_type ) return std_logic;
    function vidStd_is_dual_link       ( vid_std : vidStd_type ) return std_logic;
    function vidStd_is_framerate_whole ( vid_std : vidStd_type ) return std_logic;
    
    --------------------------------------------------------------------
    -- Catogeries of Video Standards
    --------------------------------------------------------------------
    function get_vid_std_i          ( vid_std : vidStd_type ) return std_logic;
    function get_vid_std_resolution ( vid_std : vidStd_type ) return std_logic_vector;
    
    --------------------------------------------------------------------
    -- Video Associated Parameters
    --------------------------------------------------------------------
    function field2_line_number( 
        vid_std : vidStd_type;
        line    : std_logic_vector(10 downto 0)
    )
    return std_logic_vector;
    function get_frame_line_num     ( vid_std : vidStd_type) return std_logic_vector;
    function get_line_smpl_num      ( vid_std : vidStd_type) return std_logic_vector;
    function get_act_smpl_num       ( vid_std : vidStd_type) return std_logic_vector;
    function get_frame_start_line   ( vid_std : vidStd_type) return std_logic_vector;
    function get_field1_v_up_line   ( vid_std : vidStd_type) return std_logic_vector;
    function get_field2_v_up_line   ( vid_std : vidStd_type) return std_logic_vector;
    function get_field1_v_dn_line   ( vid_std : vidStd_type) return std_logic_vector;
    function get_field2_v_dn_line   ( vid_std : vidStd_type) return std_logic_vector;
    function get_frame_f_up_line   ( vid_std : vidStd_type) return std_logic_vector;
    function get_frame_f_dn_line   ( vid_std : vidStd_type) return std_logic_vector;
    
    -- 3Gb rates
    constant vidStd_1080p_60        : vidStd_type := "01000111"; -- 0x47
    constant vidStd_1080p_59        : vidStd_type := "01000110"; -- 0x46
    constant vidStd_1080p_50        : vidStd_type := "01000001"; -- 0x41
    constant vidStd_1080p_50_295M   : vidStd_type := "01001101"; -- 0x4D

    -- Dual Link 3Gb rates
    constant vidStd_1080p_DL_60     : vidStd_type := "11001111"; -- 0xCF
    constant vidStd_1080p_DL_59     : vidStd_type := "11001110"; -- 0xCE
    constant vidStd_1080p_DL_50     : vidStd_type := "11001001"; -- 0xC9
    constant vidStd_1080p_DL_50_295M: vidStd_type := "11001101"; -- 0xCD

    -- HD 1.5G rates
    constant vidStd_1035i_30        : vidStd_type := "00001011"; -- 0x0B 
    constant vidStd_1035i_29        : vidStd_type := "00001010"; -- 0x0A
    constant vidStd_1080i_30        : vidStd_type := "00001111"; -- 0x0F
    constant vidStd_1080i_29        : vidStd_type := "00001110"; -- 0x0E
    constant vidStd_1080i_25        : vidStd_type := "00001001"; -- 0x09
    constant vidStd_1080i_25_295M   : vidStd_type := "00001101"; -- 0x0D
    constant vidStd_1080p_30        : vidStd_type := "00000111"; -- 0x07
    constant vidStd_1080p_29        : vidStd_type := "00000110"; -- 0x06
    constant vidStd_1080p_25        : vidStd_type := "00000001"; -- 0x01
    constant vidStd_1080p_24        : vidStd_type := "00000101"; -- 0x05
    constant vidStd_1080p_23        : vidStd_type := "00000100"; -- 0x04
    constant vidStd_1080psf_30      : vidStd_type := "00011101"; -- 0x1D
    constant vidStd_1080psf_29      : vidStd_type := "00011100"; -- 0x1C
    constant vidStd_1080psf_25      : vidStd_type := "00011111"; -- 0x1F
    constant vidStd_1080psf_24      : vidStd_type := "00010101"; -- 0x15
    constant vidStd_1080psf_23      : vidStd_type := "00010100"; -- 0x14
    constant vidStd_720p_60         : vidStd_type := "00000011"; -- 0x03
    constant vidStd_720p_59         : vidStd_type := "00000010"; -- 0x02
    constant vidStd_720p_50         : vidStd_type := "00010011"; -- 0x13
    constant vidStd_720p_30         : vidStd_type := "00010111"; -- 0x17
    constant vidStd_720p_29         : vidStd_type := "00010110"; -- 0x16
    constant vidStd_720p_25         : vidStd_type := "00011001"; -- 0x19
    constant vidStd_720p_24         : vidStd_type := "00011011"; -- 0x1B
    constant vidStd_720p_23         : vidStd_type := "00011010"; -- 0x1A

    -- 540Mb rates
    constant vidStd_480p_59         : vidStd_type := "00110000"; -- 0x30
    constant vidStd_576p_50         : vidStd_type := "00110001"; -- 0x31

    --SD rates
    constant vidStd_SD_525          : vidStd_type := "00010000"; -- 0x10
    constant vidStd_SD_625          : vidStd_type := "00010001"; -- 0x11

    constant vidStd_unknown         : vidStd_type := "00000000"; -- 0x00
    constant vidStd_auto            : vidStd_type := "00000000"; -- 0x00

    -- The following are not actual standards but are required for the FRC
    constant vidStd_SD_487p_50      : vidStd_type := "00110011"; -- 0x33 --
    constant vidStd_SD_480p_50      : vidStd_type := "00110011"; -- 0x33 
    constant vidStd_SD_576p_59      : vidStd_type := "00110010"; -- 0x32
    constant vidStd_SD_480p_23      : vidStd_type := "00110100"; -- 0x34 
    constant vidStd_SD_576p_23      : vidStd_type := "00110110"; -- 0x36 
    constant vidStd_SD_480p_29      : vidStd_type := "00111000"; -- 0x38 
    constant vidStd_SD_576p_29      : vidStd_type := "00111010"; -- 0x3A 

    --
    -- Audio packet word definitions
    --

    -- Preamble Words
    constant ADF1       : std_logic_vector(9 downto 0)  := "0000000000"; -- 0x000
    constant ADF2       : std_logic_vector(9 downto 0)  := "1111111111"; -- 0x3FF
    constant ADF3       : std_logic_vector(9 downto 0)  := "1111111111"; -- 0x3FF

    -- Data Count (data packet, control packet)
    constant DC_DP      : std_logic_vector(9 downto 0)  := "1000011000"; -- Data Packet Data Count (0x218)
    constant DC_CP      : std_logic_vector(9 downto 0)  := "0100001011"; -- Control Packet Data Count (0x10B)

    -- Control Packet DID Words
    constant G1DID_CP   : std_logic_vector(9 downto 0)  := "0111100011"; -- 0x1E3
    constant G2DID_CP   : std_logic_vector(9 downto 0)  := "1011100010"; -- 0x2E2
    constant G3DID_CP   : std_logic_vector(9 downto 0)  := "1011100001"; -- 0x2E1
    constant G4DID_CP   : std_logic_vector(9 downto 0)  := "0111100000"; -- 0x1E0

    -- Data Packet DID Words
    constant G1DID_DP   : std_logic_vector(9 downto 0)  := "1011100111"; -- 0x2E7
    constant G2DID_DP   : std_logic_vector(9 downto 0)  := "0111100110"; -- 0x1E6
    constant G3DID_DP   : std_logic_vector(9 downto 0)  := "0111100101"; -- 0x1E5
    constant G4DID_DP   : std_logic_vector(9 downto 0)  := "1011100100"; -- 0x2E4

    -- Sampling Rate Codes
    constant SR_48K     : std_logic_vector(2 downto 0)  := "000";
    constant SR_44_1K   : std_logic_vector(2 downto 0)  := "001";
    constant SR_32K     : std_logic_vector(2 downto 0)  := "010";
    constant SR_FREERUN : std_logic_vector(2 downto 0)  := "111";
    constant SR_NA      : std_logic_vector(2 downto 0)  := "110";

    -- TRS defines
    constant TRS1       : std_logic_vector(9 downto 0)  := "1111111111"; -- 0x3FF
    constant TRS2       : std_logic_vector(9 downto 0)  := "0000000000"; -- 0x000
    constant TRS3       : std_logic_vector(9 downto 0)  := "0000000000"; -- 0x000

    -- Code word limits
    constant CODEWORD_MIN   : std_logic_vector(9 downto 0) := "0000000100"; -- 0x004
    constant CODEWORD_MAX   : std_logic_vector(9 downto 0) := "1111111011"; -- 0x3FC
end smpteHD3g_pkg;

-- ----------------------------------------------------------------------
--  Functions are delcared above but get defined here
-- ----------------------------------------------------------------------
package body smpteHD3g_pkg is
    -- Video standard definitions
    -- D(0) = frame rate indication (1=M, 0=M/1.001)
    -- D(6) = 3Gb Rate indication -> (obtained by 2x the video frame rate or Dual Link)
    -- D(7) = Dual Link indication -> (obtained by 2 channels of video of Std D5..D0)  

    -- Test for 3Gb rate is based simply on a bit
    function vidStd_is_rate_3Gb(vid_std : vidStd_type ) return std_logic is
    begin
        return vid_std(6);
    end vidStd_is_rate_3Gb;

    -- HD rate test is complex due to how standards are defined
    function vidStd_is_rate_HD(vid_std : vidStd_type ) return std_logic is
    begin
        if vid_std(7 downto 5) = "000" and vid_std(4 downto 0) /= "00000" and vid_std(4 downto 1) /= "1000" then
            return '1';
        else
            return '0';
        end if;
    end vidStd_is_rate_HD;

    -- There are only two cases for SD, with bottom bit differing
    function vidStd_is_rate_SD(vid_std : vidStd_type ) return std_logic is
    begin
        if vid_std(7 downto 1) = "0001000" then
            return '1';
        else
            return '0';
        end if;
    end vidStd_is_rate_SD;

    -- Dual link is indicated by a dedicated bit
    function vidStd_is_dual_link(vid_std : vidStd_type ) return std_logic is
    begin
        return vid_std(7);
    end vidStd_is_dual_link;

    -- Whole frame rate is indicated by a dedicated bit
    -- Whole frame rate is one that is not based on 1/1.001
    -- NOTE, that for 3Gb and HD this indicates whether to use 1/1.001 pixel clock, while SD always runs off
    --       of exactly 27.0MHz
    function vidStd_is_framerate_whole( vid_std : vidStd_type ) return std_logic is
    begin
        return vid_std(0);
    end vidStd_is_framerate_whole;
    
    --------------------------------------------------------------------
    -- Catogeries of Video Standards
    --------------------------------------------------------------------
    function get_vid_std_i( 
        vid_std : vidStd_type
    )
    return std_logic is
        variable std_i  : std_logic;
    begin
        if (vid_std=vidStd_SD_625 or vid_std=vidStd_SD_525 or 
            vid_std=vidStd_1080i_30 or vid_std=vidStd_1080i_29  or vid_std=vidStd_1080i_25 or
            vid_std=vidStd_1080psf_30 or vid_std=vidStd_1080psf_29  or vid_std=vidStd_1080psf_25 or
            vid_std=vidStd_1080psf_24 or vid_std=vidStd_1080psf_23) then
            std_i   := '1';
        else
            std_i   := '0';
        end if;
        return std_i;
    end get_vid_std_i;
    
    function get_vid_std_resolution(
        vid_std : vidStd_type
    )
    return std_logic_vector is
        variable vid_std_resl   : std_logic_vector(4 downto 0);
    begin
        if (vid_std=vidStd_SD_625) then
            vid_std_resl    := "00001";
        elsif (vid_std=vidStd_SD_525) then
            vid_std_resl    := "00010";
        elsif (vid_std=vidStd_720p_60 or vid_std=vidStd_720p_59  or vid_std=vidStd_720p_50 or
               vid_std=vidStd_720p_30 or vid_std=vidStd_720p_29  or vid_std=vidStd_720p_25 or
               vid_std=vidStd_720p_24 or vid_std=vidStd_720p_23) then
            vid_std_resl    := "00100";
        elsif (vid_std=vidStd_1080p_60 or vid_std=vidStd_1080p_59  or vid_std=vidStd_1080p_50 or
               vid_std=vidStd_1080p_30 or vid_std=vidStd_1080p_29  or vid_std=vidStd_1080p_25 or
               vid_std=vidStd_1080p_24 or vid_std=vidStd_1080p_23) then
            vid_std_resl    := "01000";
        else
            vid_std_resl    := "10000";
        end if;
        return vid_std_resl;
    end get_vid_std_resolution;
        
    --------------------------------------------------------------------
    -- Video Associated Parameters
    --------------------------------------------------------------------
    -- Get line number of Field 2 for interlace video standard
    function field2_line_number( 
        vid_std : vidStd_type;
        line    : std_logic_vector(10 downto 0)
    )
    return std_logic_vector is
        variable line_field2    : std_logic_vector(10 downto 0);
    begin
        if (vid_std=vidStd_SD_525) then
            if (line>=conv_std_logic_vector(264,11)) then
                line_field2 := line - conv_std_logic_vector(264,11) + '1';
            else
                line_field2 := (others=>'0');
            end if;
        elsif (vid_std=vidStd_SD_625) then
            if (line>=conv_std_logic_vector(314,11)) then
                line_field2 := line - conv_std_logic_vector(314,11) + '1';
            else
                line_field2 := (others=>'0');
            end if;
        elsif (vid_std=vidStd_1080i_30 or vid_std=vidStd_1080i_29 or vid_std=vidStd_1080i_25 or
               vid_std=vidStd_1080psf_30 or vid_std=vidStd_1080psf_29 or vid_std=vidStd_1080psf_25 or 
               vid_std=vidStd_1080psf_24 or vid_std=vidStd_1080psf_23) then
            if (line>=conv_std_logic_vector(564,11)) then
                line_field2 := line - conv_std_logic_vector(564,11) + '1';
            else
                line_field2 := (others=>'0');
            end if;
        else
            line_field2 := (others=>'0');
        end if;
        return line_field2;
    end field2_line_number;
    
    -- Get the line number of the whole frame
    function get_frame_line_num( 
        vid_std : vidStd_type
    )
    return std_logic_vector is
        variable line_number    : std_logic_vector(10 downto 0);
    begin
        if (vid_std=vidStd_SD_625) then
            line_number     := conv_std_logic_vector(625,11);
        elsif (vid_std=vidStd_SD_525) then
            line_number     := conv_std_logic_vector(525,11);
        elsif (vid_std=vidStd_720p_60 or vid_std=vidStd_720p_59 or vid_std=vidStd_720p_50 or
               vid_std=vidStd_720p_30 or vid_std=vidStd_720p_29 or vid_std=vidStd_720p_25 or 
               vid_std=vidStd_720p_24 or vid_std=vidStd_720p_23) then
            line_number     := conv_std_logic_vector(750,11);
        else
            line_number     := conv_std_logic_vector(1125,11);
        end if;
        return line_number;
    end get_frame_line_num;
    
    -- Get the sample number of the whole line
    function get_line_smpl_num( 
        vid_std : vidStd_type
    )
    return std_logic_vector is
        variable sample_number  : std_logic_vector(12 downto 0);
    begin
        if (vid_std=vidStd_SD_625) then
            sample_number   := conv_std_logic_vector(1728,13);
        elsif (vid_std=vidStd_SD_525) then
            sample_number   := conv_std_logic_vector(1716,13);
        elsif (vid_std=vidStd_1080i_25 or vid_std=vidStd_1080psf_25  or 
               vid_std=vidStd_1080p_25  or vid_std=vidStd_1080p_50  or vid_std=vidStd_1080p_DL_50) then
            sample_number   := conv_std_logic_vector(2640,13);
        elsif (vid_std=vidStd_1080p_24 or vid_std=vidStd_1080p_23  or 
               vid_std=vidStd_1080psf_24  or vid_std=vidStd_1080psf_23) then
            sample_number   := conv_std_logic_vector(2750,13);
        elsif (vid_std=vidStd_720p_60 or vid_std=vidStd_720p_59) then
            sample_number   := conv_std_logic_vector(1650,13);
        elsif (vid_std=vidStd_720p_50) then
            sample_number   := conv_std_logic_vector(1980,13);
        elsif (vid_std=vidStd_720p_30 or vid_std=vidStd_720p_29) then
            sample_number   := conv_std_logic_vector(3300,13);
        elsif (vid_std=vidStd_720p_25) then
            sample_number   := conv_std_logic_vector(3960,13);
        elsif (vid_std=vidStd_720p_24 or vid_std=vidStd_720p_23) then
            sample_number   := conv_std_logic_vector(4125,13);
        else
            sample_number   := conv_std_logic_vector(2200,13);
        end if;
        return sample_number;
    end get_line_smpl_num;
    
    -- Get the sample number of the active video area
    function get_act_smpl_num( 
        vid_std : vidStd_type
    )
    return std_logic_vector is
        variable sample_number  : std_logic_vector(12 downto 0);
    begin
        if (vid_std=vidStd_SD_625 or vid_std=vidStd_SD_525) then
            sample_number   := conv_std_logic_vector(1440,13);
        elsif (vid_std=vidStd_720p_60 or vid_std=vidStd_720p_59 or vid_std=vidStd_720p_50 or
               vid_std=vidStd_720p_30 or vid_std=vidStd_720p_29 or vid_std=vidStd_720p_25 or 
               vid_std=vidStd_720p_24 or vid_std=vidStd_720p_23) then
            sample_number   := conv_std_logic_vector(1280,13);
        else
            sample_number   := conv_std_logic_vector(1920,13);
        end if;
        return sample_number;
    end get_act_smpl_num;    
    
    -- Get the Frame Start Line (Falling Edge of V, in Field 2 for interlace standard)
    --     {** vid_frm_header  <= v_bit_up and (not (f_bit xor vid_std_i)); **}
    function get_frame_start_line( 
        vid_std : vidStd_type
    )
    return std_logic_vector is
        variable line_number    : std_logic_vector(10 downto 0);
    begin
        if (vid_std=vidStd_SD_625) then
            line_number := conv_std_logic_vector(624,11);
        elsif (vid_std=vidStd_SD_525) then
            line_number := conv_std_logic_vector(1,11);
        elsif (vid_std=vidStd_1080i_30 or vid_std=vidStd_1080i_29  or vid_std=vidStd_1080i_25 or
               vid_std=vidStd_1080psf_30 or vid_std=vidStd_1080psf_29  or vid_std=vidStd_1080psf_25 or
               vid_std=vidStd_1080psf_24 or vid_std=vidStd_1080psf_23) then
            line_number := conv_std_logic_vector(1124,11);
        elsif (vid_std=vidStd_1080p_60 or vid_std=vidStd_1080p_59 or vid_std=vidStd_1080p_50 or 
               vid_std=vidStd_1080p_30 or vid_std=vidStd_1080p_29 or vid_std=vidStd_1080p_25 or
               vid_std=vidStd_1080p_24 or vid_std=vidStd_1080p_23) then
            line_number := conv_std_logic_vector(1122,11);
        else
            line_number := conv_std_logic_vector(746,11);
        end if;
        return line_number;
    end get_frame_start_line;
    
    -- Get the Field 1 V Bit Rising Edge Line
    function get_field1_v_up_line( 
        vid_std : vidStd_type
    )
    return std_logic_vector is
        variable line_number    : std_logic_vector(10 downto 0);
    begin
        if (vid_std=vidStd_SD_625) then
            line_number := conv_std_logic_vector(311,11);
        elsif (vid_std=vidStd_SD_525) then
            line_number := conv_std_logic_vector(264,11);
        elsif (vid_std=vidStd_1080i_30 or vid_std=vidStd_1080i_29  or vid_std=vidStd_1080i_25 or
               vid_std=vidStd_1080psf_30 or vid_std=vidStd_1080psf_29  or vid_std=vidStd_1080psf_25 or
               vid_std=vidStd_1080psf_24 or vid_std=vidStd_1080psf_23) then
            line_number := conv_std_logic_vector(561,11);
        elsif (vid_std=vidStd_1080p_60 or vid_std=vidStd_1080p_59 or vid_std=vidStd_1080p_50 or 
               vid_std=vidStd_1080p_30 or vid_std=vidStd_1080p_29 or vid_std=vidStd_1080p_25 or
               vid_std=vidStd_1080p_24 or vid_std=vidStd_1080p_23) then
            line_number := conv_std_logic_vector(1122,11);
        else
            line_number := conv_std_logic_vector(746,11);
        end if;
        return line_number;
    end get_field1_v_up_line;

    -- Get the Field 2 V Bit Rising Edge Line
    function get_field2_v_up_line( 
        vid_std : vidStd_type
    )
    return std_logic_vector is
        variable line_number    : std_logic_vector(10 downto 0);
    begin
        if (vid_std=vidStd_SD_625) then
            line_number := conv_std_logic_vector(624,11);
        elsif (vid_std=vidStd_SD_525) then
            line_number := conv_std_logic_vector(1,11);
        elsif (vid_std=vidStd_1080i_30 or vid_std=vidStd_1080i_29  or vid_std=vidStd_1080i_25 or
               vid_std=vidStd_1080psf_30 or vid_std=vidStd_1080psf_29  or vid_std=vidStd_1080psf_25 or
               vid_std=vidStd_1080psf_24 or vid_std=vidStd_1080psf_23) then
            line_number := conv_std_logic_vector(1124,11);
        else
            line_number := conv_std_logic_vector(0,11);
        end if;
        return line_number;
    end get_field2_v_up_line;
    
    -- Get the Field 1 V Bit Falling Edge Line
    function get_field1_v_dn_line( 
        vid_std : vidStd_type
    )
    return std_logic_vector is
        variable line_number    : std_logic_vector(10 downto 0);
    begin
        if (vid_std=vidStd_SD_625) then
            line_number := conv_std_logic_vector(23,11);
        elsif (vid_std=vidStd_SD_525) then
            line_number := conv_std_logic_vector(20,11);
        elsif (vid_std=vidStd_1080i_30 or vid_std=vidStd_1080i_29  or vid_std=vidStd_1080i_25 or
               vid_std=vidStd_1080psf_30 or vid_std=vidStd_1080psf_29  or vid_std=vidStd_1080psf_25 or
               vid_std=vidStd_1080psf_24 or vid_std=vidStd_1080psf_23) then
            line_number := conv_std_logic_vector(21,11);
        elsif (vid_std=vidStd_1080p_60 or vid_std=vidStd_1080p_59 or vid_std=vidStd_1080p_50 or 
               vid_std=vidStd_1080p_30 or vid_std=vidStd_1080p_29 or vid_std=vidStd_1080p_25 or
               vid_std=vidStd_1080p_24 or vid_std=vidStd_1080p_23) then
            line_number := conv_std_logic_vector(42,11);
        else
            line_number := conv_std_logic_vector(26,11);
        end if;
        return line_number;
    end get_field1_v_dn_line;
    
    -- Get the Field 2 V Bit Falling Edge Line
    function get_field2_v_dn_line( 
        vid_std : vidStd_type
    )
    return std_logic_vector is
        variable line_number    : std_logic_vector(10 downto 0);
    begin
        if (vid_std=vidStd_SD_625) then
            line_number := conv_std_logic_vector(336,11);
        elsif (vid_std=vidStd_SD_525) then
            line_number := conv_std_logic_vector(283,11);
        elsif (vid_std=vidStd_1080i_30 or vid_std=vidStd_1080i_29  or vid_std=vidStd_1080i_25 or
               vid_std=vidStd_1080psf_30 or vid_std=vidStd_1080psf_29  or vid_std=vidStd_1080psf_25 or
               vid_std=vidStd_1080psf_24 or vid_std=vidStd_1080psf_23) then
            line_number := conv_std_logic_vector(584,11);
        else
            line_number := conv_std_logic_vector(0,11);
        end if;
        return line_number;
    end get_field2_v_dn_line;
    
    -- Get the F Bit Rising Edge Line
    function get_frame_f_up_line( 
        vid_std : vidStd_type
    )
    return std_logic_vector is
        variable line_number    : std_logic_vector(10 downto 0);
    begin
        if (vid_std=vidStd_SD_625) then
            line_number := conv_std_logic_vector(313,11);
        elsif (vid_std=vidStd_SD_525) then
            line_number := conv_std_logic_vector(266,11);
        elsif (vid_std=vidStd_1080i_30 or vid_std=vidStd_1080i_29  or vid_std=vidStd_1080i_25 or
               vid_std=vidStd_1080psf_30 or vid_std=vidStd_1080psf_29  or vid_std=vidStd_1080psf_25 or
               vid_std=vidStd_1080psf_24 or vid_std=vidStd_1080psf_23) then
            line_number := conv_std_logic_vector(564,11);
        else
            line_number := conv_std_logic_vector(0,11);
        end if;
        return line_number;
    end get_frame_f_up_line;
    
    -- Get the F Bit Falling Edge Line
    function get_frame_f_dn_line( 
        vid_std : vidStd_type
    )
    return std_logic_vector is
        variable line_number    : std_logic_vector(10 downto 0);
    begin
        if (vid_std=vidStd_SD_625) then
            line_number := conv_std_logic_vector(1,11);
        elsif (vid_std=vidStd_SD_525) then
            line_number := conv_std_logic_vector(4,11);
        elsif (vid_std=vidStd_1080i_30 or vid_std=vidStd_1080i_29  or vid_std=vidStd_1080i_25 or
               vid_std=vidStd_1080psf_30 or vid_std=vidStd_1080psf_29  or vid_std=vidStd_1080psf_25 or
               vid_std=vidStd_1080psf_24 or vid_std=vidStd_1080psf_23) then
            line_number := conv_std_logic_vector(1,11);
        else
            line_number := conv_std_logic_vector(0,11);
        end if;
        return line_number;
    end get_frame_f_dn_line;
    
                           
end smpteHD3g_pkg;
