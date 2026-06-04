-- $Id: sync_fifo_top.vhd,v 1.2 2011/06/14 08:37:44 kzhao Exp $
-----------------------------------------------------------------------------------------
--
--    Source: $Source: /cvs/leitch/6800frame/thor/module/apm6803+/fpga/sfs6804+S3/src/tdm/sync_fifo/sync_fifo_top.vhd,v $
--    Modified: $Date: 2011/06/14 08:37:44 $
--    Modified by: $Author: kzhao $
--    CVS Revision: $Revision: 1.2 $
--    Model: RTL
--    Simulator: 
--
--    Target Device: 
--
--    Dependencies:
--                  
--    Description:
--                
--    Global resources: 
--
--    Limitations: 
--
--    Disclaimer: THESE DESIGNS ARE PROVIDED "AS IS" WITH NO WARRANTY
--                WHATSOEVER AND HARRIS SPECIFICALLY DISCLAIMS ANY
--                IMPLIED WARRANTIES OF MERCHANTABILITY, FITNESS FOR
--                A PARTICULAR PURPOSE, OR AGAINST INFRINGEMENT.
--
--                Copyright (c) 2008 Harris Corporation
--                All rights reserved
--
--  Rev         Author          Date            Changes
--  ----        -----------     ----------      -------------------------------------------------------------------------
--  1.1         Kelvin          2010/04/19      initial version
--  1.2         Kelvin          2011/06/09      Revise the judgement for full & empty flag
--  -------     -----------     -----------     -------------------------------------------------------------------------


library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity sync_fifo_top is
    generic(
        RAM_TYPE                : string := "block";
        FIFO_DEPTH_LOG2         : integer:= 4;          -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH              : integer:= 8;      
        ALMOST_FULL_OFFSET      : integer:= 3;          -- offset to full status
        ALMOST_EMPTY_OFFSET     : integer:= 3           -- offset to empty status
    );
    port(
        iRST            : in    std_logic;              -- reset, active high
        iCLK            : in    std_logic; 
               
        iWR_EN          : in    std_logic;           
        iWR_DIN         : in    std_logic_vector((FIFO_WIDTH-1) downto 0); 
 
        iRD_EN          : in    std_logic;     
        oRD_DOUT        : out   std_logic_vector((FIFO_WIDTH-1) downto 0);
        
        oFULL           : out   std_logic;              -- when full flag is asserted, stop to write data into fifo
        oALMOST_FULL    : out   std_logic;
        oEMPTY          : out   std_logic;              -- when empty flag is asserted, stop to read data from fifo
        oALMOST_EMPTY   : out   std_logic
        );
end sync_fifo_top;

architecture RTL of sync_fifo_top is
        
    signal wr_ptr_bin   : std_logic_vector(FIFO_DEPTH_LOG2-1 downto 0);
    signal rd_ptr_bin   : std_logic_vector(FIFO_DEPTH_LOG2-1 downto 0);
    signal ptr_offset   : std_logic_vector(FIFO_DEPTH_LOG2-1 downto 0);

    constant cFIFO_DEPTH            : std_logic_vector(FIFO_DEPTH_LOG2-1 downto 0)
                                            :=(others=>'1');       
    constant cALMOST_FULL_OFFSET    : std_logic_vector(FIFO_DEPTH_LOG2-1 downto 0)
                                            :=conv_std_logic_vector(ALMOST_FULL_OFFSET,FIFO_DEPTH_LOG2);
    constant cALMOST_EMPTY_OFFSET   : std_logic_vector(FIFO_DEPTH_LOG2-1 downto 0)
                                            :=conv_std_logic_vector(ALMOST_EMPTY_OFFSET,FIFO_DEPTH_LOG2);

    signal fifo_full        : std_logic;
    signal fifo_almost_full : std_logic;
    signal fifo_empty       : std_logic;
    signal fifo_almost_empty: std_logic;          
    
    component DualRam
    generic(
        RAM_TYPE    : string;
        DEPTH_LOG2  : integer;
        WIDTH       : integer
        );
    port (
        iWR_CLK     : in    std_logic;
        iWR_EN      : in    std_logic;
        iWR_ADDR    : in    std_logic_vector((DEPTH_LOG2-1) downto 0);
        iWR_DATA    : in    std_logic_vector((WIDTH-1) downto 0);
        
        iRD_CLK     : in    std_logic;
        iRD_EN      : in    std_logic;
        iRD_ADDR    : in    std_logic_vector((DEPTH_LOG2-1) downto 0);
        oRD_DATA    : out   std_logic_vector((WIDTH-1) downto 0)
            
    );
    end component;

