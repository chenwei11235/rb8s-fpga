
--*******************************************************************************************************************
--  Description:
--      Support max 8 clients
--      Requirements:
--          1. the client should request when one intact packet is ready
--          2. the client's packet should at least contain 4 data (4x8=32 bytes)
--          3. the packet_length indicates the active data number excluding the header itself
--      Input data bus should be 70b, organized by:
--              b[69:68]    b[67]   b[66:64]    b[63:0]
--              "01"        X       X           packet_length  | note: header, and this data won't send to output data
--              "11"        tlast   tkeep_s     tdata          | note: tkeep_s is 3-bit short flag for respresenting 8-bit tkeep 
--      Output data bus should be 68b, connect to the module axis_tx_fifo_bridge directly. b[69:68] would be dropped.
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/05/08  ZK          First draft
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.array_data_pkg.all;

entity eth_tx_arbiter is
port (
    iSYS_RST        : in    std_logic;
    iSYS_CLK        : in    std_logic;
    iCLIENT_REQ     : in    tD1_x8;
    oCLIENT_ACK     : out   tD1_x8;         -- assert only one clock after the arbiter respond to a dedicated client
    oCLIENT_RST     : out   tD1_x8;
    oCLIENT_FREN    : out   tD1_x8;
    iCLIENT_FDATA   : in    tD70_x8;        -- the fifo should be one-stage mode
    oBRDG_FIFO_RST  : out   std_logic;
    iBRDG_FIFO_ALFUL: in    std_logic;
    oBRDG_FIFO_WEN  : out   std_logic;
    oBRDG_FIFO_WDATA: out   std_logic_vector(67 downto 0)
);
end eth_tx_arbiter;

architecture RTL of eth_tx_arbiter is

    type tSCAN_STATE is (IDLE,WAIT_DATA,MUX_DATA,CAPT_HEADER,CAPT_DATA);
    signal scan_state       : tSCAN_STATE;
    signal sys_rst          : std_logic;
    
    signal client_id        : integer range 0 to 7;
    signal id               : integer range 0 to 7;
    signal id_new           : integer range 0 to 7;
    signal id_next          : std_logic_vector(3 downto 0);   
    signal client_req_x2    : std_logic_vector(15 downto 0); 
    signal client_ack       : tD1_x8;   
    signal client_fren      : tD1_x8;
    signal pkt_cnt          : std_logic_vector(7 downto 0);
    signal pkt_last         : std_logic;
    signal pkt_last_d1      : std_logic;

    signal client_id_d1     : integer range 0 to 7;
    signal client_id_d2     : integer range 0 to 7;
    signal client_ren_mux   : std_logic;
    signal client_dvalid    : std_logic;
    signal client_data      : std_logic_vector(69 downto 0);
    signal brdg_fifo_wen    : std_logic;
    signal brdg_fifo_wdata  : std_logic_vector(67 downto 0);
    
    signal header_err       : std_logic_vector(7 downto 0);
    signal footer_err       : std_logic_vector(7 downto 0);
    
--    attribute mark_debug    : string;
--    attribute mark_debug of scan_state      : signal is "true";
--    attribute mark_debug of header_err      : signal is "true";
--    attribute mark_debug of client_id       : signal is "true";
--    attribute mark_debug of id_new          : signal is "true";
--    attribute mark_debug of client_ren_mux  : signal is "true";
--    attribute mark_debug of pkt_cnt         : signal is "true";
--    attribute mark_debug of client_dvalid   : signal is "true";
--    attribute mark_debug of client_data     : signal is "true";
--    attribute mark_debug of pkt_last_d1     : signal is "true";
    
