-----------------------------------------------------------------------------------------
-- Description
--      This module is used when the MGT IOs are declaried but not used in other cores
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  ZK      2017/12/12  Initial Draft
-- 1.2  ZK      2017/12/15  Add oMGTREFCLK_O for each quad
-----------------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

entity mgt_io_buffer is
generic(
    gBUFIO_MGT224_CLK   : std_logic_vector(1 downto 0):="00";
    gBUFIO_MGT224_RX    : std_logic_vector(3 downto 0):="0000";
    gBUFIO_MGT224_TX    : std_logic_vector(3 downto 0):="0000";
    gBUFIO_MGT225_CLK   : std_logic_vector(1 downto 0):="00";
    gBUFIO_MGT225_RX    : std_logic_vector(3 downto 0):="0000";
    gBUFIO_MGT225_TX    : std_logic_vector(3 downto 0):="0000";
    gBUFIO_MGT226_CLK   : std_logic_vector(1 downto 0):="00";
    gBUFIO_MGT226_RX    : std_logic_vector(3 downto 0):="0000";
    gBUFIO_MGT226_TX    : std_logic_vector(3 downto 0):="0000";
    gBUFIO_MGT227_CLK   : std_logic_vector(1 downto 0):="00";
    gBUFIO_MGT227_RX    : std_logic_vector(3 downto 0):="0000";
    gBUFIO_MGT227_TX    : std_logic_vector(3 downto 0):="0000";
    gBUFIO_MGT228_CLK   : std_logic_vector(1 downto 0):="00";
    gBUFIO_MGT228_RX    : std_logic_vector(3 downto 0):="0000";
    gBUFIO_MGT228_TX    : std_logic_vector(3 downto 0):="0000"
    );
port ( 
    -- MGTH 224
    iMGTREFCLKP_224     : in    std_logic_vector(1 downto 0);
    iMGTREFCLKN_224     : in    std_logic_vector(1 downto 0);
    iMGTHRXP_224        : in    std_logic_vector(3 downto 0);
    iMGTHRXN_224        : in    std_logic_vector(3 downto 0);
    oMGTHTXP_224        : out   std_logic_vector(3 downto 0);
    oMGTHTXN_224        : out   std_logic_vector(3 downto 0);
    oMGTREFCLKO_224     : out   std_logic_vector(1 downto 0);   -- bufds output
    -- MGTH 225
    iMGTREFCLKP_225     : in    std_logic_vector(1 downto 0);
    iMGTREFCLKN_225     : in    std_logic_vector(1 downto 0);
    iMGTHRXP_225        : in    std_logic_vector(3 downto 0);
    iMGTHRXN_225        : in    std_logic_vector(3 downto 0);
    oMGTHTXP_225        : out   std_logic_vector(3 downto 0);
    oMGTHTXN_225        : out   std_logic_vector(3 downto 0);
    oMGTREFCLKO_225     : out   std_logic_vector(1 downto 0);   -- bufds output
    -- MGTH 226
    iMGTREFCLKP_226     : in    std_logic_vector(1 downto 0);
    iMGTREFCLKN_226     : in    std_logic_vector(1 downto 0);
    iMGTHRXP_226        : in    std_logic_vector(3 downto 0);
    iMGTHRXN_226        : in    std_logic_vector(3 downto 0);
    oMGTHTXP_226        : out   std_logic_vector(3 downto 0);
    oMGTHTXN_226        : out   std_logic_vector(3 downto 0);
    oMGTREFCLKO_226     : out   std_logic_vector(1 downto 0);   -- bufds output
    -- MGTH 227
    iMGTREFCLKP_227     : in    std_logic_vector(1 downto 0);
    iMGTREFCLKN_227     : in    std_logic_vector(1 downto 0);
    iMGTHRXP_227        : in    std_logic_vector(3 downto 0);
    iMGTHRXN_227        : in    std_logic_vector(3 downto 0);
    oMGTHTXP_227        : out   std_logic_vector(3 downto 0);
    oMGTHTXN_227        : out   std_logic_vector(3 downto 0);
    oMGTREFCLKO_227     : out   std_logic_vector(1 downto 0);   -- bufds output
    -- MGTH 228
    iMGTREFCLKP_228     : in    std_logic_vector(1 downto 0);
    iMGTREFCLKN_228     : in    std_logic_vector(1 downto 0);
    iMGTHRXP_228        : in    std_logic_vector(3 downto 0);
    iMGTHRXN_228        : in    std_logic_vector(3 downto 0);
    oMGTHTXP_228        : out   std_logic_vector(3 downto 0);
    oMGTHTXN_228        : out   std_logic_vector(3 downto 0);
    oMGTREFCLKO_228     : out   std_logic_vector(1 downto 0)    -- bufds output
);
end mgt_io_buffer;

