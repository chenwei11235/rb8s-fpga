--*******************************************************************************************************************
-- Description:
--      
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2021/02/05  WJX         Initial version
--*******************************************************************************************************************
library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;
use IEEE.NUMERIC_STD.ALL;
library UNISIM;
use UNISIM.VComponents.all;

entity color_diff_cal is
port (
    iVID_CLK        :   in      std_logic;
    iVID_CE         :   in      std_logic;
    iVID_FVH_MARK   :   in      std_logic_vector(2 downto 0);
    iVID_G_MARK     :   in      std_logic_vector(11 downto 0);
    iVID_B_MARK     :   in      std_logic_vector(11 downto 0);
    iVID_R_MARK     :   in      std_logic_vector(11 downto 0);
    iVID_Y_MARK     :   in      std_logic_vector(11 downto 0);
    iVID_YSDR_MARK  :   in      std_logic_vector(11 downto 0);
    
    oVID_CE         :   out     std_logic;
    oVID_FVH_TMO    :   out     std_logic_vector(2 downto 0);
    oVID_CB_TMO     :   out     std_logic_vector(15 downto 0);
    oVID_CR_TMO     :   out     std_logic_vector(15 downto 0);
    oVID_Y_TMO      :   out     std_logic_vector(15 downto 0)
);
end color_diff_cal;

