-----------------------------------------------------------------------------------------
-- Description
--  
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  ZK      2017/12/24  Initial Draft
-- 1.2  ZK      2018/01/10  Correct the address msb
-- 1.3  ZK      2018/06/27  Add generic parameter gPROC_CH_EN
-----------------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

library work;
use work.vam_proc_pkg.all;

entity vam_proc_capability is
generic(
    -- proc channel enable
    gPROC_CH_EN         : std_logic:='1';
    -- info in the capability header
    gCAP_ADDR           : std_logic_vector(15 downto 0):=x"0000";   -- start address for capability header
    gCAP_ID             : std_logic_vector(7 downto 0) :=x"01";     -- the capability ID
    gCAP_VERSION        : std_logic_vector(7 downto 0) :=x"01";     -- the capability version
    gCAP_SIZE           : std_logic_vector(15 downto 0):=x"0400";   -- the size of the capability, counted in 32b (4 bytes)
    gNEXT_CAP_ADDR      : std_logic_vector(15 downto 0):=x"0000"    -- start address for the next capability header 
);
port (
    iREG_CLK            : in    std_logic;
    iREG_WADDR          : in    std_logic_vector(15 downto 0);
    iREG_WEN            : in    std_logic;                           -- one reg clock pulse
    iREG_WEN_BE         : in    std_logic_vector(3 downto 0);       -- byte enable
    iREG_WDATA          : in    std_logic_vector(31 downto 0);
    iREG_RADDR          : in    std_logic_vector(15 downto 0);
    iREG_REN            : in    std_logic;                           -- one reg clock pulse
    oREG_RDATA          : out   std_logic_vector(31 downto 0);
    
    oPROC_IN_CTRL       : out   tPROC_IN_CTRL;
    iPROC_IN_STATUS     : in    tPROC_IN_STATUS;
    oPROC_OUT_CTRL      : out   tPROC_OUT_CTRL;
    iPROC_OUT_STATUS    : in    tPROC_OUT_STATUS;
    oPROC_BUFF_CTRL     : out   tPROC_BUFF_CTRL;
    iPROC_BUFF_STATUS   : in    tPROC_BUFF_STATUS
);
end vam_proc_capability;

architecture RTL of vam_proc_capability is
    
    component vam_proc_reg
    port (
        iSYS_RESET          : in    std_logic;                      -- active high
        iREG_CLK            : in    std_logic;
        iREG_WADDR          : in    std_logic_vector(11 downto 0);
        iREG_WEN            : in    std_logic;
        iREG_WEN_BE         : in    std_logic_vector(3 downto 0);
        iREG_WDATA          : in    std_logic_vector(31 downto 0);
        iREG_RADDR          : in    std_logic_vector(11 downto 0);
        iREG_REN            : in    std_logic;   
        oREG_RDATA          : out   std_logic_vector(31 downto 0);
                
        -- register in/out
        oPROC_IN_CTRL       : out   tPROC_IN_CTRL;
        iPROC_IN_STATUS     : in    tPROC_IN_STATUS;
        oPROC_OUT_CTRL      : out   tPROC_OUT_CTRL;
        iPROC_OUT_STATUS    : in    tPROC_OUT_STATUS;
        oPROC_BUFF_CTRL     : out   tPROC_BUFF_CTRL;
        iPROC_BUFF_STATUS   : in    tPROC_BUFF_STATUS
    );
    end component;
    
    signal cap_header_sel       : std_logic;
    signal reg_rd_sel           : std_logic;
    signal reg_rd_en            : std_logic;
    signal rdata_cap_header     : std_logic_vector(31 downto 0);
    signal rdata_reg            : std_logic_vector(31 downto 0);
    
    signal reg_wr_sel           : std_logic;
    signal reg_wen              : std_logic;
    
begin

    -- Note: for vam proc register, the register address b11 is used to identify odd channel or even channel
    
--  -------------------------------------------------
--  -- Selections
--  -------------------------------------------------
    cap_header_sel  <= '1' when iREG_RADDR(15 downto 4)= gCAP_ADDR(15 downto 4) else '0';
    reg_rd_sel      <= '1' when iREG_RADDR(15 downto 11)= gCAP_ADDR(15 downto 11) else '0';
    reg_rd_en       <= reg_rd_sel and iREG_REN;
    oREG_RDATA      <= rdata_cap_header  when cap_header_sel ='1' else
                       rdata_reg         when reg_rd_sel ='1' else
                       x"00000000";
                       
    reg_wr_sel      <= '1' when iREG_WADDR(15 downto 11)= gCAP_ADDR(15 downto 11) else '0';
    reg_wen         <= reg_wr_sel and iREG_WEN;
    
--  -------------------------------------------------
--  -- Capability Header
--  -------------------------------------------------
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            if (cap_header_sel='1') then
                case iREG_RADDR(3 downto 2) is 
                when "00"   =>  rdata_cap_header    <= gNEXT_CAP_ADDR & gCAP_VERSION & gCAP_ID;
                when "01"   =>  rdata_cap_header    <= gCAP_SIZE & x"0000";
                when others =>  rdata_cap_header    <= (others=>'0');
                end case;
            else
                rdata_cap_header    <= (others=>'0');
            end if;
        end if;
    end process;
    
--  -------------------------------------------------
--  -- Components
--  -------------------------------------------------
    proc_reg_enable: if gPROC_CH_EN='1' generate
        vam_proc_reg_inst:vam_proc_reg
        port map(
            iSYS_RESET          => '0',                 -- active high
            iREG_CLK            => iREG_CLK,
            iREG_WADDR          => ('0' & iREG_WADDR(10 downto 2) & "00"),
            iREG_WEN            => reg_wen,             -- one reg clock pulse
            iREG_WEN_BE         => iREG_WEN_BE,         -- for write data selection
            iREG_WDATA          => iREG_WDATA,
            iREG_RADDR          => ('0' & iREG_RADDR(10 downto 2) & "00"),
            iREG_REN            => reg_rd_en,
            oREG_RDATA          => rdata_reg,
            -- register in/out
            oPROC_IN_CTRL       => oPROC_IN_CTRL,
            iPROC_IN_STATUS     => iPROC_IN_STATUS,
            oPROC_OUT_CTRL      => oPROC_OUT_CTRL,
            iPROC_OUT_STATUS    => iPROC_OUT_STATUS,
            oPROC_BUFF_CTRL     => oPROC_BUFF_CTRL,
            iPROC_BUFF_STATUS   => iPROC_BUFF_STATUS
        );
    end generate proc_reg_enable;
end RTL;