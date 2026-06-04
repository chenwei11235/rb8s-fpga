-----------------------------------------------------------------------------------------
--  Description
--      in wait_done mode, once a client occupies the engine, then it won't be released until 
--              its request flag is cleared.
--      in the "rtl" mode, once a client occupies more than 16 intervals, it will be forced
--              to alter to another one if other clients are requesting
--
--      Note: the scan slot (cmd_dur_top) should be selected appropriately. If it is bigger, then
--            it may cause downstream client receive data in a longer period. If it is smaller,
--            it may significant reduce the DDR bandwidth (for example, if cmd_dur_top=1, the DDR
--            bandwidth is pretty lower.)
--      
-----------------------------------------------------------------------------------------
-- Rev  Author          Date            Changes
-- ---- -------------- ---------- ---------------------------------------------------
-- 1.1  ZK              2017/06/20      Initial version
-- 1.2  ZK              2017/12/13      Comment the architecture "equal_scan"
-- 1.3  ZK              2018/01/15      Design a new mechanism
-- 1.4  ZK              2018/05/01      Respond 8 commands for each client to accelerate the scan period
-- 1.5  ZK              2018/05/25      Change the scan period for each client back to 16 to improve DDR bandwidth efficiency
-- 1.6  ZK              2018/12/11      Correct the judgment for "client_req_x2((id+31) downto (id))"
-- 1.7  ZK              2018/12/13      Add port iScanMode to dynamically control the scanning duration
-----------------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.ddr_intf_pkg.all;

entity chan_scan is
generic(
    gMAX_CONT_SLOT      : integer:=1    -- max continuous slot for a single channel,1-16
    );
port (
    -- System Reset
    iReset              : in    std_logic;          -- System Reset
    iScanMode           : in    std_logic_vector(3 downto 0);
    -- Clock
    iApp_Clk            : in    std_logic;          -- APP Clock of DDR Controller
    -- Writing
    iAppWrREQ           : in    tARBITER_CMD;
    oAppWrACK           : out   tARBITER_CMD;
    -- Reading
    iAppRdREQ           : in    tARBITER_CMD;
    oAppRdACK           : out   tARBITER_CMD;
    -- Arbiting Result
    oCmdTrigger         : out   std_logic;
    oCmdW0R1            : out   std_logic;
    oCmdChanID          : out   std_logic_vector(cARBITER_CHAN_MAX-1 downto 0);
    -- AAP Status
    iCmdDone            : in    std_logic
);
end chan_scan;

architecture rtl of chan_scan is
    
    signal scan_mode        : std_logic_vector(3 downto 0);
    signal client_req_x2    : std_logic_vector(4*16-1 downto 0);
    signal client_cmd_x2    : std_logic_vector(4*16-1 downto 0);
    signal app_wr_ack       : std_logic_vector(16-1 downto 0);
    signal app_rd_ack       : std_logic_vector(16-1 downto 0);
    signal cmd_trigger      : std_logic;
    signal cmd_w0r1         : std_logic;
    signal cmd_chan_id      : std_logic_vector(4 downto 0);
    signal id               : integer range 0 to (2*16-1);
    signal cmd_dur_cnt      : std_logic_vector(5 downto 0);
    signal cmd_dur_top      : std_logic_vector(5 downto 0);
    
    signal cmd_done_d1      : std_logic;
    signal cmd_trigger_o    : std_logic;
    signal cmd_w0r1_o       : std_logic;
    signal cmd_chan_id_o    : std_logic_vector(4-1 downto 0);
    
--    attribute mark_debug    : string;
--    attribute mark_debug of cmd_dur_cnt : signal is "true";
                    
