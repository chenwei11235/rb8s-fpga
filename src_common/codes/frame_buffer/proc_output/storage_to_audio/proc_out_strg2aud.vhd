--*******************************************************************************************************************
-- Description:
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/02/27  ZK          Initial version
--  1.2     2018/03/21  ZK          Generate silence data when audio buffer is reset
--  1.3     2018/03/29  ZK          Re-map audio 32b data which benifits for CPU processing 
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity proc_out_strg2aud is
port (
    --- Reset
    iRESET          : in    std_logic;                          -- this reset is necessary every time the buffer state is changed
    -- Interface Between Read Engine
    oAUD_BUFF_READY : out   std_logic;
    iAUD_BUFF_RST   : in    std_logic;
    iAPP_CLK        : in    std_logic;
    iAPP_AUD_DVALID : in    std_logic;
    iAPP_AUD_DATA   : in    std_logic_vector(127 downto 0);
    iAPP_AUD_MCNT   : in    std_logic_vector(1 downto 0);
    -- Audio Clock & Data
    iAUD_CLK        : in    std_logic;                          -- should be 49.152MHz
    oAUD_VALID      : out   std_logic;
    oAUD_CHAN       : out   std_logic_vector(3 downto 0);
    oAUD_DATA       : out   std_logic_vector(23 downto 0);
    oAUD_CUVZ       : out   std_logic_vector(3 downto 0);
    -- Error Flags
    oERR_FLAGS      : out   std_logic_vector(15 downto 0)
);
end proc_out_strg2aud;

architecture rtl of proc_out_strg2aud is

    signal app_aud_dvalid       : std_logic;
    signal app_aud_data         : std_logic_vector(127 downto 0);
    signal app_chan_id_err      : std_logic_vector(3 downto 0);
    
    signal aud_buff_rst         : std_logic;
    signal aud_fifo_ren         : std_logic;  
    signal aud_fifo_dout        : std_logic_vector(127 downto 0);
    signal aud_fifo_full        : std_logic;
    signal aud_fifo_alfull      : std_logic;
    signal aud_fifo_empty       : std_logic;
    signal aud_fifo_alempty     : std_logic;
    signal aud_fifo_alfull_d    : std_logic;
    signal aud_fifo_alfull_rclk : std_logic;
    signal aud_buff_ready       : std_logic;
   
    signal aud_clk_cnt          : std_logic_vector(5 downto 0);
    signal aud_valid            : std_logic;    
    signal aud_buff_wait_cnt    : std_logic_vector(7 downto 0);
    signal aud_buff_rd_enable   : std_logic;
    signal aud_valid_cnt        : std_logic_vector(1 downto 0);
    signal aud_valid_d1         : std_logic;
    signal aud_valid_d2         : std_logic;
    signal aud_valid_d3         : std_logic;
    signal aud_valid_d4         : std_logic;
    signal aud_valid_out        : std_logic;
    signal aud_chan_out         : std_logic_vector(3 downto 0);
    signal aud_data_out         : std_logic_vector(23 downto 0);
    signal aud_cuvz_out         : std_logic_vector(3 downto 0);
    
    signal aud_fifo_empty_ttt   : std_logic;
    signal aud_fifo_alempty_ttt : std_logic;
    signal aud_out_smpl_cnt     : std_logic_vector(15 downto 0);
    
    signal aud_fifo_oflow_t     : std_logic;
    signal aud_fifo_oflow       : std_logic;
    signal aud_fifo_uflow       : std_logic;
    signal aud_chan_out_d1      : std_logic_vector(3 downto 0);
    signal chan_inc_err         : std_logic;
    signal aud_tst_cnt          : std_logic_vector(15 downto 0);
    signal aud_tst_cnt_d1       : std_logic_vector(15 downto 0);
    signal tst_cnt_err0         : std_logic;
    signal tst_cnt_err1         : std_logic;
    signal err_capt_en          : std_logic;
    signal err_capt_encnt       : std_logic_vector(2 downto 0);
    signal err_flag_in          : std_logic_vector(15 downto 0);
    signal err_flag_out         : std_logic_vector(15 downto 0);
    
