--crc-ccitt polynomial diagram: parrallel domain logic implementation
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;

entity ap_ff_crc_hrs is 
port(     
    clk27           : in std_logic;
    clk_en          : in std_logic;
    acount_d2       : in std_logic_vector(4 downto 0);
    crc_reset       : in std_logic;
    ap_window_d2    : in std_logic;        
    ff_window_d2    : in std_logic;
    edh_presn       : in std_logic;                        
    din_d1          : in std_logic_vector(9 downto 0);
    ap_word0        : out std_logic_vector(9 downto 0);
    ap_word1        : out std_logic_vector(9 downto 0);
    ap_word2        : out std_logic_vector(9 downto 0);             
    ff_word0        : out std_logic_vector(9 downto 0);
    ff_word1        : out std_logic_vector(9 downto 0);
    ff_word2        : out std_logic_vector(9 downto 0);
    anc_flag        : out std_logic_vector(9 downto 0);
    ap_flag         : out std_logic_vector(9 downto 0);
    ff_flag         : out std_logic_vector(9 downto 0);
    edherr_flag     : out std_logic;
    edherr_cnt      : out std_logic_vector(14 downto 0);
    edherr_clr      : in std_logic   
    );
end ap_ff_crc_hrs;

architecture a of ap_ff_crc_hrs is

    signal d_d2         : std_logic_vector(15 downto 0);
    signal ap_parity    : std_logic_vector(2 downto 0);
    signal ff_parity    : std_logic_vector(2 downto 0);
    signal ap_crc       : std_logic_vector(15 downto 0);
    signal ff_crc       : std_logic_vector(15 downto 0);
    signal ap_word0_i   : std_logic_vector(9 downto 0);
    signal ap_word1_i   : std_logic_vector(9 downto 0);
    signal ap_word2_i   : std_logic_vector(9 downto 0);
    signal ff_word0_i   : std_logic_vector(9 downto 0);
    signal ff_word1_i   : std_logic_vector(9 downto 0);
    signal ff_word2_i   : std_logic_vector(9 downto 0);
    signal ap_edh       : std_logic;
    signal ff_edh       : std_logic;
    signal anc_eda      : std_logic;
    signal anc_ida      : std_logic;
    signal anc_ues      : std_logic;
    signal ap_eda       : std_logic;
    signal ap_ida       : std_logic;
    signal ap_ues       : std_logic;
    signal ff_eda       : std_logic;
    signal ff_ida       : std_logic;
    signal ff_ues       : std_logic;
    signal anc_flag_pty : std_logic;
    signal ap_flag_pty  : std_logic;
    signal ff_flag_pty  : std_logic;
    signal error_test   : std_logic;

    signal err_cnt      : std_logic_vector(14 downto 0);
    signal err_flag     : std_logic;


    component edh_dcrc_hrs 
    port( 
        clk27       : in std_logic;
        clk_en      : in std_logic;
        din_d1      : in std_logic_vector(9 downto 0);
        d_d2        : out std_logic_vector(15 downto 0)
        );
    end component;

    component edh_crc_hrs 
    port( 
        clk27       : in std_logic;
        clk_en      : in std_logic;
        en_window_d2: in std_logic;
        crc_reset   : in std_logic;
        d_d2        : in std_logic_vector(15 downto 0);
        parity      : out std_logic_vector(2 downto 0);
        crc         : out std_logic_vector(15 downto 0)
        );
    end component;

begin

u0: edh_dcrc_hrs 
port map(
    clk27       => clk27,
    clk_en      => clk_en,
    din_d1      => din_d1,
    d_d2        => d_d2 
    );
    
--********************************************************
--        ap_crc
--********************************************************    
u1: edh_crc_hrs  
port map(
    clk27       => clk27,
    clk_en      => clk_en,
    en_window_d2=> ap_window_d2,
    crc_reset   => crc_reset,
    d_d2        => d_d2,
    parity      => ap_parity,
    crc         => ap_crc 
    );
    
--********************************************************
--        ff_crc
--********************************************************    
u2: edh_crc_hrs  
port map(
    clk27       => clk27,
    clk_en      => clk_en,
    en_window_d2=> ff_window_d2,
    crc_reset   => crc_reset,
    d_d2        => d_d2,
    parity      => ff_parity,
    crc         => ff_crc 
    );

--********************************************************
--        ap and ff words
--********************************************************
ap_word0_i <= (not ap_parity(0)) & ap_parity(0) & ap_crc(5 downto 0) & "00";
ap_word1_i <= (not ap_parity(1)) & ap_parity(1) & ap_crc(11 downto 6) & "00";
ap_word2_i <= (not ap_parity(2)) & ap_parity(2) & "10" & ap_crc(15 downto 12) & "00";

