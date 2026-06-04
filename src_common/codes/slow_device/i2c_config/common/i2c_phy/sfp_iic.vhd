-----------------------------------------------------------------------------------------
-- Description
--     sfp_iic
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  WYK     2017/12/08  Initial Draft
-----------------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity sfp_iic is
generic(
    gIIC_RATE   : integer:=1                            -- 1:100K; 0:400K
    );
port (
    -- I2C Port
    oSCL        : out   std_logic;
    ioSDA       : inout std_logic;
    -- Control
    iSYS_RST    : in    std_logic;
    iCLK50M     : in    std_logic;
    iCMD_TRG    : in    std_logic;                      -- low-to-high to trigger one command
    oBUSY       : out   std_logic;                      -- '1' to indicate bus is busy
    -- CPU Bus Interface
    iSLV_ADDR   : in    std_logic_vector(7 downto 0);   -- for SFP, it should be 0xA0/A2/B2
    iREG_ADDR   : in    std_logic_vector(7 downto 0);
    iW0R1       : in    std_logic;                      -- w/r control
    iWDATA      : in    std_logic_vector(7 downto 0);
    oRDATA      : out   std_logic_vector(7 downto 0)
);
end sfp_iic;


architecture RTL of sfp_iic is
    
    constant cCLK_TOP_VALUE : std_logic_vector(8 downto 0):=conv_std_logic_vector((gIIC_RATE*3+1)*125-1, 9);
    constant cSDA_OUT_DLY   : integer:=conv_integer(cCLK_TOP_VALUE(8 downto 3));    -- cCLK_TOP_VALUE/8
    
    -----------------------------------------------------------------
    --  SCL Clock
    -----------------------------------------------------------------
    signal clk_cnt      : std_logic_vector(8 downto 0);
    signal scl          : std_logic;
    signal scl_d        : std_logic;
    signal scl_up       : std_logic;
    signal scl_dn       : std_logic;
    signal clk_cnt_top  : std_logic;
    signal clk_cnt_mid  : std_logic;
    
    -----------------------------------------------------------------
    --  Command
    -----------------------------------------------------------------
    signal cmd_trg      : std_logic;
    signal cmd_trg_d    : std_logic;
    signal cmd_trg_up   : std_logic;
    
    signal scl_out      : std_logic;
    signal sda_out      : std_logic;
    signal sda_in       : std_logic;
    signal sda_dir      : std_logic;
    type tSTATE_CTRL is (IDLE,START,SLV_ADDR,REG_ADDR,WDATA,RDATA,ACK,STOP,START2,SLV_ADDR2);
    signal state_ctl    : tSTATE_CTRL;
    signal state_return : tSTATE_CTRL;
    signal sft_reg      : std_logic_vector(7 downto 0);
    signal ctrl_cnt     : std_logic_vector(3 downto 0);
    signal data_in      : std_logic_vector(7 downto 0);
    signal ack_in       : std_logic;
    signal sda_out_dly  : std_logic_vector(cSDA_OUT_DLY-1 downto 0);
    
    attribute keep  : string;
    attribute keep of scl_up    : signal is "true";
    attribute keep of scl_dn    : signal is "true";
    attribute keep of cmd_trg_up: signal is "true";
    attribute keep of scl_out   : signal is "true";
    attribute keep of sda_out   : signal is "true";
    attribute keep of sda_in    : signal is "true";
    attribute keep of sda_dir   : signal is "true";
    attribute keep of state_ctl : signal is "true";
    attribute keep of sft_reg   : signal is "true";
    attribute keep of ctrl_cnt  : signal is "true";
    attribute keep of data_in   : signal is "true";
    attribute keep of ack_in    : signal is "true";
    
