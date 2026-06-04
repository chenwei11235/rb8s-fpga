
--*******************************************************************************************************************
-- Description:
--      The arbiter for write and read clients
--      The client's "addr" and "wrdata" must be held until the arbiter's "ack" signal is asserted
--
-- >> Timing Illustration
--                  _   _   _   _   _   _   _   _   _   _   _   _   _   _   _   _   _   _   _   _   _   _   _   _   _   
--    iApp_Clk    _| |_| |_| |_| |_| |_| |_| |_| |_| |_| |_| |_| |_| |_| |_| |_| |_| |_| |_| |_| |_| |_| |_| |_| |_| |_
--                          _______________________________________________                 ___________ 
--    iREQ        _________|                                               |_______________|           |______________
--   
--    iADDR/iDATA ---------|         D0        | D1| D2| D3| D4| D5| D6| D7| D8| D9|D10                |D11|D12|D13...
--                                          _______________________________________                 ___________ 
--    oACK        _________________________|                                       |_______________|           |______                                     
--                                              _______________________________________                 ___________
--    app_fifo_wen              _______________|                                       |_______________|           |__
--    app_fifo_wdata                           | D0| D1| D2| D3| D4| D5| D6| D7| D8| D9                |D10|D11|D12
--    
--      1. iADDR/iDATA should be ready when iREQ is asserted (like use first-fall-through FIFO)
--      2. oACK could be used as the read enable signal for the external FIFO, to read the "next" data. When iREQ is de-asserted,
--         oACK could still be high for 1 or 2 clocks, or even de-asserted at the same time. .
--      3. Inner the arbiter, the oACK is also used to latch the "current" address and data.
--
--
-- Limitation:
--      Write or Read Clients should be no more than 16
--      The arbiter's logic will respond 0-2 extra req for a dedicated channel at end, therefore the client's buffer
--      should contain enough commands/data in case it reads empty (eg. if using alempty flag to assert the request
--      signal, then the threshould should at least be 2. Never use "empty" flag for the request).
--
--      Note: In the lastest version, it employs two mig_rdata_width_conv modules for odd and even clients individually.
--            This is to accelerate the 512b-to-128b conversion bandwidth otherwise it can't respond in time if all the 
--            downstream clients are reading at 1080p/60 even though the entire DDR bandwidth is sufficient.
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/08/09  ZK          Initial version
--  1.2     2017/12/06  ZK          Add 128b interface for read clients
--                                  Increase the depth of app_cmd_buffer to 256
--  1.3     2018/01/09  ZK          Reduce the depth of app_cmd_buffer
--  1.4     2018/01/16  ZK          Design a mechanism for chan_scan module
--  1.5     2018/01/22  ZK          Reduce the depth of bus_conv_fifo
--  1.6     2018/05/01  ZK          Employ two mig_rdata_width_conv modules for odd and even clients individually                      
--  1.7     2018/05/30  ZK          Add flag conv_fifo_alfull2 to control the arbiter
--  1.8     2018/12/11  ZK          Add ports oAppActvState and oAppIdleState
--  1.9     2018/12/13  ZK          Add port iScanMode
--  1.10    2019/03/01  ZK          Re-distribute the channel mappings for the two mig_rdata_width_conv modules 
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.ddr_intf_pkg.all;

entity mig_arbiter is
generic(
    gRD_BUS_CONV128b        : std_logic_vector(15 downto 0):=x"FFFF";   -- whether convert 512b to 128b at read side
    gMAX_CONT_SLOT          : integer:=4    -- max continuous slot for a single channel,1-16
    );
port (
    -- System Reset
    iReset                  : in    std_logic;          -- System Reset
    iScanMode               : in    std_logic_vector(3 downto 0);
    
    -- Clock
    iApp_Clk                : in    std_logic;          -- APP Clock of DDR Controller
    
    -- Writing
    iAppWrREQ               : in    tARBITER_CMD;
    oAppWrACK               : out   tARBITER_CMD;
    iAppWrAddr              : in    tARBITER_ADDR;
    iAppWrData              : in    tARBITER_DATA;
    
    -- Reading
    iAppRdREQ               : in    tARBITER_CMD;
    oAppRdACK               : out   tARBITER_CMD;
    iAppRdAddr              : in    tARBITER_ADDR; 
    oAppRdDataVal           : out   tARBITER_CMD;
    oAppRdData              : out   tARBITER_DATA;
    -- 128b data bus (to reduce the utilization of BRAM in downstream)
    oAppRdDataVal_128b      : out   tARBITER_CMD;
    oAppRdData_128b         : out   tARBITER_DATA_128b;
    oAppRdData_MCnt_128b    : out   tARBITER_DATA_MCNT;
    
    -- APP Ports
    iApp_rdy                : in    std_logic;
    oApp_en                 : out   std_logic;
    oApp_addr               : out   std_logic_vector(cAPP_ADDR_WIDTH-1 downto 0);
    oApp_cmd                : out   std_logic_vector(2 downto 0);
    iApp_wdf_rdy            : in    std_logic;
    oApp_wdf_wren           : out   std_logic;
    oApp_wdf_data           : out   std_logic_vector(cAPP_DATA_WIDTH-1 downto 0);
    oApp_wdf_end            : out   std_logic;
    iApp_rd_data_valid      : in    std_logic;
    iApp_rd_data            : in    std_logic_vector(cAPP_DATA_WIDTH-1 downto 0);
    
    -- Status
    oAppActvState           : out   std_logic_vector(31 downto 0);  -- active state within 1s
    oAppIdleState           : out   std_logic_vector(31 downto 0)   -- idle state within 1s
);
end mig_arbiter;

