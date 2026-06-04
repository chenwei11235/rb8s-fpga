library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.ALL; 


package array_data_pkg is 

--  -----------------------------------------------------------------------------
--  -- x2
--  -----------------------------------------------------------------------------
    type tD1_x2     is array (1 downto 0) of std_logic;
    type tD2_x2     is array (1 downto 0) of std_logic_vector(1 downto 0);
    type tD3_x2     is array (1 downto 0) of std_logic_vector(2 downto 0);
    type tD4_x2     is array (1 downto 0) of std_logic_vector(3 downto 0);
    type tD5_x2     is array (1 downto 0) of std_logic_vector(4 downto 0);
    type tD6_x2     is array (1 downto 0) of std_logic_vector(5 downto 0);
    type tD7_x2     is array (1 downto 0) of std_logic_vector(6 downto 0);
    type tD8_x2     is array (1 downto 0) of std_logic_vector(7 downto 0);
    type tD9_x2     is array (1 downto 0) of std_logic_vector(8 downto 0);
    type tD10_x2    is array (1 downto 0) of std_logic_vector(9 downto 0);
    type tD11_x2    is array (1 downto 0) of std_logic_vector(10 downto 0);
    type tD12_x2    is array (1 downto 0) of std_logic_vector(11 downto 0);
    type tD13_x2    is array (1 downto 0) of std_logic_vector(12 downto 0);
    type tD14_x2    is array (1 downto 0) of std_logic_vector(13 downto 0);
    type tD15_x2    is array (1 downto 0) of std_logic_vector(14 downto 0);
    type tD16_x2    is array (1 downto 0) of std_logic_vector(15 downto 0);
    type tD17_x2    is array (1 downto 0) of std_logic_vector(16 downto 0);
    type tD18_x2    is array (1 downto 0) of std_logic_vector(17 downto 0);
    type tD19_x2    is array (1 downto 0) of std_logic_vector(18 downto 0);
    type tD20_x2    is array (1 downto 0) of std_logic_vector(19 downto 0);
    type tD21_x2    is array (1 downto 0) of std_logic_vector(20 downto 0);
    type tD22_x2    is array (1 downto 0) of std_logic_vector(21 downto 0);
    type tD23_x2    is array (1 downto 0) of std_logic_vector(22 downto 0);
    type tD24_x2    is array (1 downto 0) of std_logic_vector(23 downto 0);
    type tD25_x2    is array (1 downto 0) of std_logic_vector(24 downto 0);
    type tD26_x2    is array (1 downto 0) of std_logic_vector(25 downto 0);
    type tD27_x2    is array (1 downto 0) of std_logic_vector(26 downto 0);
    type tD28_x2    is array (1 downto 0) of std_logic_vector(27 downto 0);
    type tD29_x2    is array (1 downto 0) of std_logic_vector(28 downto 0);
    type tD30_x2    is array (1 downto 0) of std_logic_vector(29 downto 0);
    type tD31_x2    is array (1 downto 0) of std_logic_vector(30 downto 0);
    type tD32_x2    is array (1 downto 0) of std_logic_vector(31 downto 0);
    type tD64_x2    is array (1 downto 0) of std_logic_vector(63 downto 0);
    type tD128_x2   is array (1 downto 0) of std_logic_vector(127 downto 0);
    
