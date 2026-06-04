-----------------------------------------------------------------------------------------
-- $Id: mig_arbiter_test.vhd,v 1.2 2013/03/05 04:25:37 kzhao Exp $
-----------------------------------------------------------------------------------------
--
-- Source: $Source: /cvs/leitch/6800frame/thor/module/aco6800+/fpga/aco_unity_fm/src/vco/mig_arbiter_test.vhd,v $
-- Modified: $Date: 2013/03/05 04:25:37 $
-- Modified by: $Author: kzhao $
-- CVS Revision: $Revision: 1.2 $
-- Model:
-- Simulator:
--
-- Target Device:
--              
-- Dependencies:
--                    
-- Description:
--              (1) Read Operation always has higher priority than Write Operation
--              (2) Response to which client is only determined in IDLE state
--              (3) The width of iAppWrData should be equal to the full burst data (384 for 3xDDR, 512 for 4xDDR)
--
--              Sequency of Read Operation
--              (1) Whenever the arbiter responds to this read request, it will latch in iAppRdAddr immediately,
--                  meanwhile assert oAppRdACK (one clock high).
--              (2) After the AAP controller accept this command, the arbiter will re-scan whether the iAppRdREQ is still alerted.
--                  If yes, it still serves for this client. If no, it exists to IDLE state.
--              To read one stream, it would consum 17 clocks (assuming not suspended by iApp_rdy and iApp_wdf_rdy)
--              However, it is very likely that the operation could be suspended during continous reading operation
--
--              Sequency of Write Operation            
--              (1) iAppWrAddr should be ready before iAppWrREQ is asserted
--              (2) Whenever the arbiter responds to this write request, it will latch in iAppWrAddr when oAppWrACK is asserted.
--                  oAppWrACK is used for the FIFO read enable signal.
--              (3) The arbiter will wait one clock then for data pushed out from FIFO.
--              (4) After the AAP controller accept this command and data, the arbiter will re-scan whether the iAppWrREQ is still alerted.
--                  If yes, it still serves for this client. If no, it exists to IDLE state.
--              To write one stream, it would consum 18 clocks (assuming not suspended by iApp_rdy and iApp_wdf_rdy)
--
-- Limitations:
--              (1) Design for Burst Length = 8
--              (2) nCK_PER_CLK should be equal to 2.
--
--  Disclaimer: THESE DESIGNS ARE PROVIDED "AS IS" WITH NO WARRANTY
--              WHATSOEVER AND HBC SOLUTIONS SPECIFICALLY DISCLAIMS ANY
--              IMPLIED WARRANTIES OF MERCHANTABILITY, FITNESS FOR
--              A PARTICULAR PURPOSE, OR AGAINST INFRINGEMENT.
--
--              Copyright (c) 2013 HBC Solutions, Inc.
--              All rights reserved
--
-- Rev  Author          Date            Changes
-- ---- -------------- ---------- ---------------------------------------------------
-- 1.1  Kelvin.Z        2013/06/20      Initial version
-----------------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.ddr_intf_pkg.all;

entity mig_arbiter_test is
port (
    -- System Reset
    iReset              : in    std_logic;          -- System Reset
    
    -- Clock
    iApp_Clk            : in    std_logic;          -- APP Clock of DDR Controller
    
    -- Writing
    oAppWrREQ           : out   tARBITER_CMD;
    iAppWrACK           : in    tARBITER_CMD;
    oAppWrAddr          : out   tARBITER_ADDR;
    oAppWrData          : out   tARBITER_DATA;
    
    -- Reading
    oAppRdREQ           : out   tARBITER_CMD;
    iAppRdACK           : in    tARBITER_CMD;
    oAppRdAddr          : out   tARBITER_ADDR; 
    iAppRdDataVal       : in    tARBITER_CMD;
    iAppRdData          : in    tARBITER_DATA;
    
    -- Error
    oRD_CHAN_ID_ERR     : out   std_logic;
    oRD_DATA_INC_ERR    : out   std_logic
);
end mig_arbiter_test;