architecture RTL of mig_arbiter is
    
    constant cAPP_WR_CMD    : std_logic_vector(2 downto 0):= "000";
    constant cAPP_RD_CMD    : std_logic_vector(2 downto 0):= "001";
    
    -- MIG CH 1 is for PCIe DMA, no need to convert to 128b
    -- MIG CH 2-8 are for Video Proc Chan 1-7
    -- MIG CH 9-13 are for Video Proc Chan 8-12
    -- 
    -- The Video Proc Chan 1-4, 13, 14 are commonly configurable for input or output
    -- The Video Proc Chan 5-8 may be output only
    -- The Video Proc Chan 9-12 may be input only
    -- To acheiver better perforance, it should distribute 1-4 and 5-8 into different converters.
--    constant cBUS_128b_CONV1: std_logic_vector(15 downto 0):= "00" & gRD_BUS_CONV128b(13) & "00" & gRD_BUS_CONV128b(10 downto 9) & "0000" & gRD_BUS_CONV128b(4 downto 1) & '0'; 
--    constant cBUS_128b_CONV2: std_logic_vector(15 downto 0):= '0' & gRD_BUS_CONV128b(14) & '0' & gRD_BUS_CONV128b(12 downto 11) & "00" & gRD_BUS_CONV128b(8 downto 5) & "0000" & '0'; 

--    constant cBUS_128b_CONV1: std_logic_vector(15 downto 0):= "000"  & gRD_BUS_CONV128b(12 downto 9) & "0000" & gRD_BUS_CONV128b(4 downto 1) & '0'; 
--    constant cBUS_128b_CONV2: std_logic_vector(15 downto 0):= '0' & gRD_BUS_CONV128b(14 downto 13)  & "0000" & gRD_BUS_CONV128b(8 downto 5) & "0000" & '0'; 

    constant cBUS_128b_CONV1: std_logic_vector(15 downto 0):= "000"  & "0000" & "0000" & gRD_BUS_CONV128b(4 downto 1) & '0'; 
    constant cBUS_128b_CONV2: std_logic_vector(15 downto 0):= "000"  & "0000" & gRD_BUS_CONV128b(8 downto 5) & "0000" & '0'; 
    constant cBUS_128b_CONV3: std_logic_vector(15 downto 0):= "000"  & gRD_BUS_CONV128b(12 downto 9) & "0000" & "0000" & '0'; 
    constant cBUS_128b_CONV4: std_logic_vector(15 downto 0):= '0' & gRD_BUS_CONV128b(14 downto 13)  & "0000" & "0000" & "0000" & '0'; 
                                                                                                                          
    signal sReset           : std_logic;

    signal cmd_trigger      : std_logic;
    signal cmd_w0r1         : std_logic;
    signal cmd_chan_id      : std_logic_vector(cARBITER_CHAN_MAX-1 downto 0);
    signal cmd_chan_id_int  : integer range 0 to (cARBITER_CHAN_INT-1);
    signal cmd_pre_done     : std_logic;
    
    signal app_fifo_wen     : std_logic;
    signal app_fifo_wdata   : std_logic_vector(cAPP_ADDR_WIDTH+cAPP_DATA_WIDTH downto 0);
    signal app_fifo_ren     : std_logic;   
    signal app_fifo_rdata   : std_logic_vector(cAPP_ADDR_WIDTH+cAPP_DATA_WIDTH downto 0);
    signal app_fifo_alfull  : std_logic;
    signal app_fifo_empty   : std_logic;
    signal app_fifo_alempty : std_logic;
    type tAPP_STATE is (IDLE,WAIT_FIFO_DATA,LATCH_FIFO_DATA,WAIT_APP_RD,WAIT_APP_WR);
    signal app_state        : tAPP_STATE;
    signal app_fifo_rrdy    : std_logic;
    signal app_wdf_done     : std_logic;
    signal app_wdf_done_d1  : std_logic;
    signal app_rdy_d1       : std_logic;
    signal app_fifo_ren_d1  : std_logic;
    signal app_fifo_ren_msk : std_logic;
    signal app_fifo_ren_o   : std_logic;
    
    signal app_en           : std_logic;
    signal app_wdf_wren     : std_logic;
    signal app_cmd          : std_logic_vector(2 downto 0);
    signal app_addr         : std_logic_vector(cAPP_ADDR_WIDTH-1 downto 0);  
    signal app_wdf_data     : std_logic_vector(cAPP_DATA_WIDTH-1 downto 0);
    
    signal rd_cmd           : std_logic;
    signal rdata_id_wen     : std_logic;
    signal rdata_id_in      : std_logic_vector(cARBITER_CHAN_MAX-1 downto 0);
    signal rdata_id_out     : std_logic_vector(cARBITER_CHAN_MAX-1 downto 0); 
    signal rd_data_valid    : std_logic;
    signal rd_data          : std_logic_vector(cAPP_DATA_WIDTH-1 downto 0);
    signal rdata_id_empty   : std_logic;
    signal rdata_id_full    : std_logic;
    
    signal conv_fifo_wen    : std_logic;
    signal conv_fifo_wdata  : std_logic_vector(515 downto 0);
    signal conv_fifo_rden   : std_logic;   
    signal conv_fifo_rdata  : std_logic_vector(515 downto 0);
    signal conv_fifo_full   : std_logic;
    signal conv_fifo_alfull : std_logic;
    signal conv_fifo_empty  : std_logic;
    signal conv_fifo_alempty: std_logic;
    type tCONV_STATE is (IDLE,WAIT_DATA,LOAD_DATA);
    signal conv_state       : tCONV_STATE;
    signal conv_mod_cnt     : std_logic_vector(1 downto 0);
    signal conv_fifo_load   : std_logic;
    signal conv_val1        : tARBITER_CMD;
    signal conv_data1       : std_logic_vector(127 downto 0);
    signal conv_mcnt1       : std_logic_vector(1 downto 0);
    signal conv_val2        : tARBITER_CMD;
    signal conv_data2       : std_logic_vector(127 downto 0);
    signal conv_mcnt2       : std_logic_vector(1 downto 0);
    signal conv_fifo_alfull2: std_logic;
    signal conv_val3        : tARBITER_CMD;
    signal conv_data3       : std_logic_vector(127 downto 0);
    signal conv_mcnt3       : std_logic_vector(1 downto 0);
    signal conv_fifo_alfull3: std_logic;
    signal conv_val4        : tARBITER_CMD;
    signal conv_data4       : std_logic_vector(127 downto 0);
    signal conv_mcnt4       : std_logic_vector(1 downto 0);
    signal conv_fifo_alfull4: std_logic;
    
    signal rd_cmd_tmout_cnt : std_logic_vector(7 downto 0);
    signal rd_cmd_tmout     : std_logic;
    signal rd_cmd_tmout_d1  : std_logic;
    signal rd_id_flow_err   : std_logic;
                    
    signal app_clk_1s       : std_logic;
    signal cmd_cnt          : std_logic_vector(31 downto 0);
    signal cmd_cnt_q        : std_logic_vector(31 downto 0);
    signal noen_cnt         : std_logic_vector(31 downto 0);
    signal noen_cnt_q       : std_logic_vector(31 downto 0);
    
