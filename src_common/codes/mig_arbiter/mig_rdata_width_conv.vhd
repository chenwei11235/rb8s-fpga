
--*******************************************************************************************************************
-- Description:
--
-- Limitation:
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/05/01  ZK          Initial version                
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.ddr_intf_pkg.all;

entity mig_rdata_width_conv is
generic(
    gBUS_CONV           : std_logic_vector(15 downto 0):=x"FFFF"    -- whether convert 512b to 128b at read side
    );
port (
    -- System Reset
    iReset              : in    std_logic;          -- System Reset
    -- Clock
    iApp_Clk            : in    std_logic;          -- APP Clock of DDR Controller
    -- Signals from MIG
    iAppRdDataVal       : in    std_logic;
    iAppRdData          : in    std_logic_vector(511 downto 0);
    iAppRdDataID        : in    std_logic_vector(3 downto 0);
    -- 128b data bus (to reduce the utilization of BRAM in downstream)
    oAppRdDataVal_128b  : out   tARBITER_CMD;
    oAppRdData_128b     : out   std_logic_vector(127 downto 0);
    oAppRdData_MCnt_128b: out   std_logic_vector(1 downto 0);
    -- Buffer Status
    oConvBuff_Full      : out   std_logic;
    oConvBuff_Alfull    : out   std_logic;
    oConvBuff_Empty     : out   std_logic;
    oConvBuff_Alempty   : out   std_logic
);
end mig_rdata_width_conv;

architecture RTL of mig_rdata_width_conv is
    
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
    
begin

    -----------------------------------------------
    -- Bus Width Conversion
    -----------------------------------------------
    -- Convert 512b width to 128b, this is to save BRAM resource for each downstream sub-modules
    -- Because a single RAMB36 could only be up-to 72b data width, therefore if the buffer is 512b, then it would utilize
    -- at least 7.5 RAMB36 regardless of the depth.
    -- Therefore, here we use 7.5 RAMB36 to convert the 512b to 128b, then it would benifit reducing the BRAM utilization in the sub-modules.
    -- A RAMB36 can additionally be configured with a port width of 512 x 72 bits (when used as simple dual-port (SDP) memory).
    process(iApp_Clk)
    begin
        if (iApp_Clk'event and iApp_Clk='1') then
            if (iAppRdDataVal='1' and gBUS_CONV(conv_integer(iAppRdDataID))='1') then
                conv_fifo_wen   <= '1';
                conv_fifo_wdata(511 downto 0)   <= iAppRdData;
                conv_fifo_wdata(515 downto 512) <= iAppRdDataID;
            else
                conv_fifo_wen   <= '0';
            end if;
        end if;
    end process;
    
    -- this fifo should be configured with proper depth, to have a balanced consideration between the bandwidth impacts to ddr arbiter (because
    -- conv_fifo_alfull will stop the arbiter) and the fifo depth in downstream (like bridger_app2vid of proc_out_strg2vid) to avoid it buffers 
    -- too many data and lead to downstream fifo overflow due to the response latency.
    bus_conv_fifo: entity work.sync_fifo_top
    generic map(
        RAM_TYPE            => "block",
        FIFO_DEPTH_LOG2     => 8,           -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH          => (4+512),     
        ALMOST_FULL_OFFSET  => 64,          -- offset to full status
        ALMOST_EMPTY_OFFSET => 16           -- offset to empty status
    )
    port map(
        iRST                => iReset,
        iCLK                => iApp_Clk,
               
        iWR_EN              => conv_fifo_wen,          
        iWR_DIN             => conv_fifo_wdata, 
 
        iRD_EN              => conv_fifo_rden,    
        oRD_DOUT            => conv_fifo_rdata,
        
        oFULL               => conv_fifo_full,
        oALMOST_FULL        => conv_fifo_alfull,
        oEMPTY              => conv_fifo_empty,
        oALMOST_EMPTY       => conv_fifo_alempty
    );
    oConvBuff_Full      <= conv_fifo_full;
    oConvBuff_Alfull    <= conv_fifo_alfull;
    oConvBuff_Empty     <= conv_fifo_empty;
    oConvBuff_Alempty   <= conv_fifo_alempty;
    
    process(iApp_Clk)
    begin
        if (iApp_Clk'event and iApp_Clk='1') then
            if (iReset='1') then
                conv_fifo_rden      <= '0';
                conv_mod_cnt        <= "00";
                conv_state          <= IDLE;
                oAppRdDataVal_128b  <= (others=>'0');
            else
                case conv_state is
                when IDLE       =>  
                                if (conv_fifo_empty='0') then
                                    conv_fifo_rden  <= '1';
                                    conv_state      <= WAIT_DATA;
                                end if;
                                conv_mod_cnt        <= "00";
                                oAppRdDataVal_128b  <= (others=>'0');               
                when WAIT_DATA  =>
                                conv_fifo_rden  <= '0';
                                conv_state      <= LOAD_DATA;
                when LOAD_DATA  =>
                                conv_mod_cnt    <= conv_mod_cnt + '1';
                                if (conv_mod_cnt="10") then
                                    conv_fifo_rden  <= not conv_fifo_empty;
                                else
                                    conv_fifo_rden  <= '0';
                                end if;
                                if (conv_mod_cnt="10") then
                                    conv_fifo_load  <= not conv_fifo_empty;
                                elsif (conv_mod_cnt="11") then
                                    conv_fifo_load  <= '0';
                                end if;
                                if (conv_mod_cnt="11") then
                                    if (conv_fifo_load='1') then
                                        conv_state  <= LOAD_DATA;
                                    else
                                        conv_state  <= IDLE;
                                    end if;
                                end if;
                                -- Data Mod Counter
                                oAppRdData_MCnt_128b    <= conv_mod_cnt;
                                -- Valid generation
                                if (conv_mod_cnt="00") then
                                    rd_client_det: for i in 0 to (cARBITER_CHAN_INT-1) loop
                                        if (conv_integer(conv_fifo_rdata(515 downto 512))=i) then
                                            oAppRdDataVal_128b(i)   <= '1';
                                        else
                                            oAppRdDataVal_128b(i)   <= '0';
                                        end if;
                                    end loop;
                                end if;
                                -- Data
                                if (conv_mod_cnt="00") then
                                    oAppRdData_128b <= conv_fifo_rdata(127 downto 0);
                                elsif (conv_mod_cnt="01") then
                                    oAppRdData_128b <= conv_fifo_rdata(255 downto 128);
                                elsif (conv_mod_cnt="10") then
                                    oAppRdData_128b <= conv_fifo_rdata(383 downto 256);
                                else
                                    oAppRdData_128b <= conv_fifo_rdata(511 downto 384);
                                end if;
                when others =>
                end case;
            end if;
        end if;
    end process;
    
end RTL;