begin
    
    req_double: for i in 0 to 7 generate
        client_req_x2(i)   <= iCLIENT_REQ(i);
        client_req_x2(i+8) <= iCLIENT_REQ(i);
    end generate req_double;
    
    id      <= client_id;
    id_new  <= conv_integer(id_next(2 downto 0));
    id_next <= conv_std_logic_vector(id+1,4) when client_req_x2(id+1)='1' else
               conv_std_logic_vector(id+2,4) when client_req_x2(id+2)='1' else
               conv_std_logic_vector(id+3,4) when client_req_x2(id+3)='1' else
               conv_std_logic_vector(id+4,4) when client_req_x2(id+4)='1' else
               conv_std_logic_vector(id+5,4) when client_req_x2(id+5)='1' else
               conv_std_logic_vector(id+6,4) when client_req_x2(id+6)='1' else
               conv_std_logic_vector(id+7,4) when client_req_x2(id+7)='1' else
               conv_std_logic_vector(id,4);

    process(iSYS_CLK)
    begin
        if (iSYS_CLK'event and iSYS_CLK='1') then
            sys_rst <= iSYS_RST;
            if (sys_rst='1') then
                scan_state  <= IDLE;
                client_id   <= 7;       -- initiate it to 7 therefore the state machine will start from 0 after sys_rst is de-asserted.
                client_ack  <= (others=>'0');
                client_fren <= (others=>'0');
            else
                case scan_state is
                when IDLE       =>  client_fren <= (others=>'0');   -- clear ren of all other channels
                                    header_err  <= (others=>'0');
                                    pkt_cnt     <= (others=>'1');   -- set to max value
                                    pkt_last    <= '0';
                                    if (client_req_x2((id+7) downto id)/=conv_std_logic_vector(0,8)) then
                                        scan_state  <= WAIT_DATA;
                                    else
                                        scan_state  <= IDLE;
                                    end if;
                                    client_id           <= id_new;
                                    client_ack(id_new)  <= client_req_x2(id_new);
                                    client_fren(id_new) <= client_req_x2(id_new);
                when WAIT_DATA  =>  client_ack  <= (others=>'0');
                                    pkt_last    <= '0';
                                    scan_state  <= MUX_DATA;
                when MUX_DATA   =>  scan_state  <= CAPT_HEADER;
                when CAPT_HEADER=>  scan_state  <= CAPT_DATA;
                                    if (client_data(69 downto 68)="01") then    -- correct header
                                        pkt_cnt     <= client_data(7 downto 0);
                                    else    -- incorrect data
                                        header_err(id)  <= '1';
                                        pkt_cnt     <= conv_std_logic_vector(16,8);  -- send out a fake packet then
                                    end if;
                when CAPT_DATA  =>  header_err  <= (others=>'0');
                                    if (iBRDG_FIFO_ALFUL='0') then
                                        if (pkt_cnt=conv_std_logic_vector(3,8)) then
                                            client_fren <= (others=>'0');   -- clear ren of all other channels
                                            pkt_cnt     <= (others=>'1');   -- set to max value
                                            pkt_last    <= '1';
                                            if (client_req_x2((id+7) downto id)/=conv_std_logic_vector(0,8)) then
                                                scan_state  <= WAIT_DATA;
                                            else
                                                scan_state  <= IDLE;
                                            end if;
                                            client_id           <= id_new;
                                            client_ack(id_new)  <= client_req_x2(id_new);
                                            client_fren(id_new) <= client_req_x2(id_new);
                                        else
                                            pkt_cnt         <= pkt_cnt - '1';
                                            client_fren(id) <= '1'; 
                                        end if;
                                    else
                                        client_fren(id) <= '0';
                                    end if;
                when others     =>
                end case;
            end if;
        end if;
    end process;
    oCLIENT_ACK     <= client_ack;
    oCLIENT_FREN    <= client_fren;
        
    process(iSYS_CLK)
    begin
        if (iSYS_CLK'event and iSYS_CLK='1') then
            client_id_d1    <= client_id;
            client_id_d2    <= client_id_d1;
            client_ren_mux  <= client_fren(client_id);      -- aligned to iCLIENT_FDATA
            client_dvalid   <= client_ren_mux;
            client_data     <= iCLIENT_FDATA(client_id_d1);
            if (client_dvalid='1') then
                brdg_fifo_wen   <= client_data(69) and client_data(68);
                brdg_fifo_wdata <= client_data(67 downto 0);
            else
                brdg_fifo_wen   <= '0';
            end if;
        end if;
    end process;
    oBRDG_FIFO_RST      <= iSYS_RST;
    oBRDG_FIFO_WEN      <= brdg_fifo_wen;
    oBRDG_FIFO_WDATA    <= brdg_fifo_wdata;
    
    -- Client Error Status Detect and Reset Control
    process(iSYS_CLK)
    begin
        if (iSYS_CLK'event and iSYS_CLK='1') then
            pkt_last_d1 <= pkt_last;
            if (client_dvalid='1' and pkt_last_d1='1') then
                if (client_data(69 downto 68)/="11" or client_data(67)='0') then    -- not valid data or the flag is not last
                    footer_err(client_id_d2)    <= '1';
                end if;
            else
                footer_err  <= (others=>'0');
            end if;
        end if;
    end process;
                
    process(iSYS_CLK)
    begin
        if (iSYS_CLK'event and iSYS_CLK='1') then
            client_reset: for i in 0 to 7 loop
                oCLIENT_RST(i)  <= header_err(i) or footer_err(i);
            end loop;
        end if;
    end process;
                                                                             
end RTL;