--    attribute mark_debug        : string;
--    attribute mark_debug of aud_buff_rst        : signal is "true";
--    attribute mark_debug of aud_fifo_ren        : signal is "true";
--    attribute mark_debug of aud_fifo_empty      : signal is "true";
--    attribute mark_debug of aud_fifo_alempty    : signal is "true";
--    attribute mark_debug of aud_fifo_alfull_rclk: signal is "true";
--    attribute mark_debug of aud_buff_ready      : signal is "true";
    
--    attribute mark_debug of aud_buff_rd_enable  : signal is "true";
--    attribute mark_debug of aud_clk_cnt         : signal is "true";
--    attribute mark_debug of aud_valid           : signal is "true";
--    attribute mark_debug of aud_valid_cnt       : signal is "true";
--    attribute mark_debug of aud_valid_out       : signal is "true";
--    attribute mark_debug of aud_chan_out        : signal is "true";
--    attribute mark_debug of aud_data_out        : signal is "true";
--    attribute mark_debug of aud_cuvz_out        : signal is "true";
    
--    attribute mark_debug of aud_out_smpl_cnt    : signal is "true";
--    attribute mark_debug of aud_fifo_empty_ttt  : signal is "true";
--    attribute mark_debug of aud_fifo_alempty_ttt: signal is "true";
    
--    attribute mark_debug of err_capt_en         : signal is "true";
--    attribute mark_debug of aud_fifo_oflow      : signal is "true";
--    attribute mark_debug of aud_fifo_uflow      : signal is "true";
--    attribute mark_debug of chan_inc_err        : signal is "true";
--    attribute mark_debug of tst_cnt_err0        : signal is "true";
--    attribute mark_debug of tst_cnt_err1        : signal is "true";
                                               
