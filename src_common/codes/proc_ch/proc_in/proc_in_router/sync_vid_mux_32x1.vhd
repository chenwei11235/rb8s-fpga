-----------------------------------------------------------------------------------------
-- Description
--  
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  ZK      2017/10/13  Initial Draft
-- 1.2  ZK      2017/12/13  Comment the modes "mux_8x1" and "mux_2x1"
-----------------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.array_data_pkg.all;

entity sync_vid_mux_32x1 is
generic(
    gRX_CH_EN   : std_logic_vector(31 downto 0):=x"FFFFFFFF"
);
port (
    iSRC_SEL    : in    std_logic_vector(4 downto 0);
    iVID_CLK    : in    std_logic;
    iRX_DATA    : in    tD128_x32;
    oTX_DATA    : out   std_logic_vector(127 downto 0)
);
end sync_vid_mux_32x1;

-------------------------------------------------------------
-- Method 1: Single 32x1
-------------------------------------------------------------
architecture mux_32x1 of sync_vid_mux_32x1 is

    signal src_sel          : std_logic_vector(4 downto 0);
    
    signal rx_data          : tD128_x32;
    signal tx_data          : std_logic_vector(127 downto 0);
    
begin

    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            src_sel <= iSRC_SEL;
        end if;
    end process;
    
    -----------------------------------------------------
    -- Input Latch
    -----------------------------------------------------
    input_latch_grp: for i in 0 to 31 generate
    input_latch_set: if gRX_CH_EN(i)='1' generate
    
        rx_data(i)  <= iRX_DATA(i);
        
    end generate input_latch_set;
    end generate input_latch_grp;
    
    -----------------------------------------------------
    -- Output Selection
    -----------------------------------------------------
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            tx_data     <= rx_data(conv_integer(src_sel));
            oTX_DATA    <= tx_data;
        end if;
    end process;
    
end mux_32x1;

---------------------------------------------------------------
---- Method 2: Two Stages, four 8x1 and one 4x1 
---------------------------------------------------------------
--architecture mux_8x1 of sync_vid_mux_32x1 is

--    signal src_sel          : std_logic_vector(4 downto 0);
    
--    signal rx_data          : tD128_x32;
--    signal tx_data_i        : tD128_x4;
--    signal tx_data          : std_logic_vector(127 downto 0);
    
--begin

--    process(iVID_CLK)
--    begin
--        if (iVID_CLK'event and iVID_CLK='1') then
--            src_sel <= iSRC_SEL;
--        end if;
--    end process;
    
--    -----------------------------------------------------
--    -- Input Latch
--    -----------------------------------------------------
--    input_latch_grp: for i in 0 to 31 generate
--    input_latch_set: if gRX_CH_EN(i)='1' generate
    
--        rx_data(i)  <= iRX_DATA(i);
        
--    end generate input_latch_set;
--    end generate input_latch_grp;
    
--    -----------------------------------------------------
--    -- Output Selection
--    -----------------------------------------------------
--    process(iVID_CLK)
--    begin
--        if (iVID_CLK'event and iVID_CLK='1') then
--            st0_sel: for i in 0 to 3 loop
--                tx_data_i(i)    <= rx_data(8*i+conv_integer(src_sel(2 downto 0)));
--            end loop;
        
--            tx_data     <= tx_data_i(conv_integer(src_sel(4 downto 3)));
--            oTX_DATA    <= tx_data;
--        end if;
--    end process;
    
--end mux_8x1;

---------------------------------------------------------------
---- Method 3: Fix Stages, 2x1 for each stage 
---------------------------------------------------------------
--architecture mux_2x1 of sync_vid_mux_32x1 is

--    signal src_sel          : std_logic_vector(4 downto 0);
    
--    signal rx_data          : tD128_x32;
--    signal tx_data_st0      : tD128_x16;
--    signal tx_data_st1      : tD128_x8;
--    signal tx_data_st2      : tD128_x4;
--    signal tx_data_st3      : tD128_x2;
--    signal tx_data          : std_logic_vector(127 downto 0);
    
--begin

--    process(iVID_CLK)
--    begin
--        if (iVID_CLK'event and iVID_CLK='1') then
--            src_sel <= iSRC_SEL;
--        end if;
--    end process;
    
--    -----------------------------------------------------
--    -- Input Latch
--    -----------------------------------------------------
--    input_latch_grp: for i in 0 to 31 generate
--    input_latch_set: if gRX_CH_EN(i)='1' generate
    
--        rx_data(i)  <= iRX_DATA(i);
        
--    end generate input_latch_set;
--    end generate input_latch_grp;
    
--    -----------------------------------------------------
--    -- Output Selection
--    -----------------------------------------------------
--    -- five stages to select output, and one stage for latching
--    -- totally six clocks delay
--    process(iVID_CLK)
--    begin
--        if (iVID_CLK'event and iVID_CLK='1') then
--            -- 16 2mux1
--            st0_sel: for i in 0 to 15 loop
--                if (src_sel(4)='0') then
--                    tx_data_st0(i)      <= rx_data(i);
--                else
--                    tx_data_st0(i)      <= rx_data(i+16);
--                end if;
--            end loop;
            
--            -- 8 2mux1
--            st1_sel: for i in 0 to 7 loop
--                if (src_sel(3)='0') then
--                    tx_data_st1(i)      <= tx_data_st0(i);
--                else
--                    tx_data_st1(i)      <= tx_data_st0(i+8);
--                end if;
--            end loop;
            
--            -- 4 2mux1
--            st2_sel: for i in 0 to 3 loop
--                if (src_sel(2)='0') then
--                    tx_data_st2(i)      <= tx_data_st1(i);
--                else
--                    tx_data_st2(i)      <= tx_data_st1(i+4);
--                end if;
--            end loop;
            
--            -- 2 2mux1
--            st3_sel: for i in 0 to 1 loop
--                if (src_sel(1)='0') then
--                    tx_data_st3(i)      <= tx_data_st2(i);
--                else
--                    tx_data_st3(i)      <= tx_data_st2(i+2);
--                end if;
--            end loop;
            
--            -- 1 2mux1
--            if (src_sel(0)='0') then
--                tx_data     <= tx_data_st3(0);
--            else    
--                tx_data     <= tx_data_st3(1);
--            end if;
            
--            oTX_DATA    <= tx_data;
--        end if;
--    end process;
    
--end mux_2x1;




