
--*******************************************************************************************************************
--  Description:
--      Mask unnecessary iAPP_RD_DVALID
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/10/19  ZK          First draft
--  1.2     2017/12/19  ZK          Add cmd_mask_done_to for debugging
--*******************************************************************************************************************

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

library work;
use work.ddr_intf_pkg.all;

entity app_rd_data_mask is
port (
    -- Command Path
    iCMD_START          : in    std_logic;                      -- async reset flag (should also combinated with system reset)
    iCMD_TOTAL          : in    std_logic_vector(8 downto 0);   -- async or sync to iAPP_CLK, but must be ready before the first iAPP_RD_ACK
    -- APP Interface
    iAPP_CLK            : in    std_logic;
    iAPP_RD_ACK         : in    std_logic;
    iAPP_RD_DVALID      : in    std_logic;
    iAPP_RD_DATA        : in    std_logic_vector(cAPP_DATA_WIDTH-1 downto 0);
    -- Mask Output
    oCMD_FIFO_RST       : out   std_logic;                      -- reset the command fifo, to clear the app_req signal in time
    oCMD_MASK_DONE      : out   std_logic;                      -- high to indicate the mask operation are complted
    oAPP_RD_DVALID      : out   std_logic;
    oAPP_RD_DATA        : out   std_logic_vector(cAPP_DATA_WIDTH-1 downto 0)  
);
end app_rd_data_mask;

architecture RTL of app_rd_data_mask is

    signal cmd_total_p      : std_logic_vector(8 downto 0);
    signal cmd_rd_cnt       : std_logic_vector(8 downto 0);
    signal cmd_rd_done_cnt  : std_logic_vector(2 downto 0);
    signal cmd_fifo_rst     : std_logic;
    signal cmd_fifo_rst_d1  : std_logic;
    signal cmd_appd_cnt     : std_logic_vector(2 downto 0);
    signal cmd_appd_num     : std_logic_vector(2 downto 0);
    signal cmd_fifo_rst_done: std_logic;
    
    signal app_dvalid_cnt   : std_logic_vector(8 downto 0);
    signal app_dvalid_mask  : std_logic;
    signal cmd_mask_done    : std_logic;
    signal cmd_mask_done_to : std_logic;
    signal done_low_cnt     : std_logic_vector(11 downto 0);
    
--    attribute mark_debug    : string;
--    attribute mark_debug of cmd_total_p         : signal is "true";
--    attribute mark_debug of cmd_rd_cnt          : signal is "true";
--    attribute mark_debug of cmd_rd_done_cnt     : signal is "true";
--    attribute mark_debug of cmd_fifo_rst        : signal is "true";
--    attribute mark_debug of cmd_fifo_rst_d1     : signal is "true";
--    attribute mark_debug of cmd_appd_cnt        : signal is "true";
--    attribute mark_debug of cmd_appd_num        : signal is "true";
--    attribute mark_debug of cmd_fifo_rst_done   : signal is "true";
--    attribute mark_debug of app_dvalid_cnt      : signal is "true";
--    attribute mark_debug of app_dvalid_mask     : signal is "true";
--    attribute mark_debug of cmd_mask_done       : signal is "true";
--    attribute mark_debug of cmd_mask_done_to    : signal is "true";
    
begin
    
    -- Detect the command number reads out by the APP arbiter
    process(iCMD_START,iAPP_CLK)
    begin
        if (iCMD_START='1') then
            cmd_total_p     <= (others=>'0');
            cmd_rd_cnt      <= (others=>'0');
        elsif (iAPP_CLK'event and iAPP_CLK='1') then
            cmd_total_p     <= iCMD_TOTAL;
            if (iAPP_RD_ACK='1') then
                cmd_rd_cnt  <= cmd_rd_cnt + '1';
            end if;
        end if;
    end process;
    
    -- Assert the command fifo reset immediately once all the active commands are completed.
    -- Once cmd_fifo_rst is asserted, the app_rd_req should be cleared one clock later, 
    -- then there should be only at most 3 extra iAPP_RD_ACK.
    -- Therefore, cmd_fifo_rst is only necessary to hold high for 4 clocks.
    process(iCMD_START,iAPP_CLK)
    begin
        if (iCMD_START='1') then
            cmd_rd_done_cnt <= (others=>'0');
        elsif (iAPP_CLK'event and iAPP_CLK='1') then
            if (iAPP_RD_ACK='1' and (cmd_rd_cnt+'1')=cmd_total_p) then
                cmd_rd_done_cnt <= (others=>'1');
            elsif (cmd_rd_done_cnt(cmd_rd_done_cnt'high)='1') then
                cmd_rd_done_cnt <= cmd_rd_done_cnt - '1';
            end if;
        end if;
    end process;
    cmd_fifo_rst    <= cmd_rd_done_cnt(cmd_rd_done_cnt'high);
    oCMD_FIFO_RST   <= cmd_fifo_rst;
    
    -- capture the number of appended commands
    process(iCMD_START,iAPP_CLK)
    begin
        if (iCMD_START='1') then
            cmd_fifo_rst_d1 <= '0';
            cmd_appd_cnt    <= (others=>'0');
            cmd_appd_num    <= (others=>'0');
        elsif (iAPP_CLK'event and iAPP_CLK='1') then
            cmd_fifo_rst_d1 <= cmd_fifo_rst;
            if (cmd_fifo_rst='1' and iAPP_RD_ACK='1') then
                cmd_appd_cnt    <= cmd_appd_cnt + '1';
            end if;
            if (cmd_fifo_rst_done='1') then
                cmd_appd_num    <= cmd_appd_cnt;
            end if;
        end if;
    end process;
    cmd_fifo_rst_done   <= (not cmd_fifo_rst) and cmd_fifo_rst_d1;
    
    process(iCMD_START,iAPP_CLK)
    begin
        if (iCMD_START='1') then
            app_dvalid_cnt  <= (others=>'0');
            app_dvalid_mask <= '0';
            cmd_mask_done   <= '0';
        elsif (iAPP_CLK'event and iAPP_CLK='1') then
            if (iAPP_RD_DVALID='1') then
                app_dvalid_cnt  <= app_dvalid_cnt + '1';
                -- all the active commands are completed
                if (app_dvalid_cnt=(cmd_total_p -'1')) then
                    app_dvalid_mask <= '1';
                end if;
                -- all the active and appdend commands are completed
                if (app_dvalid_cnt=(cmd_total_p+cmd_appd_num-'1')) then
                    cmd_mask_done   <= '1';
                end if;
            end if;
        end if;
    end process;
    oCMD_MASK_DONE  <= cmd_mask_done;
    
    process(iAPP_CLK)
    begin
        if (iAPP_CLK'event and iAPP_CLK='1') then
            if (app_dvalid_mask='0') then
                oAPP_RD_DVALID  <= iAPP_RD_DVALID;
                oAPP_RD_DATA    <= iAPP_RD_DATA;
            else
                oAPP_RD_DVALID  <= '0';
            end if;
        end if;
    end process;
    
    -- debug: capture timeout of cmd_mask_done
    process(iCMD_START,iAPP_CLK)
    begin
        if (iCMD_START='1') then
            done_low_cnt    <= (others=>'0');
            cmd_mask_done_to<= '0';
        elsif (iAPP_CLK'event and iAPP_CLK='1') then
            if (cmd_mask_done='0') then
                done_low_cnt    <= done_low_cnt + '1';
            end if;
            if (done_low_cnt(done_low_cnt'high)='1') then
                cmd_mask_done_to<= '1';
            end if;
        end if;
    end process;
      
end RTL;