----    -- For debug only
--    attribute mark_debug    : string;
--    attribute mark_debug of cmd_trigger     : signal is "true";
--    attribute mark_debug of cmd_w0r1        : signal is "true";
--    attribute mark_debug of cmd_chan_id     : signal is "true";
--    attribute mark_debug of cmd_pre_done    : signal is "true";
    
----    attribute mark_debug of app_wdf_done    : signal is "true";
----    attribute mark_debug of app_fifo_rrdy   : signal is "true";
--    attribute mark_debug of app_state       : signal is "true";
----    attribute mark_debug of app_fifo_ren    : signal is "true";
----    attribute mark_debug of app_fifo_ren_msk: signal is "true";
----    attribute mark_debug of app_fifo_ren_o  : signal is "true";
    
--    attribute mark_debug of app_fifo_alfull : signal is "true";
--    attribute mark_debug of app_fifo_empty  : signal is "true";
--    attribute mark_debug of app_fifo_alempty: signal is "true";
----    attribute mark_debug of app_fifo_rdata  : signal is "true";
                       
----    attribute mark_debug of rd_cmd          : signal is "true";
----    attribute mark_debug of rdata_id_wen    : signal is "true";
----    attribute mark_debug of rdata_id_in     : signal is "true";
----    attribute mark_debug of rdata_id_out    : signal is "true";
----    attribute mark_debug of rd_data_valid   : signal is "true";
----    attribute mark_debug of rdata_id_empty  : signal is "true";
----    attribute mark_debug of rdata_id_full   : signal is "true";
----    attribute mark_debug of rd_cmd_tmout    : signal is "true";
----    attribute mark_debug of rd_id_flow_err  : signal is "true";

----    attribute mark_debug of conv_fifo_full      : signal is "true";
----    attribute mark_debug of conv_fifo_alfull    : signal is "true";
----    attribute mark_debug of conv_fifo_empty     : signal is "true";
----    attribute mark_debug of conv_fifo_alempty   : signal is "true";
          
--    attribute mark_debug of app_clk_1s      : signal is "true";
--    attribute mark_debug of cmd_cnt_q       : signal is "true";
--    attribute mark_debug of noen_cnt_q      : signal is "true";
    
