library iEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

package smpte_4k_pkg is
    -- Define datatype to be used throughout
    subtype vidStd_type is std_logic_vector(8 downto 0 );
    -- Video Standards
    -- b8: 4K/UHD resolution
    -- b7: 2048/4096 horizontal resolution
    -- b6: 720p resolution
    -- b5: SD resolution (525i or 625i)
    -- b4: interlace format
    -- b[3:0]: frame rate -- 0x2 = 23fps
                          -- 0x3 = 24fps
                          -- 0x5 = 25fps
                          -- 0x6 = 29fps
                          -- 0x7 = 30fps
                          -- 0x9 = 50fps
                          -- 0xA = 59fps
                          -- 0xB = 60fps                  
    
    -- misc functions
    function vidStd_is_rate_12Gb       ( vid_std : vidStd_type ) return std_logic;
    function vidStd_is_rate_6Gb        ( vid_std : vidStd_type ) return std_logic;
    function vidStd_is_rate_3Gb        ( vid_std : vidStd_type ) return std_logic;
    function vidStd_is_rate_HD         ( vid_std : vidStd_type ) return std_logic;
    function vidStd_is_rate_SD         ( vid_std : vidStd_type ) return std_logic;
    function vidStd_is_framerate_whole ( vid_std : vidStd_type ) return std_logic;
    function get_vid_std_i          ( vid_std : vidStd_type ) return std_logic;
    function get_vid_std_resolution ( vid_std : vidStd_type ) return std_logic_vector;
    function field2_line_number     (vid_std : vidStd_type; whole_line_number: std_logic_vector(11 downto 0)) return std_logic_vector;
    function get_frame_line_num     ( vid_std : vidStd_type) return std_logic_vector;
    function get_line_smpl_num      ( vid_std : vidStd_type) return std_logic_vector;
    function get_act_smpl_num       ( vid_std : vidStd_type) return std_logic_vector;
    function get_frame_start_line   ( vid_std : vidStd_type) return std_logic_vector;
    function get_field1_v_up_line   ( vid_std : vidStd_type) return std_logic_vector;
    function get_field2_v_up_line   ( vid_std : vidStd_type) return std_logic_vector;
    function get_field1_v_dn_line   ( vid_std : vidStd_type) return std_logic_vector;
    function get_field2_v_dn_line   ( vid_std : vidStd_type) return std_logic_vector;
    function get_frame_f_up_line    ( vid_std : vidStd_type) return std_logic_vector;
    function get_frame_f_dn_line    ( vid_std : vidStd_type) return std_logic_vector;
    function vidStd_smpte352m_vpld  ( vid_std : vidStd_type ) return std_logic_vector;
    
    --12Gb rates
    constant vidStd_2160p_50        : vidStd_type := '1' & x"09";
    constant vidStd_2160p_59        : vidStd_type := '1' & x"0A";
    constant vidStd_2160p_60        : vidStd_type := '1' & x"0B";
    constant vidStd_2160p4k_50      : vidStd_type := '1' & x"89";
    constant vidStd_2160p4k_59      : vidStd_type := '1' & x"8A";
    constant vidStd_2160p4k_60      : vidStd_type := '1' & x"8B";
    -- 6Gb rates
    constant vidStd_2160p_23        : vidStd_type := '1' & x"02";
    constant vidStd_2160p_24        : vidStd_type := '1' & x"03";
    constant vidStd_2160p_25        : vidStd_type := '1' & x"05";
    constant vidStd_2160p_29        : vidStd_type := '1' & x"06";
    constant vidStd_2160p_30        : vidStd_type := '1' & x"07";
    constant vidStd_2160p4k_23      : vidStd_type := '1' & x"82";
    constant vidStd_2160p4k_24      : vidStd_type := '1' & x"83";
    constant vidStd_2160p4k_25      : vidStd_type := '1' & x"85";
    constant vidStd_2160p4k_29      : vidStd_type := '1' & x"86";
    constant vidStd_2160p4k_30      : vidStd_type := '1' & x"87";
    -- 3Gb rates
    constant vidStd_1080p_50        : vidStd_type := '0' & x"09";
    constant vidStd_1080p_59        : vidStd_type := '0' & x"0A";
    constant vidStd_1080p_60        : vidStd_type := '0' & x"0B";
    -- HD 1.5G rates
    constant vidStd_1080i_50        : vidStd_type := '0' & x"15";
    constant vidStd_1080i_59        : vidStd_type := '0' & x"16";
    constant vidStd_1080i_60        : vidStd_type := '0' & x"17";
    constant vidStd_1080p_23        : vidStd_type := '0' & x"02";
    constant vidStd_1080p_24        : vidStd_type := '0' & x"03";
    constant vidStd_1080p_25        : vidStd_type := '0' & x"05";
    constant vidStd_1080p_29        : vidStd_type := '0' & x"06";
    constant vidStd_1080p_30        : vidStd_type := '0' & x"07";
    constant vidStd_1080psf_23      : vidStd_type := '0' & x"12";
    constant vidStd_1080psf_24      : vidStd_type := '0' & x"13";
    constant vidStd_1080psf_25      : vidStd_type := '0' & x"15";   -- same as vidStd_1080i_50
    constant vidStd_1080psf_29      : vidStd_type := '0' & x"16";   -- same as vidStd_1080i_59
    constant vidStd_1080psf_30      : vidStd_type := '0' & x"17";   -- same as vidStd_1080i_60
    constant vidStd_720p_23         : vidStd_type := '0' & x"42";
    constant vidStd_720p_24         : vidStd_type := '0' & x"43";
    constant vidStd_720p_25         : vidStd_type := '0' & x"45";
    constant vidStd_720p_29         : vidStd_type := '0' & x"46";
    constant vidStd_720p_30         : vidStd_type := '0' & x"47";
    constant vidStd_720p_50         : vidStd_type := '0' & x"49";
    constant vidStd_720p_59         : vidStd_type := '0' & x"4A";
    constant vidStd_720p_60         : vidStd_type := '0' & x"4B";
    --SD rates
    constant vidStd_SD_625          : vidStd_type := '0' & x"35";
    constant vidStd_SD_525          : vidStd_type := '0' & x"36";
    -- Others
    constant vidStd_unknown         : vidStd_type := '0' & x"00";
    constant vidStd_auto            : vidStd_type := '0' & x"00";