begin
    
    ------------------------------------------------------------
    -- Insert channel info
    ------------------------------------------------------------
    process(iAPP_CLK)
    begin
        if (iAPP_CLK'event and iAPP_CLK='1') then
            if (iAPP_AUD_DVALID='1') then
                app_aud_dvalid  <= '1';
                app_aud_data    <= iAPP_AUD_DATA;
                -- re-generate channel info
                app_aud_data(3 downto 0)        <= iAPP_AUD_MCNT & "00";
                app_aud_data(3+32 downto 0+32)  <= iAPP_AUD_MCNT & "01";
                app_aud_data(3+64 downto 0+64)  <= iAPP_AUD_MCNT & "10";
                app_aud_data(3+96 downto 0+96)  <= iAPP_AUD_MCNT & "11";
                -- debug only
                if (iAPP_AUD_DATA(3 downto 0)/=(iAPP_AUD_MCNT & "00")) then
                    app_chan_id_err(0)  <= '1';
                else
                    app_chan_id_err(0)  <= '0';
                end if;
                if (iAPP_AUD_DATA(3+32 downto 0+32)/=(iAPP_AUD_MCNT & "01")) then
                    app_chan_id_err(1)  <= '1';
                else
                    app_chan_id_err(1)  <= '0';
                end if;
                if (iAPP_AUD_DATA(3+64 downto 0+64)/=(iAPP_AUD_MCNT & "10")) then
                    app_chan_id_err(2)  <= '1';
                else
                    app_chan_id_err(2)  <= '0';
                end if;
                if (iAPP_AUD_DATA(3+96 downto 0+96)/=(iAPP_AUD_MCNT & "11")) then
                    app_chan_id_err(3)  <= '1';
                else
                    app_chan_id_err(3)  <= '0';
                end if;
            else
                app_aud_dvalid  <= '0';
                app_chan_id_err <= (others=>'0');
            end if;
        end if;
    end process;
    
    ------------------------------------------------------------
    -- Audio Buffer
    ------------------------------------------------------------
    process(iAUD_CLK)
    begin
        if (iAUD_CLK'event and iAUD_CLK='1') then
            aud_buff_rst    <= iAUD_BUFF_RST or iRESET;
        end if;
    end process;
    
    bridger_app2aud: entity work.async_fifo_top
    generic map(
        USE_GB_TABLE            => FALSE,       -- use table for gray-bin conversion instead of formula, only support FIFO_DEPTH_LOG2 is 3
        RAM_TYPE                => "block",
        FIFO_DEPTH_LOG2         => 9,           -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH              => 128,      
        ALMOST_FULL_OFFSET      => (2**9-128),  -- offset to full status
        ALMOST_EMPTY_OFFSET     => 32           -- offset to empty status
    )
    port map(
        iRST            => aud_buff_rst,        -- reset, active high
        
        iWR_CLK         => iAPP_CLK,       
        iWR_EN          => app_aud_dvalid,
        iWR_DIN         => app_aud_data,
    
        iRD_CLK         => iAUD_CLK,   
        iRD_EN          => aud_fifo_ren,   
        oRD_DOUT        => aud_fifo_dout,
        
        oFULL           => aud_fifo_full,
        oALMOST_FULL    => aud_fifo_alfull,
        oEMPTY          => aud_fifo_empty,
        oALMOST_EMPTY   => aud_fifo_alempty,
        
        oOVERFLOW       => open
    );
    
    -- generate aud_buff_ready
    -- note: in proc_out_rd_engine, aud_buff_ready would be latched into iVID_CLK domain,
    --       therefore here we could use either iAPP_CLK or iAUD_CLK to generate the ready flag
    process(iAPP_CLK)
    begin
        if (iAPP_CLK'event and iAPP_CLK='1') then
            aud_fifo_alfull_d   <= aud_fifo_alfull;
        end if;
    end process;
    
    process(iAUD_CLK)
    begin
        if (iAUD_CLK'event and iAUD_CLK='1') then
            aud_fifo_alfull_rclk<= aud_fifo_alfull_d;
            aud_buff_ready      <= not aud_fifo_alfull_rclk;
        end if;
    end process;
    oAUD_BUFF_READY <= aud_buff_ready;
   
    -- generate aud_fifo_ren 
    -- aud_fifo_ren should be asserted every four aud_valid (aud_valid interval=49152/48/16=64)
    -- note: it should start to read until there is enough data in the fifo (refer to the description in rd_addr_ctrl_aud.vhd)
    process(iAUD_CLK)
    begin
        if (iAUD_CLK'event and iAUD_CLK='1') then
            aud_clk_cnt <= aud_clk_cnt + '1';
        end if;
    end process;
    
    process(iAUD_CLK)
    begin
        if (iAUD_CLK'event and iAUD_CLK='1') then
            if (aud_clk_cnt="111111") then
                aud_valid   <= '1';
            else
                aud_valid   <= '0';
            end if;
        end if;
    end process;
    
    -- generate aud_buff_rd_enable: wait several audio sample duration after there is enough data in the FIFO
    -- aud_buff_wait_cnt=16x8 means 8 audio samples, this will lead to extra 8 audio-sample delays to video
    process(iAUD_CLK)
    begin
        if (iAUD_CLK'event and iAUD_CLK='1') then
            if (aud_buff_rst='1') then
                aud_buff_wait_cnt   <= (others=>'0');
            elsif (aud_fifo_alempty='0' and aud_valid='1') then
                aud_buff_wait_cnt   <= aud_buff_wait_cnt + '1';
            end if;
            
            if (aud_buff_rst='1') then
                aud_buff_rd_enable   <= '0';
            elsif (aud_buff_wait_cnt(aud_buff_wait_cnt'high)='1') then
                aud_buff_rd_enable  <= '1';
            end if;
        end if;
    end process;
    
    process(iAUD_CLK)
    begin
        if (iAUD_CLK'event and iAUD_CLK='1') then
            aud_valid_d1    <= aud_valid;
            aud_valid_d2    <= aud_valid_d1;
            if (aud_buff_rst='1' or aud_buff_rd_enable='0') then
                aud_valid_cnt   <= (others=>'0');
                aud_fifo_ren    <= '0';
            elsif (aud_valid_d2='1') then
                aud_valid_cnt   <= aud_valid_cnt + '1';
                aud_fifo_ren    <= (not aud_valid_cnt(0)) and (not aud_valid_cnt(1));
            else
                aud_fifo_ren    <= '0';
            end if;
        end if;
    end process;

    -- data output
    process(iAUD_CLK)
    begin
        if (iAUD_CLK'event and iAUD_CLK='1') then
            aud_valid_d3    <= aud_valid_d2;    -- aligned to aud_fifo_ren
            aud_valid_d4    <= aud_valid_d3;    -- aligned to aud_fifo_dout
            if (aud_valid_d4='1') then
                aud_valid_out   <= '1';
                -- when buffer is reset, still generate output timing with 0 data, this is to clear downstream buffer like audio embedder
                if (aud_buff_rd_enable='0') then
                    aud_chan_out    <= aud_chan_out + '1';
                    aud_data_out    <= (others=>'0');
                    aud_cuvz_out    <= (others=>'0');
                elsif (aud_valid_cnt="01") then    -- first data
                    aud_chan_out    <= aud_fifo_dout(3 downto 0);
                    aud_data_out    <= aud_fifo_dout(31 downto 8);
                    aud_cuvz_out    <= aud_fifo_dout(7 downto 4);
                elsif (aud_valid_cnt="10") then
                    aud_chan_out    <= aud_fifo_dout(3+32 downto 0+32);
                    aud_data_out    <= aud_fifo_dout(31+32 downto 8+32);
                    aud_cuvz_out    <= aud_fifo_dout(7+32 downto 4+32);
                elsif (aud_valid_cnt="11") then
                    aud_chan_out    <= aud_fifo_dout(3+64 downto 0+64);
                    aud_data_out    <= aud_fifo_dout(31+64 downto 8+64);
                    aud_cuvz_out    <= aud_fifo_dout(7+64 downto 4+64);
                else
                    aud_chan_out    <= aud_fifo_dout(3+96 downto 0+96);
                    aud_data_out    <= aud_fifo_dout(31+96 downto 8+96);
                    aud_cuvz_out    <= aud_fifo_dout(7+96 downto 4+96);
                end if;
            else
                aud_valid_out   <= '0';
            end if;
        end if;
    end process;
    
    -- LR data re-order
    -- in FPGA logic, chan(3) is for L/R channel. While for storing, chan(0) is for L/R channel
    aud_chan_LR_inst: entity work.aud_chan_LR
    generic map(
        gMODE           => '1'
        )
    port map(
        -- Clock
        iAUD_CLK        => iAUD_CLK,
        -- Inputs
        iAUD_VALID      => aud_valid_out,
        iAUD_CHAN       => aud_chan_out,
        iAUD_DATA       => aud_data_out,
        iAUD_CUVZ       => aud_cuvz_out,
        -- Outputs
        oAUD_VALID      => oAUD_VALID,
        oAUD_CHAN       => oAUD_CHAN,
        oAUD_DATA       => oAUD_DATA,
        oAUD_CUVZ       => oAUD_CUVZ
    );
    
    -- debug (to capture in iVID_CLK domain)
    process(iAUD_CLK)
    begin
        if (iAUD_CLK'event and iAUD_CLK='1') then
            aud_fifo_empty_ttt  <= aud_fifo_empty;
            aud_fifo_alempty_ttt<= aud_fifo_alempty;
        end if;
    end process;
    
    process(iAUD_CLK)
    begin
        if (iAUD_CLK'event and iAUD_CLK='1') then
            if (aud_buff_rst='1') then
                aud_out_smpl_cnt    <= (others=>'0');
            elsif (aud_valid_out='1' and aud_chan_out="0000") then
                aud_out_smpl_cnt    <= aud_out_smpl_cnt + '1';
            end if;
        end if;
    end process;
    
    ------------------------------------------------------------
    -- Error Status
    ------------------------------------------------------------ 
    -- fifo overflow/underflow
    process(iAPP_CLK)
    begin
        if (iAPP_CLK'event and iAPP_CLK='1') then
            aud_fifo_oflow_t<= app_aud_dvalid and aud_fifo_full;
        end if;
    end process;
    
    process(aud_fifo_oflow_t,iAUD_CLK)
    begin
        if (aud_fifo_oflow_t='1') then
            aud_fifo_oflow  <= '1';
        elsif (iAUD_CLK'event and iAUD_CLK='1') then
            if (aud_fifo_oflow='1') then
                aud_fifo_oflow  <= '0';
            end if;
        end if;
    end process;
    
    process(iAUD_CLK)
    begin
        if (iAUD_CLK'event and iAUD_CLK='1') then
            aud_fifo_uflow  <= aud_fifo_ren and aud_fifo_empty;
        end if;
    end process;
    
    -- channel id validation
    process(iAUD_CLK)
    begin
        if (iAUD_CLK'event and iAUD_CLK='1') then
            if (aud_valid_out='1') then
                aud_chan_out_d1 <= aud_chan_out;
                if (aud_chan_out/=(aud_chan_out_d1+'1')) then
                    chan_inc_err    <= '1';
                else
                    chan_inc_err    <= '0';
                end if;
            else
                chan_inc_err    <= '0';
            end if;
        end if;
    end process;
    
    -- data check for test counter pattern
    process(iAUD_CLK)
    begin
        if (iAUD_CLK'event and iAUD_CLK='1') then
            if (aud_valid_out='1' and aud_chan_out="0000") then
                aud_tst_cnt     <= aud_data_out(23 downto 8);
                aud_tst_cnt_d1  <= aud_tst_cnt;
                if (aud_tst_cnt/=(aud_tst_cnt_d1+'1')) then
                    tst_cnt_err0<= '1';
                else
                    tst_cnt_err0<= '0';
                end if;
            else
                tst_cnt_err0    <= '0';
            end if;
                
            if (aud_valid_out='1' and aud_chan_out/="0000") then
                if (aud_data_out(23 downto 8)/=aud_tst_cnt) then
                    tst_cnt_err1<= '1';
                else
                    tst_cnt_err1<= '0';
                end if;
            else
                tst_cnt_err1    <= '0';
            end if;
        end if;
    end process;
    
    -- error flag latch
    err_flag_in(0)  <= aud_fifo_oflow;
    err_flag_in(1)  <= aud_fifo_uflow;
    err_flag_in(2)  <= chan_inc_err;
    err_flag_in(3)  <= tst_cnt_err0 or tst_cnt_err1;
    
    -- wait several samples to start capturing
    process(iAUD_CLK)
    begin
        if (iAUD_CLK'event and iAUD_CLK='1') then
            if (aud_buff_rst='1') then
                err_capt_encnt  <= (others=>'0');
            elsif (err_capt_en='0') then
                if (aud_valid_out='1' and aud_chan_out="0000") then
                    err_capt_encnt  <= err_capt_encnt + '1';
                end if;
            end if;
        end if;
    end process;
    err_capt_en <= err_capt_encnt(err_capt_encnt'high);
                
    err_flag_latch: for i in 0 to 15 generate
        process(iAUD_CLK)
        begin
            if (iAUD_CLK'event and iAUD_CLK='1') then
                if (err_capt_en='0') then
                    err_flag_out(i) <= '0';
                elsif (err_flag_in(i)='1') then
                    err_flag_out(i) <= '1';
                end if;
            end if;
        end process;
    end generate err_flag_latch;
    oERR_FLAGS  <= err_flag_out;
    
end rtl;
