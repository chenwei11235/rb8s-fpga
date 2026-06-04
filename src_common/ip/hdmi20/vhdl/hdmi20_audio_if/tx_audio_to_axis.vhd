--*******************************************************************************************************************
--  Description:
--  axi stream audio data format,oTX_AUD_tdata:
--  31    30    29    28  |    27-4      |       3-0
--  P     C     U     V   | audio_sample |  preamble code
-- preamble code:0001 ->subframe1/start of audio block
--               0010 ->subframe1
--               0011 ->subframe2
--
--  audio bus data format,iAUD_DATA:
--  27    26    25    24  |    23-0      
--  C     U     V     Z   | audio_sample 
--
-- channel map
--audio bus:  iAUD_CH          0, 1, 2, 3, ....8, 9, 10,11
--            iAUD_DATA        L1,L2,L3,L4,....R1,R2,R3,R4
--axi stream£º oTX_AUD_tid     0, 1, 2, 3, 4, 5, 6, 7
--             oTX_AUD_tdata   L1,R1,L2,R2,L3,R3,L4,R4
--      
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/09/15  LIGX        First draft
--  1.2     2018/04/27  ligx        remove sfifo
--                                  update aud_ch_reorder port
--                                  Add iAUD_MUTE port
--  1.3     2018/05/15  ligx        calculate parity bit in audio data
--  1.4     2018/06/05  ligx        correct preamble_code
--	1.5		2018/06/06	ligx		Add oAUD_ERR port
--  1.6     2018/06/06	ligx		detected audio data is always 0 in 1s,output aud_err
--  1.7     2018/10/28  ZK          Generate preamble_code for Z bit on Channel 0 only
--  1.8     2018/10/31  ZK          Add iAUD_RST for aud_ch_reorder
--*******************************************************************************************************************

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

entity tx_audio_to_axis is
port(
    iAUD_CLK            : in    std_logic;  --aud_clk 49.152M
    iAUD_RST            : in    std_logic;
    --system audio bus
    iAUD_VALID          : in    std_logic;
    iAUD_CH             : in    std_logic_vector(3 downto 0);
    iAUD_DATA           : in    std_logic_vector(27 downto 0);
    --audio control 
    iAUD_MUTE           : in    std_logic;
    oAUD_ERR            : out   std_logic;
    --axi stream audio bus
    oTX_AUD_tvalid      : out   std_logic;
    oTX_AUD_tid         : out   std_logic_vector(2 downto 0);
    oTX_AUD_tdata       : out   std_logic_vector(31 downto 0);
    iTX_AUD_tready      : in    std_logic
    );
end tx_audio_to_axis;

architecture Behavioral of tx_audio_to_axis is
    signal  aud_valid_in    : std_logic;
    signal  aud_ch_in       : std_logic_vector(3 downto 0);
    signal  aud_data_in     : std_logic_vector(23 downto 0);  
    signal  aud_cuvz_in     : std_logic_vector(3 downto 0);
    signal  aud_start_flag  : std_logic;
    
    signal aud_err          : std_logic;
    signal aud_no_sig_cnt   : std_logic_vector(15 downto 0);     
    
    signal  aud_data        : std_logic_vector(23 downto 0);    
    signal  aud_valid       : std_logic;
    signal  aud_ch          : std_logic_vector(3 downto 0);   
    signal  aud_cuvz        : std_logic_vector(3 downto 0);
    signal  axi_state       : std_logic_vector(1 downto 0);
    
    signal  z_bit           : std_logic;
    signal  aud_valid_out   : std_logic;
    signal  aud_valid_dcnt  : std_logic_vector(4 downto 0);
    signal  aud_data_smpl   : std_logic_vector(23 downto 0);
    signal  aud_data_merge  : std_logic_vector(26 downto 0);
    signal  preamble_code   : std_logic_vector(1 downto 0);
    
    signal  parity_bit      : std_logic;
    
    signal  tx_aud_tid      : std_logic_vector(2 downto 0);
    signal  tx_aud_tid_d1   : std_logic_vector(2 downto 0);
    signal  chan_seq_err    : std_logic;
    signal  valid_intv_cnt  : std_logic_vector(8 downto 0);
    signal  valid_intv_cnt_q: std_logic_vector(8 downto 0);
    signal  valid_intv_err  : std_logic;
    
    attribute mark_debug    : string;
    