end smpte_4k_pkg;

-- ----------------------------------------------------------------------
--  Functions are delcared above but get defined here
-- ----------------------------------------------------------------------
package body smpte_4k_pkg is

    function vidStd_is_rate_12Gb( vid_std : vidStd_type ) return std_logic is
    begin
        return (vid_std(8) and vid_std(3));
    end vidStd_is_rate_12Gb;

    function vidStd_is_rate_6Gb( vid_std : vidStd_type ) return std_logic is
    begin
        return (vid_std(8) and (not vid_std(3)));
    end vidStd_is_rate_6Gb;
    
    function vidStd_is_rate_3Gb( 
        vid_std : vidStd_type
    )
    return std_logic is
        variable std_i  : std_logic;
    begin
        if (vid_std(8 downto 4)="00000" and vid_std(3)='1') then
            std_i   := '1';
        else
            std_i   := '0';
        end if;
        return std_i;
    end vidStd_is_rate_3Gb;

    function vidStd_is_rate_HD( 
        vid_std : vidStd_type
    )
    return std_logic is
        variable std_i  : std_logic;
    begin
        if (vid_std(6)='1' or (vid_std(8)='0' and vid_std(5)='0' and vid_std(3)='0')) then
            std_i   := '1';
        else
            std_i   := '0';
        end if;
        return std_i;
    end vidStd_is_rate_HD;

    function vidStd_is_rate_SD( vid_std : vidStd_type ) return std_logic is
    begin
        return vid_std(5);
    end vidStd_is_rate_SD;

    -- Whole frame rate is indicated by a dedicated bit
    function vidStd_is_framerate_whole( vid_std : vidStd_type ) return std_logic is
    begin
        return vid_std(0);
    end vidStd_is_framerate_whole;
    
    -- get interlace or progressive
    function get_vid_std_i( vid_std : vidStd_type ) return std_logic is
    begin
        return vid_std(4);
    end get_vid_std_i;
    
    function get_vid_std_resolution(
        vid_std : vidStd_type
    )
    return std_logic_vector is
        variable vid_std_resl   : std_logic_vector(6 downto 0);
    begin
        if (vid_std(5)='1' and vid_std(0)='0') then     -- 525i
            vid_std_resl    := "0000001";
        elsif (vid_std(5)='1' and vid_std(0)='1') then  -- 625i
            vid_std_resl    := "0000010";
        elsif (vid_std(6)='1') then                     -- 720p
            vid_std_resl    := "0000100";
        elsif (vid_std(8 downto 5)="0000" and vid_std(4)='1') then  -- 1080i/psf
            vid_std_resl    := "0001000";
        elsif (vid_std(8 downto 5)="0000" and vid_std(4)='0') then  -- 1080p
            vid_std_resl    := "0010000";
        elsif (vid_std(8)='1' and vid_std(7)='0') then      -- 3840x2160
            vid_std_resl    := "0100000";
        elsif (vid_std(8)='1' and vid_std(7)='1') then      -- 4096x2160
            vid_std_resl    := "1000000";    
        else
            vid_std_resl    := "0000000";
        end if;
        return vid_std_resl;
    end get_vid_std_resolution;
   
    --------------------------------------------------------------------
    -- Video Associated Parameters
    --------------------------------------------------------------------
    -- Get line number of Field 2 for interlace video standard
    function field2_line_number( 
        vid_std : vidStd_type;
        whole_line_number    : std_logic_vector(11 downto 0)
    )
    return std_logic_vector is
        variable line_field2    : std_logic_vector(11 downto 0);
    begin
        if (vid_std(5)='1' and vid_std(0)='0') then     -- 525i
            if (whole_line_number>=conv_std_logic_vector(264,12)) then
                line_field2 := whole_line_number - conv_std_logic_vector(264,12) + '1';
            else
                line_field2 := (others=>'0');
            end if;
        elsif (vid_std(5)='1' and vid_std(0)='1') then  -- 625i
            if (whole_line_number>=conv_std_logic_vector(314,12)) then
                line_field2 := whole_line_number - conv_std_logic_vector(314,12) + '1';
            else
                line_field2 := (others=>'0');
            end if;
        elsif (vid_std(5)='0' and vid_std(4)='1') then  -- 1080i/psf
            if (whole_line_number>=conv_std_logic_vector(564,12)) then
                line_field2 := whole_line_number - conv_std_logic_vector(564,12) + '1';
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
        variable line_number    : std_logic_vector(11 downto 0);
    begin
        if (vid_std(5)='1' and vid_std(0)='0') then     -- 525i
            line_number     := conv_std_logic_vector(525,12);
        elsif (vid_std(5)='1' and vid_std(0)='1') then  -- 625i
            line_number     := conv_std_logic_vector(625,12);
        elsif (vid_std(6)='1') then                     -- 720p
            line_number     := conv_std_logic_vector(750,12);
        elsif (vid_std(8)='0') then                     -- 1080i/p/psf
            line_number     := conv_std_logic_vector(1125,12);
        elsif (vid_std(8)='1') then                     -- 2160p
            line_number     := conv_std_logic_vector(2250,12);
        else
            line_number     := conv_std_logic_vector(0,12);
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
        if (vid_std=vidStd_SD_525) then
            sample_number   := conv_std_logic_vector(1716,13);
        elsif (vid_std=vidStd_SD_625) then
            sample_number   := conv_std_logic_vector(1728,13);
        elsif (vid_std=vidStd_1080p_60 or vid_std=vidStd_1080p_59  or
               vid_std=vidStd_1080p_30 or vid_std=vidStd_1080p_29  or
               vid_std=vidStd_1080i_60 or vid_std=vidStd_1080i_59  or  
               vid_std=vidStd_1080psf_30  or vid_std=vidStd_1080psf_29) then
            sample_number   := conv_std_logic_vector(2200,13);    
        elsif (vid_std=vidStd_1080p_50  or vid_std=vidStd_1080p_25 or
               vid_std=vidStd_1080i_50 or vid_std=vidStd_1080psf_25) then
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
        elsif (vid_std=vidStd_2160p_60 or vid_std=vidStd_2160p_59  or
               vid_std=vidStd_2160p_30  or vid_std=vidStd_2160p_29  or
               vid_std=vidStd_2160p4k_60 or vid_std=vidStd_2160p4k_59  or  
               vid_std=vidStd_2160p4k_30  or vid_std=vidStd_2160p4k_29) then
           sample_number   := conv_std_logic_vector(4400,13);    
       elsif (vid_std=vidStd_2160p_50 or vid_std=vidStd_2160p_25  or 
              vid_std=vidStd_2160p4k_50  or vid_std=vidStd_2160p4k_25) then
           sample_number   := conv_std_logic_vector(5280,13);
       elsif (vid_std=vidStd_2160p_24 or vid_std=vidStd_2160p_23  or 
              vid_std=vidStd_2160p4k_24  or vid_std=vidStd_2160p4k_23) then
           sample_number   := conv_std_logic_vector(5500,13);
        else
            sample_number   := conv_std_logic_vector(0,13);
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
        if (vid_std(5)='1') then        -- SD
            sample_number   := conv_std_logic_vector(1440,13);
        elsif (vid_std(6)='1') then     -- 720p
            sample_number   := conv_std_logic_vector(1280,13);
        elsif (vid_std(8)='0' and vid_std(7)='0') then      -- 1920x1080
            sample_number   := conv_std_logic_vector(1920,13);
        elsif (vid_std(8)='1' and vid_std(7)='0') then      -- 3840x2160
            sample_number   := conv_std_logic_vector(3840,13);
        elsif (vid_std(8)='1' and vid_std(7)='1') then      -- 4096x2160
            sample_number   := conv_std_logic_vector(4096,13);
        else
            sample_number   := conv_std_logic_vector(0,13);
        end if;
        return sample_number;
    end get_act_smpl_num;
    
    -- Get the Frame Start Line (Falling Edge of V, in Field 2 for interlace standard)
    --     {** vid_frm_header  <= v_bit_up and (not (f_bit xor vid_std_i)); **}
    function get_frame_start_line( 
        vid_std : vidStd_type
    )
    return std_logic_vector is
        variable line_number    : std_logic_vector(11 downto 0);
    begin
        if (vid_std(5)='1' and vid_std(0)='0') then     -- 525i
            line_number := conv_std_logic_vector(1,12);
        elsif (vid_std(5)='1' and vid_std(0)='1') then  -- 625i
            line_number := conv_std_logic_vector(624,12);
        elsif (vid_std(6)='1') then                     -- 720p
            line_number := conv_std_logic_vector(746,12);
        elsif (vid_std(8 downto 5)="0000" and vid_std(4)='1') then  -- 1080i/psf    
            line_number := conv_std_logic_vector(1124,12);
        elsif (vid_std(8 downto 5)="0000" and vid_std(4)='0') then  -- 1080p
            line_number := conv_std_logic_vector(1122,12);
        elsif (vid_std(8)='1') then                     -- 2160p
            line_number := conv_std_logic_vector(2244,12);
        else
            line_number := conv_std_logic_vector(0,12);
        end if;
        return line_number;
    end get_frame_start_line;  
    
    -- Get the Field 1 V Bit Rising Edge Line
    function get_field1_v_up_line( 
        vid_std : vidStd_type
    )
    return std_logic_vector is
        variable line_number    : std_logic_vector(11 downto 0);
    begin
        if (vid_std(5)='1' and vid_std(0)='0') then     -- 525i
            line_number := conv_std_logic_vector(264,12);
        elsif (vid_std(5)='1' and vid_std(0)='1') then  -- 625i
            line_number := conv_std_logic_vector(311,12);
        elsif (vid_std(6)='1') then                     -- 720p
            line_number := conv_std_logic_vector(746,12);
        elsif (vid_std(8 downto 5)="0000" and vid_std(4)='1') then  -- 1080i/psf
            line_number := conv_std_logic_vector(561,12);
        elsif (vid_std(8 downto 5)="0000" and vid_std(4)='0') then  -- 1080p
            line_number := conv_std_logic_vector(1122,12);
        elsif (vid_std(8)='1') then                     -- 2160p
            line_number := conv_std_logic_vector(2244,12);
        else
            line_number := conv_std_logic_vector(0,12);
        end if;
        return line_number;
    end get_field1_v_up_line;

    -- Get the Field 2 V Bit Rising Edge Line
    function get_field2_v_up_line( 
        vid_std : vidStd_type
    )
    return std_logic_vector is
        variable line_number    : std_logic_vector(11 downto 0);
    begin
        if (vid_std(5)='1' and vid_std(0)='0') then     -- 525i
            line_number := conv_std_logic_vector(1,12);
        elsif (vid_std(5)='1' and vid_std(0)='1') then  -- 625i
            line_number := conv_std_logic_vector(624,12);
        elsif (vid_std(8 downto 5)="0000" and vid_std(4)='1') then  -- 1080i/psf
            line_number := conv_std_logic_vector(1124,12);
        else
            line_number := conv_std_logic_vector(0,12);
        end if;
        return line_number;
    end get_field2_v_up_line;
    
    -- Get the Field 1 V Bit Falling Edge Line
    function get_field1_v_dn_line( 
        vid_std : vidStd_type
    )
    return std_logic_vector is
        variable line_number    : std_logic_vector(11 downto 0);
    begin
        if (vid_std(5)='1' and vid_std(0)='0') then     -- 525i
            line_number := conv_std_logic_vector(20,12);
        elsif (vid_std(5)='1' and vid_std(0)='1') then  -- 625i
            line_number := conv_std_logic_vector(23,12);
        elsif (vid_std(6)='1') then                     -- 720p
            line_number := conv_std_logic_vector(26,12);
        elsif (vid_std(8 downto 5)="0000" and vid_std(4)='1') then  -- 1080i/psf
            line_number := conv_std_logic_vector(21,12);
        elsif (vid_std(8 downto 5)="0000" and vid_std(4)='0') then  -- 1080p
            line_number := conv_std_logic_vector(42,12);
        elsif (vid_std(8)='1') then                     -- 2160p
            line_number := conv_std_logic_vector(84,12);
        else
            line_number := conv_std_logic_vector(0,12);
        end if;
        return line_number;
    end get_field1_v_dn_line;
    
    -- Get the Field 2 V Bit Falling Edge Line
    function get_field2_v_dn_line( 
        vid_std : vidStd_type
    )
    return std_logic_vector is
        variable line_number    : std_logic_vector(11 downto 0);
    begin
        if (vid_std(5)='1' and vid_std(0)='0') then     -- 525i
            line_number := conv_std_logic_vector(283,12);
        elsif (vid_std(5)='1' and vid_std(0)='1') then  -- 625i
            line_number := conv_std_logic_vector(336,12);
        elsif (vid_std(8 downto 5)="0000" and vid_std(4)='1') then  -- 1080i/psf
            line_number := conv_std_logic_vector(584,12);
        else
            line_number := conv_std_logic_vector(0,12);
        end if;
        return line_number;
    end get_field2_v_dn_line;
    
    -- Get the F Bit Rising Edge Line
    function get_frame_f_up_line( 
        vid_std : vidStd_type
    )
    return std_logic_vector is
        variable line_number    : std_logic_vector(11 downto 0);
    begin
        if (vid_std(5)='1' and vid_std(0)='0') then     -- 525i
            line_number := conv_std_logic_vector(266,12);
        elsif (vid_std(5)='1' and vid_std(0)='1') then  -- 625i
            line_number := conv_std_logic_vector(313,12);
        elsif (vid_std(8 downto 5)="0000" and vid_std(4)='1') then  -- 1080i/psf
            line_number := conv_std_logic_vector(564,12);
        else
            line_number := conv_std_logic_vector(0,12);
        end if;
        return line_number;
    end get_frame_f_up_line;
    
    -- Get the F Bit Falling Edge Line
    function get_frame_f_dn_line( 
        vid_std : vidStd_type
    )
    return std_logic_vector is
        variable line_number    : std_logic_vector(11 downto 0);
    begin
        if (vid_std(5)='1' and vid_std(0)='0') then     -- 525i
            line_number := conv_std_logic_vector(4,12);
        elsif (vid_std(5)='1' and vid_std(0)='1') then  -- 625i
            line_number := conv_std_logic_vector(1,12);
        elsif (vid_std(8 downto 5)="0000" and vid_std(4)='1') then  -- 1080i/psf
            line_number := conv_std_logic_vector(1,12);
        else
            line_number := conv_std_logic_vector(1,12);
        end if;
        return line_number;
    end get_frame_f_dn_line;

    --------------------------------------------------------------------
    -- SMPTE 352M Video Payload
    --------------------------------------------------------------------
    function vidStd_smpte352m_vpld( 
        vid_std : vidStd_type
    )
    return std_logic_vector is
        variable vpld   : std_logic_vector(31 downto 0);
    begin
        case vid_std is
        --12Gb rates
        when vidStd_2160p_50    => vpld := x"CE_C9_80_01";
        when vidStd_2160p_59    => vpld := x"CE_CA_80_01";
        when vidStd_2160p_60    => vpld := x"CE_CB_80_01";
         -- 6Gb rates
        when vidStd_2160p_23    => vpld := x"C0_C2_80_01";
        when vidStd_2160p_24    => vpld := x"C0_C3_80_01";
        when vidStd_2160p_25    => vpld := x"C0_C5_80_01";
        when vidStd_2160p_29    => vpld := x"C0_C6_80_01";
        when vidStd_2160p_30    => vpld := x"C0_C7_80_01";
         -- 3Gb rates
        when vidStd_1080p_50    => vpld := x"89_C9_80_01";
        when vidStd_1080p_59    => vpld := x"89_CA_80_01";
        when vidStd_1080p_60    => vpld := x"89_CB_80_01";
         -- HD 1.5G rates
        when vidStd_1080i_50    => vpld := x"85_05_80_01";
        when vidStd_1080i_59    => vpld := x"85_06_80_01";
        when vidStd_1080i_60    => vpld := x"85_07_80_01";
        when vidStd_1080p_23    => vpld := x"85_C2_80_01";
        when vidStd_1080p_24    => vpld := x"85_C3_80_01";
        when vidStd_1080p_25    => vpld := x"85_C5_80_01";
        when vidStd_1080p_29    => vpld := x"85_C6_80_01";
        when vidStd_1080p_30    => vpld := x"85_C7_80_01";
        when vidStd_1080psf_23  => vpld := x"85_42_80_01";
        when vidStd_1080psf_24  => vpld := x"85_43_80_01";
        when vidStd_720p_23     => vpld := x"84_42_80_01";
        when vidStd_720p_24     => vpld := x"84_43_80_01";
        when vidStd_720p_25     => vpld := x"84_45_80_01";
        when vidStd_720p_29     => vpld := x"84_46_80_01";
        when vidStd_720p_30     => vpld := x"84_47_80_01";
        when vidStd_720p_50     => vpld := x"84_49_80_01";
        when vidStd_720p_59     => vpld := x"84_4A_80_01";
        when vidStd_720p_60     => vpld := x"84_4B_80_01";
         --SD rates
        when vidStd_SD_625      => vpld := x"81_05_00_01";
        when vidStd_SD_525      => vpld := x"81_06_00_01";
        when others             => vpld := (others=>'0');
        end case;
        return vpld;
    end vidStd_smpte352m_vpld;
    
                               
end smpte_4k_pkg;