--  -----------------------------------------------------------------------------
--  -- x4
--  -----------------------------------------------------------------------------
    type tD1_x4     is array (3 downto 0) of std_logic;
    type tD2_x4     is array (3 downto 0) of std_logic_vector(1 downto 0);
    type tD3_x4     is array (3 downto 0) of std_logic_vector(2 downto 0);
    type tD4_x4     is array (3 downto 0) of std_logic_vector(3 downto 0);
    type tD5_x4     is array (3 downto 0) of std_logic_vector(4 downto 0);
    type tD6_x4     is array (3 downto 0) of std_logic_vector(5 downto 0);
    type tD7_x4     is array (3 downto 0) of std_logic_vector(6 downto 0);
    type tD8_x4     is array (3 downto 0) of std_logic_vector(7 downto 0);
    type tD9_x4     is array (3 downto 0) of std_logic_vector(8 downto 0);
    type tD10_x4    is array (3 downto 0) of std_logic_vector(9 downto 0);
    type tD11_x4    is array (3 downto 0) of std_logic_vector(10 downto 0);
    type tD12_x4    is array (3 downto 0) of std_logic_vector(11 downto 0);
    type tD13_x4    is array (3 downto 0) of std_logic_vector(12 downto 0);
    type tD14_x4    is array (3 downto 0) of std_logic_vector(13 downto 0);
    type tD15_x4    is array (3 downto 0) of std_logic_vector(14 downto 0);
    type tD16_x4    is array (3 downto 0) of std_logic_vector(15 downto 0);
    type tD17_x4    is array (3 downto 0) of std_logic_vector(16 downto 0);
    type tD18_x4    is array (3 downto 0) of std_logic_vector(17 downto 0);
    type tD19_x4    is array (3 downto 0) of std_logic_vector(18 downto 0);
    type tD20_x4    is array (3 downto 0) of std_logic_vector(19 downto 0);
    type tD21_x4    is array (3 downto 0) of std_logic_vector(20 downto 0);
    type tD22_x4    is array (3 downto 0) of std_logic_vector(21 downto 0);
    type tD23_x4    is array (3 downto 0) of std_logic_vector(22 downto 0);
    type tD24_x4    is array (3 downto 0) of std_logic_vector(23 downto 0);
    type tD25_x4    is array (3 downto 0) of std_logic_vector(24 downto 0);
    type tD26_x4    is array (3 downto 0) of std_logic_vector(25 downto 0);
    type tD27_x4    is array (3 downto 0) of std_logic_vector(26 downto 0);
    type tD28_x4    is array (3 downto 0) of std_logic_vector(27 downto 0);
    type tD29_x4    is array (3 downto 0) of std_logic_vector(28 downto 0);
    type tD30_x4    is array (3 downto 0) of std_logic_vector(29 downto 0);
    type tD31_x4    is array (3 downto 0) of std_logic_vector(30 downto 0);
    type tD32_x4    is array (3 downto 0) of std_logic_vector(31 downto 0);
    type tD36_x4    is array (3 downto 0) of std_logic_vector(35 downto 0);
    type tD40_x4    is array (3 downto 0) of std_logic_vector(39 downto 0);
    type tD48_x4    is array (3 downto 0) of std_logic_vector(47 downto 0);
    type tD64_x4    is array (3 downto 0) of std_logic_vector(63 downto 0);
    type tD80_x4    is array (3 downto 0) of std_logic_vector(79 downto 0);
    type tD96_x4    is array (3 downto 0) of std_logic_vector(95 downto 0);
    type tD120_x4   is array (3 downto 0) of std_logic_vector(119 downto 0);
    type tD128_x4   is array (3 downto 0) of std_logic_vector(127 downto 0);
    
--  -----------------------------------------------------------------------------
--  -- x6
--  -----------------------------------------------------------------------------
    type tD1_x6     is array (5 downto 0) of std_logic;
    type tD2_x6     is array (5 downto 0) of std_logic_vector(1 downto 0);
    type tD3_x6     is array (5 downto 0) of std_logic_vector(2 downto 0);
    type tD4_x6     is array (5 downto 0) of std_logic_vector(3 downto 0);
    type tD5_x6     is array (5 downto 0) of std_logic_vector(4 downto 0);
    type tD6_x6     is array (5 downto 0) of std_logic_vector(5 downto 0);
    type tD7_x6     is array (5 downto 0) of std_logic_vector(6 downto 0);
    type tD8_x6     is array (5 downto 0) of std_logic_vector(7 downto 0);
    type tD9_x6     is array (5 downto 0) of std_logic_vector(8 downto 0);
    type tD10_x6    is array (5 downto 0) of std_logic_vector(9 downto 0);
    type tD11_x6    is array (5 downto 0) of std_logic_vector(10 downto 0);
    type tD12_x6    is array (5 downto 0) of std_logic_vector(11 downto 0);
    type tD13_x6    is array (5 downto 0) of std_logic_vector(12 downto 0);
    type tD14_x6    is array (5 downto 0) of std_logic_vector(13 downto 0);
    type tD15_x6    is array (5 downto 0) of std_logic_vector(14 downto 0);
    type tD16_x6    is array (5 downto 0) of std_logic_vector(15 downto 0);
    type tD17_x6    is array (5 downto 0) of std_logic_vector(16 downto 0);
    type tD18_x6    is array (5 downto 0) of std_logic_vector(17 downto 0);
    type tD19_x6    is array (5 downto 0) of std_logic_vector(18 downto 0);
    type tD20_x6    is array (5 downto 0) of std_logic_vector(19 downto 0);
    type tD21_x6    is array (5 downto 0) of std_logic_vector(20 downto 0);
    type tD22_x6    is array (5 downto 0) of std_logic_vector(21 downto 0);
    type tD23_x6    is array (5 downto 0) of std_logic_vector(22 downto 0);
    type tD24_x6    is array (5 downto 0) of std_logic_vector(23 downto 0);
    type tD25_x6    is array (5 downto 0) of std_logic_vector(24 downto 0);
    type tD26_x6    is array (5 downto 0) of std_logic_vector(25 downto 0);
    type tD27_x6    is array (5 downto 0) of std_logic_vector(26 downto 0);
    type tD28_x6    is array (5 downto 0) of std_logic_vector(27 downto 0);
    type tD29_x6    is array (5 downto 0) of std_logic_vector(28 downto 0);
    type tD30_x6    is array (5 downto 0) of std_logic_vector(29 downto 0);
    type tD31_x6    is array (5 downto 0) of std_logic_vector(30 downto 0);
    type tD32_x6    is array (5 downto 0) of std_logic_vector(31 downto 0);
    