architecture RTL of mgt_io_buffer is
                
begin

    mgth224_bufio: entity work.mgt_io_buffer_quad
    generic map(
        gBUFIO_MGT_CLK  => gBUFIO_MGT224_CLK,
        gBUFIO_MGT_RX   => gBUFIO_MGT224_RX,
        gBUFIO_MGT_TX   => gBUFIO_MGT224_TX
        )
    port map(
        iMGTREFCLKP     => iMGTREFCLKP_224,
        iMGTREFCLKN     => iMGTREFCLKN_224,
        iMGTHRXP        => iMGTHRXP_224,
        iMGTHRXN        => iMGTHRXN_224,
        oMGTHTXP        => oMGTHTXP_224,
        oMGTHTXN        => oMGTHTXN_224,
        -- reference clock bufds output
        oMGTREFCLK_O    => oMGTREFCLKO_224
    );

    mgth225_bufio: entity work.mgt_io_buffer_quad
    generic map(
        gBUFIO_MGT_CLK  => gBUFIO_MGT225_CLK,
        gBUFIO_MGT_RX   => gBUFIO_MGT225_RX,
        gBUFIO_MGT_TX   => gBUFIO_MGT225_TX
        )
    port map(
        iMGTREFCLKP     => iMGTREFCLKP_225,
        iMGTREFCLKN     => iMGTREFCLKN_225,
        iMGTHRXP        => iMGTHRXP_225,
        iMGTHRXN        => iMGTHRXN_225,
        oMGTHTXP        => oMGTHTXP_225,
        oMGTHTXN        => oMGTHTXN_225,
        -- reference clock bufds output
        oMGTREFCLK_O    => oMGTREFCLKO_225
    );
        
    mgth226_bufio: entity work.mgt_io_buffer_quad
    generic map(
        gBUFIO_MGT_CLK  => gBUFIO_MGT226_CLK,
        gBUFIO_MGT_RX   => gBUFIO_MGT226_RX,
        gBUFIO_MGT_TX   => gBUFIO_MGT226_TX
        )
    port map(
        iMGTREFCLKP     => iMGTREFCLKP_226,
        iMGTREFCLKN     => iMGTREFCLKN_226,
        iMGTHRXP        => iMGTHRXP_226,
        iMGTHRXN        => iMGTHRXN_226,
        oMGTHTXP        => oMGTHTXP_226,
        oMGTHTXN        => oMGTHTXN_226,
        -- reference clock bufds output
        oMGTREFCLK_O    => oMGTREFCLKO_226
    );

    mgth227_bufio: entity work.mgt_io_buffer_quad
    generic map(
        gBUFIO_MGT_CLK  => gBUFIO_MGT227_CLK,
        gBUFIO_MGT_RX   => gBUFIO_MGT227_RX,
        gBUFIO_MGT_TX   => gBUFIO_MGT227_TX
        )
    port map(
        iMGTREFCLKP     => iMGTREFCLKP_227,
        iMGTREFCLKN     => iMGTREFCLKN_227,
        iMGTHRXP        => iMGTHRXP_227,
        iMGTHRXN        => iMGTHRXN_227,
        oMGTHTXP        => oMGTHTXP_227,
        oMGTHTXN        => oMGTHTXN_227,
        -- reference clock bufds output
        oMGTREFCLK_O    => oMGTREFCLKO_227
    );

    mgth228_bufio: entity work.mgt_io_buffer_quad
    generic map(
        gBUFIO_MGT_CLK  => gBUFIO_MGT228_CLK,
        gBUFIO_MGT_RX   => gBUFIO_MGT228_RX,
        gBUFIO_MGT_TX   => gBUFIO_MGT228_TX
        )
    port map(
        iMGTREFCLKP     => iMGTREFCLKP_228,
        iMGTREFCLKN     => iMGTREFCLKN_228,
        iMGTHRXP        => iMGTHRXP_228,
        iMGTHRXN        => iMGTHRXN_228,
        oMGTHTXP        => oMGTHTXP_228,
        oMGTHTXN        => oMGTHTXN_228,
        -- reference clock bufds output
        oMGTREFCLK_O    => oMGTREFCLKO_228
    );
                
end RTL;