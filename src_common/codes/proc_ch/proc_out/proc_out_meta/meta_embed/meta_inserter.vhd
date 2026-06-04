--*******************************************************************************************************************
-- Description:
--      该模块用于产生插入辅助数据并计算checksum值
--      
--      在SMPTE 291M标准中，其要求UDW中的bit b9 (MSB) through b2 (LSB) 为有效数据，以兼容8 bit系统。
--      但实际上，常见的辅助数据如AFD (ST2016-3)、ATC（ST12-2）等均是使用b7:b0，b8/b9作为极性校验位。因此，该模块采用
--          此种形式携带辅助数据。
--
--      处理延时： 4 clocks （with iVID_CE）
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2019/XX/XX  XX          Initial version        
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.smpte_4k_pkg.all;

entity meta_inserter is
port (
    -- video timing
    iVID_CLK    : in    std_logic;                      -- video clock
    iVID_CE     : in    std_logic;                      -- 27M/74M/148M
    iVID_FVH    : in    std_logic_vector(2 downto 0);   -- video FHV signal, Falling of H should be aligned to the first active video pixel
    iVID_DATA   : in    std_logic_vector(19 downto 0);  -- 10b for SD; 20b for HD/3G;
    iVID_STD    : in    std_logic_vector(8 downto 0);   -- video standard
    iSPACE_START: in    std_logic;      -- one clock high to indicate where the first data of ANC packet (TRS 0x000) should be located
    -- controls
    iEMB_DID    : in    std_logic_vector(7 downto 0);   -- DID value for the metadata
    iEMB_SDID   : in    std_logic_vector(7 downto 0);   -- SDID value for the metadata
    iEMB_DC     : in    std_logic_vector(7 downto 0);   -- DC (ata count), number of UDW
    -- metadata buffer interface
    oFIFO_REN   : out   std_logic;                      -- fifo read enable
    iFIFO_DATA  : in    std_logic_vector(7 downto 0);   -- fifo read data
    -- embedded output
    oVID_FVH    : out   std_logic_vector(2 downto 0);   -- delayed FVH output
    oVID_DATA   : out   std_logic_vector(19 downto 0)   -- output data with embedded metadata
);
end meta_inserter;

architecture rtl of meta_inserter is
    
    type tMETA_INS_STATE is (INS_FFF_1,INS_FFF_2,INS_DID,INS_SDID,INS_DC,INS_UDW,INS_CS,INS_DONE);
    signal meta_ins_state   : tMETA_INS_STATE;
    signal meta_flag_s1     : std_logic;
    signal meta_data_s1     : std_logic_vector(9 downto 0);
    signal meta_data_s1_b8  : std_logic;
    signal meta_data_s1_b9  : std_logic;
    signal data_cnt         : std_logic_vector(7 downto 0);
    signal fifo_ren         : std_logic;
    
    signal meta_ins_state_d1: tMETA_INS_STATE;
    signal meta_flag_s2     : std_logic;
    signal meta_data_s2     : std_logic_vector(9 downto 0);
    signal meta_data_s1_cs  : std_logic_vector(8 downto 0);
    
    signal vid_std_sd       : std_logic;
    signal vid_fvh_d1       : std_logic_vector(2 downto 0);
    signal vid_fvh_d2       : std_logic_vector(2 downto 0);
    signal vid_fvh_d3       : std_logic_vector(2 downto 0);
    signal vid_data_d1      : std_logic_vector(19 downto 0);
    signal vid_data_d2      : std_logic_vector(19 downto 0);
    signal vid_data_out     : std_logic_vector(19 downto 0);
    
--    attribute mark_debug    : string;
--    attribute mark_debug of meta_ins_state      : signal is "true";
--    attribute mark_debug of meta_flag_s1        : signal is "true";
--    attribute mark_debug of meta_data_s1        : signal is "true";
--    attribute mark_debug of data_cnt            : signal is "true";
--    attribute mark_debug of fifo_ren            : signal is "true";
--    attribute mark_debug of oFIFO_REN           : signal is "true";
--    attribute mark_debug of iFIFO_DATA          : signal is "true";
    
--    attribute mark_debug of meta_ins_state_d1   : signal is "true";
--    attribute mark_debug of meta_flag_s2        : signal is "true";
--    attribute mark_debug of meta_data_s2        : signal is "true";
--    attribute mark_debug of meta_data_s1_cs     : signal is "true";
    
