
--*******************************************************************************************************************
--  Description:
--
--      gCHAN_REORDER_EN is used for re-order the audio channel mapping
--      if the bit 3 of iAUD_CHAN reppresents L/R clock, which means the input sequency is L1, L2, L3, ... L8, R1, R2,...R8,
--      then it is necessary to re-order the sequency to L1, R1, L2, R2, ... L8, R8
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2019/07/16  ZK          First draft
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity eth_tx_2110_am_packer is
generic(
    gCHAN_REORDER_EN    : std_logic:='1'    -- see description in the file header
    );
port (
    iSYS_RESET          : in    std_logic;
    -- Audio Interface
    iAUD_CLK48M         : in    std_logic;                          -- audio clock, 48MHz
    iAUD_VALID          : in    std_logic;
    iAUD_CHAN           : in    std_logic_vector(3 downto 0);       -- audio channel, bit 3 for L/R
    iAUD_DATA           : in    std_logic_vector(23 downto 0);
    iAUD_CUVZ           : in    std_logic_vector(3 downto 0);
    -- eth_hbrmp_encapsulate Interface
    iAXIS_CLK           : in    std_logic;
    oPAYLOAD_LENGTH     : out   std_logic_vector(10 downto 0);  -- number of video payload data for currnet request (counted in bytes)
    oBUFF_REQ           : out   std_logic;                      --  buffer request, cleared by iBUFF_ACK
    iBUFF_ACK           : in    std_logic;                      -- one clock high
    iBUFF_REN           : in    std_logic;
    oBUFF_RDATA         : out   std_logic_vector(63 downto 0);
    -- RTP Sequency Number
    iSEQ_NUM_CLEAR      : in    std_logic;
    oAM_SEQ_NUM         : out   std_logic_vector(15 downto 0);  -- under iAXIS_CLK domain
    -- debugs
    oSTATUS             : out   std_logic_vector(3 downto 0) 
);
end eth_tx_2110_am_packer;

architecture RTL of eth_tx_2110_am_packer is

    signal aud_valid        : std_logic;
    signal aud_chan         : std_logic_vector(3 downto 0);
    signal aud_data         : std_logic_vector(23 downto 0);
    signal aud_cuvz         : std_logic_vector(3 downto 0); 
    signal aud_valid_in     : std_logic;
    signal aud_chan_in      : std_logic_vector(2 downto 0);
    signal aud_data_in      : std_logic_vector(23 downto 0);
    signal aud_sys_rst      : std_logic;
    
    signal shift_mod_cnt    : std_logic_vector(2 downto 0);
    signal shift_aud_data   : std_logic_vector(63 downto 0);
    signal buff_data_cnt_top: std_logic_vector(7 downto 0);
    signal buff_data_cnt    : std_logic_vector(7 downto 0);
    signal packet_cnt_inc   : std_logic;
                                          
    signal aud_buff_rst     : std_logic;
    signal aud_buff_wen     : std_logic;      
    signal aud_buff_wdata   : std_logic_vector(63 downto 0);
    signal aud_buff_ren     : std_logic;  
    signal aud_buff_rdata   : std_logic_vector(63 downto 0);

    signal pktinfo_buff_wen : std_logic;     
    signal pktinfo_buff_ren : std_logic;  
    signal pktinfo_buff_full: std_logic;  
    signal pktinfo_buff_empty:std_logic;  
    signal aud_sys_rst_aclk : std_logic;     
    signal buff_req         : std_logic;     
    signal req_state_cnt    : std_logic_vector(1 downto 0);
    
    signal aud_seq_num      : std_logic_vector(15 downto 0);
    
