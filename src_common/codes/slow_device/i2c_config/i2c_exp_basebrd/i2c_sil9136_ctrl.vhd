-----------------------------------------------------------------------------------------
-- Description
--      SIL9136 control by standard changed
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  ZK      2018/04/19  Initial Draft
-- 1.2  WYK     2019/01/15  Add the port iSYS_RESET and iTIMER_1MS (I2C resource optimization£¬delete clock_timer and sys_reset under the i2c module)
-----------------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

library work;
use work.smpte_4k_pkg.all;
use work.i2c_sil9136_ctrl_pkg.all;

entity i2c_sil9136_ctrl is
port (
    iSYS_RESET  : in    std_logic;
    iCLK50M     : in    std_logic;
    iTIMER_1MS  : in    std_logic;
    iVID_STD    : in    std_logic_vector(8 downto 0);
    
    oCMD_FLAG   : out   std_logic;      -- high to indicate command is still executing
    oCMD_TRIG   : out   std_logic; 
    oSLV_ADDR   : out   std_logic_vector(7 downto 0);
    oREG_ADDR   : out   std_logic_vector(7 downto 0);
    oW0R1       : out   std_logic;
    oWDATA      : out   std_logic_vector(7 downto 0);
    iBUS_BUSY   : in    std_logic       -- bus busy flag
);
end i2c_sil9136_ctrl;

architecture RTL of i2c_sil9136_ctrl is
    
    signal vid_std_d1       : std_logic_vector(8 downto 0);
    signal vid_std_d2       : std_logic_vector(8 downto 0);
                
    signal cmd_start        : std_logic;
    signal cmd_flag         : std_logic; 
    signal cmd_rom_addr     : std_logic_vector(9 downto 0);
    signal cmd_rom_data     : std_logic_vector(7 downto 0);
    signal cmd_rom_addr_st  : std_logic_vector(10 downto 0);
    signal cmd_rom_addr_full: std_logic_vector(10 downto 0);
    
    component i2c_cmd_seq_w
    port (
        iSYS_RESET      : in    std_logic;
        iCLK50M         : in    std_logic;    
        iTIMER_1MS      : in    std_logic;     
        iCMD_START      : in    std_logic;                      -- one clock high to start the command sequence
        iCMD_BYTES      : in    std_logic_vector(9 downto 0);   -- byte number of commands, minus 1
        oCMD_ROM_ADDR   : out   std_logic_vector(9 downto 0);
        iCMD_ROM_DATA   : in    std_logic_vector(7 downto 0);
        
        oCMD_FLAG       : out   std_logic;                      -- high to indicate the command is executing
        oCMD_TRIG       : out   std_logic; 
        oSLV_ADDR       : out   std_logic_vector(7 downto 0);
        oREG_ADDR       : out   std_logic_vector(7 downto 0);
        oW0R1           : out   std_logic;
        oWDATA          : out   std_logic_vector(7 downto 0);
        iBUS_BUSY       : in    std_logic                       -- bus busy flag
    );
    end component;
    
begin

    -------------------------------------------------
    -- Command Trigger
    -------------------------------------------------
    process(iCLK50M)
    begin
        if (iCLK50M'event and iCLK50M='1') then
            if (cmd_flag='0') then  -- if the engine is busy, don't load the new value
                vid_std_d1  <= iVID_STD;
                vid_std_d2  <= vid_std_d1;
            end if;
            if (vid_std_d1/=vid_std_d2) then
                cmd_start   <= '1';
            else
                cmd_start   <= '0';
            end if;
        end if;
    end process;

    -------------------------------------------------
    -- Command Sequence Control
    -------------------------------------------------
    cmd_seq_inst: i2c_cmd_seq_w
    port map (
        iSYS_RESET      => iSYS_RESET,
        iCLK50M         => iCLK50M,   
        iTIMER_1MS      => iTIMER_1MS,    
        iCMD_START      => cmd_start,                                   -- one clock high to start the command sequence
        iCMD_BYTES      => conv_std_logic_vector(cCMD_BYTES,10),    -- byte number of commands, minus 1
        oCMD_ROM_ADDR   => cmd_rom_addr,
        iCMD_ROM_DATA   => cmd_rom_data,
        
        oCMD_FLAG       => cmd_flag,                            -- high to indicate the command is executing
        oCMD_TRIG       => oCMD_TRIG, 
        oSLV_ADDR       => oSLV_ADDR,
        oREG_ADDR       => oREG_ADDR,
        oW0R1           => oW0R1,
        oWDATA          => oWDATA,
        iBUS_BUSY       => iBUS_BUSY                            -- bus busy flag
    );
    oCMD_FLAG   <= cmd_flag;
    
--  -------------------------------------------------
--  -- Rom
--  -------------------------------------------------
    cmd_rom_addr_st     <= conv_std_logic_vector(cCMD_BYTES*0,11)  when vid_std_d1=vidStd_SD_525 else
                           conv_std_logic_vector(cCMD_BYTES*1,11)  when vid_std_d1=vidStd_SD_625 else
                           conv_std_logic_vector(cCMD_BYTES*2,11)  when vid_std_d1=vidStd_720p_23 or vid_std_d1=vidStd_720p_24 else
                           conv_std_logic_vector(cCMD_BYTES*3,11)  when vid_std_d1=vidStd_720p_25 else
                           conv_std_logic_vector(cCMD_BYTES*4,11)  when vid_std_d1=vidStd_720p_29 or vid_std_d1=vidStd_720p_30 else
                           conv_std_logic_vector(cCMD_BYTES*5,11)  when vid_std_d1=vidStd_720p_50 else
                           conv_std_logic_vector(cCMD_BYTES*6,11)  when vid_std_d1=vidStd_720p_59 or vid_std_d1=vidStd_720p_60 else
                           conv_std_logic_vector(cCMD_BYTES*7,11)  when vid_std_d1=vidStd_1080i_50 else
                           conv_std_logic_vector(cCMD_BYTES*8,11)  when vid_std_d1=vidStd_1080i_59 or vid_std_d1=vidStd_1080i_60 else
                           conv_std_logic_vector(cCMD_BYTES*9,11)  when vid_std_d1=vidStd_1080psf_23 or vid_std_d1=vidStd_1080psf_24 else
                           conv_std_logic_vector(cCMD_BYTES*10,11) when vid_std_d1=vidStd_1080p_23 or vid_std_d1=vidStd_1080p_24 else
                           conv_std_logic_vector(cCMD_BYTES*11,11) when vid_std_d1=vidStd_1080p_25 else
                           conv_std_logic_vector(cCMD_BYTES*12,11) when vid_std_d1=vidStd_1080p_29 or vid_std_d1=vidStd_1080p_30 else
                           conv_std_logic_vector(cCMD_BYTES*13,11) when vid_std_d1=vidStd_1080p_50 else
                           conv_std_logic_vector(cCMD_BYTES*14,11) when vid_std_d1=vidStd_1080p_59 or vid_std_d1=vidStd_1080p_60 else
                           (others=>'0');
    cmd_rom_addr_full   <= cmd_rom_addr_st + ('0' & cmd_rom_addr);
    process(iCLK50M)
    begin
        if (iCLK50M'event and iCLK50M='1') then
            cmd_rom_data    <= cCMD_ROM(conv_integer(cmd_rom_addr_full));
        end if;
    end process;
    
end RTL;