--  -----------------------------------------------------------------------------
--  -- x8
--  -----------------------------------------------------------------------------
    type tD1_x8     is array (7 downto 0) of std_logic;
    type tD2_x8     is array (7 downto 0) of std_logic_vector(1 downto 0);
    type tD3_x8     is array (7 downto 0) of std_logic_vector(2 downto 0);
    type tD4_x8     is array (7 downto 0) of std_logic_vector(3 downto 0);
    type tD5_x8     is array (7 downto 0) of std_logic_vector(4 downto 0);
    type tD6_x8     is array (7 downto 0) of std_logic_vector(5 downto 0);
    type tD7_x8     is array (7 downto 0) of std_logic_vector(6 downto 0);
    type tD8_x8     is array (7 downto 0) of std_logic_vector(7 downto 0);
    type tD9_x8     is array (7 downto 0) of std_logic_vector(8 downto 0);
    type tD10_x8    is array (7 downto 0) of std_logic_vector(9 downto 0);
    type tD11_x8    is array (7 downto 0) of std_logic_vector(10 downto 0);
    type tD12_x8    is array (7 downto 0) of std_logic_vector(11 downto 0);
    type tD13_x8    is array (7 downto 0) of std_logic_vector(12 downto 0);
    type tD14_x8    is array (7 downto 0) of std_logic_vector(13 downto 0);
    type tD15_x8    is array (7 downto 0) of std_logic_vector(14 downto 0);
    type tD16_x8    is array (7 downto 0) of std_logic_vector(15 downto 0);
    type tD17_x8    is array (7 downto 0) of std_logic_vector(16 downto 0);
    type tD18_x8    is array (7 downto 0) of std_logic_vector(17 downto 0);
    type tD19_x8    is array (7 downto 0) of std_logic_vector(18 downto 0);
    type tD20_x8    is array (7 downto 0) of std_logic_vector(19 downto 0);
    type tD21_x8    is array (7 downto 0) of std_logic_vector(20 downto 0);
    type tD22_x8    is array (7 downto 0) of std_logic_vector(21 downto 0);
    type tD23_x8    is array (7 downto 0) of std_logic_vector(22 downto 0);
    type tD24_x8    is array (7 downto 0) of std_logic_vector(23 downto 0);
    type tD25_x8    is array (7 downto 0) of std_logic_vector(24 downto 0);
    type tD26_x8    is array (7 downto 0) of std_logic_vector(25 downto 0);
    type tD27_x8    is array (7 downto 0) of std_logic_vector(26 downto 0);
    type tD28_x8    is array (7 downto 0) of std_logic_vector(27 downto 0);
    type tD29_x8    is array (7 downto 0) of std_logic_vector(28 downto 0);
    type tD30_x8    is array (7 downto 0) of std_logic_vector(29 downto 0);
    type tD31_x8    is array (7 downto 0) of std_logic_vector(30 downto 0);
    type tD32_x8    is array (7 downto 0) of std_logic_vector(31 downto 0);
    type tD48_x8    is array (7 downto 0) of std_logic_vector(47 downto 0);
    type tD64_x8    is array (7 downto 0) of std_logic_vector(63 downto 0);
    type tD70_x8    is array (7 downto 0) of std_logic_vector(69 downto 0);
    type tD128_x8   is array (7 downto 0) of std_logic_vector(127 downto 0);
    
