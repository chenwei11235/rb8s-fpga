--*******************************************************************************************************************
-- Description:
-- read data from fifo interface and write into microblaze bram
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/05/23  ligx        First Draft
--  1.2     2018/07/02  ligx        Add generic gSFP_ENABLE;
--                                  change lan data ports to x2
--  1.3     2018/07/11  ligx        fixed bug of sfp2 in state machine


library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.lan_proc_pkg.all;
use work.array_data_pkg.all;

entity data_in_if is
    port(        
        iCLK            : in    std_logic;
        iRST            : in    std_logic;   
        
        iRD_REQ         : in    tD1_x2; 
        oRD_REQ         : out   tD1_x2; 
        iRD_ERR         : in    tD1_x2;
        iRD_ACK         : in    tD1_x2;
        oRD_ACK         : out   tD1_x2;  --active one clock
        oRD_EN          : out   tD1_x2;  --active one clock
        iRD_DATA        : in    tD32_x2;
        iRD_LENGTH      : in    tD11_x2;
        
        oBRAM_ADDR      : out   std_logic_vector(31 downto 0);
        oBRAM_DOUT      : out   std_logic_vector(31 downto 0);
        oBRAM_EN        : out   std_logic;
        oBRAM_WE        : out   std_logic_vector(3 downto 0)
    );
end data_in_if;

architecture Behavioral of data_in_if is
    signal test_coutner : std_logic_vector(31 downto 0);
    
    signal rd_req_in    : tD1_x2;
    signal rd_req_out   : tD1_x2;
    signal rd_ack_in    : tD1_x2;
    signal rd_ack_out   : tD1_x2;
    signal rd_en        : tD1_x2;
    signal rd_data      : tD32_x2;
    signal rd_length    : tD11_x2;
    signal rd_data_cnt  : std_logic_vector(10 downto 0);
    
    signal bram_addr    : std_logic_vector(31 downto 0);
    signal bram_dout    : std_logic_vector(31 downto 0);
    signal bram_we      : std_logic_vector(3 downto 0);    
    signal rd_wait_cnt  : std_logic_vector(1 downto 0);
    
    type tREAD_STATE is (IDLE0, WAIT0_1CLK, READ_DATA0, WAIT_ACK0, 
                         IDLE1, WAIT1_1CLK, READ_DATA1, WAIT_ACK1);
    signal rd_stat      : tREAD_STATE;
    
    attribute mark_debug        : string;
--    attribute mark_debug of rd_wait_cnt          : signal is "true";
--    attribute mark_debug of rd_stat         : signal is "true";
--    attribute mark_debug of rd_req_in         : signal is "true";
--    attribute mark_debug of rd_req_out         : signal is "true";
--    attribute mark_debug of rd_ack_in         : signal is "true";
--    attribute mark_debug of rd_ack_out         : signal is "true";
--    attribute mark_debug of rd_en         : signal is "true";
--    attribute mark_debug of rd_data         : signal is "true";
--    attribute mark_debug of rd_data_cnt         : signal is "true";
--    attribute mark_debug of rd_length         : signal is "true";
--    attribute mark_debug of bram_addr         : signal is "true";
--    attribute mark_debug of bram_dout         : signal is "true";
--    attribute mark_debug of bram_we         : signal is "true";

