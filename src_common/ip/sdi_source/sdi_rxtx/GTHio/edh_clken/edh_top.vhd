library ieee;
use ieee.std_logic_1164.all;

entity edh_top is 
port(
    clk         : in    std_logic;            -- input 27 mhz clock
    clk_en      : in    std_logic;
    enable      : in    std_logic;            -- bypass=0, enable=1
    p1n0        : in    std_logic;            -- 525=0, 625=1 standard
    mon0_ins1   : in    std_logic;            -- 0=monitor, 1=insert
    din         : in    std_logic_vector(9 downto 0);    -- input d1 data bus
    dout        : out   std_logic_vector(9 downto 0);    -- output d1 data bus

    edh_pre_rx  : out   std_logic;
    anc_flag_rx : out   std_logic_vector(4 downto 0);
    ap_flag_rx  : out   std_logic_vector(4 downto 0);
    ff_flag_rx  : out   std_logic_vector(4 downto 0);
    
    edherr_flag : out std_logic;
    edherr_cnt  : out   std_logic_vector(14 downto 0);
    edherr_clr  : in    std_logic

);
end edh_top;

architecture fpga of edh_top is 

signal din_d1       : std_logic_vector(9 downto 0);
signal din_d2       : std_logic_vector(9 downto 0);
signal din_d3       : std_logic_vector(9 downto 0);
signal eav_d2       : std_logic;
signal acount_d2_eq3: std_logic;
signal fld1_strt_d2 : std_logic;
signal edh_presn    : std_logic;
signal hcount_d2    : std_logic_vector(10 downto 0);
signal vcount_d2    : std_logic_vector(9 downto 0);
signal acount_d2    : std_logic_vector(4 downto 0);
signal ap_window_d2 : std_logic;
signal ff_window_d2 : std_logic;
signal crc_reset    : std_logic;
signal ap_word0     : std_logic_vector(9 downto 0);
signal ap_word1     : std_logic_vector(9 downto 0);
signal ap_word2     : std_logic_vector(9 downto 0);
signal ff_word0     : std_logic_vector(9 downto 0);
signal ff_word1     : std_logic_vector(9 downto 0);
signal ff_word2     : std_logic_vector(9 downto 0);
signal anc_flag     : std_logic_vector(9 downto 0);
signal ap_flag      : std_logic_vector(9 downto 0);
signal ff_flag      : std_logic_vector(9 downto 0);
signal cs_word      : std_logic_vector(9 downto 0);
signal edh_packet_d3: std_logic_vector(9 downto 0);
signal packet_win_d3: std_logic;

component edh_eav_hrs 
port(    
    din_d1          : in std_logic_vector(9 downto 2);
    clk27           : in std_logic;
    clk_en          : in std_logic;
    acount_d2_eq3   : in std_logic;
    eav_d2          : out std_logic;
    fld1_strt_d2    : out std_logic;
    edh_presn       : out std_logic
    );
end component;

component edh_count_hrs 
port(     
    clk27           : in std_logic;
    clk_en          : in std_logic;
    eav_d2          : in std_logic;
    fld1_strt_d2    : in std_logic;
    p1n0            : in std_logic;        
    hcount_d2       : out std_logic_vector(10 downto 0);
    vcount_d2       : out std_logic_vector(9 downto 0)
    );
end component;

component edh_window_hrs 
port(     
    clk27           : in std_logic;
    clk_en          : in std_logic;
    p1n0            : in std_logic;        
    hcount_d2       : in std_logic_vector(10 downto 0);
    vcount_d2       : in std_logic_vector(9 downto 0);
    acount_d2       : out std_logic_vector(4 downto 0);
    acount_d2_eq3   : out std_logic;             
    ff_window_d2    : out std_logic;
    ap_window_d2    : out std_logic;
    crc_reset       : out std_logic  
    );
end component;

component ap_ff_crc_hrs 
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
end component;

component edh_packet_hrs 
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
end component;

begin

process
begin
wait until clk'event and clk='1';
if clk_en='1' then
      din_d1 <= din;
      din_d2 <= din_d1;
      din_d3 <= din_d2;
end if;
end process;

U1: edh_eav_hrs 
port map(    
    din_d1          => din_d1(9 downto 2),
    clk27           => clk,
    clk_en          => clk_en,
    acount_d2_eq3   => acount_d2_eq3,
    eav_d2          => eav_d2,    
    fld1_strt_d2    => fld1_strt_d2,
    edh_presn       => edh_presn 
    );

U2: edh_count_hrs 
port map(     
    clk27           => clk,
    clk_en          => clk_en,
    eav_d2          => eav_d2,
    fld1_strt_d2    => fld1_strt_d2,
    p1n0            => p1n0,       
    hcount_d2       => hcount_d2,
    vcount_d2       => vcount_d2
    ) ;

U3: edh_window_hrs 
port map(     
    clk27           => clk,
    clk_en          => clk_en,
    p1n0            => p1n0,        
    hcount_d2       => hcount_d2,
    vcount_d2       => vcount_d2,
    acount_d2       => acount_d2,
    acount_d2_eq3   => acount_d2_eq3,
    ff_window_d2    => ff_window_d2,
    ap_window_d2    => ap_window_d2,
    crc_reset       => crc_reset 
    );
             
U4: ap_ff_crc_hrs 
port map(     
    clk27           => clk,
    clk_en          => clk_en,
    acount_d2       => acount_d2,
    crc_reset       => crc_reset,
    ap_window_d2    => ap_window_d2,        
    ff_window_d2    => ff_window_d2, 
    edh_presn       => edh_presn,
    din_d1          => din_d1,
    ap_word0        => ap_word0,
    ap_word1        => ap_word1,
    ap_word2        => ap_word2,            
    ff_word0        => ff_word0,
    ff_word1        => ff_word1,
    ff_word2        => ff_word2,
    anc_flag        => anc_flag,
    ap_flag         => ap_flag,
    ff_flag         => ff_flag,
    edherr_flag     => edherr_flag,
    edherr_cnt      => edherr_cnt,
    edherr_clr      => edherr_clr
    );

    edh_pre_rx      <= not edh_presn;
    anc_flag_rx     <= anc_flag(6 downto 2);
    ap_flag_rx      <= ap_flag(6 downto 2);
    ff_flag_rx      <= ff_flag(6 downto 2);



             
U5: edh_packet_hrs 
port map(     
    clk27           => clk,
    clk_en          => clk_en,
    mon0_ins1       => mon0_ins1,
    EDH_Ins_En      => enable,
    acount_d2       => acount_d2,    
    ap_word0        => ap_word0,
    ap_word1        => ap_word1,
    ap_word2        => ap_word2,            
    ff_word0        => ff_word0,
    ff_word1        => ff_word1,
    ff_word2        => ff_word2,
    anc_flag        => anc_flag,
    ap_flag         => ap_flag,
    ff_flag         => ff_flag,
    packet_win_d3   => packet_win_d3,
    edh_packet_d3   => edh_packet_d3 
    );            
             

    process
    begin
    wait until clk'event and clk='1';
    if clk_en='1' then
        if packet_win_d3 ='0' then
            dout <= din_d3;
        else
            dout <= edh_packet_d3;
        end if;
    end if;
    end process;
    
  
end fpga;