begin

    -------------------------------
    -- write/read address
    -------------------------------
    -- wr_ptr counter
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iRST='1') then
                wr_ptr_bin  <= (others=>'0');
            elsif( iWR_EN='1') then
                wr_ptr_bin  <= wr_ptr_bin + '1';
            end if;
        end if;
    end process;

    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iRST='1') then
                rd_ptr_bin  <= (others=>'0');
            elsif (iRD_EN='1') then
                rd_ptr_bin  <= rd_ptr_bin + '1';
            end if;
        end if;
    end process; 
    
    -------------------------------
    -- flag
    -------------------------------
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iRST='1') then
                ptr_offset  <= (others=>'0');
                fifo_full   <= '0';
                fifo_empty  <= '1';
            elsif (iWR_EN='1' and iRD_EN='1') then
                -- stay
                ptr_offset  <= ptr_offset;
                fifo_full   <= fifo_full;
                fifo_empty  <= fifo_empty;
            elsif (iWR_EN='1') then
                fifo_empty  <= '0';
                ptr_offset  <= ptr_offset + '1';
                if (ptr_offset = cFIFO_DEPTH - '1') then
                    -- ptr_offset comes to all ones caused by iWR_EN
                    fifo_full   <= '1';
                end if;
            elsif (iRD_EN='1') then
                fifo_full   <= '0';
                ptr_offset  <= ptr_offset - '1';
                if (ptr_offset = not cFIFO_DEPTH + '1') then
                    fifo_empty  <= '1'; 
                end if;
            end if;
        end if;
    end process;
    fifo_almost_full    <= '1' when ptr_offset > (cFIFO_DEPTH - cALMOST_FULL_OFFSET) else '0'; 
    fifo_almost_empty   <= '1' when ptr_offset <= cALMOST_EMPTY_OFFSET else '0';  

    oFULL           <= fifo_full;
    oALMOST_FULL    <= fifo_almost_full;
    oEMPTY          <= fifo_empty;
    oALMOST_EMPTY   <= fifo_almost_empty;      

    -------------------------------
    -- memory
    -------------------------------
    DRAM: DualRam
    generic map(
            RAM_TYPE    => RAM_TYPE,
            DEPTH_LOG2  => FIFO_DEPTH_LOG2,
            WIDTH       => FIFO_WIDTH
            )
    port map (
            iWR_CLK     => iCLK,
            iWR_EN      => iWR_EN,
            iWR_ADDR    => wr_ptr_bin,
            iWR_DATA    => iWR_DIN,
            
            iRD_CLK     => iCLK,
            iRD_EN      => iRD_EN,
            iRD_ADDR    => rd_ptr_bin,
            oRD_DATA    => oRD_DOUT
            
    );    

    -------------------------------
    -- assert some alarms
    -------------------------------
    -- fifo depth must be larger than 2^2=4
    assert (FIFO_DEPTH_LOG2 > 1)
    report "FIFO_DEPTH_LOG2 must be larger than 1"
    severity ERROR;
    
    -- fifo data width must be larger than 0
    assert (FIFO_WIDTH > 0)
    report "FIFO_WIDTH must be larger than 0"
    severity ERROR;        

    -- narrow range for ALMOST_FULL_OFFSET
    assert (ALMOST_FULL_OFFSET < (2**FIFO_DEPTH_LOG2-1) and ALMOST_FULL_OFFSET>0)
    report "ALMOST_FULL_OFFSET must be between 1 and (2**FIFO_DEPTH_LOG2-1)"
    severity ERROR;

    -- narrow range for ALMOST_EMPTY_OFFSET
    assert (ALMOST_EMPTY_OFFSET < (2**FIFO_DEPTH_LOG2-1) and ALMOST_EMPTY_OFFSET>0)
    report "ALMOST_EMPTY_OFFSET must be between 1 and (2**FIFO_DEPTH_LOG2-1)"
    severity ERROR;   

        
end RTL;

