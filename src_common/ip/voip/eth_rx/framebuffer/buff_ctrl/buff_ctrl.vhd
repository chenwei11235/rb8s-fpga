
--*******************************************************************************************************************
--  Description:
--  Calculate ddr write address
--  64bit eth data convert to 256bit ddr write data
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2019/09/23  ligx        First draft
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity buff_ctrl is
    Port (       
        iETH_AXI_CLK            : in    std_logic;
        iSYS_RST                : in    std_logic;
        iTIMER_US               : in    std_logic;  
        
        -- eth      
        iMD_PL_FSTART           : in    std_logic;                       -- flag for the first packet of video frame 
        iPKT_ACT_PRES           : in    std_logic;
        
        -- video timing
        iVID_START              : in    std_logic;
        
        -- buffer parameter
        iBUFF_MAX_PAGE          : in    std_logic_vector(5 downto 0);
        iBUFF_DELAY_FRAME       : in    std_logic_vector(5 downto 0);
        -- write buffer status
        oBUFF_WR_PAGE_NUM       : out   std_logic_vector(5 downto 0);       -- current write ddr page number 
        iBUFF_WR_PKT_NUM        : in    std_logic_vector(12 downto 0);      -- current write packet number inside page
        -- read buffer status
        oBUFF_RD_PAGE_NUM       : out   std_logic_vector(5 downto 0);       -- current read ddr page number 
        iBUFF_RD_PKT_NUM        : in    std_logic_vector(12 downto 0)       -- current read packet number inside page
        
    );
end buff_ctrl;

architecture Behavioral of buff_ctrl is
    
    signal reset_d1         : std_logic;
    
    signal eth_pkt_start_d1     : std_logic;
    signal eth_pkt_start_up     : std_logic;
    signal eth_pkt_start_up_d1  : std_logic;
    
    signal vid_start_d1         : std_logic;
    signal vid_start_d2         : std_logic;
    signal vid_start_up         : std_logic;
    signal vid_start_mask       : std_logic;
    signal vid_start_dly        : std_logic;
    
    signal  buff_delay          : std_logic_vector(21 downto 0);
    signal  buff_delay_d1       : std_logic_vector(21 downto 0);
    signal  buff_delay_x        : std_logic;
    signal  buff_delay_x_d1     : std_logic;
    signal  buff_delay_x_d2     : std_logic;
    signal  buff_delay_xor      : std_logic;
    signal  delay_time_cnt      : std_logic_vector(15 downto 0);
    signal  delay_frm_cnt       : std_logic_vector(5 downto 0);
    signal  delay_time_over     : std_logic;
    signal  delay_frm_over      : std_logic;
    signal  buff_wr_start       : std_logic;
    signal  buff_rd_start       : std_logic;
    
    signal  reset_assert        : std_logic;
    signal  reset_assert_d1     : std_logic;
    signal  eth_buff_wr_cnt     : std_logic_vector(5 downto 0);
    signal  eth_buff_wr_last    : std_logic_vector(5 downto 0);
    signal  vid_buff_rd_cnt     : std_logic_vector(5 downto 0);
    signal  buff_delay_cnt      : std_logic_vector(5 downto 0);
    
--    attribute mark_debug        : string;
--    attribute mark_debug of eth_pkt_start_up_d1         : signal is "true";
--    attribute mark_debug of eth_pkt_start_up            : signal is "true";
--    attribute mark_debug of vid_start_up                : signal is "true";
--    attribute mark_debug of vid_start_mask              : signal is "true";
--    attribute mark_debug of eth_buff_wr_cnt             : signal is "true";
--    attribute mark_debug of vid_buff_rd_cnt             : signal is "true";
begin   
    
    process(iETH_AXI_CLK)
    begin
        if(iETH_AXI_CLK'event and iETH_AXI_CLK='1') then 
            reset_d1    <= iSYS_RST;
             
            eth_pkt_start_d1   <= iMD_PL_FSTART;
            eth_pkt_start_up_d1<= eth_pkt_start_up;
            
            vid_start_d1        <= iVID_START;
            vid_start_d2        <= vid_start_d1;  
            vid_start_up        <= vid_start_d1 and (not vid_start_d2);                    
        end if;
    end process; 
    
    eth_pkt_start_up <= iMD_PL_FSTART and (not eth_pkt_start_d1);
    
    process(iETH_AXI_CLK)
    begin
        if(iETH_AXI_CLK'event and iETH_AXI_CLK='1') then 
            if(iSYS_RST = '1') then
                reset_assert    <= '1';
            elsif (eth_pkt_start_up = '1') then
                reset_assert    <= '0';
            end if; 
        end if;
    end process;
    
    process(iETH_AXI_CLK)
    begin
        if(iETH_AXI_CLK'event and iETH_AXI_CLK='1') then 
            if(reset_assert = '1') then
                eth_buff_wr_cnt     <= (others=>'0');
            elsif (eth_pkt_start_up_d1 = '1') then
                eth_buff_wr_last    <= eth_buff_wr_cnt;
                if (eth_buff_wr_cnt=iBUFF_MAX_PAGE) then
                    eth_buff_wr_cnt <= (others=>'0');
                else
                    eth_buff_wr_cnt <= eth_buff_wr_cnt + '1';
                end if;
            end if; 
        end if;
    end process;  
    
    oBUFF_WR_PAGE_NUM   <= eth_buff_wr_cnt;
    
    process(iETH_AXI_CLK)
    begin
        if(iETH_AXI_CLK'event and iETH_AXI_CLK='1') then 
            if(reset_assert = '1') then
                reset_assert_d1     <= '1';
            elsif (eth_pkt_start_up_d1='1') then -- hold reset until the first page is written done
                reset_assert_d1 <= '0';
            end if;
            
            if(reset_assert_d1='1')then
                buff_delay_cnt  <= (others=>'0');
                vid_start_mask  <= '1';
            elsif(vid_start_up = '1') then
                buff_delay_cnt <= buff_delay_cnt + '1';
                if (buff_delay_cnt = iBUFF_DELAY_FRAME) then
                    vid_start_mask  <= '0';
                end if;
            end if;
            
            vid_start_dly   <= vid_start_d1 and (not vid_start_mask);
            if (vid_start_dly='1') then
                if (eth_buff_wr_last<iBUFF_DELAY_FRAME) then
                    vid_buff_rd_cnt   <= iBUFF_MAX_PAGE - iBUFF_DELAY_FRAME + eth_buff_wr_last + '1';
                else
                    vid_buff_rd_cnt   <= eth_buff_wr_last - iBUFF_DELAY_FRAME;
                end if;            
            end if;
        end if;
    end process;  
        
    oBUFF_RD_PAGE_NUM   <= vid_buff_rd_cnt;    
   
end Behavioral;