begin
    rd_req_in   <= iRD_REQ;
    rd_ack_in   <= iRD_ACK;
    oRD_REQ     <= rd_req_out;
    process(iCLK)
    begin
        if(iCLK'event and iCLK = '1') then
            if(iRST = '1') then
                rd_stat <= IDLE0;
            else
                case (rd_stat) is
                when IDLE0 =>      --sfp0                    
                    bram_we     <= (others=>'0');                    
                    rd_data_cnt <= (others=>'0');
                    rd_en(0)    <= '0';
                    rd_en(1)    <= '0';  
                    rd_ack_out  <= (others=>'0');
                    rd_req_out  <= (others=>'0');
                    if(rd_req_in(0) = '1') and (iRD_ERR(0) = '0') then
                        if(iRD_LENGTH(0)(1 downto 0) = "00") then       --convert received data length to 32bits word counted
                            rd_length(0)    <= iRD_LENGTH(0)(10 downto 2);
                        else
                            rd_length(0)    <= iRD_LENGTH(0)(10 downto 2)+1;
                        end if; 
                        rd_req_out(0)   <= '1';                         --request interrupt to microblaze               
                        rd_stat         <= WAIT0_1CLK; 
                    else
                        rd_stat         <= IDLE1;                       --goto sfp1                                             
                    end if;
                when WAIT0_1CLK =>              --
                    rd_wait_cnt <= (others=>'0');
                    rd_en(0)    <= '1';
                    rd_stat     <= READ_DATA0;  
                    --bram_we     <= (others=>'0');
                when READ_DATA0 =>
                    rd_en(0)        <= '0'; 
                    if(iRD_ERR(0) = '1') then
                        rd_stat         <= IDLE1;                    --sfp1                              
                    elsif(rd_wait_cnt = "11") then                  --must wait 3 clocks 
                        bram_addr(9 downto 2)   <= rd_data_cnt(7 downto 0);
                        bram_dout   <= iRD_DATA(0);
                        bram_we     <= (others=>'1');
                        rd_data_cnt <= rd_data_cnt + '1';           --read data count
                        if(rd_data_cnt = rd_length(0)-1) then       --all data have read
                            rd_stat         <= WAIT_ACK0; 
                            rd_ack_out(0)   <= '1';                            
                        else                                        --reading
                            rd_stat     <= WAIT0_1CLK;                             
                        end if;
                    else
                       rd_wait_cnt  <= rd_wait_cnt + '1'; 
                    end if;
                when WAIT_ACK0 =>                                   --sfp0 wait microblaze rd_ack turn to high
                    --bram_we     <= (others=>'0');                    
                    if(rd_ack_in(0) = '1') then
                        rd_stat         <= IDLE1;                   --goto sfp1
                        rd_req_out(0)   <= '0';  
                        rd_ack_out(0)   <= '0';        
                    end if;
                when IDLE1 =>                                       --sfp1 
                    bram_we     <= (others=>'0'); 
                    rd_data_cnt <= (others=>'0');                                       
                    if(rd_req_in(1) = '1') and (iRD_ERR(1) = '0') then      --received data
                        if(iRD_LENGTH(1)(1 downto 0) = "00") then
                            rd_length(1)    <= iRD_LENGTH(1)(10 downto 2);  --convert received data length from coutn in bytes to count in 32bits word 
                        else
                            rd_length(1)    <= iRD_LENGTH(1)(10 downto 2)+1;
                        end if;                        
                        rd_stat         <= WAIT1_1CLK; 
                        rd_req_out(1)   <= '1';       --request interrupt to microblaze
                    else
                        rd_stat     <= IDLE0;                                              
                    end if;
                when WAIT1_1CLK =>
                    rd_wait_cnt <= (others=>'0');
                    rd_en(1)    <= '1';
                    rd_stat     <= READ_DATA1;  
                    --bram_we     <= (others=>'0');
                when READ_DATA1 =>
                    rd_en(1)        <= '0'; 
                    if(iRD_ERR(1) = '1') then
                        rd_stat         <= IDLE0;   --goto sfp0 idle                              
                    elsif(rd_wait_cnt = "11") then
                        bram_we     <= (others=>'1');
                        bram_addr(9 downto 2)   <= rd_data_cnt(7 downto 0);
                        bram_dout   <= iRD_DATA(1);
                        rd_data_cnt <= rd_data_cnt + '1';
                        if(rd_data_cnt = rd_length(1)-1) then
                            rd_stat         <= WAIT_ACK1; 
                            rd_ack_out(1)   <= '1';             
                        else
                            rd_stat     <= WAIT1_1CLK;                             
                        end if;
                    else
                       rd_wait_cnt  <= rd_wait_cnt + '1'; 
                    end if;
                when WAIT_ACK1 =>
                    if(rd_ack_in(1) = '1') then
                        rd_stat         <= IDLE0; 
                        rd_req_out(1)   <= '0';
                        rd_ack_out(1)   <= '0';                
                    end if;
                when others =>
                end case;
            end if;
        end if;
    end process;
    
    oRD_EN      <= rd_en;
    oRD_ACK     <= rd_ack_out;
    oBRAM_EN    <= '1';
    oBRAM_WE    <= bram_we;
    oBRAM_ADDR  <= bram_addr;
    oBRAM_DOUT  <= bram_dout;

end Behavioral;