--  -----------------------------------------------------------------------------
--  -- x10
--  -----------------------------------------------------------------------------
    type tD1_x10    is array (9 downto 0) of std_logic;
    type tD2_x10    is array (9 downto 0) of std_logic_vector(1 downto 0);
    type tD3_x10    is array (9 downto 0) of std_logic_vector(2 downto 0);
    type tD4_x10    is array (9 downto 0) of std_logic_vector(3 downto 0);
    type tD5_x10    is array (9 downto 0) of std_logic_vector(4 downto 0);
    type tD6_x10    is array (9 downto 0) of std_logic_vector(5 downto 0);
    type tD7_x10    is array (9 downto 0) of std_logic_vector(6 downto 0);
    type tD8_x10    is array (9 downto 0) of std_logic_vector(7 downto 0);
    type tD9_x10    is array (9 downto 0) of std_logic_vector(8 downto 0);
    type tD10_x10   is array (9 downto 0) of std_logic_vector(9 downto 0);
    type tD11_x10   is array (9 downto 0) of std_logic_vector(10 downto 0);
    type tD12_x10   is array (9 downto 0) of std_logic_vector(11 downto 0);
    type tD13_x10   is array (9 downto 0) of std_logic_vector(12 downto 0);
    type tD14_x10   is array (9 downto 0) of std_logic_vector(13 downto 0);
    type tD15_x10   is array (9 downto 0) of std_logic_vector(14 downto 0);
    type tD16_x10   is array (9 downto 0) of std_logic_vector(15 downto 0);
    type tD17_x10   is array (9 downto 0) of std_logic_vector(16 downto 0);
    type tD18_x10   is array (9 downto 0) of std_logic_vector(17 downto 0);
    type tD19_x10   is array (9 downto 0) of std_logic_vector(18 downto 0);
    type tD20_x10   is array (9 downto 0) of std_logic_vector(19 downto 0);
    type tD21_x10   is array (9 downto 0) of std_logic_vector(20 downto 0);
    type tD22_x10   is array (9 downto 0) of std_logic_vector(21 downto 0);
    type tD23_x10   is array (9 downto 0) of std_logic_vector(22 downto 0);
    type tD24_x10   is array (9 downto 0) of std_logic_vector(23 downto 0);
    type tD25_x10   is array (9 downto 0) of std_logic_vector(24 downto 0);
    type tD26_x10   is array (9 downto 0) of std_logic_vector(25 downto 0);
    type tD27_x10   is array (9 downto 0) of std_logic_vector(26 downto 0);
    type tD28_x10   is array (9 downto 0) of std_logic_vector(27 downto 0);
    type tD29_x10   is array (9 downto 0) of std_logic_vector(28 downto 0);
    type tD30_x10   is array (9 downto 0) of std_logic_vector(29 downto 0);
    type tD31_x10   is array (9 downto 0) of std_logic_vector(30 downto 0);
    type tD32_x10   is array (9 downto 0) of std_logic_vector(31 downto 0);