--    attribute mark_debug of vid_fvh_d3          : signal is "true";
--    attribute mark_debug of vid_data_out        : signal is "true";
    
begin
    
    -- insertion state & fifo read control
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                if (iSPACE_START='1') then
                    meta_flag_s1    <= '1';
                    meta_data_s1    <= "0000000000";
                    meta_ins_state  <= INS_FFF_1;
                else
                    case meta_ins_state is
                    when INS_FFF_1      =>  meta_data_s1    <= "1111111111";
                                            meta_ins_state  <= INS_FFF_2;
                    when INS_FFF_2      =>  meta_data_s1    <= "1111111111";
                                            meta_ins_state  <= INS_DID;
                    when INS_DID        =>  meta_data_s1    <= "00" & iEMB_DID;
                                            meta_ins_state  <= INS_SDID;
                    when INS_SDID       =>  meta_data_s1    <= "00" & iEMB_SDID;
                                            meta_ins_state  <= INS_DC;
                                            fifo_ren        <= '1';
                    when INS_DC         =>  meta_data_s1    <= "00" & iEMB_DC;
                                            meta_ins_state  <= INS_UDW;
                                            data_cnt        <= iEMB_DC;
                    when INS_UDW        =>  meta_data_s1    <= "00" & iFIFO_DATA;
                                            data_cnt        <= data_cnt - '1';
                                            if (data_cnt=x"01") then
                                                meta_ins_state  <= INS_CS;
                                                fifo_ren        <= '0'; -- the ren is cleared late as expected and the fifo will read empty, but we dont need to care about it
                                            end if;
                    when INS_CS         =>  meta_data_s1    <= (others=>'0');   -- checksum will insert in s2
                                            meta_ins_state  <= INS_DONE;
                    when INS_DONE       =>  meta_flag_s1    <= '0';
                    when others         => 
                    end case;
                end if;      
            end if;
        end if;
    end process;
    oFIFO_REN   <= fifo_ren and iVID_CE;
    meta_data_s1_b8 <= meta_data_s1(0) xor meta_data_s1(1) xor meta_data_s1(2) xor meta_data_s1(3) xor
                       meta_data_s1(4) xor meta_data_s1(5) xor meta_data_s1(6) xor meta_data_s1(7);
    meta_data_s1_b9 <= not meta_data_s1_b8;
    
    -- second step, calcuate CS (checksum)
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                meta_ins_state_d1   <= meta_ins_state;
                meta_flag_s2        <= meta_flag_s1;
                if (meta_ins_state_d1=INS_DID or meta_ins_state_d1=INS_SDID or meta_ins_state_d1=INS_DC or meta_ins_state_d1=INS_UDW) then
                    meta_data_s2    <= meta_data_s1_b9 & meta_data_s1_b8 & meta_data_s1(7 downto 0);
                    meta_data_s1_cs <= meta_data_s1_cs + (meta_data_s1_b8 & meta_data_s1(7 downto 0));
                elsif (meta_ins_state_d1=INS_CS) then
                    meta_data_s2    <= not meta_data_s1_cs(8) & meta_data_s1_cs;
                    meta_data_s1_cs <= meta_data_s1_cs;
                else
                    meta_data_s2    <= meta_data_s1;
                    meta_data_s1_cs <= (others=>'0');
                end if;
            end if;
        end if;
    end process;
    
    -- selection between metadata or normal video data
    vid_std_sd  <= vidStd_is_rate_SD(iVID_STD);
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                vid_fvh_d1  <= iVID_FVH;
                vid_fvh_d2  <= vid_fvh_d1;
                vid_fvh_d3  <= vid_fvh_d2;
                
                vid_data_d1 <= iVID_DATA;
                vid_data_d2 <= vid_data_d1;
                if (meta_flag_s2='1')then
                    if (vid_std_sd='1') then
                        vid_data_out    <= meta_data_s2 & meta_data_s2;
                    else
                        vid_data_out    <= meta_data_s2 & vid_data_d2(9 downto 0);  -- insert on Y channel only
                    end if;
                else
                    vid_data_out    <= vid_data_d2;
                end if;
            end if;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                oVID_FVH    <= vid_fvh_d3;
                oVID_DATA   <= vid_data_out;
            end if;
        end if;
    end process;
            
end rtl;
