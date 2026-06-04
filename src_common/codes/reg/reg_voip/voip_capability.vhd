-----------------------------------------------------------------------------------------
-- Description
--  
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  ZK      2018/06/26  Initial Draft
-- 1.2  ZK      2019/02/15  Support to disable voip_reg
-----------------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

library work;
use work.voip_cap_pkg.all;

entity voip_capability is
generic(
    -- Stream Channel
    gSTRM_RX_EN         : std_logic_vector(5 downto 0):="000000";
    gSTRM_TX_EN         : std_logic_vector(5 downto 0):="000000";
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
    
    oVOIP_CTRL          : out   tVOIP_CTRL;
    iVOIP_STATUS        : in    tVOIP_STATUS
);
end voip_capability;

architecture RTL of voip_capability is
    
    component voip_reg
    generic(
        -- Stream Channel
        gSTRM_RX_EN     : std_logic_vector(5 downto 0):="000000";
        gSTRM_TX_EN     : std_logic_vector(5 downto 0):="000000"
        );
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
        oREG_CTRL       : out   tVOIP_CTRL;
        iREG_STATUS     : in    tVOIP_STATUS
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

--  -------------------------------------------------
--  -- Selections
--  -------------------------------------------------
    cap_header_sel  <= '1' when iREG_RADDR(15 downto 4)= gCAP_ADDR(15 downto 4) else '0';
    reg_rd_sel      <= '1' when iREG_RADDR(15 downto 12)= gCAP_ADDR(15 downto 12) else '0';
    reg_rd_en       <= reg_rd_sel and iREG_REN;
    oREG_RDATA      <= rdata_cap_header  when cap_header_sel ='1' else
                       rdata_reg         when reg_rd_sel ='1' else
                       x"00000000";
                       
    reg_wr_sel      <= '1' when iREG_WADDR(15 downto 12)= gCAP_ADDR(15 downto 12) else '0';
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
    reg_module_en: if (gSTRM_RX_EN/="000000" or gSTRM_TX_EN/="000000") generate
        voip_reg_inst:voip_reg
        generic map(
            gSTRM_RX_EN     => gSTRM_RX_EN,
            gSTRM_TX_EN     => gSTRM_TX_EN
            )
        port map(
            iSYS_RESET      => '0',                 -- active high
            iREG_CLK        => iREG_CLK,
            iREG_WADDR      => (iREG_WADDR(11 downto 2) & "00"),
            iREG_WEN        => reg_wen,             -- one reg clock pulse
            iREG_WEN_BE     => iREG_WEN_BE,         -- for write data selection
            iREG_WDATA      => iREG_WDATA,
            iREG_RADDR      => (iREG_RADDR(11 downto 2) & "00"),
            iREG_REN        => reg_rd_en,
            oREG_RDATA      => rdata_reg,
            -- register in/out
            oREG_CTRL       => oVOIP_CTRL,
            iREG_STATUS     => iVOIP_STATUS
        );
    end generate reg_module_en;
    
end RTL;