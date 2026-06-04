--*******************************************************************************************************************
--  Description:

--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/08/10  LIGX        First draft
--  1.2     2018/12/18  LIGX	    Connected trs_fvh to out port
--*******************************************************************************************************************
library ieee;
use IEEE.std_logic_1164.all;
use IEEE.std_logic_arith.all;
use IEEE.std_logic_unsigned.all;

entity sd_std_det is
    generic (
        -- eav_pres will be turned on after the number of lines of consecutively 
        -- good eav are passed.
        confirm_lines : integer range 0 to 15 := 15
    );
    port (
        CLK		        : in std_logic;
        CLK_EN		    : in std_logic;
        dat_in          : in std_logic_vector(7 downto 0);
        eav_out         : out std_logic;
        sav_out         : out std_logic;
        fvh_out         : out std_logic_vector(2 downto 0);
        vid_std_p1n0    : out std_logic;	--PAL:1;NTSC:0
        eav_pres        : out std_logic;
        vid_pres        : out std_logic;
        vid_data_out    : out std_logic_vector(7 downto 0)
    );
end sd_std_det;

architecture sd_std_det_arch of sd_std_det is

signal STD_det  : std_logic;
signal conf     : integer range 0 to 15;

signal ones_0d  : boolean;
signal ones_1d  : boolean;
signal ones_2d  : boolean;
signal zeros_0d : boolean;
signal zeros_1d : boolean;
signal trs_pos  : boolean;

signal cnt      : integer range 0 to 2047;
signal pres_cnt      : std_logic_vector(13 downto 0);
signal cnt1715  : boolean;
signal cnt1727  : boolean;
signal eav      : boolean;
signal eav_clk  : std_logic;
signal sav      : boolean;
signal bit6_1d  : std_logic;

signal fld_out  : std_logic;
signal trs_f    : std_logic;
signal trs_v    : std_logic;
signal trs_h    : std_logic;

begin

-----------------------------
-- trs detection
-----------------------------
    ones_0d <= ( dat_in = "11111111" );
    zeros_0d<= ( dat_in = "00000000" );

	process(CLK)
	begin
		if CLK'event and CLK='1' then
		if CLK_EN='1' then
			ones_1d <= ones_0d;
			ones_2d <= ones_1d;
			zeros_1d<= zeros_0d;
			trs_pos <= (ones_2d and zeros_1d and zeros_0d);
		end if;
		end if;
	end process;

	eav <=  trs_pos and (dat_in(4)= '1')and
            (not ((dat_in(3) xor dat_in(4) xor dat_in(5)) or
            (dat_in(2) xor dat_in(6) xor dat_in(4)) or
            (dat_in(1) xor dat_in(6) xor dat_in(5)) or
            (dat_in(0) xor dat_in(6) xor dat_in(5) xor dat_in(4)) or
            not dat_in(7))='1');

	eav_clk <= '1' when eav else '0';
	eav_out <= eav_clk;

	sav <=  trs_pos and (dat_in(4)= '0')and
            (not ((dat_in(3) xor dat_in(4) xor dat_in(5)) or
            (dat_in(2) xor dat_in(6) xor dat_in(4)) or
            (dat_in(1) xor dat_in(6) xor dat_in(5)) or
            (dat_in(0) xor dat_in(6) xor dat_in(5) xor dat_in(4)) or
            not dat_in(7))='1');
	sav_out <= '1' when sav else '0';
		
------------------------------------
-- horizontal counter (11 bits)
-------------------------------------
	process(CLK)
	begin
		if CLK'event and CLK='1' then
		if CLK_EN='1' then
			if eav then
				cnt <= 0;
			else
				cnt <= cnt + 1;
			end if;
		end if;
		end if;
	end process;

-----------------------------
-- presence counter
-----------------------------
	process(CLK)
	begin
		if CLK'event and CLK='1' then
		if CLK_EN='1' then
			if eav then
				pres_cnt <= (others =>'0');
			elsif pres_cnt(13)='0' then
				pres_cnt <= pres_cnt + 1;
			end if;
		end if;
		end if;
	end process;

	vid_pres <= not pres_cnt(13);

--------------------------------------
-- decodes
-------------------------------------
    cnt1715 <= ( cnt = 1715 );
    cnt1727 <= ( cnt = 1727 );
----------------------------------
-- check for coincidence
----------------------------------
	process(CLK)
	begin
		if CLK'event and CLK='1' then
		if CLK_EN='1' then
			if (cnt1727 and not eav )  then	 
				conf     <= 0;
			elsif ((cnt1715 or cnt1727) and eav) then
				if conf = confirm_lines then
					eav_pres <= '1';
					if cnt1727 then
						STD_det <= '1';
					else
						STD_det <= '0';
					end if;
				else
					conf <= conf + 1;
				end if;
			end if;
		end if;
		end if;
	end process; 
    

-----------------------------
-- field bit (not 50% duty cycle)
-----------------------------
	process(CLK)
	begin
		if CLK'event and CLK='1' then
		if CLK_EN='1' then
			if eav then
				bit6_1d <= dat_in(6);
				if bit6_1d='1' and dat_in(6)='0' then
				    fld_out <= '0';
				elsif bit6_1d='0' and dat_in(6)='1' then
				    fld_out <= '1';
				end if;
			end if;
		end if;
		end if;
	end process;
    
    process(CLK)
	begin
		if CLK'event and CLK='1' then
            trs_f   <= fld_out;
            if(eav) then
                trs_v <= dat_in(6);
            end if;
            if(sav or eav) then
                trs_h   <= dat_in(5);
            end if;
            vid_data_out    <= dat_in;
            vid_std_p1n0    <= STD_det;
        end if;
    end process;   
    
    fvh_out <= trs_f & trs_v & trs_h;  
end sd_std_det_arch;