--  -----------------------------------------------------------------------------
--  -- x12
--  -----------------------------------------------------------------------------
    type tD1_x12    is array (11 downto 0) of std_logic;
    type tD2_x12    is array (11 downto 0) of std_logic_vector(1 downto 0);
    type tD3_x12    is array (11 downto 0) of std_logic_vector(2 downto 0);
    type tD4_x12    is array (11 downto 0) of std_logic_vector(3 downto 0);
    type tD5_x12    is array (11 downto 0) of std_logic_vector(4 downto 0);
    type tD6_x12    is array (11 downto 0) of std_logic_vector(5 downto 0);
    type tD7_x12    is array (11 downto 0) of std_logic_vector(6 downto 0);
    type tD8_x12    is array (11 downto 0) of std_logic_vector(7 downto 0);
    type tD9_x12    is array (11 downto 0) of std_logic_vector(8 downto 0);
    type tD10_x12   is array (11 downto 0) of std_logic_vector(9 downto 0);
    type tD11_x12   is array (11 downto 0) of std_logic_vector(10 downto 0);
    type tD12_x12   is array (11 downto 0) of std_logic_vector(11 downto 0);
    type tD13_x12   is array (11 downto 0) of std_logic_vector(12 downto 0);
    type tD14_x12   is array (11 downto 0) of std_logic_vector(13 downto 0);
    type tD15_x12   is array (11 downto 0) of std_logic_vector(14 downto 0);
    type tD16_x12   is array (11 downto 0) of std_logic_vector(15 downto 0);
    type tD17_x12   is array (11 downto 0) of std_logic_vector(16 downto 0);
    type tD18_x12   is array (11 downto 0) of std_logic_vector(17 downto 0);
    type tD19_x12   is array (11 downto 0) of std_logic_vector(18 downto 0);
    type tD20_x12   is array (11 downto 0) of std_logic_vector(19 downto 0);
    type tD21_x12   is array (11 downto 0) of std_logic_vector(20 downto 0);
    type tD22_x12   is array (11 downto 0) of std_logic_vector(21 downto 0);
    type tD23_x12   is array (11 downto 0) of std_logic_vector(22 downto 0);
    type tD24_x12   is array (11 downto 0) of std_logic_vector(23 downto 0);
    type tD25_x12   is array (11 downto 0) of std_logic_vector(24 downto 0);
    type tD26_x12   is array (11 downto 0) of std_logic_vector(25 downto 0);
    type tD27_x12   is array (11 downto 0) of std_logic_vector(26 downto 0);
    type tD28_x12   is array (11 downto 0) of std_logic_vector(27 downto 0);
    type tD29_x12   is array (11 downto 0) of std_logic_vector(28 downto 0);
    type tD30_x12   is array (11 downto 0) of std_logic_vector(29 downto 0);
    type tD31_x12   is array (11 downto 0) of std_logic_vector(30 downto 0);
    type tD32_x12   is array (11 downto 0) of std_logic_vector(31 downto 0);
    type tD40_x12   is array (11 downto 0) of std_logic_vector(39 downto 0);
    
--  -----------------------------------------------------------------------------
--  -- x16
--  -----------------------------------------------------------------------------
    type tD1_x16    is array (15 downto 0) of std_logic;
    type tD2_x16    is array (15 downto 0) of std_logic_vector(1 downto 0);
    type tD3_x16    is array (15 downto 0) of std_logic_vector(2 downto 0);
    type tD4_x16    is array (15 downto 0) of std_logic_vector(3 downto 0);
    type tD5_x16    is array (15 downto 0) of std_logic_vector(4 downto 0);
    type tD6_x16    is array (15 downto 0) of std_logic_vector(5 downto 0);
    type tD7_x16    is array (15 downto 0) of std_logic_vector(6 downto 0);
    type tD8_x16    is array (15 downto 0) of std_logic_vector(7 downto 0);
    type tD9_x16    is array (15 downto 0) of std_logic_vector(8 downto 0);
    type tD10_x16   is array (15 downto 0) of std_logic_vector(9 downto 0);
    type tD11_x16   is array (15 downto 0) of std_logic_vector(10 downto 0);
    type tD12_x16   is array (15 downto 0) of std_logic_vector(11 downto 0);
    type tD13_x16   is array (15 downto 0) of std_logic_vector(12 downto 0);
    type tD14_x16   is array (15 downto 0) of std_logic_vector(13 downto 0);
    type tD15_x16   is array (15 downto 0) of std_logic_vector(14 downto 0);
    type tD16_x16   is array (15 downto 0) of std_logic_vector(15 downto 0);
    type tD17_x16   is array (15 downto 0) of std_logic_vector(16 downto 0);
    type tD18_x16   is array (15 downto 0) of std_logic_vector(17 downto 0);
    type tD19_x16   is array (15 downto 0) of std_logic_vector(18 downto 0);
    type tD20_x16   is array (15 downto 0) of std_logic_vector(19 downto 0);
    type tD21_x16   is array (15 downto 0) of std_logic_vector(20 downto 0);
    type tD22_x16   is array (15 downto 0) of std_logic_vector(21 downto 0);
    type tD23_x16   is array (15 downto 0) of std_logic_vector(22 downto 0);
    type tD24_x16   is array (15 downto 0) of std_logic_vector(23 downto 0);
    type tD25_x16   is array (15 downto 0) of std_logic_vector(24 downto 0);
    type tD26_x16   is array (15 downto 0) of std_logic_vector(25 downto 0);
    type tD27_x16   is array (15 downto 0) of std_logic_vector(26 downto 0);
    type tD28_x16   is array (15 downto 0) of std_logic_vector(27 downto 0);
    type tD29_x16   is array (15 downto 0) of std_logic_vector(28 downto 0);
    type tD30_x16   is array (15 downto 0) of std_logic_vector(29 downto 0);
    type tD31_x16   is array (15 downto 0) of std_logic_vector(30 downto 0);
    type tD32_x16   is array (15 downto 0) of std_logic_vector(31 downto 0);
    type tD48_x16   is array (15 downto 0) of std_logic_vector(47 downto 0);
    type tD64_x16   is array (15 downto 0) of std_logic_vector(63 downto 0);
    type tD96_x16   is array (15 downto 0) of std_logic_vector(95 downto 0);
    type tD128_x16  is array (15 downto 0) of std_logic_vector(127 downto 0);
    type tD256_x16  is array (15 downto 0) of std_logic_vector(255 downto 0);
    type tD512_x16  is array (15 downto 0) of std_logic_vector(511 downto 0);
    