begin
    
    -----------------------------------------------------------------
    --  SCL Clock
    -----------------------------------------------------------------
    process(iCLK50M)
    begin
        if (iCLK50M'event and iCLK50M='1') then
            if (clk_cnt_top='1') then
                clk_cnt <= (others=>'0');
            else
                clk_cnt <= clk_cnt + '1';
            end if;
            
            if (clk_cnt_mid='1') then
                scl <= '1';
            elsif (clk_cnt_top='1') then
                scl <= '0';
            end if;
            scl_d   <= scl;
            scl_up  <= scl and (not scl_d);
            scl_dn  <= (not scl) and scl_d;
        end if;
    end process;
    clk_cnt_top <= '1' when (clk_cnt=cCLK_TOP_VALUE) else '0';
    clk_cnt_mid <= '1' when (clk_cnt=('0' & cCLK_TOP_VALUE(8 downto 1))) else '0';
    
    -----------------------------------------------------------------
    --  Command
    -----------------------------------------------------------------
    process(iCLK50M)
    begin
        if (iCLK50M'event and iCLK50M='1') then
            cmd_trg     <= iCMD_TRG;
            cmd_trg_d   <= cmd_trg;
            cmd_trg_up  <= cmd_trg and (not cmd_trg_d);
        end if;
    end process;
    
    process(iCLK50M)
    begin
        if (iCLK50M'event and iCLK50M='1') then
            if (iSYS_RST='1') then
                scl_out     <= '1';
                sda_out     <= '1';
                sda_dir     <= '0';     -- input
                state_ctl   <= IDLE;
            elsif (cmd_trg_up='1') then
                state_ctl   <= START;
                sft_reg     <= iSLV_ADDR;
                ctrl_cnt    <= "0000";
            else
                case state_ctl is
                when IDLE   =>  scl_out     <= '1';
                                sda_out     <= '1'; 
                                sda_dir     <= '0';
                when START  =>  sda_dir     <= '1';
                                ctrl_cnt    <= "0000";
                                if (scl_up='1') then
                                    sda_out     <= '0';
                                end if;
                                if (scl_dn='1' and sda_out='0') then
                                    scl_out     <= '0';
                                    state_ctl   <= SLV_ADDR;
                                    sda_out     <= sft_reg(7);
                                    sft_reg     <= sft_reg(6 downto 0) & '0';
                                end if;
                when SLV_ADDR=> scl_out <= scl;
                                sda_dir <= '1';
                                if (scl_dn='1') then
                                    ctrl_cnt    <= ctrl_cnt + '1';
                                    if (ctrl_cnt="0111") then
                                        state_ctl   <= ACK;
                                        state_return<= REG_ADDR;
                                        sft_reg     <= iREG_ADDR;
                                    elsif (ctrl_cnt="0110") then    -- w/r
                                        sda_out <= '0';
                                    else
                                        sda_out <= sft_reg(7);
                                        sft_reg <= sft_reg(6 downto 0) & '0';
                                    end if;
                                end if;    
                when REG_ADDR=> scl_out <= scl;
                                sda_dir <= '1';
                                if (scl_dn='1') then
                                    ctrl_cnt<= ctrl_cnt + '1';
                                    sda_out <= sft_reg(7);
                                    if (ctrl_cnt="0111") then
                                        state_ctl   <= ACK;
                                        if (iW0R1='0') then
                                            state_return<= WDATA;
                                            sft_reg     <= iWDATA;
                                        else
                                            state_return<= START2;
                                            sft_reg     <= iSLV_ADDR;
                                        end if; 
                                    else
                                        sft_reg <= sft_reg(6 downto 0) & '0';
                                    end if;
                                end if;
                when WDATA  =>  scl_out <= scl;
                                sda_dir <= '1';
                                if (scl_dn='1') then
                                    ctrl_cnt<= ctrl_cnt + '1';
                                    sda_out <= sft_reg(7);
                                    if (ctrl_cnt="0111") then
                                        state_ctl   <= ACK;
                                        state_return<= STOP;
                                    else
                                        sft_reg <= sft_reg(6 downto 0) & '0';
                                    end if;
                                end if;
                when START2 =>  sda_dir <= '1';
                                if (scl_up='1') then
                                    scl_out <= '1';
                                elsif (scl_dn='1' and sda_out='0') then
                                    scl_out <= '0';
                                end if;
                                
                                if (scl_dn='1' and sda_out='0') then
                                    state_ctl   <= SLV_ADDR2;
                                    sda_out     <= sft_reg(7);
                                    sft_reg     <= sft_reg(6 downto 0) & '0';
                                elsif (scl_dn='1') then
                                    sda_out     <= '0';
                                end if;                    
                when SLV_ADDR2=>scl_out <= scl;
                                sda_dir <= '1';
                                if (scl_dn='1') then
                                    ctrl_cnt    <= ctrl_cnt + '1';
                                    if (ctrl_cnt="0111") then
                                        state_ctl   <= ACK;
                                        state_return<= RDATA;
                                    elsif (ctrl_cnt="0110") then
                                        sda_out <= '1';         -- w/r
                                    else
                                        sda_out <= sft_reg(7);
                                        sft_reg <= sft_reg(6 downto 0) & '0';
                                    end if;
                                end if;
                when RDATA  =>  scl_out <= scl;
                                sda_dir <= '0';
                                if (scl_up='1') then
                                    sft_reg <= sft_reg(6 downto 0) & sda_in;
                                end if;
                                if (scl_dn='1') then
                                    ctrl_cnt    <= ctrl_cnt + '1';
                                    if (ctrl_cnt="0111") then
                                        data_in     <= sft_reg;
                                        state_ctl   <= ACK;
                                        state_return<= STOP;
                                    end if;
                                end if;
                when ACK    =>  scl_out <= scl;
                                sda_dir <= '0';
                                ctrl_cnt<= "0000";
                                if (scl_up='1') then
                                    ack_in      <= sda_in;
                                end if;
                                
                                if (scl_dn='1') then
                                    state_ctl   <= state_return;
                                    if (state_return=STOP) then
                                        sda_out <= '0';
                                    elsif (state_return=START2) then
                                        sda_out <= '1';
                                    else
                                        sda_out <= sft_reg(7);
                                        sft_reg <= sft_reg(6 downto 0) & '0';
                                    end if;
                                end if;
                when STOP   =>  sda_dir <= '1';
                                if (scl_up='1') then
                                    scl_out <= '1';
                                end if;
                                
                                if (scl_dn='1') then
                                    sda_out     <= '1';
                                    state_ctl   <= IDLE;
                                end if;
                when others =>  state_ctl   <= IDLE;
                end case;
            end if;
        end if;
    end process;
    
    process(iCLK50M)
    begin
        if (iCLK50M'event and iCLK50M='1') then
            sda_out_dly <= sda_out_dly(sda_out_dly'high-1 downto 0) & sda_out;
        end if;
    end process;
    
    oSCL    <= scl_out;
    ioSDA   <= sda_out_dly(sda_out_dly'high) when (sda_dir='1') else 'Z';
    process(iCLK50M)
    begin
        if (iCLK50M'event and iCLK50M='1') then
            sda_in  <= ioSDA;
        end if;
    end process;
    
    oRDATA  <= data_in;
    
    -----------------------------------------------------------------
    --  Busy Flag
    -----------------------------------------------------------------
    process(iSYS_RST,iCLK50M)
    begin
        if (iSYS_RST='1') then
            oBUSY   <= '1';
        elsif (iCLK50M'event and iCLK50M='1') then
            if (cmd_trg_up='1') then
                oBUSY   <= '1'; 
            elsif (state_ctl=IDLE) then
                oBUSY   <= '0';
            end if;
        end if;
    end process;
    
end RTL;
