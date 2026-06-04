library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

package ATC_Gen_pkg is

    ---------------------------------------------
    -- Deccoder control & feedback
    ---------------------------------------------
    type tTimeCode is record    
        
        Units_of_frames        : std_logic_vector(3 downto 0);
        Tenths_of_frames       : std_logic_vector(1 downto 0);
        Units_of_seconds       : std_logic_vector(3 downto 0);
        Tenths_of_seconds      : std_logic_vector(2 downto 0);
        Units_of_minutes       : std_logic_vector(3 downto 0);
        Tenths_of_minutes      : std_logic_vector(2 downto 0);
        Units_of_hours         : std_logic_vector(3 downto 0);
        Tenths_of_hours        : std_logic_vector(1 downto 0);

        First_Binary_Group     : std_logic_vector(3 downto 0);
        Second_Binary_Group    : std_logic_vector(3 downto 0);
        Third_Binary_Group     : std_logic_vector(3 downto 0);
        Fourth_Binary_Group    : std_logic_vector(3 downto 0);
        Fifth_Binary_Group     : std_logic_vector(3 downto 0);
        Sixth_Binary_Group     : std_logic_vector(3 downto 0);
        Seventh_Binary_Group   : std_logic_vector(3 downto 0);
        Eighth_Binary_Group    : std_logic_vector(3 downto 0);
        
    end record;
 
    type tTimeCode_Ext is record
        tc          : tTimeCode;
        flag        : std_logic_vector(2 downto 0);     --Polarity correction, Color frame flag, Drop frame flag
        bgf         : std_logic_vector(2 downto 0);     --Binary group flag BGF2,BGF1,BGF0
        dbb1        : std_logic_vector(7 downto 0);
        dbb2        : std_logic_vector(7 downto 0);
    end record;
 
    TYPE FSM_STATE IS  (IDLE,WDFIFO,WPFIFO,OVERFLOW); 
    
    type tTimeCode_Ext_x16 is array(0 to 15) of tTimeCode_Ext;
end;
 
 