ff_word0_i <= (not ff_parity(0)) & ff_parity(0) & ff_crc(5 downto 0) & "00";
ff_word1_i <= (not ff_parity(1)) & ff_parity(1) & ff_crc(11 downto 6) & "00";
ff_word2_i <= (not ff_parity(2)) & ff_parity(2) & "10" & ff_crc(15 downto 12) & "00";
 
 
process
begin
wait until clk27'event and clk27 ='1';    -- acount_d2 is 1 count late when compared with din_d1!
    if clk_en='1' then
--*****************   ap_edh detection *****************************
    if acount_d2 = "00101" then
        if din_d1 = ap_word0_i then
            ap_edh <= '0';
        else 
            ap_edh <= '1';
        end if;
    elsif acount_d2 ="00110" then
        if din_d1 = ap_word1_i then
            ap_edh <= '0' or ap_edh;
        else
            ap_edh <= '1';
        end if;                    
    elsif acount_d2 ="00111" then
        if din_d1 = ap_word2_i then
            ap_edh <= '0' or ap_edh;
        else
            ap_edh <= '1';
        end if;
    end if;
    
--*****************   ff_edh detection *****************************            
    if acount_d2 = "01000" then
        if din_d1 = ff_word0_i then
            ff_edh <= '0';
        else 
            ff_edh <= '1';
        end if;
    elsif acount_d2 ="01001" then
        if din_d1 = ff_word1_i then
            ff_edh <= '0' or ff_edh;
        else
            ff_edh <= '1';
        end if;                    
    elsif acount_d2 ="01010" then
        if din_d1 = ff_word2_i then
            ff_edh <= '0' or ff_edh;
        else
            ff_edh <= '1';
        end if;
    end if;
    
-- ************************ previous error detection *****************************
    if acount_d2 ="01011" then
        anc_eda <= din_d1(3) or din_d1(2);
        anc_ida <= din_d1(5) or din_d1(4);
        anc_ues <= edh_presn or din_d1(6);
    end if;
    if acount_d2 ="01100" then
        ap_eda <= din_d1(3) or din_d1(2);
        ap_ida <= din_d1(5) or din_d1(4);
        ap_ues <= edh_presn or din_d1(6);
    end if;
    if acount_d2 ="01101" then
        ff_eda <= din_d1(3) or din_d1(2);
        ff_ida <= din_d1(5) or din_d1(4);
        ff_ues <= edh_presn or din_d1(6);
    end if;
    end if;
end process;

    anc_flag_pty <= anc_ues xor anc_ida xor anc_eda;
    ap_flag_pty <= ap_ues xor ap_ida xor ap_eda xor ap_edh;
    ff_flag_pty <= ff_ues xor ff_ida xor ff_eda xor ff_edh;
    
-- ************************************************************************************
--            error flag words
--*************************************************************************************
    
    anc_flag <= (not anc_flag_pty) & anc_flag_pty & '0' & anc_ues & anc_ida & '0' & anc_eda &  "000";
    ap_flag <= (not ap_flag_pty) & ap_flag_pty & '0' & ap_ues & ap_ida & '0' & ap_eda & ap_edh & "00";
    ff_flag <= (not ff_flag_pty) & ff_flag_pty & '0' & ff_ues & ff_ida & '0' & ff_eda & ff_edh & "00";

    ap_word0 <= ap_word0_i;
    ap_word1 <= ap_word1_i;
    ap_word2 <= ap_word2_i;
    ff_word0 <= ff_word0_i;
    ff_word1 <= ff_word1_i;
    ff_word2 <= ff_word2_i;

-- ************************ previous error count *****************************

process( clk27 )
begin
    if( clk27'event and clk27 ='1' )then
    if clk_en='1' then
        if( edherr_clr = '1' )then
            err_cnt <= (others => '0');
        elsif( acount_d2 ="01011" )then
            if( (err_cnt < X"7FFF" and edh_presn = '0') and ((ap_edh = '1') or (ff_edh = '1')) )then
--            if( (err_cnt < X"7FFF" and edh_presn = '0') and (ap_edh = '1') )then
                err_cnt <= err_cnt + 1;
            end if;
        end if; 
        
        if (acount_d2 ="01011" )then
            if (edh_presn = '0') and (ap_edh = '1' or ff_edh = '1') then
                err_flag<= '1';
            else
                err_flag<= '0';
            end if;
        else
            err_flag<= '0';
        end if;
    end if;
    end if;
end process;

edherr_cnt <= err_cnt;
edherr_flag<= err_flag;

end a;