architecture Behavioral of color_diff_cal is
    
    signal  iVID_CE_d1         :   std_logic;
    signal  iVID_CE_d2         :   std_logic;
    signal  iVID_CE_d3         :   std_logic;
    signal  iVID_CE_d4         :   std_logic;
    signal  iVID_CE_d5         :   std_logic;
    signal  iVID_CE_d6         :   std_logic;
    signal  iVID_CE_d7         :   std_logic;
    signal  iVID_CE_d8         :   std_logic;
    signal  iVID_CE_d9         :   std_logic;
    signal  iVID_CE_d10        :   std_logic;
    
    signal  lut_ram_raddr      :   std_logic_vector(11 downto 0);
    signal  lut_ram_rdata      :   std_logic_vector(15 downto 0);
    
    signal  sign_g_mark        :   std_logic_vector(15 downto 0);
    signal  sign_b_mark        :   std_logic_vector(15 downto 0);
    signal  sign_r_mark        :   std_logic_vector(15 downto 0);
    signal  sign_y_mark        :   std_logic_vector(15 downto 0);

    signal  sign_ysdr_mark     :   std_logic_vector(15 downto 0);
    signal  sign_ysdr_mark_d1  :   std_logic_vector(15 downto 0);
    signal  sign_ysdr_mark_d2  :   std_logic_vector(15 downto 0);
    signal  sign_ysdr_mark_d3  :   std_logic_vector(15 downto 0);
    signal  sign_ysdr_mark_d4  :   std_logic_vector(15 downto 0);
    signal  sign_ysdr_mark_d5  :   std_logic_vector(15 downto 0);
    signal  sign_ysdr_mark_d6  :   std_logic_vector(15 downto 0);
    signal  sign_ysdr_mark_d7  :   std_logic_vector(15 downto 0);
    signal  sign_ysdr_mark_d8  :   std_logic_vector(15 downto 0);
    signal  sign_ysdr_mark_d9  :   std_logic_vector(15 downto 0);
    signal  sign_ysdr_mark_d10 :   std_logic_vector(15 downto 0);

    signal  b_minu_y_ceof      :   std_logic_vector(15 downto 0);
    signal  r_minu_y_ceof      :   std_logic_vector(15 downto 0);

    signal  b_minu_y_u         :   std_logic_vector(15 downto 0);
    signal  r_minu_y_u         :   std_logic_vector(15 downto 0);
    signal  b_minu_y_u_d1      :   std_logic_vector(15 downto 0);
    signal  r_minu_y_u_d1      :   std_logic_vector(15 downto 0);
    signal  b_minu_y_u_d2      :   std_logic_vector(15 downto 0);
    signal  r_minu_y_u_d2      :   std_logic_vector(15 downto 0);
    signal  b_minu_y_u_d3      :   std_logic_vector(15 downto 0);
    signal  r_minu_y_u_d3      :   std_logic_vector(15 downto 0);
    
    signal  by_multi_ceof      :   std_logic_vector(31 downto 0);
    signal  by_multi_ceof_d1   :   std_logic_vector(31 downto 0);
    signal  ry_multi_ceof      :   std_logic_vector(31 downto 0);
    signal  ry_multi_ceof_d1   :   std_logic_vector(31 downto 0);
    
    signal  by_multi_clip      :   std_logic_vector(15 downto 0);
    signal  ry_multi_clip      :   std_logic_vector(15 downto 0);
    
    signal  fvh_mark_d1        :   std_logic_vector(2 downto 0);
    signal  fvh_mark_d2        :   std_logic_vector(2 downto 0);
    signal  fvh_mark_d3        :   std_logic_vector(2 downto 0);
    signal  fvh_mark_d4        :   std_logic_vector(2 downto 0);
    signal  fvh_mark_d5        :   std_logic_vector(2 downto 0);
    signal  fvh_mark_d6        :   std_logic_vector(2 downto 0);
    signal  fvh_mark_d7        :   std_logic_vector(2 downto 0);
    signal  fvh_mark_d8        :   std_logic_vector(2 downto 0);
    signal  fvh_mark_d9        :   std_logic_vector(2 downto 0);
    signal  fvh_mark_d10       :   std_logic_vector(2 downto 0);
                            
    signal  b_minu_y_p0n1      :   std_logic;
    signal  r_minu_y_p0n1      :   std_logic;
    signal  b_minu_y_p0n1_d1   :   std_logic;
    signal  r_minu_y_p0n1_d1   :   std_logic;
    signal  b_minu_y_p0n1_d2   :   std_logic;
    signal  r_minu_y_p0n1_d2   :   std_logic;
    signal  b_minu_y_p0n1_d3   :   std_logic;
    signal  r_minu_y_p0n1_d3   :   std_logic;
    signal  r_minu_y_p0n1_d4   :   std_logic;
    signal  b_minu_y_p0n1_d4   :   std_logic;
    signal  r_minu_y_p0n1_d5   :   std_logic;
    signal  b_minu_y_p0n1_d5   :   std_logic;
    signal  r_minu_y_p0n1_d6   :   std_logic;
    signal  b_minu_y_p0n1_d6   :   std_logic;
    signal  r_minu_y_p0n1_d7   :   std_logic;
    signal  b_minu_y_p0n1_d7   :   std_logic;
    signal  r_minu_y_p0n1_d8   :   std_logic;
    signal  b_minu_y_p0n1_d8   :   std_logic;
    signal  r_minu_y_p0n1_d9   :   std_logic;
    signal  b_minu_y_p0n1_d9   :   std_logic;

    signal  by_multiplier      :   std_logic_vector(31 downto 0);
    signal  ry_multiplier      :   std_logic_vector(31 downto 0);
    signal  by_multiplier_d1   :   std_logic_vector(31 downto 0);
    signal  ry_multiplier_d1   :   std_logic_vector(31 downto 0);
    signal  by_multiplier_d2   :   std_logic_vector(31 downto 0);
    signal  ry_multiplier_d2   :   std_logic_vector(31 downto 0);
    signal  by_multiplier_d3   :   std_logic_vector(31 downto 0);
    signal  ry_multiplier_d3   :   std_logic_vector(31 downto 0);
    signal  color_cb_tmo_p0n1   :   std_logic;
    signal  color_cr_tmo_p0n1   :   std_logic;
    signal  color_cb_tmo_p0n1_d1:   std_logic;
    signal  color_cr_tmo_p0n1_d1:   std_logic;

    signal  color_cb_tmo        :   std_logic_vector(15 downto 0);
    signal  color_cr_tmo        :   std_logic_vector(15 downto 0);
    signal  color_y_tmo         :   std_logic_vector(15 downto 0);
    signal  max_value           :   std_logic_vector(31 downto 0);
    signal  max_value_mux       :   std_logic_vector(31 downto 0);
    signal  max_value_ceof      :   std_logic_vector(15 downto 0);
    
    signal  color_cb_p0n1       :   std_logic;
    signal  color_cr_p0n1       :   std_logic;
    signal  color_tmo_fvh       :   std_logic_vector(2 downto 0);
    signal  color_tmo_ce        :   std_logic;

    signal  ysdr_div_y_coef     :   std_logic_vector(15 downto 0);
    signal  ysdr_div_y_coef_d1  :   std_logic_vector(15 downto 0);
    signal  ysdr_div_y_coef_d2  :   std_logic_vector(15 downto 0);
    signal  ysdr_div_y_coef_d3  :   std_logic_vector(15 downto 0);
    
    COMPONENT mult_16x16
    PORT (
        CLK : IN STD_LOGIC;
        A   : IN STD_LOGIC_VECTOR(15 DOWNTO 0);
        B   : IN STD_LOGIC_VECTOR(15 DOWNTO 0);
        P   : OUT STD_LOGIC_VECTOR(31 DOWNTO 0)
    );
    END COMPONENT;
    
    COMPONENT ysdr_div_y_lut
    PORT (
        clka  : IN  STD_LOGIC;
        ena   : IN  STD_LOGIC;
        addra : IN  STD_LOGIC_VECTOR(11 DOWNTO 0);
        douta : OUT STD_LOGIC_VECTOR(15 DOWNTO 0)
    );
    END COMPONENT;