architecture RTL of mig_arbiter_test is

    type tPERIOD_CNT is array (0 to cARBITER_CHAN_INT-1) of std_logic_vector(7 downto 0);
    
    signal sReset           : std_logic;

    signal app_wr_addr      : tARBITER_ADDR;
    signal app_wr_addr_o    : tARBITER_ADDR;
    signal app_wr_data      : tARBITER_DATA;             

    signal wr_period_cnt    : tPERIOD_CNT;
    signal wr_period_top    : tPERIOD_CNT;
    signal wr_period_busy   : tPERIOD_CNT;
    signal wr_bus_busy      : tARBITER_CMD;
    signal wr_flow_wen      : tARBITER_CMD;
    signal wr_flow_full     : tARBITER_CMD;
    signal wr_flow_alfull   : tARBITER_CMD;
    signal wr_flow_empty    : tARBITER_CMD;
    signal wr_flow_alempty  : tARBITER_CMD;
    signal app_wr_req       : tARBITER_CMD;
        
    signal rd_period_cnt    : tPERIOD_CNT;
    signal rd_period_top    : tPERIOD_CNT;
    signal rd_period_busy   : tPERIOD_CNT;
    signal rd_bus_busy      : tARBITER_CMD;
    
    signal app_rd_addr      : tARBITER_ADDR;
    signal rd_flow_rst      : tARBITER_CMD; 
    signal rd_flow_wen      : tARBITER_CMD;        
    signal rd_flow_wdata    : tARBITER_ADDR;
    signal rd_flow_ren      : tARBITER_CMD;
    signal rd_flow_rdata    : tARBITER_ADDR;
    signal rd_flow_full     : tARBITER_CMD;
    signal rd_flow_alfull   : tARBITER_CMD;
    signal rd_flow_empty    : tARBITER_CMD;
    signal rd_flow_alempty  : tARBITER_CMD;
    signal rd_prefetch      : tARBITER_CMD;
    signal rd_prefetch_d1   : tARBITER_CMD;
    signal rd_prefetch_dn   : tARBITER_CMD;
    
    signal app_rd_req       : tARBITER_CMD;
    signal app_rd_data      : tARBITER_DATA;  
    signal app_rd_data_d1   : tARBITER_DATA;  
    signal rd_chan_id_err   : tARBITER_CMD;
    signal rd_data_inc_err  : tARBITER_CMD;
    constant cCMD_VECTOR0   : tARBITER_CMD:=(others=>'0');
    
--    attribute mark_debug    : string;
--    attribute mark_debug of rd_chan_id_err  : signal is "true";
--    attribute mark_debug of rd_data_inc_err : signal is "true";
    
--    attribute mark_debug of wr_flow_full    : signal is "true";
--    attribute mark_debug of rd_flow_empty   : signal is "true";
    
