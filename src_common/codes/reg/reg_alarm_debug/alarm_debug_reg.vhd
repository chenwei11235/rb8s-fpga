-----------------------------------------------------------------------------------------
-- Description
--  
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  ZK      2017/08/22  Initial Draft
-- 1.2  ZK      2017/11/20  Use FIFO interface for the DMA debug
-- 1.3  ZK      2017/12/15  Add registers of alarm_alert
-- 1.4  ZK      2018/04/09  Change to active high for alerting instead of rising edge
-----------------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

library work;
use work.alarm_debug_cap_pkg.all;

entity alarm_debug_reg is
port (
    iSYS_RESET      : in    std_logic;                      -- active high
    iREG_CLK        : in    std_logic;
    iREG_WADDR      : in    std_logic_vector(11 downto 0);
    iREG_WEN        : in    std_logic;
    iREG_WEN_BE     : in    std_logic_vector(3 downto 0);
    iREG_WDATA      : in    std_logic_vector(31 downto 0);
    iREG_RADDR      : in    std_logic_vector(11 downto 0);
    iREG_REN        : in    std_logic;   
    oREG_RDATA      : out   std_logic_vector(31 downto 0);
        
    -- register in/out
    oREG_CTRL       : out   tALARM_DEBUG_CTRL;
    iREG_STATUS     : in    tALARM_DEBUG_STATUS
);
end alarm_debug_reg;

architecture RTL of alarm_debug_reg is
    
    signal reg_ctrl     : tALARM_DEBUG_CTRL;
    signal reg_rdata    : std_logic_vector(31 downto 0);
    
    signal alarm_clear  : std_logic;
    signal alarm_d1     : std_logic_vector(gALARM_NUM-1 downto 0);
    signal alarm_alert  : std_logic_vector(gALARM_NUM-1 downto 0);
                        