begin
    
    b_minu_y_ceof   <= x"0" & x"7BB";   --  12bit fraction
    r_minu_y_ceof   <= x"0" & x"9DD";   --  12bit fraction
    max_value_ceof  <= x"0" & x"19A";   --  12bit fraction
    
    sign_g_mark     <= x"0" & iVID_G_MARK;
    sign_b_mark     <= x"0" & iVID_B_MARK;
    sign_r_mark     <= x"0" & iVID_R_MARK;
    sign_y_mark     <= x"0" & iVID_Y_MARK;
    sign_ysdr_mark  <= x"0" & iVID_YSDR_MARK;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            iVID_CE_d1          <= iVID_CE;
            iVID_CE_d2          <= iVID_CE_d1;
            iVID_CE_d3          <= iVID_CE_d2;
            iVID_CE_d4          <= iVID_CE_d3;
            
            fvh_mark_d1         <= iVID_FVH_MARK;
            fvh_mark_d2         <= fvh_mark_d1;
            fvh_mark_d3         <= fvh_mark_d2;
            fvh_mark_d4         <= fvh_mark_d3;
            
            sign_ysdr_mark_d1   <= sign_ysdr_mark;
            sign_ysdr_mark_d2   <= sign_ysdr_mark_d1;
            sign_ysdr_mark_d3   <= sign_ysdr_mark_d2;
            sign_ysdr_mark_d4   <= sign_ysdr_mark_d3;
            
            lut_ram_raddr       <= iVID_Y_MARK;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            ysdr_div_y_coef <= lut_ram_rdata;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if(sign_b_mark >= sign_y_mark) then
                b_minu_y_p0n1   <= '0';
                b_minu_y_u      <= sign_b_mark - sign_y_mark;
            else
                b_minu_y_p0n1   <= '1';
                b_minu_y_u      <= sign_y_mark - sign_b_mark;
            end if;
            if(sign_r_mark >= sign_y_mark) then
                r_minu_y_p0n1   <= '0';
                r_minu_y_u      <= sign_r_mark - sign_y_mark;
            else
                r_minu_y_p0n1   <= '1';
                r_minu_y_u      <= sign_y_mark - sign_r_mark;
            end if;
        end if;
    end process;
        
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            r_minu_y_p0n1_d1 <= r_minu_y_p0n1;
            r_minu_y_p0n1_d2 <= r_minu_y_p0n1_d1;
            r_minu_y_p0n1_d3 <= r_minu_y_p0n1_d2;
            
            b_minu_y_p0n1_d1 <= b_minu_y_p0n1;
            b_minu_y_p0n1_d2 <= b_minu_y_p0n1_d1;
            b_minu_y_p0n1_d3 <= b_minu_y_p0n1_d2;
            
            r_minu_y_u_d1    <= r_minu_y_u;
            r_minu_y_u_d2    <= r_minu_y_u_d1;
            r_minu_y_u_d3    <= r_minu_y_u_d2;
            
            b_minu_y_u_d1    <= b_minu_y_u;
            b_minu_y_u_d2    <= b_minu_y_u_d1;
            b_minu_y_u_d3    <= b_minu_y_u_d2;
        end if;
    end process;
    
    b_minu_y_inst : mult_16x16
    PORT MAP (
        CLK     => iVID_CLK,
        A       => b_minu_y_ceof,
        B       => b_minu_y_u,
        P       => by_multi_ceof
    );
    
    r_minu_y_inst : mult_16x16
    PORT MAP (
        CLK     => iVID_CLK,
        A       => r_minu_y_ceof,
        B       => r_minu_y_u,
        P       => ry_multi_ceof
    );
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            by_multi_ceof_d1 <= by_multi_ceof;
            ry_multi_ceof_d1 <= ry_multi_ceof;
        end if;
    end process;
    
    -----------------------------------------
    --  align
    -----------------------------------------
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            iVID_CE_d5          <= iVID_CE_d4;
            fvh_mark_d5         <= fvh_mark_d4;
            ysdr_div_y_coef_d1  <= ysdr_div_y_coef;
            sign_ysdr_mark_d5   <= sign_ysdr_mark_d4;
            by_multi_clip       <= by_multi_ceof_d1(27 downto 12);
            ry_multi_clip       <= ry_multi_ceof_d1(27 downto 12);
            r_minu_y_p0n1_d4    <= r_minu_y_p0n1_d3;
            b_minu_y_p0n1_d4    <= b_minu_y_p0n1_d3;
        end if;
    end process;
    
    by_multi_clip_inst : mult_16x16
    PORT MAP (
        CLK     => iVID_CLK,
        A       => ysdr_div_y_coef_d1,
        B       => by_multi_clip,
        P       => by_multiplier
    );
    
    ry_multi_clip_inst : mult_16x16
    PORT MAP (
        CLK     => iVID_CLK,
        A       => ysdr_div_y_coef_d1,
        B       => ry_multi_clip,
        P       => ry_multiplier
    );
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            iVID_CE_d6          <= iVID_CE_d5;
            iVID_CE_d7          <= iVID_CE_d6;          --  CE
            
            fvh_mark_d6         <= fvh_mark_d5;
            fvh_mark_d7         <= fvh_mark_d6;         --  FVH
            
            sign_ysdr_mark_d6   <= sign_ysdr_mark_d5;   
            sign_ysdr_mark_d7   <= sign_ysdr_mark_d6;   --  YSDR
            
            r_minu_y_p0n1_d5    <= r_minu_y_p0n1_d4;
            r_minu_y_p0n1_d6    <= r_minu_y_p0n1_d5;    --  R - Y SIGN
            
            b_minu_y_p0n1_d5    <= b_minu_y_p0n1_d4;
            b_minu_y_p0n1_d6    <= b_minu_y_p0n1_d5;    --  B - Y SIGN

        end if;
    end process;

    -----------------------------------------
    --  TMO
    -----------------------------------------
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            iVID_CE_d8          <= iVID_CE_d7;
            iVID_CE_d9          <= iVID_CE_d8;
            
            fvh_mark_d8         <= fvh_mark_d7;
            fvh_mark_d9         <= fvh_mark_d8;
            
            sign_ysdr_mark_d8   <= sign_ysdr_mark_d7;
            sign_ysdr_mark_d9   <= sign_ysdr_mark_d8;
            
            r_minu_y_p0n1_d7    <= r_minu_y_p0n1_d6;
            r_minu_y_p0n1_d8    <= r_minu_y_p0n1_d7;
            
            b_minu_y_p0n1_d7    <= b_minu_y_p0n1_d6;
            b_minu_y_p0n1_d8    <= b_minu_y_p0n1_d7;
            
            ry_multiplier_d1    <= ry_multiplier;
            ry_multiplier_d2    <= ry_multiplier_d1;
            
            by_multiplier_d1    <= by_multiplier;
            by_multiplier_d2    <= by_multiplier_d1;
        end if;
    end process;

    max_value_coef_inst : mult_16x16
    PORT MAP (
        CLK     => iVID_CLK,
        A       => max_value_ceof,
        B       => ry_multiplier(27 downto 12),
        P       => max_value
    );
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if(r_minu_y_p0n1_d8='1') then
                max_value_mux <= (others=>'0');
            else
                max_value_mux <= max_value;
            end if;

            iVID_CE_d10         <= iVID_CE_d9;
            fvh_mark_d10        <= fvh_mark_d9;
            sign_ysdr_mark_d10  <= sign_ysdr_mark_d9;
            r_minu_y_p0n1_d9    <= r_minu_y_p0n1_d8;
            b_minu_y_p0n1_d9    <= b_minu_y_p0n1_d8;
            ry_multiplier_d3    <= ry_multiplier_d2;
            by_multiplier_d3    <= by_multiplier_d2;
        end if;
    end process;

    --  max_value is 24bit fraction
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            color_cb_tmo    <= by_multiplier_d3(27 downto 12);
            color_cr_tmo    <= ry_multiplier_d3(27 downto 12);
            color_cb_p0n1   <= b_minu_y_p0n1_d9;
            color_cr_p0n1   <= r_minu_y_p0n1_d9;
            color_y_tmo     <= sign_ysdr_mark_d10 - max_value_mux(27 downto 12);
            color_tmo_fvh   <= fvh_mark_d10;
            color_tmo_ce    <= iVID_CE_d10;
        end if;
    end process;
    
    oVID_CE         <= color_tmo_ce;
    oVID_FVH_TMO    <= color_tmo_fvh;
    oVID_CB_TMO     <= color_cb_p0n1 & color_cb_tmo(14 downto 0);    -- 1bit signed and 3bit integer and 12bit fraction
    oVID_CR_TMO     <= color_cr_p0n1 & color_cr_tmo(14 downto 0);    -- 1bit signed and 3bit integer and 12bit fraction
    oVID_Y_TMO      <= color_y_tmo;                                  -- 1bit signed and 3bit integer and 12bit fraction
    
    ysdr_div_y_lut_inst : ysdr_div_y_lut
    PORT MAP (
        clka    => iVID_CLK,
        ena     => '1',
        addra   => lut_ram_raddr,
        douta   => lut_ram_rdata
    );

end Behavioral;