begin
            
    -- Reset Signal
    process(iApp_Clk)
    begin
        if (iApp_Clk'event and iApp_Clk='1') then
            sReset  <= iReset;
        end if;
    end process;

    -----------------------------------------------
    -- Client Arbiter
    -----------------------------------------------        
    client_chan_scan: entity work.chan_scan
    generic map(
        gMAX_CONT_SLOT      => gMAX_CONT_SLOT   -- max continuous slot for a single channel,1-16
        )
    port map(
        -- System Reset
        iReset              => sReset,          -- System Reset
        iScanMode           => iScanMode,
        -- Clock
        iApp_Clk            => iApp_Clk,        -- APP Clock of DDR Controller
        -- Writing
        iAppWrREQ           => iAppWrREQ,
        oAppWrACK           => oAppWrACK,
        -- Reading
        iAppRdREQ           => iAppRdREQ,
        oAppRdACK           => oAppRdACK,
        -- Arbiting Result
        oCmdTrigger         => cmd_trigger,
        oCmdW0R1            => cmd_w0r1,
        oCmdChanID          => cmd_chan_id,
        -- AAP Status
        iCmdDone            => cmd_pre_done
    );
    cmd_chan_id_int <= conv_integer(cmd_chan_id);

    -----------------------------------------------
    -- FIFO & Multiplexing
    -----------------------------------------------
    -- commands fifo
    process(iApp_Clk)
    begin
        if (iApp_Clk'event and iApp_Clk='1') then
            if (sReset='1') then
                app_fifo_wen    <= '0';
            elsif (cmd_trigger='1') then
                app_fifo_wen    <= '1';
                if (cmd_w0r1='0') then
                    app_fifo_wdata(cAPP_ADDR_WIDTH+cAPP_DATA_WIDTH) <= '0';
                    app_fifo_wdata(cAPP_ADDR_WIDTH+cAPP_DATA_WIDTH-1 downto cAPP_DATA_WIDTH)    <= iAppWrAddr(cmd_chan_id_int);
                    app_fifo_wdata(cAPP_DATA_WIDTH-1 downto 0)      <= iAppWrData(cmd_chan_id_int);
                else
                    app_fifo_wdata(cAPP_ADDR_WIDTH+cAPP_DATA_WIDTH) <= '1';
                    app_fifo_wdata(cAPP_ADDR_WIDTH+cAPP_DATA_WIDTH-1 downto cAPP_DATA_WIDTH)    <= iAppRdAddr(cmd_chan_id_int);
                    app_fifo_wdata(cAPP_DATA_WIDTH-1 downto 0)      <= (others=>'0');
                end if;
            else
                app_fifo_wen    <= '0';
            end if;
        end if;
    end process;
    
    -- 此FIFO不要设置的太深，否则如果其中缓存的命令太多，而某一时刻DDR APP不能及时响应，那么需要响应这些已缓存命令的延时就会很长。
    -- 这样，不利于外部接口模块及时进行流控制。
    app_cmd_buffer: entity work.sync_fifo_top
    generic map(
        RAM_TYPE            => "block",
        FIFO_DEPTH_LOG2     => 4,           -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH          => (cAPP_ADDR_WIDTH+cAPP_DATA_WIDTH+1),     
        ALMOST_FULL_OFFSET  => 4,           -- offset to full status
        ALMOST_EMPTY_OFFSET => 1            -- offset to empty status
    )
    port map(
        iRST                => sReset,
        iCLK                => iApp_Clk,
               
        iWR_EN              => app_fifo_wen,          
        iWR_DIN             => app_fifo_wdata, 
 
        iRD_EN              => app_fifo_ren_o,    
        oRD_DOUT            => app_fifo_rdata,
        
        oFULL               => open,
        oALMOST_FULL        => app_fifo_alfull,
        oEMPTY              => app_fifo_empty,
        oALMOST_EMPTY       => app_fifo_alempty
    );  
--    cmd_pre_done    <= (not app_fifo_alfull);
    -- in theory，conv_fifo_alfull should suspend the read operation only, 
    -- but currently for simplying the design, we just mix them up.  
    cmd_pre_done    <= (not app_fifo_alfull) and (not conv_fifo_alfull) and (not conv_fifo_alfull2) and (not conv_fifo_alfull3) and (not conv_fifo_alfull4);

    -----------------------------------------------
    -- State Control (Method 1)
    -----------------------------------------------
        
--    process(iApp_Clk)
--    begin
--        if (iApp_Clk'event and iApp_Clk='1') then
--            if (sReset='1') then
--                app_state   <= IDLE;
--                app_en      <= '0';
--                app_wdf_wren<= '0';
--                app_fifo_ren<= '0';
--            else
--                case app_state  is
--                when IDLE       =>
--                                if (app_fifo_ren='1') then
--                                    app_state       <= LATCH_FIFO_DATA;
--                                    app_fifo_ren    <= '0';
--                                elsif (app_fifo_empty='0') then
--                                    app_fifo_ren    <= '1';
--                                    app_state       <= WAIT_FIFO_DATA;
--                                end if;
--                when WAIT_FIFO_DATA =>
--                                app_fifo_ren    <= '0';
--                                app_state       <= LATCH_FIFO_DATA;
--                when LATCH_FIFO_DATA=>
--                                app_en      <= '1';
--                                app_addr    <= app_fifo_rdata(cAPP_ADDR_WIDTH+cAPP_DATA_WIDTH-1 downto cAPP_DATA_WIDTH);
--                                app_wdf_data<= app_fifo_rdata(cAPP_DATA_WIDTH-1 downto 0);
--                                app_wdf_wren<= not app_fifo_rdata(cAPP_ADDR_WIDTH+cAPP_DATA_WIDTH);
--                                if (app_fifo_rdata(cAPP_ADDR_WIDTH+cAPP_DATA_WIDTH)='1') then   -- read comand
--                                    app_cmd     <= cAPP_RD_CMD;
--                                    app_state   <= WAIT_APP_RD;
--                                else
--                                    app_cmd     <= cAPP_WR_CMD;
--                                    app_state   <= WAIT_APP_WR;
--                                end if;
--                                if (app_fifo_empty='0') then
--                                    app_fifo_ren    <= '1';
--                                    app_fifo_rrdy   <= '0';
--                                end if;
--                when WAIT_APP_RD    =>
--                                app_fifo_ren    <= '0';
--                                if (app_fifo_ren='1') then
--                                    app_fifo_rrdy   <= '1'; -- assert a flag in case we wait more than 1 clocks
--                                end if;
--                                if (iApp_rdy='1') then
--                                    app_en      <= '0';
--                                    if (app_fifo_ren='1' or app_fifo_rrdy='1') then -- the fifo data is already ready
--                                        app_state   <= LATCH_FIFO_DATA;
--                                    else
--                                        app_state   <= IDLE;
--                                        app_fifo_ren<= not app_fifo_empty;
--                                    end if;
--                                end if;
--                when WAIT_APP_WR    =>
--                                app_fifo_ren    <= '0';
--                                if (app_fifo_ren='1') then
--                                    app_fifo_rrdy   <= '1'; -- assert a flag in case we wait more than 1 clocks
--                                end if; 
--                                if (iApp_rdy='1') then
--                                    app_en      <= '0';
--                                end if;
--                                if (iApp_wdf_rdy='1') then
--                                    app_wdf_wren<= '0';
--                                end if;
                                
--                                if (app_wdf_done='1') then
--                                    if (app_fifo_ren='1' or app_fifo_rrdy='1') then -- the fifo data is already ready
--                                        app_state   <= LATCH_FIFO_DATA;
--                                    else
--                                        app_state   <= IDLE;
--                                        app_fifo_ren<= not app_fifo_empty;
--                                    end if;
--                                end if;
--                when others         =>
--                end case;
--            end if;
--        end if;
--    end process;
--    app_fifo_ren_o  <= app_fifo_ren;
--    app_wdf_done    <= (iApp_rdy and iApp_wdf_rdy) or           -- cmd and wdf are done together
--                       (iApp_rdy and (not app_wdf_wren)) or     -- wdf is done before cmd
--                       (iApp_wdf_rdy and (not app_en));         -- cmd is done before wdf

    -----------------------------------------------
    -- State Control (Method 2)
    -----------------------------------------------                       
    -- flags:
    -- app_fifo_ren: fifo read enable signal. When it is high, the app_fifo_rdata is now loading from fifo,therefore we should use
    --               app_fifo_alempty to decide whether we could read the next data.
    -- app_fifo_rrdy: indicate the app_fifo_rdata is already loaded and could be latched to app bus.
    process(iApp_Clk)
    begin
        if (iApp_Clk'event and iApp_Clk='1') then
            if (sReset='1') then
                app_state       <= IDLE;
                app_en          <= '0';
                app_wdf_wren    <= '0';
                app_fifo_ren    <= '0';
                app_fifo_rrdy   <= '0';
            else
                case app_state  is
                when IDLE       =>
                                if (app_fifo_ren='1') then
                                    app_fifo_ren    <= not app_fifo_alempty;
                                    app_state       <= LATCH_FIFO_DATA;
                                elsif (app_fifo_empty='0') then
                                    app_fifo_ren    <= '1';
                                    app_state       <= WAIT_FIFO_DATA;
                                end if;
                when WAIT_FIFO_DATA =>
                                app_fifo_ren    <= not app_fifo_alempty;
                                app_state       <= LATCH_FIFO_DATA;
                when LATCH_FIFO_DATA=>
                                app_en      <= '1';
                                app_addr    <= app_fifo_rdata(cAPP_ADDR_WIDTH+cAPP_DATA_WIDTH-1 downto cAPP_DATA_WIDTH);
                                app_wdf_data<= app_fifo_rdata(cAPP_DATA_WIDTH-1 downto 0);
                                app_wdf_wren<= not app_fifo_rdata(cAPP_ADDR_WIDTH+cAPP_DATA_WIDTH);
                                if (app_fifo_rdata(cAPP_ADDR_WIDTH+cAPP_DATA_WIDTH)='1') then   -- read comand
                                    app_cmd     <= cAPP_RD_CMD;
                                    app_state   <= WAIT_APP_RD;
                                else
                                    app_cmd     <= cAPP_WR_CMD;
                                    app_state   <= WAIT_APP_WR;
                                end if;
                                app_fifo_rrdy   <= app_fifo_ren;
                                if (iApp_rdy='1') then
                                    if (app_fifo_ren='1') then
                                        app_fifo_ren    <= not app_fifo_alempty;
                                    else
                                        app_fifo_ren    <= not app_fifo_empty;
                                    end if;
                                else    -- if iApp_rdy is not asserted, then the previous command hasn't been accepted, therefore do not generate a new app_fifo_ren
                                    app_fifo_ren    <= '0';
                                end if;
                when WAIT_APP_RD    =>
                                if (iApp_rdy='1') then
                                    if (app_fifo_ren='1') then
                                        app_fifo_rrdy   <= '1';
                                        app_fifo_ren    <= not app_fifo_alempty;
                                    else
                                        app_fifo_rrdy   <= '0';
                                        app_fifo_ren    <= not app_fifo_empty;
                                    end if;
                                else
                                    if (app_fifo_ren='1') then
                                        app_fifo_rrdy   <= '1'; -- assert a flag in case we wait more than 1 clocks
                                    end if;
                                    app_fifo_ren    <= '0';
                                end if; 
                                if (iApp_rdy='1') then
                                    app_addr    <= app_fifo_rdata(cAPP_ADDR_WIDTH+cAPP_DATA_WIDTH-1 downto cAPP_DATA_WIDTH);
                                    app_wdf_data<= app_fifo_rdata(cAPP_DATA_WIDTH-1 downto 0);
                                    app_wdf_wren<= not app_fifo_rdata(cAPP_ADDR_WIDTH+cAPP_DATA_WIDTH);
                                    if (app_fifo_rdata(cAPP_ADDR_WIDTH+cAPP_DATA_WIDTH)='1') then   -- read comand
                                        app_cmd     <= cAPP_RD_CMD;
                                    else
                                        app_cmd     <= cAPP_WR_CMD;
                                    end if;
                                    if (app_fifo_rrdy='1') then
                                        app_en  <= '1';
                                        if (app_fifo_rdata(cAPP_ADDR_WIDTH+cAPP_DATA_WIDTH)='1') then   -- read comand
                                            app_state   <= WAIT_APP_RD;
                                        else
                                            app_state   <= WAIT_APP_WR;
                                        end if;
                                    elsif (app_fifo_ren='1') then   -- the fifo data is already ready
                                        app_en      <= '0';
                                        app_state   <= LATCH_FIFO_DATA;
                                    else
                                        app_en      <= '0';
                                        app_state   <= IDLE;
                                    end if;
                                end if;
                when WAIT_APP_WR    =>
                                if (app_wdf_done='1') then
                                    if (app_fifo_ren='1') then
                                        app_fifo_rrdy   <= '1';
                                        app_fifo_ren    <= not app_fifo_alempty;
                                    else
                                        app_fifo_rrdy   <= '0';
                                        app_fifo_ren    <= not app_fifo_empty;
                                    end if;
                                else
                                    if (app_fifo_ren='1') then
                                        app_fifo_rrdy   <= '1'; -- assert a flag in case we wait more than 1 clocks
                                    end if;
                                    app_fifo_ren    <= '0';
                                end if;
                                
                                if (app_wdf_done='1' and app_fifo_rrdy='1') then
                                    app_wdf_wren<= not app_fifo_rdata(cAPP_ADDR_WIDTH+cAPP_DATA_WIDTH);
                                elsif (iApp_wdf_rdy='1') then
                                    app_wdf_wren<= '0';
                                end if;
                                
                                if (app_wdf_done='1') then
                                    if (app_fifo_rrdy='1') then
                                        app_en      <= '1';
                                        app_addr    <= app_fifo_rdata(cAPP_ADDR_WIDTH+cAPP_DATA_WIDTH-1 downto cAPP_DATA_WIDTH);
                                        app_wdf_data<= app_fifo_rdata(cAPP_DATA_WIDTH-1 downto 0);
--                                        app_wdf_wren<= not app_fifo_rdata(cAPP_ADDR_WIDTH+cAPP_DATA_WIDTH);
                                        if (app_fifo_rdata(cAPP_ADDR_WIDTH+cAPP_DATA_WIDTH)='1') then   -- read comand
                                            app_cmd     <= cAPP_RD_CMD;
                                        else
                                            app_cmd     <= cAPP_WR_CMD;
                                        end if;
                                        if (app_fifo_rdata(cAPP_ADDR_WIDTH+cAPP_DATA_WIDTH)='1') then   -- read comand
                                            app_state   <= WAIT_APP_RD;
                                        else
                                            app_state   <= WAIT_APP_WR;
                                        end if;
                                    elsif (app_fifo_ren='1') then
                                        app_en      <= '0';
                                        app_state   <= LATCH_FIFO_DATA;
                                    else
                                        app_en      <= '0';
                                        app_state   <= IDLE;
                                    end if;
                                elsif (iApp_rdy='1') then
                                    app_en      <= '0';
                                end if;
                when others         =>
                end case;
            end if;
        end if;
    end process;
    app_wdf_done    <= (iApp_rdy and iApp_wdf_rdy) or           -- cmd and wdf are done together
                       (iApp_rdy and (not app_wdf_wren)) or     -- wdf is done before cmd
                       (iApp_wdf_rdy and (not app_en));         -- cmd is done before wdf
    -- generate app_fifo_ren_msk signal
    -- app_fifo_ren_msk is used to mask the redundant app_fifo_ren. This could happen, because to accelate the state machine,
    -- app_fifo_ren could be asserted in advance of getting the feedback of iApp_rdy. If app_fifo_ren is already asserted but iApp_rdy
    -- is not high, we have to mask the redundant one.
    process(iApp_Clk)
    begin
        if (iApp_Clk'event and iApp_Clk='1') then
            app_rdy_d1      <= iApp_rdy;
            app_wdf_done_d1 <= app_wdf_done;
            app_fifo_ren_d1 <= app_fifo_ren;
        end if;
    end process;
    app_fifo_ren_msk<= '1' when (app_fifo_ren_d1='1' and app_rdy_d1='1' and iApp_rdy='0' and app_state=WAIT_APP_RD) else
                       '1' when (app_fifo_ren_d1='1' and app_wdf_done_d1='1' and app_wdf_done='0' and app_state=WAIT_APP_WR) else
                       '0';
    app_fifo_ren_o  <= (app_fifo_ren and (not app_fifo_ren_msk));
    
    oApp_en         <= app_en;
    oApp_addr       <= app_addr;
    oApp_cmd        <= app_cmd;
    oApp_wdf_wren   <= app_wdf_wren;
    oApp_wdf_data   <= app_wdf_data;
    oApp_wdf_end    <= app_wdf_wren;
        
    -----------------------------------------------
    -- ID record for read operation
    -----------------------------------------------
    process(iApp_Clk)
    begin
        if (iApp_Clk'event and iApp_Clk='1') then
            if (sReset='1') then
                rd_cmd      <= '0';
                rdata_id_in <= (others=>'0');
            elsif (cmd_trigger='1' and cmd_w0r1='1') then   -- read command
                rd_cmd      <= '1';
                rdata_id_in <= cmd_chan_id;
            else
                rd_cmd      <= '0';
            end if;
        end if;
    end process;
    rdata_id_wen    <= rd_cmd;
    
    -- this fifo should be deep enough for handling the reponse delay of the app module
    id_buffer: entity work.sync_fifo_top
    generic map(
        RAM_TYPE            => "distributed",
        FIFO_DEPTH_LOG2     => 7,           -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH          => cARBITER_CHAN_MAX,     
        ALMOST_FULL_OFFSET  => 4,           -- offset to full status
        ALMOST_EMPTY_OFFSET => 4            -- offset to empty status
    )
    port map(
        iRST                => sReset,
        iCLK                => iApp_Clk,
               
        iWR_EN              => rdata_id_wen,          
        iWR_DIN             => rdata_id_in, 
 
        iRD_EN              => iApp_rd_data_valid,    
        oRD_DOUT            => rdata_id_out,
        
        oFULL               => rdata_id_full,
        oALMOST_FULL        => open,
        oEMPTY              => rdata_id_empty,
        oALMOST_EMPTY       => open
    );    
    
    -- Data valid for each client
    process(iApp_Clk)
    begin
        if (iApp_Clk'event and iApp_Clk='1') then
            if (sReset='1') then
                rd_data_valid   <= '0';
            else
                rd_data_valid   <= iApp_rd_data_valid;
            end if;
            
            if (rd_data_valid='1') then
                for i in 0 to (cARBITER_CHAN_INT-1) loop
                    if (conv_integer(rdata_id_out)=i) then
                        oAppRdDataVal(i)    <= '1';
                    else
                        oAppRdDataVal(i)    <= '0';
                    end if;
                end loop;
            else
                oAppRdDataVal   <= (others=>'0');
            end if;
            
            -- pipe line timing to compensate delay of iApp_rd_data_valid
            rd_data         <= iApp_rd_data;
        end if;
    end process;
    
    app_client_rdata: for i in 0 to (cARBITER_CHAN_INT-1) generate
        process(iApp_Clk)
        begin
            if (iApp_Clk'event and iApp_Clk='1') then
                oAppRdData(i)   <= rd_data;
            end if;
        end process;
    end generate app_client_rdata;
    
    -- debug only
    process(iApp_Clk)
    begin
        if (iApp_Clk'event and iApp_Clk='1') then
            if (iApp_rd_data_valid='1') then
                rd_cmd_tmout_cnt    <= (others=>'0');
            elsif (rd_cmd_tmout='0') then
                rd_cmd_tmout_cnt    <= rd_cmd_tmout_cnt + '1';
            end if;
        end if;
    end process;
    rd_cmd_tmout    <= rd_cmd_tmout_cnt(rd_cmd_tmout_cnt'high);
    
    process(iApp_Clk)
    begin
        if (iApp_Clk'event and iApp_Clk='1') then
            rd_cmd_tmout_d1 <= rd_cmd_tmout;
            if (rd_cmd_tmout_d1='0' and rd_cmd_tmout='1') then
                rd_id_flow_err  <= not rdata_id_empty;
            else
                rd_id_flow_err  <= '0';
            end if;
        end if;
    end process;

    -----------------------------------------------
    -- Bus Width Conversion
    -----------------------------------------------
    bus_conv_inst1: entity work.mig_rdata_width_conv
    generic map(
        gBUS_CONV           => cBUS_128b_CONV1
        )
    port map(
        -- System Reset
        iReset              => sReset,
        -- Clock
        iApp_Clk            => iApp_Clk,
        -- Signals from MIG
        iAppRdDataVal       => rd_data_valid,
        iAppRdData          => rd_data,
        iAppRdDataID        => rdata_id_out,
        -- 128b data bus (to reduce the utilization of BRAM in downstream)
        oAppRdDataVal_128b  => conv_val1,
        oAppRdData_128b     => conv_data1,
        oAppRdData_MCnt_128b=> conv_mcnt1,
        -- Buffer Status
        oConvBuff_Full      => conv_fifo_full,
        oConvBuff_Alfull    => conv_fifo_alfull,
        oConvBuff_Empty     => conv_fifo_empty,
        oConvBuff_Alempty   => conv_fifo_alempty
    );
        
    bus_conv_inst2: entity work.mig_rdata_width_conv
    generic map(
        gBUS_CONV           => cBUS_128b_CONV2
        )
    port map(
        -- System Reset
        iReset              => sReset,
        -- Clock
        iApp_Clk            => iApp_Clk,
        -- Signals from MIG
        iAppRdDataVal       => rd_data_valid,
        iAppRdData          => rd_data,
        iAppRdDataID        => rdata_id_out,
        -- 128b data bus (to reduce the utilization of BRAM in downstream)
        oAppRdDataVal_128b  => conv_val2,
        oAppRdData_128b     => conv_data2,
        oAppRdData_MCnt_128b=> conv_mcnt2,
        -- Buffer Status
        oConvBuff_Full      => open,
        oConvBuff_Alfull    => conv_fifo_alfull2,
        oConvBuff_Empty     => open,
        oConvBuff_Alempty   => open
    );
                
    bus_conv_inst3: entity work.mig_rdata_width_conv
    generic map(
        gBUS_CONV           => cBUS_128b_CONV3
        )
    port map(
        -- System Reset
        iReset              => sReset,
        -- Clock
        iApp_Clk            => iApp_Clk,
        -- Signals from MIG
        iAppRdDataVal       => rd_data_valid,
        iAppRdData          => rd_data,
        iAppRdDataID        => rdata_id_out,
        -- 128b data bus (to reduce the utilization of BRAM in downstream)
        oAppRdDataVal_128b  => conv_val3,
        oAppRdData_128b     => conv_data3,
        oAppRdData_MCnt_128b=> conv_mcnt3,
        -- Buffer Status
        oConvBuff_Full      => open,
        oConvBuff_Alfull    => conv_fifo_alfull3,
        oConvBuff_Empty     => open,
        oConvBuff_Alempty   => open
    );
                
    bus_conv_inst4: entity work.mig_rdata_width_conv
    generic map(
        gBUS_CONV           => cBUS_128b_CONV4
        )
    port map(
        -- System Reset
        iReset              => sReset,
        -- Clock
        iApp_Clk            => iApp_Clk,
        -- Signals from MIG
        iAppRdDataVal       => rd_data_valid,
        iAppRdData          => rd_data,
        iAppRdDataID        => rdata_id_out,
        -- 128b data bus (to reduce the utilization of BRAM in downstream)
        oAppRdDataVal_128b  => conv_val4,
        oAppRdData_128b     => conv_data4,
        oAppRdData_MCnt_128b=> conv_mcnt4,
        -- Buffer Status
        oConvBuff_Full      => open,
        oConvBuff_Alfull    => conv_fifo_alfull4,
        oConvBuff_Empty     => open,
        oConvBuff_Alempty   => open
    );
--    constant cBUS_128b_CONV1: std_logic_vector(15 downto 0):= "00" & gRD_BUS_CONV128b(13) & "00" & gRD_BUS_CONV128b(10 downto 9) & "0000" & gRD_BUS_CONV128b(4 downto 1) & '0'; 
--    constant cBUS_128b_CONV2: std_logic_vector(15 downto 0):= '0' & gRD_BUS_CONV128b(14) & '0' & gRD_BUS_CONV128b(12 downto 11) & "00" & gRD_BUS_CONV128b(8 downto 5) & "0000" & '0'; 
--    oAppRdDataVal_128b(1)       <= conv_val1(1);
--    oAppRdData_128b(1)          <= conv_data1;   
--    oAppRdData_MCnt_128b(1)     <= conv_mcnt1;
--    oAppRdDataVal_128b(2)       <= conv_val1(2);
--    oAppRdData_128b(2)          <= conv_data1;   
--    oAppRdData_MCnt_128b(2)     <= conv_mcnt1;
--    oAppRdDataVal_128b(3)       <= conv_val1(3);
--    oAppRdData_128b(3)          <= conv_data1;   
--    oAppRdData_MCnt_128b(3)     <= conv_mcnt1;
--    oAppRdDataVal_128b(4)       <= conv_val1(4);
--    oAppRdData_128b(4)          <= conv_data1;   
--    oAppRdData_MCnt_128b(4)     <= conv_mcnt1;
    
--    oAppRdDataVal_128b(5)       <= conv_val2(5);
--    oAppRdData_128b(5)          <= conv_data2;   
--    oAppRdData_MCnt_128b(5)     <= conv_mcnt2;
--    oAppRdDataVal_128b(6)       <= conv_val2(6);
--    oAppRdData_128b(6)          <= conv_data2;   
--    oAppRdData_MCnt_128b(6)     <= conv_mcnt2;
--    oAppRdDataVal_128b(7)       <= conv_val2(7);
--    oAppRdData_128b(7)          <= conv_data2;   
--    oAppRdData_MCnt_128b(7)     <= conv_mcnt2;
--    oAppRdDataVal_128b(8)       <= conv_val2(8);
--    oAppRdData_128b(8)          <= conv_data2;   
--    oAppRdData_MCnt_128b(8)     <= conv_mcnt2;

--    oAppRdDataVal_128b(9)       <= conv_val1(9);
--    oAppRdData_128b(9)          <= conv_data1;   
--    oAppRdData_MCnt_128b(9)     <= conv_mcnt1;
--    oAppRdDataVal_128b(10)      <= conv_val1(10);
--    oAppRdData_128b(10)         <= conv_data1;   
--    oAppRdData_MCnt_128b(10)    <= conv_mcnt1;
--    oAppRdDataVal_128b(11)      <= conv_val2(11);
--    oAppRdData_128b(11)         <= conv_data2;   
--    oAppRdData_MCnt_128b(11)    <= conv_mcnt2;
--    oAppRdDataVal_128b(12)      <= conv_val2(12);
--    oAppRdData_128b(12)         <= conv_data2;   
--    oAppRdData_MCnt_128b(12)    <= conv_mcnt2;
--    oAppRdDataVal_128b(13)      <= conv_val1(13);
--    oAppRdData_128b(13)         <= conv_data1;   
--    oAppRdData_MCnt_128b(13)    <= conv_mcnt1;
--    oAppRdDataVal_128b(14)      <= conv_val2(14);
--    oAppRdData_128b(14)         <= conv_data2;   
--    oAppRdData_MCnt_128b(14)    <= conv_mcnt2;

    oAppRdDataVal_128b(1)       <= conv_val1(1);
    oAppRdData_128b(1)          <= conv_data1;   
    oAppRdData_MCnt_128b(1)     <= conv_mcnt1;
    oAppRdDataVal_128b(2)       <= conv_val1(2);
    oAppRdData_128b(2)          <= conv_data1;   
    oAppRdData_MCnt_128b(2)     <= conv_mcnt1;
    oAppRdDataVal_128b(3)       <= conv_val1(3);
    oAppRdData_128b(3)          <= conv_data1;   
    oAppRdData_MCnt_128b(3)     <= conv_mcnt1;
    oAppRdDataVal_128b(4)       <= conv_val1(4);
    oAppRdData_128b(4)          <= conv_data1;   
    oAppRdData_MCnt_128b(4)     <= conv_mcnt1;
    
    oAppRdDataVal_128b(5)       <= conv_val2(5);
    oAppRdData_128b(5)          <= conv_data2;   
    oAppRdData_MCnt_128b(5)     <= conv_mcnt2;
    oAppRdDataVal_128b(6)       <= conv_val2(6);
    oAppRdData_128b(6)          <= conv_data2;   
    oAppRdData_MCnt_128b(6)     <= conv_mcnt2;
    oAppRdDataVal_128b(7)       <= conv_val2(7);
    oAppRdData_128b(7)          <= conv_data2;   
    oAppRdData_MCnt_128b(7)     <= conv_mcnt2;
    oAppRdDataVal_128b(8)       <= conv_val2(8);
    oAppRdData_128b(8)          <= conv_data2;   
    oAppRdData_MCnt_128b(8)     <= conv_mcnt2;

    oAppRdDataVal_128b(9)       <= conv_val3(9);
    oAppRdData_128b(9)          <= conv_data3;   
    oAppRdData_MCnt_128b(9)     <= conv_mcnt3;
    oAppRdDataVal_128b(10)      <= conv_val3(10);
    oAppRdData_128b(10)         <= conv_data3;   
    oAppRdData_MCnt_128b(10)    <= conv_mcnt3;
    oAppRdDataVal_128b(11)      <= conv_val3(11);
    oAppRdData_128b(11)         <= conv_data3;   
    oAppRdData_MCnt_128b(11)    <= conv_mcnt3;
    oAppRdDataVal_128b(12)      <= conv_val3(12);
    oAppRdData_128b(12)         <= conv_data3;   
    oAppRdData_MCnt_128b(12)    <= conv_mcnt3;
    
    oAppRdDataVal_128b(13)      <= conv_val4(13);
    oAppRdData_128b(13)         <= conv_data4;   
    oAppRdData_MCnt_128b(13)    <= conv_mcnt4;
    oAppRdDataVal_128b(14)      <= conv_val4(14);
    oAppRdData_128b(14)         <= conv_data4;   
    oAppRdData_MCnt_128b(14)    <= conv_mcnt4;
    
    -----------------------------------------------
    -- Bandwidth Efficiency Detection
    -----------------------------------------------
    clock_timer_inst: entity work.clock_timer
    port map(
        iRESET          => '0',
        iREFCLK         => iApp_Clk,
        iREFCLK_1M_DIV  => conv_std_logic_vector(300-1,10),   -- value to divide iREFCLK to 1MHz
        oTIMER_1US      => open,                      -- one iREFCLK high
        oTIMER_1MS      => open,                      -- one iREFCLK high
        oTIMER_1S       => app_clk_1s              -- one iREFCLK high
    );
    
    -- active commands within 1s
    process(iApp_Clk)
    begin
        if (iApp_Clk'event and iApp_Clk='1') then
            if (app_clk_1s='1') then
                cmd_cnt_q   <= cmd_cnt;
                cmd_cnt     <= (others=>'0');
            elsif (iApp_rdy='1' and app_en='1') then
                cmd_cnt     <= cmd_cnt + '1';
            end if;
        end if;
    end process;    
    oAppActvState   <= cmd_cnt_q;
    
    -- idle state within 1s
    process(iApp_Clk)
    begin
        if (iApp_Clk'event and iApp_Clk='1') then
            if (app_clk_1s='1') then
                noen_cnt_q  <= noen_cnt;
                noen_cnt    <= (others=>'0');
            elsif (iApp_rdy='1' and app_en='0') then
                noen_cnt    <= noen_cnt + '1';
            end if;
        end if;
    end process;
    oAppIdleState   <= noen_cnt_q;
    
end RTL;