begin
    
    double_ext: for i in 0 to (16-1) generate
        client_req_x2(i)        <= iAppWrREQ(i) and cARBITER_WCHAN_EN(i);
        client_req_x2(16+i)     <= iAppRdREQ(i) and cARBITER_RCHAN_EN(i);
        client_req_x2(2*16+i)   <= iAppWrREQ(i) and cARBITER_WCHAN_EN(i);
        client_req_x2(3*16+i)   <= iAppRdREQ(i) and cARBITER_RCHAN_EN(i);
        client_cmd_x2(i)        <= '0';
        client_cmd_x2(16+i)     <= '1';
        client_cmd_x2(2*16+i)   <= '0';
        client_cmd_x2(3*16+i)   <= '1';
    end generate;
    
    process(iApp_Clk)
    begin
        if (iApp_Clk'event and iApp_Clk='1') then
            scan_mode   <= iScanMode;
        end if;
    end process;
    cmd_dur_top <= "011111" when scan_mode="0000" else
                   "001111" when scan_mode="0001" else
                   "000111" when scan_mode="0010" else
                   "111111" when scan_mode="0011" else
                   "111111";
    id          <= conv_integer(cmd_chan_id);
    process(iApp_Clk)
    begin
        if (iApp_Clk'event and iApp_Clk='1') then
            if (iReset='1') then
                cmd_trigger     <= '0';
                cmd_w0r1        <= '0';
                cmd_chan_id     <= (others=>'0');
                cmd_dur_cnt     <= (others=>'0');
            elsif (iCmdDone='1') then
                if (cmd_dur_cnt=cmd_dur_top) then   -- reach up to the max response duration for a single command
                    if (client_req_x2((id+31) downto (id+1))=conv_std_logic_vector(0,31)) then  -- no request from other clients, still respond to current client
                        cmd_trigger <= client_req_x2(id);
                        cmd_chan_id <= cmd_chan_id;
                        cmd_w0r1    <= client_cmd_x2(id);
                    else    -- there is other command, jump to other clinet
                        cmd_trigger <= '1';
                        cmd_dur_cnt <= (others=>'0');
                        for i in 31 downto 1 loop
                            if (client_req_x2(id+i)='1') then
                                cmd_chan_id <= cmd_chan_id + conv_std_logic_vector(i,5);
                                cmd_w0r1    <= client_cmd_x2(id+i);
                            end if;
                        end loop;
                    end if;
                else
                    if (client_req_x2((id+31) downto (id))=conv_std_logic_vector(0,32)) then  -- no request from all clients
                        cmd_trigger <= '0';
                        cmd_dur_cnt <= (others=>'0');
                    elsif (client_req_x2(id)='1') then  -- respond to current clinet
                        cmd_trigger <= '1';
                        cmd_dur_cnt <= cmd_dur_cnt + '1';
                        cmd_chan_id <= cmd_chan_id;
                        cmd_w0r1    <= client_cmd_x2(id);
                    else    -- respond to other client
                        cmd_trigger <= '1';
                        cmd_dur_cnt <= (others=>'0');
                        for i in 31 downto 1 loop
                            if (client_req_x2(id+i)='1') then
                                cmd_chan_id <= cmd_chan_id + conv_std_logic_vector(i,5);
                                cmd_w0r1    <= client_cmd_x2(id+i);
                            end if;
                        end loop;
                    end if;
                end if;
            end if;
        end if;
    end process;

    process(iApp_Clk)
    begin
        if (iApp_Clk'event and iApp_Clk='1') then
            if (iReset='1') then
                cmd_done_d1 <= '0';
            else
                cmd_done_d1 <= iCmdDone;
            end if;
        end if;
    end process;
      
    process(iApp_Clk)
    begin
        if (iApp_Clk'event and iApp_Clk='1') then
            if (iReset='1') then
                cmd_trigger_o   <= '0';
                cmd_w0r1_o      <= '0';
                cmd_chan_id_o   <= (others=>'0');
                app_wr_ack      <= (others=>'0');
                app_rd_ack      <= (others=>'0');
            elsif (cmd_done_d1='0') then   -- clear signals for holding one-clock only
                cmd_trigger_o   <= '0';
                app_wr_ack      <= (others=>'0');   
                app_rd_ack      <= (others=>'0');
            elsif (cmd_done_d1='1') then
                cmd_trigger_o   <= cmd_trigger;
                cmd_w0r1_o      <= cmd_w0r1;
                cmd_chan_id_o   <= cmd_chan_id(4-1 downto 0);
                app_wr_ack      <= (others=>'0');
                app_rd_ack      <= (others=>'0');
                if (cmd_trigger='1' and cmd_w0r1='0') then
                    app_wr_ack(conv_integer(cmd_chan_id(4-1 downto 0))) <= '1';
                end if;
                if (cmd_trigger='1' and cmd_w0r1='1') then
                    app_rd_ack(conv_integer(cmd_chan_id(4-1 downto 0))) <= '1';
                end if;
            end if;
        end if;
    end process;
    oCmdTrigger     <= cmd_trigger_o;
    oCmdW0R1        <= cmd_w0r1_o;
    oCmdChanID      <= cmd_chan_id_o;
    
    ack_out: for i in 0 to (cARBITER_CHAN_INT-1) generate
        oAppWrACK(i)    <= app_wr_ack(i);
        oAppRdACK(i)    <= app_rd_ack(i);
    end generate ack_out;
    
end rtl;




--architecture wait_done of chan_scan is
   
--    signal app_wr_req_x2    : std_logic_vector(2*cARBITER_CHAN_INT-1 downto 0);
--    signal app_wr_ack       : std_logic_vector(cARBITER_CHAN_INT-1 downto 0);
--    signal app_rd_req_x2    : std_logic_vector(2*cARBITER_CHAN_INT-1 downto 0);
--    signal app_rd_ack       : std_logic_vector(cARBITER_CHAN_INT-1 downto 0);
--    signal cmd_trigger      : std_logic;
--    signal cmd_w0r1         : std_logic;
--    signal cmd_chan_id      : std_logic_vector(cARBITER_CHAN_MAX-1 downto 0);
--    signal id               : integer range 0 to (cARBITER_CHAN_INT-1);
--    signal cmd_done_d1      : std_logic;
--    signal cmd_trigger_o    : std_logic;
--    signal cmd_w0r1_o       : std_logic;
--    signal cmd_chan_id_o    : std_logic_vector(cARBITER_CHAN_MAX-1 downto 0);
                    
--begin
    
--    double_ext: for i in 0 to (cARBITER_CHAN_INT-1) generate
--        app_wr_req_x2(i)                    <= iAppWrREQ(i) and cARBITER_WCHAN_EN(i);
--        app_wr_req_x2(cARBITER_CHAN_INT+i)  <= iAppWrREQ(i) and cARBITER_WCHAN_EN(i);
--        app_rd_req_x2(i)                    <= iAppRdREQ(i) and cARBITER_RCHAN_EN(i);
--        app_rd_req_x2(cARBITER_CHAN_INT+i)  <= iAppRdREQ(i) and cARBITER_RCHAN_EN(i);
--    end generate;
    
--    id  <= conv_integer(cmd_chan_id);        
--    process(iApp_Clk)
--    begin
--        if (iApp_Clk'event and iApp_Clk='1') then
--            if (iReset='1') then
--                cmd_trigger     <= '0';
--                cmd_w0r1        <= '0';
--                cmd_chan_id     <= (others=>'0');
--            elsif (iCmdDone='1') then
--                    if (cmd_w0r1='0') then       -- write command scan
--                    if (app_wr_req_x2(id)='1') then
--                        cmd_trigger <= '1';
--                        cmd_chan_id <= cmd_chan_id;
--                    elsif (app_wr_req_x2(id+1)='1') then
--                        cmd_trigger <= '1';
--                        cmd_chan_id <= cmd_chan_id + "0001";
--                    elsif (app_wr_req_x2(id+2)='1') then
--                        cmd_trigger <= '1';
--                        cmd_chan_id <= cmd_chan_id + "0010";
--                    elsif (app_wr_req_x2(id+3)='1') then
--                        cmd_trigger <= '1';
--                        cmd_chan_id <= cmd_chan_id + "0011";                    
--                    elsif (app_wr_req_x2(id+4)='1') then
--                        cmd_trigger <= '1';
--                        cmd_chan_id <= cmd_chan_id + "0100";
--                    elsif (app_wr_req_x2(id+5)='1') then
--                        cmd_trigger <= '1';
--                        cmd_chan_id <= cmd_chan_id + "0101";
--                    elsif (app_wr_req_x2(id+6)='1') then
--                        cmd_trigger <= '1';
--                        cmd_chan_id <= cmd_chan_id + "0110";
--                    elsif (app_wr_req_x2(id+7)='1') then
--                        cmd_trigger <= '1';
--                        cmd_chan_id <= cmd_chan_id + "0111";                
--                    elsif (app_wr_req_x2(id+8)='1') then
--                        cmd_trigger <= '1';
--                        cmd_chan_id <= cmd_chan_id + "1000"; 
--                    elsif (app_wr_req_x2(id+9)='1') then
--                        cmd_trigger <= '1';
--                        cmd_chan_id <= cmd_chan_id + "1001";
--                    elsif (app_wr_req_x2(id+10)='1') then
--                        cmd_trigger <= '1';
--                        cmd_chan_id <= cmd_chan_id + "1010";
--                    elsif (app_wr_req_x2(id+11)='1') then
--                        cmd_trigger <= '1';
--                        cmd_chan_id <= cmd_chan_id + "1011";                    
--                    elsif (app_wr_req_x2(id+12)='1') then
--                        cmd_trigger <= '1';
--                        cmd_chan_id <= cmd_chan_id + "1100";
--                    elsif (app_wr_req_x2(id+13)='1') then
--                        cmd_trigger <= '1';
--                        cmd_chan_id <= cmd_chan_id + "1101";
--                    elsif (app_wr_req_x2(id+14)='1') then
--                        cmd_trigger <= '1';
--                        cmd_chan_id <= cmd_chan_id + "1110";
--                    elsif (app_wr_req_x2(id+15)='1') then
--                        cmd_trigger <= '1';
--                        cmd_chan_id <= cmd_chan_id + "1111";
--                    else
--                        cmd_trigger <= '0';
--                        cmd_chan_id <= (others=>'0');
--                        cmd_w0r1    <= '1';     -- flip to read
--                    end if;
--                else            -- read command scan
--                    if (app_rd_req_x2(id)='1') then
--                        cmd_trigger <= '1';
--                        cmd_chan_id <= cmd_chan_id;
--                    elsif (app_rd_req_x2(id+1)='1') then
--                        cmd_trigger <= '1';
--                        cmd_chan_id <= cmd_chan_id + "0001";
--                    elsif (app_rd_req_x2(id+2)='1') then
--                        cmd_trigger <= '1';
--                        cmd_chan_id <= cmd_chan_id + "0010";
--                    elsif (app_rd_req_x2(id+3)='1') then
--                        cmd_trigger <= '1';
--                        cmd_chan_id <= cmd_chan_id + "0011";                    
--                    elsif (app_rd_req_x2(id+4)='1') then
--                        cmd_trigger <= '1';
--                        cmd_chan_id <= cmd_chan_id + "0100";
--                    elsif (app_rd_req_x2(id+5)='1') then
--                        cmd_trigger <= '1';
--                        cmd_chan_id <= cmd_chan_id + "0101";
--                    elsif (app_rd_req_x2(id+6)='1') then
--                        cmd_trigger <= '1';
--                        cmd_chan_id <= cmd_chan_id + "0110";
--                    elsif (app_rd_req_x2(id+7)='1') then
--                        cmd_trigger <= '1';
--                        cmd_chan_id <= cmd_chan_id + "0111";                
--                    elsif (app_rd_req_x2(id+8)='1') then
--                        cmd_trigger <= '1';
--                        cmd_chan_id <= cmd_chan_id + "1000"; 
--                    elsif (app_rd_req_x2(id+9)='1') then
--                        cmd_trigger <= '1';
--                        cmd_chan_id <= cmd_chan_id + "1001";
--                    elsif (app_rd_req_x2(id+10)='1') then
--                        cmd_trigger <= '1';
--                        cmd_chan_id <= cmd_chan_id + "1010";
--                    elsif (app_rd_req_x2(id+11)='1') then
--                        cmd_trigger <= '1';
--                        cmd_chan_id <= cmd_chan_id + "1011";                    
--                    elsif (app_rd_req_x2(id+12)='1') then
--                        cmd_trigger <= '1';
--                        cmd_chan_id <= cmd_chan_id + "1100";
--                    elsif (app_rd_req_x2(id+13)='1') then
--                        cmd_trigger <= '1';
--                        cmd_chan_id <= cmd_chan_id + "1101";
--                    elsif (app_rd_req_x2(id+14)='1') then
--                        cmd_trigger <= '1';
--                        cmd_chan_id <= cmd_chan_id + "1110";
--                    elsif (app_rd_req_x2(id+15)='1') then
--                        cmd_trigger <= '1';
--                        cmd_chan_id <= cmd_chan_id + "1111";
--                    else
--                        cmd_trigger <= '0';
--                        cmd_chan_id <= (others=>'0');
--                        cmd_w0r1    <= '0';     -- flip to write
--                    end if;
--                end if;
--            end if;
--        end if;
--    end process;

--    process(iApp_Clk)
--    begin
--        if (iApp_Clk'event and iApp_Clk='1') then
--            if (iReset='1') then
--                cmd_done_d1 <= '0';
--            else
--                cmd_done_d1 <= iCmdDone;
--            end if;
--        end if;
--    end process;
      
--    process(iApp_Clk)
--    begin
--        if (iApp_Clk'event and iApp_Clk='1') then
--            if (iReset='1') then
--                cmd_trigger_o   <= '0';
--                cmd_w0r1_o      <= '0';
--                cmd_chan_id_o   <= (others=>'0');
--                app_wr_ack      <= (others=>'0');
--                app_rd_ack      <= (others=>'0');
--            elsif (cmd_done_d1='0') then   -- clear signals for holding one-clock only
--                cmd_trigger_o   <= '0';
--                app_wr_ack      <= (others=>'0');   
--                app_rd_ack      <= (others=>'0');
--            elsif (cmd_done_d1='1') then
--                cmd_trigger_o   <= cmd_trigger;
--                cmd_w0r1_o      <= cmd_w0r1;
--                cmd_chan_id_o   <= cmd_chan_id;
--                app_wr_ack      <= (others=>'0');
--                app_rd_ack      <= (others=>'0');
--                if (cmd_trigger='1' and cmd_w0r1='0') then
--                    app_wr_ack(conv_integer(cmd_chan_id))   <= '1';
--                end if;
--                if (cmd_trigger='1' and cmd_w0r1='1') then
--                    app_rd_ack(conv_integer(cmd_chan_id))   <= '1';
--                end if;
--            end if;
--        end if;
--    end process;
--    oCmdTrigger     <= cmd_trigger_o;
--    oCmdW0R1        <= cmd_w0r1_o;
--    oCmdChanID      <= cmd_chan_id_o;
    
--    ack_out: for i in 0 to (cARBITER_CHAN_INT-1) generate
--        oAppWrACK(i)    <= app_wr_ack(i);
--        oAppRdACK(i)    <= app_rd_ack(i);
--    end generate ack_out;
    
--end wait_done;




--architecture equal_scan of chan_scan is

--    constant cWCHAN_EN_x2   : std_logic_vector(2*cARBITER_CHAN_INT-1 downto 0):=cARBITER_WCHAN_EN & cARBITER_WCHAN_EN;
--    constant cRCHAN_EN_x2   : std_logic_vector(2*cARBITER_CHAN_INT-1 downto 0):=cARBITER_RCHAN_EN & cARBITER_RCHAN_EN;
   
--    signal sub_slot         : std_logic_vector(3 downto 0);
--    signal sub_slot_top     : std_logic_vector(3 downto 0);
--    signal chan_slot        : std_logic_vector(4 downto 0);
--    signal app_wr_req_x2    : std_logic_vector(2*cARBITER_CHAN_INT-1 downto 0);
--    signal app_wr_ack_x2    : std_logic_vector(2*cARBITER_CHAN_INT-1 downto 0);
--    signal app_rd_req_x2    : std_logic_vector(2*cARBITER_CHAN_INT-1 downto 0);
--    signal app_rd_ack_x2    : std_logic_vector(2*cARBITER_CHAN_INT-1 downto 0);
--    signal cmd_trigger      : std_logic;
--    signal cmd_w0r1         : std_logic;
--    signal cmd_chan_id      : std_logic_vector(cARBITER_CHAN_MAX downto 0);
--    signal cmd_trigger_o    : std_logic;
--    signal cmd_w0r1_o       : std_logic;
--    signal cmd_chan_id_o    : std_logic_vector(cARBITER_CHAN_MAX downto 0);
                    
--begin

--    -- channel scan
--    sub_slot_top    <= conv_std_logic_vector(gMAX_CONT_SLOT-1,4);
--    process(iApp_Clk)
--    begin
--        if (iApp_Clk'event and iApp_Clk='1') then
--            if (iReset='1') then
--                sub_slot    <= (others=>'0');
--                chan_slot   <= (others=>'0');
--            elsif (iCmdDone='1') then
--                if (sub_slot=sub_slot_top) then
--                    chan_slot   <= chan_slot + '1';
--                    sub_slot    <= (others=>'0'); 
--                else
--                    sub_slot    <= sub_slot + '1';
--                end if;
--            end if;
--        end if;
--    end process;
    
--    double_ext: for i in 0 to (cARBITER_CHAN_INT-1) generate
--        app_wr_req_x2(i)                    <= iAppWrREQ(i);
--        app_wr_req_x2(cARBITER_CHAN_INT+i)  <= iAppWrREQ(i);
--        app_rd_req_x2(i)                    <= iAppRdREQ(i);
--        app_rd_req_x2(cARBITER_CHAN_INT+i)  <= iAppRdREQ(i);
--    end generate;
    
--    process(iApp_Clk)
--    begin
--        if (iApp_Clk'event and iApp_Clk='1') then
--            if (iReset='1') then
--                cmd_trigger     <= '0';
--                cmd_w0r1        <= '0';
--                cmd_chan_id     <= (others=>'0');
--            elsif (iCmdDone='1') then
--                cmd_trigger     <= '0';
--                case chan_slot(3 downto 0) is
--                when "0000"=>  if (chan_slot(4)='0') then   -- write operation has higher priority
--                                     for i in (cARBITER_CHAN_INT-1) downto 0 loop
--                                        if (app_wr_req_x2(i)='1' and cWCHAN_EN_x2(i)='1') then
--                                            cmd_trigger     <= '1';
--                                            cmd_w0r1        <= '0';
--                                            cmd_chan_id     <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        elsif (app_rd_req_x2(i)='1' and cRCHAN_EN_x2(i)='1') then
--                                            cmd_w0r1        <= '1';
--                                            cmd_trigger     <= '1';
--                                            cmd_chan_id     <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        end if;
--                                    end loop;
--                                else                        -- read operation has higher priority
--                                    for i in (cARBITER_CHAN_INT-1) downto 0 loop
--                                        if (app_rd_req_x2(i)='1' and cRCHAN_EN_x2(i)='1') then
--                                            cmd_w0r1          <= '1';
--                                            cmd_trigger       <= '1';
--                                            cmd_chan_id       <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        elsif (app_wr_req_x2(i)='1' and cWCHAN_EN_x2(i)='1') then
--                                            cmd_trigger       <= '1';
--                                            cmd_w0r1          <= '0';
--                                            cmd_chan_id       <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        end if;
--                                    end loop;                                
--                                end if;
--                when "0001"=>  if (chan_slot(4)='0') then   -- write operation has higher priority
--                                     for i in (cARBITER_CHAN_INT) downto 1 loop
--                                        if (app_wr_req_x2(i)='1' and cWCHAN_EN_x2(i)='1') then
--                                            cmd_trigger     <= '1';
--                                            cmd_w0r1        <= '0';
--                                            cmd_chan_id     <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        elsif (app_rd_req_x2(i)='1' and cRCHAN_EN_x2(i)='1') then
--                                            cmd_w0r1        <= '1';
--                                            cmd_trigger     <= '1';
--                                            cmd_chan_id     <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        end if;
--                                    end loop;
--                                else                        -- read operation has higher priority
--                                    for i in (cARBITER_CHAN_INT) downto 1 loop
--                                        if (app_rd_req_x2(i)='1' and cRCHAN_EN_x2(i)='1') then
--                                            cmd_w0r1          <= '1';
--                                            cmd_trigger       <= '1';
--                                            cmd_chan_id       <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        elsif (app_wr_req_x2(i)='1' and cWCHAN_EN_x2(i)='1') then
--                                            cmd_trigger       <= '1';
--                                            cmd_w0r1          <= '0';
--                                            cmd_chan_id       <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        end if;
--                                    end loop;                                
--                                end if;                                
--                when "0010"=>  if (chan_slot(4)='0') then   -- write operation has higher priority
--                                     for i in (cARBITER_CHAN_INT+1) downto 2 loop
--                                        if (app_wr_req_x2(i)='1' and cWCHAN_EN_x2(i)='1') then
--                                            cmd_trigger     <= '1';
--                                            cmd_w0r1        <= '0';
--                                            cmd_chan_id     <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        elsif (app_rd_req_x2(i)='1' and cRCHAN_EN_x2(i)='1') then
--                                            cmd_w0r1        <= '1';
--                                            cmd_trigger     <= '1';
--                                            cmd_chan_id     <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        end if;
--                                    end loop;
--                                else                        -- read operation has higher priority
--                                    for i in (cARBITER_CHAN_INT+1) downto 2 loop
--                                        if (app_rd_req_x2(i)='1' and cRCHAN_EN_x2(i)='1') then
--                                            cmd_w0r1          <= '1';
--                                            cmd_trigger       <= '1';
--                                            cmd_chan_id       <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        elsif (app_wr_req_x2(i)='1' and cWCHAN_EN_x2(i)='1') then
--                                            cmd_trigger       <= '1';
--                                            cmd_w0r1          <= '0';
--                                            cmd_chan_id       <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        end if;
--                                    end loop;                                
--                                end if;
--                when "0011"=>  if (chan_slot(4)='0') then   -- write operation has higher priority
--                                     for i in (cARBITER_CHAN_INT+2) downto 3 loop
--                                        if (app_wr_req_x2(i)='1' and cWCHAN_EN_x2(i)='1') then
--                                            cmd_trigger     <= '1';
--                                            cmd_w0r1        <= '0';
--                                            cmd_chan_id     <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        elsif (app_rd_req_x2(i)='1' and cRCHAN_EN_x2(i)='1') then
--                                            cmd_w0r1        <= '1';
--                                            cmd_trigger     <= '1';
--                                            cmd_chan_id     <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        end if;
--                                    end loop;
--                                else                        -- read operation has higher priority
--                                    for i in (cARBITER_CHAN_INT+2) downto 3 loop
--                                        if (app_rd_req_x2(i)='1' and cRCHAN_EN_x2(i)='1') then
--                                            cmd_w0r1          <= '1';
--                                            cmd_trigger       <= '1';
--                                            cmd_chan_id       <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        elsif (app_wr_req_x2(i)='1' and cWCHAN_EN_x2(i)='1') then
--                                            cmd_trigger       <= '1';
--                                            cmd_w0r1          <= '0';
--                                            cmd_chan_id       <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        end if;
--                                    end loop;                                
--                                end if;                                  
--                when "0100"=>  if (chan_slot(4)='0') then   -- write operation has higher priority
--                                     for i in (cARBITER_CHAN_INT+3) downto 4 loop
--                                        if (app_wr_req_x2(i)='1' and cWCHAN_EN_x2(i)='1') then
--                                            cmd_trigger     <= '1';
--                                            cmd_w0r1        <= '0';
--                                            cmd_chan_id     <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        elsif (app_rd_req_x2(i)='1' and cRCHAN_EN_x2(i)='1') then
--                                            cmd_w0r1        <= '1';
--                                            cmd_trigger     <= '1';
--                                            cmd_chan_id     <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        end if;
--                                    end loop;
--                                else                        -- read operation has higher priority
--                                    for i in (cARBITER_CHAN_INT+3) downto 4 loop
--                                        if (app_rd_req_x2(i)='1' and cRCHAN_EN_x2(i)='1') then
--                                            cmd_w0r1          <= '1';
--                                            cmd_trigger       <= '1';
--                                            cmd_chan_id       <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        elsif (app_wr_req_x2(i)='1' and cWCHAN_EN_x2(i)='1') then
--                                            cmd_trigger       <= '1';
--                                            cmd_w0r1          <= '0';
--                                            cmd_chan_id       <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        end if;
--                                    end loop;                                
--                                end if;
--                when "0101"=>  if (chan_slot(4)='0') then   -- write operation has higher priority
--                                     for i in (cARBITER_CHAN_INT+4) downto 5 loop
--                                        if (app_wr_req_x2(i)='1' and cWCHAN_EN_x2(i)='1') then
--                                            cmd_trigger     <= '1';
--                                            cmd_w0r1        <= '0';
--                                            cmd_chan_id     <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        elsif (app_rd_req_x2(i)='1' and cRCHAN_EN_x2(i)='1') then
--                                            cmd_w0r1        <= '1';
--                                            cmd_trigger     <= '1';
--                                            cmd_chan_id     <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        end if;
--                                    end loop;
--                                else                        -- read operation has higher priority
--                                    for i in (cARBITER_CHAN_INT+4) downto 5 loop
--                                        if (app_rd_req_x2(i)='1' and cRCHAN_EN_x2(i)='1') then
--                                            cmd_w0r1          <= '1';
--                                            cmd_trigger       <= '1';
--                                            cmd_chan_id       <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        elsif (app_wr_req_x2(i)='1' and cWCHAN_EN_x2(i)='1') then
--                                            cmd_trigger       <= '1';
--                                            cmd_w0r1          <= '0';
--                                            cmd_chan_id       <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        end if;
--                                    end loop;                                
--                                end if;                                
--                when "0110"=>  if (chan_slot(4)='0') then   -- write operation has higher priority
--                                     for i in (cARBITER_CHAN_INT+5) downto 6 loop
--                                        if (app_wr_req_x2(i)='1' and cWCHAN_EN_x2(i)='1') then
--                                            cmd_trigger     <= '1';
--                                            cmd_w0r1        <= '0';
--                                            cmd_chan_id     <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        elsif (app_rd_req_x2(i)='1' and cRCHAN_EN_x2(i)='1') then
--                                            cmd_w0r1        <= '1';
--                                            cmd_trigger     <= '1';
--                                            cmd_chan_id     <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        end if;
--                                    end loop;
--                                else                        -- read operation has higher priority
--                                    for i in (cARBITER_CHAN_INT+5) downto 6 loop
--                                        if (app_rd_req_x2(i)='1' and cRCHAN_EN_x2(i)='1') then
--                                            cmd_w0r1          <= '1';
--                                            cmd_trigger       <= '1';
--                                            cmd_chan_id       <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        elsif (app_wr_req_x2(i)='1' and cWCHAN_EN_x2(i)='1') then
--                                            cmd_trigger       <= '1';
--                                            cmd_w0r1          <= '0';
--                                            cmd_chan_id       <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        end if;
--                                    end loop;                                
--                                end if;
--                when "0111"=>  if (chan_slot(4)='0') then   -- write operation has higher priority
--                                     for i in (cARBITER_CHAN_INT+6) downto 7 loop
--                                        if (app_wr_req_x2(i)='1' and cWCHAN_EN_x2(i)='1') then
--                                            cmd_trigger     <= '1';
--                                            cmd_w0r1        <= '0';
--                                            cmd_chan_id     <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        elsif (app_rd_req_x2(i)='1' and cRCHAN_EN_x2(i)='1') then
--                                            cmd_w0r1        <= '1';
--                                            cmd_trigger     <= '1';
--                                            cmd_chan_id     <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        end if;
--                                    end loop;
--                                else                        -- read operation has higher priority
--                                    for i in (cARBITER_CHAN_INT+6) downto 7 loop
--                                        if (app_rd_req_x2(i)='1' and cRCHAN_EN_x2(i)='1') then
--                                            cmd_w0r1          <= '1';
--                                            cmd_trigger       <= '1';
--                                            cmd_chan_id       <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        elsif (app_wr_req_x2(i)='1' and cWCHAN_EN_x2(i)='1') then
--                                            cmd_trigger       <= '1';
--                                            cmd_w0r1          <= '0';
--                                            cmd_chan_id       <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        end if;
--                                    end loop;                                
--                                end if;                                
--                when "1000"=>  if (chan_slot(4)='0') then   -- write operation has higher priority
--                                     for i in (cARBITER_CHAN_INT+7) downto 8 loop
--                                        if (app_wr_req_x2(i)='1' and cWCHAN_EN_x2(i)='1') then
--                                            cmd_trigger     <= '1';
--                                            cmd_w0r1        <= '0';
--                                            cmd_chan_id     <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        elsif (app_rd_req_x2(i)='1' and cRCHAN_EN_x2(i)='1') then
--                                            cmd_w0r1        <= '1';
--                                            cmd_trigger     <= '1';
--                                            cmd_chan_id     <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        end if;
--                                    end loop;
--                                else                        -- read operation has higher priority
--                                    for i in (cARBITER_CHAN_INT+7) downto 8 loop
--                                        if (app_rd_req_x2(i)='1' and cRCHAN_EN_x2(i)='1') then
--                                            cmd_w0r1          <= '1';
--                                            cmd_trigger       <= '1';
--                                            cmd_chan_id       <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        elsif (app_wr_req_x2(i)='1' and cWCHAN_EN_x2(i)='1') then
--                                            cmd_trigger       <= '1';
--                                            cmd_w0r1          <= '0';
--                                            cmd_chan_id       <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        end if;
--                                    end loop;                                
--                                end if;
--                when "1001"=>  if (chan_slot(4)='0') then   -- write operation has higher priority
--                                     for i in (cARBITER_CHAN_INT+8) downto 9 loop
--                                        if (app_wr_req_x2(i)='1' and cWCHAN_EN_x2(i)='1') then
--                                            cmd_trigger     <= '1';
--                                            cmd_w0r1        <= '0';
--                                            cmd_chan_id     <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        elsif (app_rd_req_x2(i)='1' and cRCHAN_EN_x2(i)='1') then
--                                            cmd_w0r1        <= '1';
--                                            cmd_trigger     <= '1';
--                                            cmd_chan_id     <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        end if;
--                                    end loop;
--                                else                        -- read operation has higher priority
--                                    for i in (cARBITER_CHAN_INT+8) downto 9 loop
--                                        if (app_rd_req_x2(i)='1' and cRCHAN_EN_x2(i)='1') then
--                                            cmd_w0r1          <= '1';
--                                            cmd_trigger       <= '1';
--                                            cmd_chan_id       <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        elsif (app_wr_req_x2(i)='1' and cWCHAN_EN_x2(i)='1') then
--                                            cmd_trigger       <= '1';
--                                            cmd_w0r1          <= '0';
--                                            cmd_chan_id       <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        end if;
--                                    end loop;                                
--                                end if;                                
--                when "1010"=>  if (chan_slot(4)='0') then   -- write operation has higher priority
--                                     for i in (cARBITER_CHAN_INT+9) downto 10 loop
--                                        if (app_wr_req_x2(i)='1' and cWCHAN_EN_x2(i)='1') then
--                                            cmd_trigger     <= '1';
--                                            cmd_w0r1        <= '0';
--                                            cmd_chan_id     <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        elsif (app_rd_req_x2(i)='1' and cRCHAN_EN_x2(i)='1') then
--                                            cmd_w0r1        <= '1';
--                                            cmd_trigger     <= '1';
--                                            cmd_chan_id     <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        end if;
--                                    end loop;
--                                else                        -- read operation has higher priority
--                                    for i in (cARBITER_CHAN_INT+9) downto 10 loop
--                                        if (app_rd_req_x2(i)='1' and cRCHAN_EN_x2(i)='1') then
--                                            cmd_w0r1          <= '1';
--                                            cmd_trigger       <= '1';
--                                            cmd_chan_id       <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        elsif (app_wr_req_x2(i)='1' and cWCHAN_EN_x2(i)='1') then
--                                            cmd_trigger       <= '1';
--                                            cmd_w0r1          <= '0';
--                                            cmd_chan_id       <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        end if;
--                                    end loop;                                
--                                end if;
--                when "1011"=>  if (chan_slot(4)='0') then   -- write operation has higher priority
--                                     for i in (cARBITER_CHAN_INT+10) downto 11 loop
--                                        if (app_wr_req_x2(i)='1' and cWCHAN_EN_x2(i)='1') then
--                                            cmd_trigger     <= '1';
--                                            cmd_w0r1        <= '0';
--                                            cmd_chan_id     <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        elsif (app_rd_req_x2(i)='1' and cRCHAN_EN_x2(i)='1') then
--                                            cmd_w0r1        <= '1';
--                                            cmd_trigger     <= '1';
--                                            cmd_chan_id     <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        end if;
--                                    end loop;
--                                else                        -- read operation has higher priority
--                                    for i in (cARBITER_CHAN_INT+10) downto 11 loop
--                                        if (app_rd_req_x2(i)='1' and cRCHAN_EN_x2(i)='1') then
--                                            cmd_w0r1          <= '1';
--                                            cmd_trigger       <= '1';
--                                            cmd_chan_id       <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        elsif (app_wr_req_x2(i)='1' and cWCHAN_EN_x2(i)='1') then
--                                            cmd_trigger       <= '1';
--                                            cmd_w0r1          <= '0';
--                                            cmd_chan_id       <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        end if;
--                                    end loop;                                
--                                end if;                                  
--                when "1100"=>  if (chan_slot(4)='0') then   -- write operation has higher priority
--                                     for i in (cARBITER_CHAN_INT+11) downto 12 loop
--                                        if (app_wr_req_x2(i)='1' and cWCHAN_EN_x2(i)='1') then
--                                            cmd_trigger     <= '1';
--                                            cmd_w0r1        <= '0';
--                                            cmd_chan_id     <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        elsif (app_rd_req_x2(i)='1' and cRCHAN_EN_x2(i)='1') then
--                                            cmd_w0r1        <= '1';
--                                            cmd_trigger     <= '1';
--                                            cmd_chan_id     <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        end if;
--                                    end loop;
--                                else                        -- read operation has higher priority
--                                    for i in (cARBITER_CHAN_INT+11) downto 12 loop
--                                        if (app_rd_req_x2(i)='1' and cRCHAN_EN_x2(i)='1') then
--                                            cmd_w0r1          <= '1';
--                                            cmd_trigger       <= '1';
--                                            cmd_chan_id       <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        elsif (app_wr_req_x2(i)='1' and cWCHAN_EN_x2(i)='1') then
--                                            cmd_trigger       <= '1';
--                                            cmd_w0r1          <= '0';
--                                            cmd_chan_id       <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        end if;
--                                    end loop;                                
--                                end if;
--                when "1101"=>  if (chan_slot(4)='0') then   -- write operation has higher priority
--                                     for i in (cARBITER_CHAN_INT+12) downto 13 loop
--                                        if (app_wr_req_x2(i)='1' and cWCHAN_EN_x2(i)='1') then
--                                            cmd_trigger     <= '1';
--                                            cmd_w0r1        <= '0';
--                                            cmd_chan_id     <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        elsif (app_rd_req_x2(i)='1' and cRCHAN_EN_x2(i)='1') then
--                                            cmd_w0r1        <= '1';
--                                            cmd_trigger     <= '1';
--                                            cmd_chan_id     <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        end if;
--                                    end loop;
--                                else                        -- read operation has higher priority
--                                    for i in (cARBITER_CHAN_INT+12) downto 13 loop
--                                        if (app_rd_req_x2(i)='1' and cRCHAN_EN_x2(i)='1') then
--                                            cmd_w0r1          <= '1';
--                                            cmd_trigger       <= '1';
--                                            cmd_chan_id       <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        elsif (app_wr_req_x2(i)='1' and cWCHAN_EN_x2(i)='1') then
--                                            cmd_trigger       <= '1';
--                                            cmd_w0r1          <= '0';
--                                            cmd_chan_id       <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        end if;
--                                    end loop;                                
--                                end if;                                
--                when "1110"=>  if (chan_slot(4)='0') then   -- write operation has higher priority
--                                     for i in (cARBITER_CHAN_INT+13) downto 14 loop
--                                        if (app_wr_req_x2(i)='1' and cWCHAN_EN_x2(i)='1') then
--                                            cmd_trigger     <= '1';
--                                            cmd_w0r1        <= '0';
--                                            cmd_chan_id     <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        elsif (app_rd_req_x2(i)='1' and cRCHAN_EN_x2(i)='1') then
--                                            cmd_w0r1        <= '1';
--                                            cmd_trigger     <= '1';
--                                            cmd_chan_id     <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        end if;
--                                    end loop;
--                                else                        -- read operation has higher priority
--                                    for i in (cARBITER_CHAN_INT+13) downto 14 loop
--                                        if (app_rd_req_x2(i)='1' and cRCHAN_EN_x2(i)='1') then
--                                            cmd_w0r1          <= '1';
--                                            cmd_trigger       <= '1';
--                                            cmd_chan_id       <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        elsif (app_wr_req_x2(i)='1' and cWCHAN_EN_x2(i)='1') then
--                                            cmd_trigger       <= '1';
--                                            cmd_w0r1          <= '0';
--                                            cmd_chan_id       <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        end if;
--                                    end loop;                                
--                                end if;
--                when "1111"=>  if (chan_slot(4)='0') then   -- write operation has higher priority
--                                     for i in (cARBITER_CHAN_INT+14) downto 15 loop
--                                        if (app_wr_req_x2(i)='1' and cWCHAN_EN_x2(i)='1') then
--                                            cmd_trigger     <= '1';
--                                            cmd_w0r1        <= '0';
--                                            cmd_chan_id     <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        elsif (app_rd_req_x2(i)='1' and cRCHAN_EN_x2(i)='1') then
--                                            cmd_w0r1        <= '1';
--                                            cmd_trigger     <= '1';
--                                            cmd_chan_id     <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        end if;
--                                    end loop;
--                                else                        -- read operation has higher priority
--                                    for i in (cARBITER_CHAN_INT+14) downto 15 loop
--                                        if (app_rd_req_x2(i)='1' and cRCHAN_EN_x2(i)='1') then
--                                            cmd_w0r1          <= '1';
--                                            cmd_trigger       <= '1';
--                                            cmd_chan_id       <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        elsif (app_wr_req_x2(i)='1' and cWCHAN_EN_x2(i)='1') then
--                                            cmd_trigger       <= '1';
--                                            cmd_w0r1          <= '0';
--                                            cmd_chan_id       <= conv_std_logic_vector(i,cARBITER_CHAN_MAX+1);
--                                        end if;
--                                    end loop;                                
--                                end if;
--                when others =>
--                end case;
--            end if;
--        end if;
--    end process;
                  
--    -- to assert proper ack signal, it is necessary to have one chan_slot delay for deciding the client
--    -- therefore we delay one clock for output the results    
--    process(iApp_Clk)
--    begin
--        if (iApp_Clk'event and iApp_Clk='1') then
--            if (iReset='1') then
--                cmd_trigger_o   <= '0';
--                cmd_w0r1_o      <= '0';
--                cmd_chan_id_o   <= (others=>'0');
--                app_wr_ack_x2   <= (others=>'0');
--                app_rd_ack_x2   <= (others=>'0');
--            elsif (iCmdDone='0') then   -- clear signals for holding one-clock only
--                cmd_trigger_o   <= '0';
--                app_wr_ack_x2   <= (others=>'0');   
--                app_rd_ack_x2   <= (others=>'0');
--            elsif (iCmdDone='1') then
--                -- latch out the result decided in the previous chan_slot
--                cmd_trigger_o   <= cmd_trigger;
--                cmd_w0r1_o      <= cmd_w0r1;
--                cmd_chan_id_o   <= cmd_chan_id;
--                app_wr_ack_x2   <= (others=>'0');
--                app_rd_ack_x2   <= (others=>'0');
--                if (cmd_trigger='1' and cmd_w0r1='0') then
--                    app_wr_ack_x2(conv_integer(cmd_chan_id))    <= '1';
--                end if;
--                if (cmd_trigger='1' and cmd_w0r1='1') then
--                    app_rd_ack_x2(conv_integer(cmd_chan_id))    <= '1';
--                end if;
--            end if;
--        end if;
--    end process;
--    oCmdTrigger     <= cmd_trigger_o;
--    oCmdW0R1        <= cmd_w0r1_o;
--    oCmdChanID      <= cmd_chan_id_o(cARBITER_CHAN_MAX-1 downto 0);
    
--    ack_out: for i in 0 to (cARBITER_CHAN_INT-1) generate
--        oAppWrACK(i)    <= app_wr_ack_x2(i) or app_wr_ack_x2(i+cARBITER_CHAN_INT);
--        oAppRdACK(i)    <= app_rd_ack_x2(i) or app_rd_ack_x2(i+cARBITER_CHAN_INT);
--    end generate ack_out;
    
--end equal_scan;