--  -----------------------------------------------------------------------------
--  -- x32
--  -----------------------------------------------------------------------------
    type tD1_x32    is array (31 downto 0) of std_logic;
    type tD2_x32    is array (31 downto 0) of std_logic_vector(1 downto 0);
    type tD3_x32    is array (31 downto 0) of std_logic_vector(2 downto 0);
    type tD4_x32    is array (31 downto 0) of std_logic_vector(3 downto 0);
    type tD5_x32    is array (31 downto 0) of std_logic_vector(4 downto 0);
    type tD6_x32    is array (31 downto 0) of std_logic_vector(5 downto 0);
    type tD7_x32    is array (31 downto 0) of std_logic_vector(6 downto 0);
    type tD8_x32    is array (31 downto 0) of std_logic_vector(7 downto 0);
    type tD9_x32    is array (31 downto 0) of std_logic_vector(8 downto 0);
    type tD10_x32   is array (31 downto 0) of std_logic_vector(9 downto 0);
    type tD11_x32   is array (31 downto 0) of std_logic_vector(10 downto 0);
    type tD12_x32   is array (31 downto 0) of std_logic_vector(11 downto 0);
    type tD13_x32   is array (31 downto 0) of std_logic_vector(12 downto 0);
    type tD14_x32   is array (31 downto 0) of std_logic_vector(13 downto 0);
    type tD15_x32   is array (31 downto 0) of std_logic_vector(14 downto 0);
    type tD16_x32   is array (31 downto 0) of std_logic_vector(15 downto 0);
    type tD17_x32   is array (31 downto 0) of std_logic_vector(16 downto 0);
    type tD18_x32   is array (31 downto 0) of std_logic_vector(17 downto 0);
    type tD19_x32   is array (31 downto 0) of std_logic_vector(18 downto 0);
    type tD20_x32   is array (31 downto 0) of std_logic_vector(19 downto 0);
    type tD21_x32   is array (31 downto 0) of std_logic_vector(20 downto 0);
    type tD22_x32   is array (31 downto 0) of std_logic_vector(21 downto 0);
    type tD23_x32   is array (31 downto 0) of std_logic_vector(22 downto 0);
    type tD24_x32   is array (31 downto 0) of std_logic_vector(23 downto 0);
    type tD25_x32   is array (31 downto 0) of std_logic_vector(24 downto 0);
    type tD26_x32   is array (31 downto 0) of std_logic_vector(25 downto 0);
    type tD27_x32   is array (31 downto 0) of std_logic_vector(26 downto 0);
    type tD28_x32   is array (31 downto 0) of std_logic_vector(27 downto 0);
    type tD29_x32   is array (31 downto 0) of std_logic_vector(28 downto 0);
    type tD30_x32   is array (31 downto 0) of std_logic_vector(29 downto 0);
    type tD31_x32   is array (31 downto 0) of std_logic_vector(30 downto 0);
    type tD32_x32   is array (31 downto 0) of std_logic_vector(31 downto 0);
    type tD48_x32   is array (31 downto 0) of std_logic_vector(47 downto 0);
    type tD96_x32   is array (31 downto 0) of std_logic_vector(95 downto 0);
    type tD99_x32   is array (31 downto 0) of std_logic_vector(98 downto 0);
    type tD128_x32  is array (31 downto 0) of std_logic_vector(127 downto 0);
    