--    attribute mark_debug of iAUD_RST            : signal is "true";
--    attribute mark_debug of iAUD_VALID          : signal is "true";
--    attribute mark_debug of iAUD_CH             : signal is "true";
--    attribute mark_debug of iAUD_DATA           : signal is "true";
--    attribute mark_debug of aud_valid           : signal is "true";
--    attribute mark_debug of aud_ch              : signal is "true";
--    attribute mark_debug of aud_data            : signal is "true";
--    attribute mark_debug of aud_cuvz            : signal is "true";
--    attribute mark_debug of aud_start_flag      : signal is "true";
--    attribute mark_debug of oTX_AUD_tvalid      : signal is "true";
--    attribute mark_debug of oTX_AUD_tid         : signal is "true";
--    attribute mark_debug of oTX_AUD_tdata       : signal is "true";
--    attribute mark_debug of iTX_AUD_tready      : signal is "true";
    
--    attribute mark_debug of chan_seq_err        : signal is "true";
--    attribute mark_debug of valid_intv_err      : signal is "true";
--    attribute mark_debug of valid_intv_cnt_q    : signal is "true";
    
--    attribute mark_debug of aud_no_sig_cnt         : signal is "true";
--    attribute mark_debug of iAUD_VALID          : signal is "true";
--    attribute mark_debug of oAUD_ERR         : signal is "true";
    
