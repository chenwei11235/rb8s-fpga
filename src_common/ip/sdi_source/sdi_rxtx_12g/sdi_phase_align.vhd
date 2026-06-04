
--*******************************************************************************************************************
--  Description:
--      auto phase alignment for SDI links  (only working when video foramt is UHD)
--      the SDI link 2-4 should be within +/-4 clocks to link 1
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/09/18  ZK          First draft
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.array_data_pkg.all;
use work.smpte_4k_pkg.all;

entity sdi_phase_align is
port (
    iVID_STD    : in    std_logic_vector(8 downto 0);
    iVID_CLK    : in    std_logic;                           -- 297M@12G; 148M@SD/3G/6G; 74M@HD
    iVID_CLK_EN : in    std_logic;                           -- 148M@12G; 74M@6G; 27M@SD; '1'@HD/3G;              
    iVID_DATA   : in    std_logic_vector(79 downto 0);      -- b[9:0] for SD; b[19:0] for HD/3G; b[79:0] for 6G/12G; Y on higher 10b
    oVID_DATA   : out   std_logic_vector(79 downto 0)
);
end sdi_phase_align;

architecture RTL of sdi_phase_align is

    signal std_uhd          : std_logic;
 
    signal link_data_in     : tD20_x4;
    signal link_trs_h       : tD1_x4;
    signal link_trs_h_d1    : tD1_x4;
    signal link_trs_h_up    : tD1_x4;
    
    type tBUFF_DATA_LINK is array (0 to 9) of std_logic_vector(19 downto 0);
    type tBUFF_DATA_GROUP is array (0 to 3) of tBUFF_DATA_LINK;
    signal buffer_data      : tBUFF_DATA_GROUP;
    signal buffer_waddr     : tD4_x4;
    signal buffer_rdata     : tD20_x4;
    signal buffer_raddr     : std_logic_vector(3 downto 0);
    
--    attribute mark_debug    : string;
--    attribute mark_debug of iVID_CLK_EN     : signal is "true";
--    attribute mark_debug of iVID_DATA       : signal is "true";
--    attribute mark_debug of oVID_DATA       : signal is "true";
--    attribute mark_debug of std_uhd         : signal is "true";
--    attribute mark_debug of link_trs_h_up   : signal is "true";
            
begin
    
    std_uhd         <= vidStd_is_rate_6Gb(iVID_STD) or vidStd_is_rate_12Gb(iVID_STD);
    
    link_data_in(0) <= iVID_DATA(19 downto 0);
    link_data_in(1) <= iVID_DATA(39 downto 20);
    link_data_in(2) <= iVID_DATA(59 downto 40);
    link_data_in(3) <= iVID_DATA(79 downto 60);
    
    -- since the alignment is only working for UHD format, and the pixel number of each link in all 1080p formats is an integer of 10,
    -- therefore it adopts 10 as a cycle
    align_groups: for i in 0 to 3 generate
        timing_slicer_inst: entity work.timing_slicer
        port map(
            iVid_Clk    => iVID_CLK,
            iVid_din_en => iVID_CLK_EN,                 -- 27M/74M/148M
            iVid_din    => link_data_in(i)(9 downto 0), -- Y/C for HD
            oY1C0       => open,
            oCb0Cr1     => open,
            oTRS_F      => open,
            oTRS_V      => open,
            oTRS_H      => link_trs_h(i),
            oDL_Ch      => open
        );
        
        process(iVID_CLK)
        begin
            if (iVID_CLK'event and iVID_CLK='1') then
                if (iVID_CLK_EN='1') then
                    link_trs_h_d1(i)    <= link_trs_h(i);
                end if;
            end if;
        end process;
        link_trs_h_up(i)    <= link_trs_h(i) and (not link_trs_h_d1(i));
        
        -- input side
        process(iVID_CLK)
        begin
            if (iVID_CLK'event and iVID_CLK='1') then
                if (iVID_CLK_EN='1') then
                    if (link_trs_h_up(i)='1') then
                        buffer_waddr(i) <= "0100";
                    elsif (buffer_waddr(i)="1001") then
                        buffer_waddr(i) <= "0000";
                    else
                        buffer_waddr(i) <= buffer_waddr(i) + '1';
                    end if;
                end if;
            end if;
        end process;
    
        -- buffer  
        process(iVID_CLK)
        begin
            if (iVID_CLK'event and iVID_CLK='1') then
                if (iVID_CLK_EN='1') then
                    buffer_data(i)(conv_integer(buffer_waddr(i)))   <= link_data_in(i);
                end if;
            end if;
        end process;
        
        process(iVID_CLK)
        begin
            if (iVID_CLK'event and iVID_CLK='1') then
                if (iVID_CLK_EN='1') then
                    buffer_rdata(i) <= buffer_data(i)(conv_integer(buffer_raddr));
                end if;
            end if;
        end process;
    end generate align_groups;
    
    -- output side
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                if (link_trs_h_up(0)='1') then
                    buffer_raddr    <= "0000";
                elsif (buffer_raddr="1001") then
                    buffer_raddr    <= "0000";
                else
                    buffer_raddr    <= buffer_raddr + '1';
                end if;
            end if;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                if (std_uhd='1') then
                    oVID_DATA   <= buffer_rdata(3) & buffer_rdata(2) & buffer_rdata(1) & buffer_rdata(0);
                else
                    oVID_DATA   <= iVID_DATA;
                end if;
            end if;
        end if;
    end process;
            
end RTL;