--  -----------------------------------------------------------------------------
--  -- x64
--  -----------------------------------------------------------------------------
    type tD1_x64    is array (63 downto 0) of std_logic;
    type tD2_x64    is array (63 downto 0) of std_logic_vector(1 downto 0);
    type tD3_x64    is array (63 downto 0) of std_logic_vector(2 downto 0);
    type tD4_x64    is array (63 downto 0) of std_logic_vector(3 downto 0);
    type tD5_x64    is array (63 downto 0) of std_logic_vector(4 downto 0);
    type tD6_x64    is array (63 downto 0) of std_logic_vector(5 downto 0);
    type tD7_x64    is array (63 downto 0) of std_logic_vector(6 downto 0);
    type tD8_x64    is array (63 downto 0) of std_logic_vector(7 downto 0);
    type tD9_x64    is array (63 downto 0) of std_logic_vector(8 downto 0);
    type tD10_x64   is array (63 downto 0) of std_logic_vector(9 downto 0);
    type tD11_x64   is array (63 downto 0) of std_logic_vector(10 downto 0);
    type tD12_x64   is array (63 downto 0) of std_logic_vector(11 downto 0);
    type tD13_x64   is array (63 downto 0) of std_logic_vector(12 downto 0);
    type tD14_x64   is array (63 downto 0) of std_logic_vector(13 downto 0);
    type tD15_x64   is array (63 downto 0) of std_logic_vector(14 downto 0);
    type tD16_x64   is array (63 downto 0) of std_logic_vector(15 downto 0);
    type tD17_x64   is array (63 downto 0) of std_logic_vector(16 downto 0);
    type tD18_x64   is array (63 downto 0) of std_logic_vector(17 downto 0);
    type tD19_x64   is array (63 downto 0) of std_logic_vector(18 downto 0);
    type tD20_x64   is array (63 downto 0) of std_logic_vector(19 downto 0);
    type tD21_x64   is array (63 downto 0) of std_logic_vector(20 downto 0);
    type tD22_x64   is array (63 downto 0) of std_logic_vector(21 downto 0);
    type tD23_x64   is array (63 downto 0) of std_logic_vector(22 downto 0);
    type tD24_x64   is array (63 downto 0) of std_logic_vector(23 downto 0);
    type tD25_x64   is array (63 downto 0) of std_logic_vector(24 downto 0);
    type tD26_x64   is array (63 downto 0) of std_logic_vector(25 downto 0);
    type tD27_x64   is array (63 downto 0) of std_logic_vector(26 downto 0);
    type tD28_x64   is array (63 downto 0) of std_logic_vector(27 downto 0);
    type tD29_x64   is array (63 downto 0) of std_logic_vector(28 downto 0);
    type tD30_x64   is array (63 downto 0) of std_logic_vector(29 downto 0);
    type tD31_x64   is array (63 downto 0) of std_logic_vector(30 downto 0);
    type tD32_x64   is array (63 downto 0) of std_logic_vector(31 downto 0);
    type tD96_x64   is array (63 downto 0) of std_logic_vector(95 downto 0);
    type tD99_x64   is array (63 downto 0) of std_logic_vector(98 downto 0);
    type tD128_x64  is array (63 downto 0) of std_logic_vector(127 downto 0);
--  -----------------------------------------------------------------------------
--  -- Three Dimensional 
--  -----------------------------------------------------------------------------
    type tD24_x16_x4 is array (3 downto 0) of tD24_x16;
    type tD24_x16_x8 is array (7 downto 0) of tD24_x16;
    type tD6_x16_x16 is array (15 downto 0)of tD6_x16;
    
end array_data_pkg;