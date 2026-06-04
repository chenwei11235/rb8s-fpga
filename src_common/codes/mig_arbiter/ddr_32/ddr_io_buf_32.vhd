
--*******************************************************************************************************************
-- Description:
--
-- Limitation:
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/12/11  ZK          Initial version                  
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

 Library UNISIM;
use UNISIM.vcomponents.all;

entity ddr_io_buf_32 is
port (
    -- DDR Chipset IOs
    ioDDR4_64_DQ            : inout std_logic_vector(31 downto 0);   
    ioDDR4_64_DQS_T         : inout std_logic_vector(3 downto 0);
    ioDDR4_64_DQS_C         : inout std_logic_vector(3 downto 0);
    ioDDR4_64_DM            : inout std_logic_vector(3 downto 0);
    oDDR4_64_ADDR           : out   std_logic_vector(16 downto 0);
    oDDR4_64_BA             : out   std_logic_vector(1 downto 0);
    oDDR4_64_BG             : out   std_logic_vector(0 downto 0);
    oDDR4_64_RESET_B        : out   std_logic;      
    oDDR4_64_CS_B           : out   std_logic_vector(0 downto 0);
    oDDR4_64_ODT            : out   std_logic_vector(0 downto 0);
    oDDR4_64_CKE            : out   std_logic_vector(0 downto 0);
    oDDR4_64_CK_T           : out   std_logic_vector(0 downto 0);
    oDDR4_64_CK_C           : out   std_logic_vector(0 downto 0);
    oDDR4_64_ACT_B          : out   std_logic;               
    iDDR4_64_ALERT_B        : in    std_logic;
    oDDR4_64_TEN            : out   std_logic;
    oDDR4_64_PAR            : out   std_logic
);
end ddr_io_buf_32;

architecture RTL of ddr_io_buf_32 is
      
begin
    
    oDDR4_64_ADDR       <= (others=>'0');
    oDDR4_64_BA         <= (others=>'0');
    oDDR4_64_BG(0)      <= '0';
    oDDR4_64_RESET_B    <= '0';     
    oDDR4_64_CS_B(0)    <= '0';
    oDDR4_64_ODT(0)     <= '0';
    oDDR4_64_CKE(0)     <= '0';
    oDDR4_64_ACT_B      <= '0';             
    oDDR4_64_TEN        <= '0';
    oDDR4_64_PAR        <= '0';
    
    OBUFDS_CK: OBUFDS
    port map (
        O   => oDDR4_64_CK_T(0),    -- 1-bit output: Diff_p output (connect directly to top-level port)
        OB  => oDDR4_64_CK_C(0),    -- 1-bit output: Diff_n output (connect directly to top-level port)
        I   => '0'                  -- 1-bit input: Buffer input
    );
    
    iobufds_dqs_group: for i in 0 to 3 generate
    
        IOBUFDS_DQS_inst : IOBUFDS
        generic map (
            DQS_BIAS => "FALSE"  -- (FALSE, TRUE)
        )
        port map (
            O   => open,     -- 1-bit output: Buffer output
            I   => '0',     -- 1-bit input: Buffer input
            IO  => ioDDR4_64_DQS_T(i),   -- 1-bit inout: Diff_p inout (connect directly to top-level port)
            IOB => ioDDR4_64_DQS_C(i), -- 1-bit inout: Diff_n inout (connect directly to top-level port)
            T   => '1'      -- 1-bit input: 3-state enable input
        );
        
    end generate iobufds_dqs_group;

    
end RTL;




