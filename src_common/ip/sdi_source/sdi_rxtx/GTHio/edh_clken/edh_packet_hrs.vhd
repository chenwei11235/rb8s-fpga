
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;

entity edh_packet_hrs is 
port(         
    clk27           : in std_logic;
    clk_en          : in std_logic;
    mon0_ins1       : in std_logic;              -- 0=monitor, 1=insert
    EDH_Ins_En      : in std_logic;
    acount_d2       : in std_logic_vector(4 downto 0);            
    ap_word0        : in std_logic_vector(9 downto 0);
    ap_word1        : in std_logic_vector(9 downto 0);
    ap_word2        : in std_logic_vector(9 downto 0);             
    ff_word0        : in std_logic_vector(9 downto 0);
    ff_word1        : in std_logic_vector(9 downto 0);
    ff_word2        : in std_logic_vector(9 downto 0);
    anc_flag        : in std_logic_vector(9 downto 0);
    ap_flag         : in std_logic_vector(9 downto 0);
    ff_flag         : in std_logic_vector(9 downto 0);
    packet_win_d3   : out std_logic;             
    edh_packet_d3   : out std_logic_vector(9 downto 0) 
    );
end edh_packet_hrs;

architecture a of edh_packet_hrs is

    signal anc_error        : std_logic_vector(9 downto 0);
    signal ap_error         : std_logic_vector(9 downto 0);
    signal ff_error         : std_logic_vector(9 downto 0);
    signal edh_packet_d2    : std_logic_vector(9 downto 0);
    signal DID              : std_logic_vector(8 downto 2);
    signal DC               : std_logic_vector(8 downto 2);
    signal ap_cs            : std_logic_vector(8 downto 2);
    signal ff_cs            : std_logic_vector(8 downto 2);
    signal flag_cs          : std_logic_vector(8 downto 2);
    signal cs               : std_logic_vector(8 downto 2);
    signal cs_word          : std_logic_vector(9 downto 0);

    signal edh_blank_d2     : std_logic_vector(9 downto 0);
    constant    Y_BLANK     : std_logic_vector(9 downto 0) := "0001000000";     --H040
    constant    C_BLANK     : std_logic_vector(9 downto 0) := "1000000000";     --H200



begin

    anc_error <= anc_flag    when mon0_ins1 ='0' else "1000000000";
    ap_error <= ap_flag    when mon0_ins1 ='0' else "1000000000";
    ff_error <= ff_flag    when mon0_ins1 ='0' else "1000000000";

-- ************************************************************************************
--            checksum calculation
--*************************************************************************************
    DID <= "1111101";
    DC <= "1000100";
    
    ap_cs <= ap_word0(8 downto 2) + ap_word1(8 downto 2) + ap_word2(8 downto 2);
    ff_cs <= ff_word0(8 downto 2) + ff_word1(8 downto 2) + ff_word2(8 downto 2);
    flag_cs <= anc_error(8 downto 2) + ap_error(8 downto 2) + ff_error(8 downto 2);
    
    cs <= DID + DC + ap_cs + ff_cs + flag_cs;
    cs_word <= (not cs(8)) & cs & "00";

    with acount_d2 select
    edh_packet_d2 <=    
                "0000000000"    when "00000",
                "1111111111"    when "00001",
                "1111111111"    when "00010",
                "0111110100"    when "00011",    -- Data ID
                "1000000000"    when "00100",    -- Block Number
                "0100010000"    when "00101",    -- Data Count
                ap_word0        when "00110",
                ap_word1        when "00111",
                ap_word2        when "01000",
                ff_word0        when "01001",
                ff_word1        when "01010",
                ff_word2        when "01011",
                anc_error       when "01100",
                ap_error        when "01101",
                ff_error        when "01110",
                cs_word         when "10110",
                "1000000000"    when others;


    with acount_d2(0) select
    edh_blank_d2 <=        
                Y_BLANK     when '0',
                C_BLANK     when '1',
                C_BLANK     when others;

    process
    begin
    wait until clk27'event and clk27 ='1';
        if clk_en='1' then
            if( EDH_Ins_En = '1' )then
                edh_packet_d3 <= edh_packet_d2;
            else
                edh_packet_d3 <= edh_blank_d2;
            end if;


            if acount_d2 ="00000" then
                packet_win_d3 <= '1';
            elsif acount_d2 ="10111" then
                packet_win_d3 <= '0';
            end if;
        end if;
    end process;

end a;