begin   
     
    process(iAUD_CLK)
    begin
        if(iAUD_CLK'event and iAUD_CLK = '1') then
--            aud_valid_in    <= iAUD_VALID and (not iAUD_CH(2)) and aud_start_flag;
            aud_valid_in    <= iAUD_VALID and (not iAUD_CH(2));
            aud_ch_in       <= iAUD_CH(3) & '0' & iAUD_CH(1 downto 0);
            aud_data_in     <= iAUD_DATA(23 downto 0);
            aud_cuvz_in     <= iAUD_DATA(27 downto 24);
            if(iAUD_RST = '1') then
                aud_start_flag  <= '0';
            elsif(iAUD_VALID = '1' and iAUD_CH = "1111") then
                aud_start_flag  <= '1';
            end if;
        end if;
    end process;
    
    --detect audio data  
    aud_err <= '1' when aud_no_sig_cnt = x"bb7f" else '0';  --1s
    process(iAUD_CLK)
    begin
        if(iAUD_CLK'event and iAUD_CLK = '1') then
            oAUD_ERR    <= aud_err;
            if(iAUD_VALID = '1') and (iAUD_CH = "0000") then
                if(iAUD_DATA(23 downto 0) /= x"000000") then
                    aud_no_sig_cnt  <= (others=>'0');
                elsif(aud_no_sig_cnt /= x"bb7f") then 
                    aud_no_sig_cnt  <= aud_no_sig_cnt + '1';
                end if;
            end if;
        end if;
    end process;
    
    aud_ch_reorder_inst :entity work.aud_ch_reorder
    generic map(
        gCH_NUM     => 4,
        gDIR        => '1'
        )
    port map(            
        iCLK_IN             =>  iAUD_CLK,                      -- 49.152m
        iRST                =>  iAUD_RST,
        
        iAUD_VALID_IN       =>  aud_valid_in,
        iAUD_CHAN_IN        =>  aud_ch_in,
        iAUD_DATA_IN        =>  aud_data_in,
        iAUD_CUVZ_IN        =>  aud_cuvz_in,
        
        oAUD_VALID_OUT      =>  aud_valid,
        oAUD_CHAN_OUT       =>  aud_ch, 
        oAUD_DATA_OUT       =>  aud_data,
        oAUD_CUVZ_OUT       =>  aud_cuvz        
        ); 
    
    z_bit   <= aud_cuvz(0);
    process(iAUD_CLK)
    begin
        if(iAUD_CLK'event and iAUD_CLK = '1') then
            if(aud_ch(0) = '1') then        --right channel
                preamble_code   <= "11";
            elsif(z_bit = '1') then         --start of frame and left channel
                preamble_code   <= "01";
            else
                preamble_code   <= "10";    --left channel
            end if;
        end if;
    end process;      
    
    aud_data_smpl   <= aud_data when iAUD_MUTE = '0' else (others=>'0');
    aud_data_merge  <= aud_cuvz(3 downto 1) & aud_data_smpl;  --
    
    parity_bit      <=  aud_data_merge(0) xor aud_data_merge(1) xor aud_data_merge(2) xor aud_data_merge(3) xor
                        aud_data_merge(4) xor aud_data_merge(5) xor aud_data_merge(6) xor aud_data_merge(7) xor
                        aud_data_merge(8) xor aud_data_merge(9) xor aud_data_merge(10) xor aud_data_merge(11) xor 
                        aud_data_merge(12) xor aud_data_merge(13) xor aud_data_merge(14) xor aud_data_merge(15) xor 
                        aud_data_merge(16) xor aud_data_merge(17) xor aud_data_merge(18) xor aud_data_merge(19) xor 
                        aud_data_merge(20) xor aud_data_merge(21) xor aud_data_merge(22) xor aud_data_merge(23) xor 
                        aud_data_merge(24) xor aud_data_merge(25) xor aud_data_merge(26) ;  
    process(iAUD_CLK)
    begin
        if(iAUD_CLK'event and iAUD_CLK = '1') then  
--            aud_valid_out   <= aud_valid and iTX_AUD_tready; 
            if ((aud_valid and iTX_AUD_tready)='1') then
                aud_valid_dcnt  <= (others=>'0');
            elsif (aud_valid_dcnt(4)='0') then
                aud_valid_dcnt  <= aud_valid_dcnt + '1';
            end if;
            if (aud_valid_dcnt="01111") then
                aud_valid_out   <= '1';
            else
                aud_valid_out   <= '0';
            end if;
            oTX_AUD_tvalid                  <= aud_valid_out;  
            oTX_AUD_tdata(31 downto 28)     <= parity_bit & aud_cuvz(3 downto 1);         --pcuv & audio sample
            oTX_AUD_tdata(27 downto 4)      <= aud_data_smpl;                            --audio sample data
            oTX_AUD_tdata(3 downto 0)       <= "00" &  preamble_code;                   --preamble code
            oTX_AUD_tid                     <= aud_ch(3) & aud_ch(1 downto 0);           --0-7ch              
        end if;
    end process; 
    
    -- for debugging only
    tx_aud_tid  <= aud_ch(3) & aud_ch(1 downto 0);
    process(iAUD_CLK)
    begin
        if (iAUD_CLK'event and iAUD_CLK = '1') then
            if (aud_valid_out='1') then
                tx_aud_tid_d1   <= tx_aud_tid;
                if (tx_aud_tid/=(tx_aud_tid_d1 + '1')) then
                    chan_seq_err    <= '1';
                else
                    chan_seq_err    <= '0';
                end if;
            end if;
        end if;
    end process;
    
    process(iAUD_CLK)
    begin
        if (iAUD_CLK'event and iAUD_CLK = '1') then
            if (aud_valid_out='1') then
                valid_intv_cnt  <= (others=>'0');
                valid_intv_cnt_q<= valid_intv_cnt;
            else
                valid_intv_cnt  <= valid_intv_cnt + '1';
            end if;
            if (valid_intv_cnt_q=conv_std_logic_vector(64-1,9) or valid_intv_cnt_q=conv_std_logic_vector(320-1,9)) then
                valid_intv_err  <= '0';
            else
                valid_intv_err  <= '1';
            end if;
        end if;
    end process;
       
end Behavioral;