--    attribute mark_debug    : string;
--    attribute mark_debug of iAUD_VALID          : signal is "true";
--    attribute mark_debug of iAUD_CHAN           : signal is "true";
--    attribute mark_debug of iAUD_DATA           : signal is "true";
--    attribute mark_debug of aud_valid_in        : signal is "true";
--    attribute mark_debug of aud_chan_in         : signal is "true";
--    attribute mark_debug of aud_data_in         : signal is "true";
--    attribute mark_debug of aud_sys_rst         : signal is "true";
--    attribute mark_debug of shift_mod_cnt       : signal is "true";
--    attribute mark_debug of aud_buff_wen        : signal is "true";
--    attribute mark_debug of buff_data_cnt       : signal is "true";
--    attribute mark_debug of packet_cnt_inc      : signal is "true";
    
--    attribute mark_debug of aud_sys_rst_aclk    : signal is "true";
--    attribute mark_debug of pktinfo_buff_empty  : signal is "true";
--    attribute mark_debug of req_state_cnt       : signal is "true";
--    attribute mark_debug of buff_req            : signal is "true";
--    attribute mark_debug of iBUFF_ACK           : signal is "true";
--    attribute mark_debug of iBUFF_REN           : signal is "true";
               
begin
        
    ------------------------------------------------------------
    -- Audio Channel Re-order
    ------------------------------------------------------------
    audio_reorder: if gCHAN_REORDER_EN='1' generate
        aud_ch_reorder_inst: entity work.aud_ch_reorder
        generic map(
            gCH_NUM         => 4,
            gDIR            => '1'  --RX:0; TX:1
            )
        port map(
            iCLK_IN         => iAUD_CLK48M,  -- Audio Clock
            iRST            => '0',         
            
            iAUD_VALID_IN   => iAUD_VALID,
            iAUD_CHAN_IN    => iAUD_CHAN,
            iAUD_DATA_IN    => iAUD_DATA,
            iAUD_CUVZ_IN    => iAUD_CUVZ,
            
            oAUD_VALID_OUT  => aud_valid,
            oAUD_CHAN_OUT   => aud_chan,
            oAUD_DATA_OUT   => aud_data,
            oAUD_CUVZ_OUT   => aud_cuvz 
        );
    end generate audio_reorder;
    
    audio_pass_in: if gCHAN_REORDER_EN='0' generate
        aud_valid   <= iAUD_VALID;
        aud_chan    <= iAUD_CHAN;
        aud_data    <= iAUD_DATA;
        aud_cuvz    <= iAUD_CUVZ;
    end generate audio_pass_in;
    
    ------------------------------------------------------------
    -- Audio Data Conversion
    ------------------------------------------------------------
    -- audio reset
    process(iAUD_CLK48M)
    begin
        if (iAUD_CLK48M'event and iAUD_CLK48M='1') then
            if (iSYS_RESET='1') then
                aud_sys_rst <= '1';
            elsif (aud_valid='1' and aud_chan="0000") then
                aud_sys_rst <= '0';
            end if;
        end if;
    end process;
                
    -- only support 8 channels
    process(iAUD_CLK48M)
    begin   
        if (iAUD_CLK48M'event and iAUD_CLK48M='1') then
            if (gCHAN_REORDER_EN='0') then
                if (aud_valid='1' and aud_chan(3)='0') then
                    aud_valid_in    <= '1';
                    aud_chan_in     <= aud_chan(2 downto 0);
                    aud_data_in     <= aud_data;
                else
                    aud_valid_in    <= '0';
                end if;
            else        -- timing from aud_ch_reorder
                aud_valid_in    <= aud_valid;
                aud_chan_in     <= aud_chan(3) & aud_chan(1 downto 0);
                aud_data_in     <= aud_data;
            end if;
        end if;
    end process;
    
    process(iAUD_CLK48M)
    begin
        if (iAUD_CLK48M'event and iAUD_CLK48M='1') then
            if (aud_sys_rst='1') then
                shift_mod_cnt   <= "000";
                shift_aud_data  <= (others=>'0');
                aud_buff_wen    <= '0';
            elsif (aud_valid_in='1') then
                shift_mod_cnt   <= shift_mod_cnt + '1';
                case shift_mod_cnt is
                when "000"  =>  
                                shift_aud_data  <= shift_aud_data(39 downto 0) & aud_data_in;
                                aud_buff_wen    <= '0';
                when "001"  =>
                                shift_aud_data  <= shift_aud_data(39 downto 0) & aud_data_in;
                                aud_buff_wen    <= '0';
                when "010"  =>
                                shift_aud_data  <= conv_std_logic_vector(0,64-8) & aud_data_in(7 downto 0);
                                aud_buff_wen    <= '1';
                                aud_buff_wdata  <= shift_aud_data(47 downto 0) & aud_data_in(23 downto 8);
                when "011"  =>
                                shift_aud_data  <= shift_aud_data(39 downto 0) & aud_data_in;
                                aud_buff_wen    <= '0';
                when "100"  =>
                                shift_aud_data  <= shift_aud_data(39 downto 0) & aud_data_in;
                                aud_buff_wen    <= '0';
                when "101"  =>
                                shift_aud_data  <= conv_std_logic_vector(0,64-16) & aud_data_in(15 downto 0);
                                aud_buff_wen    <= '1';
                                aud_buff_wdata  <= shift_aud_data(55 downto 0) & aud_data_in(23 downto 16);
                when "110"  =>
                                shift_aud_data  <= shift_aud_data(39 downto 0) & aud_data_in;
                                aud_buff_wen    <= '0';
                when "111"  =>
                                shift_aud_data  <= conv_std_logic_vector(0,64);
                                aud_buff_wen    <= '1';
                                aud_buff_wdata  <= shift_aud_data(39 downto 0) & aud_data_in;
                when others =>
                end case;
            else
                aud_buff_wen    <= '0';
            end if;
        end if;
    end process;
    
    -- packet infomation
    -- transmit 48 audio samples within 1ms, which means 48*8*24/64= 144 buff data, 1152 bytes
    buff_data_cnt_top   <= conv_std_logic_vector(144,8);
    process(iAUD_CLK48M)
    begin
        if (iAUD_CLK48M'event and iAUD_CLK48M='1') then
            if (aud_sys_rst='1') then
                buff_data_cnt   <= conv_std_logic_vector(1,8);
            elsif (aud_buff_wen='1') then
                if (buff_data_cnt=buff_data_cnt_top) then
                    buff_data_cnt   <= conv_std_logic_vector(1,8);
                else
                    buff_data_cnt   <= buff_data_cnt + '1';
                end if;
            end if;
        end if;
    end process;
    
    process(iAUD_CLK48M)
    begin
        if (iAUD_CLK48M'event and iAUD_CLK48M='1') then
            if (aud_buff_wen='1') then
                if (buff_data_cnt=buff_data_cnt_top) then
                    packet_cnt_inc  <= '1';
                else
                    packet_cnt_inc  <= '0';
                end if;
            else
                packet_cnt_inc  <= '0';
            end if;
        end if;
    end process;
                                          
    ------------------------------------------------------------
    -- Video Data Buffer & Request Control
    ------------------------------------------------------------
    aud_buff_rst    <= iSYS_RESET;      -- iSYS_RESET is de-asserted ahead of aud_sys_rst
    aud_buff_ren    <= iBUFF_REN;
    
    vid_fifo: entity work.async_fifo_top
    generic map(
        USE_GB_TABLE        => FALSE,       -- use table for gray-bin conversion instead of formula, only support FIFO_DEPTH_LOG2 is 3
        RAM_TYPE            => "block",
        FIFO_DEPTH_LOG2     => 9,         -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH          => 64,     
        ALMOST_FULL_OFFSET  => 4,         -- offset to full status
        ALMOST_EMPTY_OFFSET => 4           -- offset to empty status
    )
    port map(
        iRST            => aud_buff_rst,    -- reset, active high
        
        iWR_CLK         => iAUD_CLK48M,          
        iWR_EN          => aud_buff_wen,      
        iWR_DIN         => aud_buff_wdata,
    
        iRD_CLK         => iAXIS_CLK,   
        iRD_EN          => aud_buff_ren,   
        oRD_DOUT        => aud_buff_rdata,
        
        oFULL           => open,
        oALMOST_FULL    => open,
        oEMPTY          => open,
        oALMOST_EMPTY   => open,
        
        oOVERFLOW       => open
    );
    -- remap for network order
    oBUFF_RDATA     <= aud_buff_rdata(7 downto 0) & aud_buff_rdata(15 downto 8) & aud_buff_rdata(23 downto 16) & aud_buff_rdata(31 downto 24) &
                       aud_buff_rdata(39 downto 32) & aud_buff_rdata(47 downto 40) & aud_buff_rdata(55 downto 48) & aud_buff_rdata(63 downto 56);
    
    ------------------------------------------------------------
    -- Request Control
    ------------------------------------------------------------   
    process(iAUD_CLK48M)
    begin
        if (iAUD_CLK48M'event and iAUD_CLK48M='1') then
            pktinfo_buff_wen    <= packet_cnt_inc;
        end if;
    end process;
    
    payload_length_fifo: entity work.async_fifo_top
    generic map(
        USE_GB_TABLE        => FALSE,       -- use table for gray-bin conversion instead of formula, only support FIFO_DEPTH_LOG2 is 3
        RAM_TYPE            => "distributed",
        FIFO_DEPTH_LOG2     => 3,         -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH          => 2,     
        ALMOST_FULL_OFFSET  => 4,         -- offset to full status
        ALMOST_EMPTY_OFFSET => 4           -- offset to empty status
    )
    port map(
        iRST            => aud_buff_rst,    -- reset, active high
        
        iWR_CLK         => iAUD_CLK48M,          
        iWR_EN          => pktinfo_buff_wen,      
        iWR_DIN         => "00",
    
        iRD_CLK         => iAXIS_CLK,   
        iRD_EN          => pktinfo_buff_ren,   
        oRD_DOUT        => open,
        
        oFULL           => pktinfo_buff_full,              -- when full flag is asserted, stop to write data into fifo
        oALMOST_FULL    => open,
        oEMPTY          => pktinfo_buff_empty,             -- when empty flag is asserted, stop to read data from fifo
        oALMOST_EMPTY   => open,
        
        oOVERFLOW       => open
    );
      
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            aud_sys_rst_aclk    <= aud_sys_rst;
            if (aud_sys_rst_aclk='1') then
                buff_req        <= '0';
                pktinfo_buff_ren<= '0';
                req_state_cnt   <= "00";
            else
                case req_state_cnt is
                when "00"   => 
                                if (pktinfo_buff_empty='0') then
                                    pktinfo_buff_ren<= '1';
                                    req_state_cnt   <= "01";
                                end if;
                when "01"   => 
                                pktinfo_buff_ren    <= '0';
                                req_state_cnt       <= "10";
                when "10"   => 
                                buff_req            <= '1';
                                req_state_cnt       <= "11";
                when "11"   => 
                                if (iBUFF_ACK='1') then
                                    buff_req        <= '0';
                                    req_state_cnt   <= "00";
                                end if;
                when others =>
                end case;
            end if;
        end if;
    end process;
    oBUFF_REQ       <= buff_req;
    oPAYLOAD_LENGTH <= conv_std_logic_vector(1152,11);
    
    ------------------------------------------------------------
    -- Info
    ------------------------------------------------------------
    -- sequency number
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (iSEQ_NUM_CLEAR='1') then
                aud_seq_num <= (others=>'0');
            elsif (iBUFF_ACK='1') then
                aud_seq_num <= aud_seq_num + '1';
            end if;
        end if;
    end process;
    oAM_SEQ_NUM <= aud_seq_num;
    
end RTL;





