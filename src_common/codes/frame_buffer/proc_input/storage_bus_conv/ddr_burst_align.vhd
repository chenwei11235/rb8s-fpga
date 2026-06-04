--*******************************************************************************************************************
-- Description:
-- 
--      Align the data to a DDR burst width for every video line
--
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/10/17  ZK          Initial version           
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity ddr_burst_align is
port (
    -- Clock
    iVID_CLK        : in    std_logic;
    -- Inputs
    iMAP64b_DVALID  : in    std_logic;
    iMAP64b_DATA    : in    std_logic_vector(63 downto 0);
    iMAP64b_FVH     : in    std_logic_vector(2 downto 0);
    -- Outputs
    oSTRG_DVALID    : out   std_logic;
    oSTRG_DATA      : out   std_logic_vector(511 downto 0);
    oSTRG_FVH       : out   std_logic_vector(2 downto 0)
);
end ddr_burst_align;

architecture rtl of ddr_burst_align is

    signal h_in_d1          : std_logic;
    signal h_in_up          : std_logic;
    signal h_in_dn          : std_logic;

    signal dvalid_mod8_cnt  : std_logic_vector(2 downto 0);
    signal dvalid_appd_en   : std_logic;

    signal data_sftin       : std_logic_vector(511 downto 0);
    type tFVH_DLY is array (7 downto 1) of std_logic_vector(2 downto 0);
    signal fvh_dly          : tFVH_DLY;
    
    signal strg_dvalid      : std_logic;
    signal strg_fvh         : std_logic_vector(2 downto 0);
    
    signal buf64b_num_cnt   : std_logic_vector(11 downto 0);
    signal burst_num_cnt    : std_logic_vector(7 downto 0);
    signal act_line_end_cnt : std_logic_vector(6 downto 0);
    signal act_line_end     : std_logic;
    
--    attribute mark_debug    : string;
--    attribute mark_debug of h_in_up         : signal is "true";
--    attribute mark_debug of h_in_dn         : signal is "true";
--    attribute mark_debug of dvalid_mod8_cnt : signal is "true";
--    attribute mark_debug of dvalid_appd_en  : signal is "true";
    
--    attribute mark_debug of buf64b_num_cnt  : signal is "true";
--    attribute mark_debug of burst_num_cnt   : signal is "true";
--    attribute mark_debug of act_line_end    : signal is "true";
    
begin
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            h_in_d1 <= iMAP64b_FVH(0);
        end if;
    end process;
    h_in_up <= iMAP64b_FVH(0) and (not h_in_d1);
    h_in_dn <= (not iMAP64b_FVH(0)) and h_in_d1;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (h_in_up='1') then     -- end of active video, this flag is definitely delayed to all the active iMAP64b_DVALID
                if (dvalid_mod8_cnt="000") then -- already burst aligned, no need to append
                    dvalid_appd_en  <= '0';
                else
                    dvalid_appd_en  <= '1';
                end if;
            elsif (dvalid_mod8_cnt="111") then
                dvalid_appd_en  <= '0';
            end if;
            
            if (h_in_dn='1') then     -- start of active video
                dvalid_mod8_cnt <= "00" & iMAP64b_DVALID;   -- reset dvalid_mod8_cnt to 0 or 1
            elsif (iMAP64b_DVALID='1' or dvalid_appd_en='1') then
                dvalid_mod8_cnt <= dvalid_mod8_cnt + '1';
            end if;
        end if;
    end process;

    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iMAP64b_DVALID='1' or dvalid_appd_en='1') then
                data_sftin  <= iMAP64b_DATA & data_sftin(511 downto 64);
                fvh_dly(1)  <= iMAP64b_FVH; 
                fvh_dly(7 downto 2) <= fvh_dly(6 downto 1);
            end if;
        end if;
    end process;
            
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (dvalid_mod8_cnt="000") then
                strg_fvh        <= iMAP64b_FVH; --fvh_dly(7);
            end if;
            if (dvalid_mod8_cnt="111" and (iMAP64b_DVALID='1' or dvalid_appd_en='1')) then
                strg_dvalid     <= '1';
                oSTRG_DATA      <= iMAP64b_DATA & data_sftin(511 downto 64);
            else
                strg_dvalid     <= '0';
            end if;
        end if;
    end process;
    oSTRG_DVALID    <= strg_dvalid;
    oSTRG_FVH       <= strg_fvh;
    
    ---------------------------------------------------------
    -- For debug
    ---------------------------------------------------------
    -- detect the burst number for each line
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (h_in_dn='1') then
                buf64b_num_cnt  <= "00000000000" & iMAP64b_DVALID;
            elsif (iMAP64b_DVALID='1') then
                buf64b_num_cnt  <= buf64b_num_cnt + '1';
            end if;
            
            if (h_in_dn='1') then
                burst_num_cnt   <= (others=>'0');
            elsif (strg_dvalid='1') then
                burst_num_cnt   <= burst_num_cnt + '1';
            end if;
        end if;
    end process;
    
    -- generate the pulse for active video line end, delay enough clocks
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (h_in_up='1' and strg_fvh(1)='0') then   -- use strg_fvh here
                act_line_end_cnt    <= (others=>'0');
            elsif (act_line_end='0') then
                act_line_end_cnt    <= act_line_end_cnt + '1';
            end if;
        end if;
    end process;
    act_line_end    <= act_line_end_cnt(act_line_end_cnt'high); -- rising edge to indicate the end
            
end rtl;