begin

    -------------------------------------------------
    -- alarms latch
    -------------------------------------------------
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            alarm_latch_group: for i in 0 to (gALARM_NUM-1) loop
                alarm_d1(i) <= iREG_STATUS.alarm(i);
                if (alarm_clear='1') then
                    alarm_alert(i)  <= '0';
                elsif (alarm_d1(i)='1') then
                    alarm_alert(i)  <= '1';
                end if;
            end loop;
        end if;
    end process;
        
    -- !!!! the register space starts from 0x10 because the 0x00~0x0F is occupied by the capability header

    -------------------------------------------------
    -- write access (Parallel, 32 bits)
    -------------------------------------------------
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            alarm_clear     <= '0';
            if (iREG_WEN='1') then
                case iREG_WADDR is
                
                -- Alarms
                when x"010" => if (iREG_WEN_BE(0)='1') then
                                    alarm_clear <= iREG_WDATA(0);
                                end if;
                
                -- Debug Registers
                when x"100" => if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.debug_dma.h2c_fifo_rst         <= iREG_WDATA(0);
                                end if;
                when x"200" => if (iREG_WEN_BE(0)='1') then
                                    reg_ctrl.debug_dma.c2h_fifo_rst         <= iREG_WDATA(0);
                                end if;
                -- Undefined
                when others => null;
                end case;
            end if;
        end if;
    end process;
    oREG_CTRL   <= reg_ctrl;
               
    ------------------------------------------------
    -- read access (Parallel, 32 bits)
    ------------------------------------------------
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            case iREG_RADDR is
            
            -- Alarms
            when x"020" =>  reg_rdata               <= alarm_alert(31 downto 0);
            when x"024" =>  reg_rdata               <= alarm_alert(63 downto 32);
            when x"028" =>  reg_rdata               <= alarm_alert(95 downto 64);
            when x"02C" =>  reg_rdata               <= alarm_alert(127 downto 96);
            when x"030" =>  reg_rdata               <= alarm_alert(159 downto 128);
            when x"034" =>  reg_rdata               <= alarm_alert(191 downto 160);
            when x"038" =>  reg_rdata               <= alarm_alert(223 downto 192);
            when x"03C" =>  reg_rdata               <= alarm_alert(255 downto 224);
            when x"040" =>  reg_rdata               <= alarm_alert(287 downto 256);
            when x"044" =>  reg_rdata               <= alarm_alert(319 downto 288);
            when x"048" =>  reg_rdata               <= alarm_alert(351 downto 320);
            when x"04C" =>  reg_rdata               <= alarm_alert(383 downto 352);
            when x"050" =>  reg_rdata               <= alarm_alert(415 downto 384);
            when x"054" =>  reg_rdata               <= alarm_alert(447 downto 416);
            when x"058" =>  reg_rdata               <= alarm_alert(479 downto 448);
            when x"05C" =>  reg_rdata               <= alarm_alert(511 downto 480);
            when x"060" =>  reg_rdata               <= alarm_alert(543 downto 512);
            when x"064" =>  reg_rdata               <= alarm_alert(575 downto 544);
            when x"068" =>  reg_rdata               <= alarm_alert(607 downto 576);
            when x"06C" =>  reg_rdata               <= alarm_alert(639 downto 608);
            when x"070" =>  reg_rdata               <= alarm_alert(671 downto 640);
            when x"074" =>  reg_rdata               <= alarm_alert(703 downto 672);
            when x"078" =>  reg_rdata               <= alarm_alert(735 downto 704);
            when x"07C" =>  reg_rdata               <= alarm_alert(767 downto 736);
            when x"080" =>  reg_rdata               <= alarm_alert(799 downto 768);
            when x"084" =>  reg_rdata               <= alarm_alert(831 downto 800);
            when x"088" =>  reg_rdata               <= alarm_alert(863 downto 832);
            when x"08C" =>  reg_rdata               <= alarm_alert(895 downto 864);
            when x"090" =>  reg_rdata               <= alarm_alert(927 downto 896);
            when x"094" =>  reg_rdata               <= alarm_alert(959 downto 928);
            when x"098" =>  reg_rdata               <= alarm_alert(991 downto 960);
            when x"09C" =>  reg_rdata               <= alarm_alert(1023 downto 992);
                                                                                                                            
            -- DMA debug
            when x"100" =>  reg_rdata               <= (others=>'0');
                            reg_rdata(0)            <= reg_ctrl.debug_dma.h2c_fifo_rst;
                            reg_rdata(5 downto 4)   <= iREG_STATUS.debug_dma.h2c_fifo_status;
                            reg_rdata(31 downto 16) <= iREG_STATUS.debug_dma.h2c_fifo_dcnt;                  
            when x"104" =>  reg_rdata               <= iREG_STATUS.debug_dma.h2c_fifo_rdata;
            when x"10C" =>  reg_rdata               <= iREG_STATUS.debug_dma.h2c_debug_out;
            
            when x"200" =>  reg_rdata               <= (others=>'0');
                            reg_rdata(0)            <= reg_ctrl.debug_dma.c2h_fifo_rst;
                            reg_rdata(5 downto 4)   <= iREG_STATUS.debug_dma.c2h_fifo_status;
                            reg_rdata(31 downto 16) <= iREG_STATUS.debug_dma.c2h_fifo_dcnt;                  
            when x"204" =>  reg_rdata               <= iREG_STATUS.debug_dma.c2h_fifo_rdata;
            when x"20C" =>  reg_rdata               <= iREG_STATUS.debug_dma.c2h_debug_out; 
            -- Undefined
            when others =>  reg_rdata               <= (others=>'0');   
            end case;
        end if;
    end process;
    oREG_RDATA  <= reg_rdata;

    ------------------------------------------------
    -- pcie debug fifo read enable
    ------------------------------------------------
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            if (iREG_REN='1' and iREG_RADDR=x"104") then
                reg_ctrl.debug_dma.h2c_fifo_ren <= '1';
            else
                reg_ctrl.debug_dma.h2c_fifo_ren <= '0';
            end if;
            
            if (iREG_REN='1' and iREG_RADDR=x"204") then
                reg_ctrl.debug_dma.c2h_fifo_ren <= '1';
            else
                reg_ctrl.debug_dma.c2h_fifo_ren <= '0';
            end if;
        end if;
    end process;
    
end RTL;