begin

    --------------------------------------------------------------
    -- Bandwidth
    --------------------------------------------------------------
    wr_period_top(0)    <= conv_std_logic_vector(98-1,8);
    wr_period_busy(0)   <= wr_period_top(0) - conv_std_logic_vector(10,8);
    wr_period_top(1)    <= conv_std_logic_vector(98-1,8);
    wr_period_busy(1)   <= wr_period_top(1) - conv_std_logic_vector(10,8);
    wr_period_top(2)    <= conv_std_logic_vector(98-1,8);
    wr_period_busy(2)   <= wr_period_top(2) - conv_std_logic_vector(10,8);
    wr_period_top(3)    <= conv_std_logic_vector(98-1,8);
    wr_period_busy(3)   <= wr_period_top(3) - conv_std_logic_vector(10,8);
    
    rd_period_top(0)    <= conv_std_logic_vector(98-1,8);
    rd_period_busy(0)   <= rd_period_top(0) - conv_std_logic_vector(10,8);
    rd_period_top(1)    <= conv_std_logic_vector(98-1,8);
    rd_period_busy(1)   <= rd_period_top(1) - conv_std_logic_vector(10,8);
    rd_period_top(2)    <= conv_std_logic_vector(98-1,8);
    rd_period_busy(2)   <= rd_period_top(2) - conv_std_logic_vector(10,8);
    rd_period_top(3)    <= conv_std_logic_vector(98-1,8);
    rd_period_busy(3)   <= rd_period_top(3) - conv_std_logic_vector(10,8);
    
    --------------------------------------------------------------
    -- Reset
    --------------------------------------------------------------
    process(iApp_Clk)
    begin
        if (iApp_Clk'event and iApp_Clk='1') then
            sReset  <= iReset;
        end if;
    end process;
        
    --------------------------------------------------------------
    -- Write Client
    --------------------------------------------------------------
    wr_clients: for i in 0 to (cARBITER_CHAN_INT-1) generate
    wr_client_component: if (cARBITER_WCHAN_EN(i)='1') generate
        
        -- simulate the bandwidth
        process(iApp_Clk)
        begin
            if (iApp_Clk'event and iApp_Clk='1') then
                if (sReset='1') then
                    wr_period_cnt(i)    <= (others=>'0');
                elsif (wr_period_cnt(i)=wr_period_top(i)) then
                    wr_period_cnt(i)    <= (others=>'0');
                else
                    wr_period_cnt(i)    <= wr_period_cnt(i) + '1';
                end if;
            end if;
        end process;
        
        process(iApp_Clk)
        begin
            if (iApp_Clk'event and iApp_Clk='1') then
                if (sReset='1') then
                    wr_bus_busy(i)  <= '0';
                elsif (wr_period_cnt(i)=wr_period_top(i)) then
                    wr_bus_busy(i)  <= '0';
                elsif (wr_period_cnt(i)=wr_period_busy(i)) then
                    wr_bus_busy(i)  <= '1';
                end if;
            end if;
        end process;
        wr_flow_wen(i)  <= wr_bus_busy(i) and (not wr_flow_full(i));
        
        wr_flow_ctrl: entity work.sync_fifo_top
        generic map(
            RAM_TYPE            => "distributed",
            FIFO_DEPTH_LOG2     => 8,       -- fifo_depth = (2**FIFO_DEPTH_LOG2)
            FIFO_WIDTH          => 2,      
            ALMOST_FULL_OFFSET  => 224,     -- offset to full status
            ALMOST_EMPTY_OFFSET => 8        -- offset to empty status
        )
        port map(
            iRST            => sReset,             -- reset, active high
            iCLK            => iApp_Clk,
                   
            iWR_EN          => wr_flow_wen(i),         
            iWR_DIN         => "00",
     
            iRD_EN          => (iAppWrACK(i) and (not wr_flow_empty(i))),   
            oRD_DOUT        => open,
            
            oFULL           => wr_flow_full(i),           -- when full flag is asserted, stop to write data into fifo
            oALMOST_FULL    => wr_flow_alfull(i),
            oEMPTY          => wr_flow_empty(i),          -- when empty flag is asserted, stop to read data from fifo
            oALMOST_EMPTY   => wr_flow_alempty(i)
        );
        
        process(iApp_Clk)
        begin
            if (iApp_Clk'event and iApp_Clk='1') then
                if (sReset='1') then
                    app_wr_req(i)   <= '0';
                elsif (wr_flow_alfull(i)='1') then
                    app_wr_req(i)   <= '1';
                elsif (wr_flow_alempty(i)='1') then
                    app_wr_req(i)   <= '0';
                end if;
            end if;
        end process;
        
        process(iApp_Clk)
        begin
            if (iApp_Clk'event and iApp_Clk='1') then
                if (sReset='1') then
                    oAppWrREQ(i)    <= '0';
                else
                    oAppWrREQ(i)    <= app_wr_req(i);
--                    oAppWrREQ(i)    <= '1';
                end if;
            end if;
        end process;
        
        -- address generation
        process(iApp_Clk)
        begin
            if (iApp_Clk'event and iApp_Clk='1') then
                if (sReset='1') then
                    app_wr_addr(i)  <= (others=>'0');
                elsif (iAppWrACK(i)='1') then
                    app_wr_addr(i)  <= app_wr_addr(i) + "1000";
                end if;
            end if;
        end process;
--        app_wr_addr_o(i)            <= conv_std_logic_vector(i,4) & app_wr_addr(i)(23 downto 0);
        app_wr_addr_o(i)            <= '0' & conv_std_logic_vector(i,4) & app_wr_addr(i)(22 downto 0);
        app_wr_data(i)(24 downto 0) <= app_wr_addr_o(i)(27 downto 3);
        app_wr_data(i)(25)          <= '0';           
        app_wr_data(i)(26)          <= '0';
        app_wr_data(i)(27)          <= '0';
        app_wr_data(i)(28)          <= '0';
        app_wr_data(i)(29)          <= '0';
        app_wr_data(i)(30)          <= '0';
        app_wr_data(i)(31)          <= '0';
        
        oAppWrAddr(i)   <= app_wr_addr_o(i);
        oAppWrData(i)   <= app_wr_data(i);
    
    end generate wr_client_component;
    end generate wr_clients;

    --------------------------------------------------------------
    -- Read Client
    --------------------------------------------------------------
    rd_clients: for i in 0 to (cARBITER_CHAN_INT-1) generate
    rd_client_component: if (cARBITER_RCHAN_EN(i)='1') generate
        
        ---------------------------
        -- simulate the bandwidth
        ---------------------------
        process(iApp_Clk)
        begin
           if (iApp_Clk'event and iApp_Clk='1') then
               if (sReset='1') then
                   rd_period_cnt(i)    <= (others=>'0');
               elsif (rd_period_cnt(i)=rd_period_top(i)) then
                   rd_period_cnt(i)    <= (others=>'0');
               else
                   rd_period_cnt(i)    <= rd_period_cnt(i) + '1';
               end if;
           end if;
        end process;
        
        process(iApp_Clk)
        begin
           if (iApp_Clk'event and iApp_Clk='1') then
               if (sReset='1') then
                   rd_bus_busy(i)  <= '0';
               elsif (rd_period_cnt(i)=rd_period_top(i)) then
                   rd_bus_busy(i)  <= '0';
               elsif (rd_period_cnt(i)=rd_period_busy(i)) then
                   rd_bus_busy(i)  <= '1';
               end if;
           end if;
        end process;
        
        ---------------------------
        -- generate rd address
        ---------------------------
        process(iApp_Clk)
        begin
            if (iApp_Clk'event and iApp_Clk='1') then
                if (sReset='1') then
                    app_rd_addr(i)  <= (others=>'0');
                elsif (rd_bus_busy(i)='1') then
                    app_rd_addr(i)  <= app_rd_addr(i) + "1000";
                end if;
            end if;
        end process;
        
        ---------------------------
        -- rd command fifo
        ---------------------------
        -- Note: If sending the request at the first time when the fifo becomes from empty (like fifo is reset),
        --       because the fifo's ren port isn't asseted by the ACK signal, then the fifo's rdata is not the expected
        --       first proper data, therefore the arbiter may accept the first wrong data. That may affect or not the final
        --       function.
        --       To avoid this issue, we could pre-fetch the first data whenever the fifo is reset and then become non-empty.
        rd_flow_rst(i)      <= sReset;
        rd_flow_wen(i)      <= rd_bus_busy(i) and (not rd_flow_full(i));
        rd_flow_wdata(i)    <= '0' & conv_std_logic_vector(i,4) & app_rd_addr(i)(22 downto 0);  -- conv_std_logic_vector(i,4) & app_rd_addr(i)(23 downto 0);
        process(iApp_Clk)
        begin
            if (iApp_Clk'event and iApp_Clk='1') then
                if (rd_flow_rst(i)='1') then    -- the fifo's reset
                    rd_prefetch(i)  <= '1';
                elsif (rd_flow_empty(i)='0') then
                    rd_prefetch(i)  <= '0';
                end if;
                rd_prefetch_d1(i)   <= rd_prefetch(i);
                rd_prefetch_dn(i)   <= (not rd_prefetch(i)) and rd_prefetch_d1(i);
            end if;
        end process;
        rd_flow_ren(i)  <= iAppRdACK(i) or rd_prefetch_dn(i);   -- pre-fetch a data when the fifo is not empty
        oAppRdAddr(i)   <= rd_flow_rdata(i);
         
        rd_flow_ctrl: entity work.sync_fifo_top
        generic map(
           RAM_TYPE            => "block",
           FIFO_DEPTH_LOG2     => 8,        -- fifo_depth = (2**FIFO_DEPTH_LOG2)
           FIFO_WIDTH          => cAPP_ADDR_WIDTH,      
           ALMOST_FULL_OFFSET  => 224,      -- offset to full status
           ALMOST_EMPTY_OFFSET => 8        -- offset to empty status
        )
        port map(
           iRST            => rd_flow_rst(i),       -- reset, active high
           iCLK            => iApp_Clk,
                  
           iWR_EN          => rd_flow_wen(i),         
           iWR_DIN         => rd_flow_wdata(i),
        
           iRD_EN          => rd_flow_ren(i),   
           oRD_DOUT        => rd_flow_rdata(i),
           
           oFULL           => rd_flow_full(i),           -- when full flag is asserted, stop to write data into fifo
           oALMOST_FULL    => rd_flow_alfull(i),
           oEMPTY          => rd_flow_empty(i),          -- when empty flag is asserted, stop to read data from fifo
           oALMOST_EMPTY   => rd_flow_alempty(i)
        );
        
        ---------------------------
        -- request generation
        ---------------------------
        process(iApp_Clk)
        begin
            if (iApp_Clk'event and iApp_Clk='1') then
                if (sReset='1') then
                    app_rd_req(i)   <= '0';
                elsif (rd_flow_alfull(i)='1') then
                    app_rd_req(i)   <= '1';
                elsif (rd_flow_alempty(i)='1') then
                    app_rd_req(i)   <= '0';
--                else
--                    app_rd_req(i)   <= '0';
                end if;
            end if;
        end process;
           
        process(iApp_Clk)
        begin
            if (iApp_Clk'event and iApp_Clk='1') then
                if (sReset='1') then
                    oAppRdREQ(i)    <= '0';
                else
                    oAppRdREQ(i)    <= app_rd_req(i);
                end if;
            end if;
        end process;
        
        ---------------------------
        -- Receive Data
        ---------------------------
        process(iApp_Clk)
        begin
            if (iApp_Clk'event and iApp_Clk='1') then
                if (iAppRdDataVal(i)='1') then
                    app_rd_data(i)      <= iAppRdData(i);
                    app_rd_data_d1(i)   <= app_rd_data(i);
                end if;
            end if;
        end process;
        
        process(iApp_Clk)
        begin
            if (iApp_Clk'event and iApp_Clk='1') then
--                if (app_rd_data(i)(24 downto 21)/=conv_std_logic_vector(i,4)) then
                if (app_rd_data(i)(23 downto 20)/=conv_std_logic_vector(i,4)) then
                    rd_chan_id_err(i)   <= '1';
                else
                    rd_chan_id_err(i)   <= '0';
                end if;
                
--                if (app_rd_data(i)(20 downto 0)/=(app_rd_data_d1(i)(20 downto 0) + '1')) then
                if (app_rd_data(i)(19 downto 0)/=(app_rd_data_d1(i)(19 downto 0) + '1')) then
                    rd_data_inc_err(i)  <= '1';
                else
                    rd_data_inc_err(i)  <= '0';
                end if;
            end if;
        end process;
                
    end generate rd_client_component;
    end generate rd_clients;
    
    oRD_CHAN_ID_ERR     <= '1' when rd_chan_id_err/=cCMD_VECTOR0 else '0';
    oRD_DATA_INC_ERR    <= '1' when rd_data_inc_err/=cCMD_VECTOR0 else '0';
        
end RTL;




