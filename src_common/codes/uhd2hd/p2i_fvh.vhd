--*******************************************************************************************************************
-- Description:
--      convert 1080p to 1080i/2 (eg, 1080p/25 -> 1080i/25, rather than 1080i/50)
--      extract odd lines in progressive active video for odd field, even lines for even field
--      
--      The usage of iSQD_MODE='1'
--      When the input signal is 1080p converted from Quad Link SQD, the line number is in the following order:
--          line number in timing:   L42, L43,  L44, L45,  L46, L47, ...,  L1118, L1119, L1120, L1121
--          line in picture content: L1,  L541, L2,  L542, L3,  L543, ... ,L539,  L1079, L540,  L1080      
--      Therefore, when coverting to the odd field of 1080i, it is necessary to capture the odd line in picture content,
--      equivalent to the timing lines L42, L43, L46, L47, ... , L1118, L1119.
--      Similarly, for converting to even field, it should capture the timing lines L44, L45, L48, L49, ..., L1120, L1121
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2019/01/14  ZK          Initial version
--  1.2     2019/02/23  ZK          Add one VANC line at end of field 1 to make the format completely correct
--  1.3     2019/02/24  ZK          Add SQD mode   
--  1.4     2025/05/27  CW          Add fvh output 
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.smpte_4k_pkg.all;
use work.array_data_pkg.all;

entity p2i_fvh is
port (
    iP2I_EN     : in    std_logic;
    iVID_CLK    : in    std_logic;
    iVID_CLK_EN : in    std_logic;
    iVID_DIN    : in    std_logic_vector(19 downto 0);
    iVID_FVH    : in   std_logic_vector(2 downto 0);  
    iVID_STD    : in   std_logic_vector(8 downto 0);
      
    oVID_CLK_EN : out   std_logic;
    oVID_DOUT   : out   std_logic_vector(19 downto 0);
    oVID_FVH    : out   std_logic_vector(2 downto 0);  
    oVID_STD    : out   std_logic_vector(8 downto 0)
  
);
end p2i_fvh;

architecture RTL of p2i_fvh is

    signal conv_en          : std_logic;

    signal field_gen        : std_logic;
        
    signal v_dly            : std_logic_vector(2 downto 0);
    signal v_fall           : std_logic;
    signal v_rise           : std_logic;
    signal h_dly            : std_logic_vector(4 downto 0);
    signal h_rise           : std_logic;
    signal h_rise_d1           : std_logic;
    
    signal h_out_dly            : std_logic_vector(4 downto 0);
    signal h_out_rise           : std_logic;

    signal odd_even_gen,odd_even           : std_logic;
    signal v_blank_gen,v_blank          : std_logic;


    signal vid_in_dly1      : std_logic_vector(19 downto 0);
    signal vid_in_dly2      : std_logic_vector(19 downto 0);
    signal vid_in_dly3      : std_logic_vector(19 downto 0);

    signal vcnt_top         : std_logic;
    signal vcnt_1080p       : std_logic_vector(10 downto 0);
    signal vcnt_1080p_2frame       : std_logic_vector(11 downto 0);
        
    signal vcnt_1080p_start : std_logic;
    signal vcnt_1080p_start_d:std_logic;
    signal vcnt_1080p_end   : std_logic;
    signal trs_f_1080i      : std_logic;
    signal trs_f_1080i_d      : std_logic;
    signal vid_line_en      : std_logic;
    signal vid_line_en_dly1 : std_logic;
    signal vid_line_en_dly2 : std_logic;
    signal vid_line_en_2frame   : std_logic;
    signal vid_dout         : std_logic_vector(19 downto 0);
    signal vid_fvh         : std_logic_vector(2 downto 0);


    signal full,empty,wr_en,rd_en      : std_logic;
    signal fifo_din, fifo_dout,fifo_dout_dly     : std_logic_vector(22 downto 0);
    signal fifo_rst  : std_logic;
    signal rd_data_count    : STD_LOGIC_VECTOR(10 DOWNTO 0);
    signal wr_data_count    : STD_LOGIC_VECTOR(10 DOWNTO 0);
    signal rd_en_count      : STD_LOGIC_VECTOR(10 DOWNTO 0);
    
    signal fvh_dly,clk_half_ce_dly          : std_logic_vector(2 downto 0);
    signal clk_half_reg,clk_half_ce          : std_logic;
   
    signal  std_in          : std_logic_vector(8 downto 0);
    signal  std_in_diff          : std_logic;
    signal  std_in_dly1          : std_logic_vector(8 downto 0);
    signal  std_in_dly2          : std_logic_vector(8 downto 0);
    signal  std_out         : std_logic_vector(8 downto 0);    



    
--    attribute keep : string;       -- 声明keep属性类型
--    attribute keep of conv_en, v_dly, v_fall, h_dly, h_rise,h_rise_d1: signal is "true";  -- 应用属性到信号
--    attribute keep of vcnt_top, vcnt_1080p : signal is "true";  -- 应用属性到信号
--    attribute keep of vcnt_1080p_start, vcnt_1080p_start_d, vcnt_1080p_end: signal is "true";  -- 应用属性到信号
--    attribute keep of trs_f_1080i, vid_line_en,vid_dout,vid_fvh,vid_line_en_dly1,vid_line_en_dly2,vid_line_en_2frame: signal is "true";  -- 应用属性到信号
--    attribute keep of full,empty,wr_en,rd_en,fifo_rst: signal is "true";  -- 应用属性到信号
--    attribute keep of fifo_din, fifo_dout,wr_data_count,rd_data_count,rd_en_count,clk_half_reg,clk_half_ce,clk_half_ce_dly,fvh_dly: signal is "true";  -- 应用属性到信号
--    attribute keep of h_out_rise,vcnt_1080p_2frame,odd_even_gen,v_blank_gen  : signal is "true";



COMPONENT fifo_generator_1
  PORT (
    rst : IN STD_LOGIC;
    wr_clk : IN STD_LOGIC;
    rd_clk : IN STD_LOGIC;
    din : IN STD_LOGIC_VECTOR(22 DOWNTO 0);
    wr_en : IN STD_LOGIC;
    rd_en : IN STD_LOGIC;
    dout : OUT STD_LOGIC_VECTOR(22 DOWNTO 0);
    full : OUT STD_LOGIC;
    empty : OUT STD_LOGIC;
    rd_data_count : OUT STD_LOGIC_VECTOR(10 DOWNTO 0);
    wr_data_count : OUT STD_LOGIC_VECTOR(10 DOWNTO 0)
  );
END COMPONENT;
    
begin


    conv_en <= (not iVID_STD(4));--iP2I_EN and 
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                v_dly(0)       <= iVID_FVH(1);
                v_dly(2 downto 1)   <= v_dly(1 downto 0);
                
                h_dly(0)       <= iVID_FVH(0);
                h_dly(1)       <= h_dly(0);
                h_dly(2)       <= h_dly(1);
                h_dly(3)       <= h_dly(2);
                h_dly(4)       <= h_dly(3);

                if (iVID_DIN(19 downto 10) > "1111111000") then
                    vid_in_dly1(19 downto 10) <= "1111111000";
                elsif (iVID_DIN(19 downto 10) < "0000000100") then    
                    vid_in_dly1(19 downto 10) <= "0000000100";
                else 
                    vid_in_dly1(19 downto 12)  <= iVID_DIN(19 downto 12) + iVID_DIN(11);
                    vid_in_dly1(11 downto 10)  <= "00";
                end if;

                if (iVID_DIN(9 downto 0) > "1111111000") then
                    vid_in_dly1(9 downto 0) <= "1111111000";
                elsif (iVID_DIN(9 downto 0) < "0000000100") then    
                    vid_in_dly1(9 downto 0) <= "0000000100";
                else 
                    vid_in_dly1(9 downto 2)  <= iVID_DIN(9 downto 2) + iVID_DIN(1);
                    vid_in_dly1(1 downto 0)  <= "00";
                end if;
                
                        
                vid_in_dly2    <= vid_in_dly1;
                vid_in_dly3    <= vid_in_dly2;
              
            end if;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
        
            std_in_dly1 <= std_in;
            std_in_dly2 <= std_in_dly1;

            if (iVID_CLK_EN='1') then
                clk_half_reg   <= (not clk_half_reg);  
            else
                clk_half_reg   <= clk_half_reg;  
            end if;
        end if;
    end process;

    process(iVID_CLK)
      begin
          if (iVID_CLK'event and iVID_CLK='1') then
            clk_half_ce <= clk_half_reg and  iVID_CLK_EN;
            clk_half_ce_dly(0)  <= clk_half_ce;
            clk_half_ce_dly(1)  <= clk_half_ce_dly(0);
            clk_half_ce_dly(2)  <= clk_half_ce_dly(1);
          
        end if;
    end process;


    
    std_in_diff <= '0' when (std_in_dly2 = std_in_dly1) else '1';

    v_fall <= v_dly(1) and (not v_dly(0));
    v_rise <= v_dly(0) and (not v_dly(1));  
    
    h_rise <= h_dly(0) and (not h_dly(1));   
    h_rise_d1 <= h_dly(2) and (not h_dly(3));
      
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                if (v_fall='1') then
                    vcnt_1080p    <= conv_std_logic_vector(42,11);
                elsif (h_rise='1') then
                    if (vcnt_top='1') then
                        vcnt_1080p    <= conv_std_logic_vector(1,11);
                    else
                        vcnt_1080p    <= vcnt_1080p + '1';
                    end if;
                end if;
            end if;
        end if;
    end process;

    vcnt_top    <= '1' when vcnt_1080p = conv_std_logic_vector(1125,11) else '0';


    
   process(iVID_CLK)
   begin
       if (iVID_CLK'event and iVID_CLK='1') then
           if (iVID_CLK_EN='1') then
               if (trs_f_1080i='1' and vcnt_1080p = 1125 and h_rise = '1') then
                   vcnt_1080p_2frame    <= conv_std_logic_vector(1,12);
               elsif (h_rise ='1') then
                   vcnt_1080p_2frame    <= vcnt_1080p_2frame + '1';
               end if;
           end if;
       end if;
   end process;    
   

   odd_even <= '0' when (vcnt_1080p_2frame >= 2 and vcnt_1080p_2frame <= 1127) else '1';
   v_blank  <= '0' when (vcnt_1080p_2frame >= 42 and vcnt_1080p_2frame <= 1121) or (vcnt_1080p_2frame >=1167 and vcnt_1080p_2frame <= 2246) else '1';


   process(iVID_CLK)
   begin
       if (iVID_CLK'event and iVID_CLK='1') then
           if (iVID_CLK_EN='1') then
               odd_even_gen <= odd_even;
               v_blank_gen <= v_blank;
           end if;
       end if;
   end process;    



    
    vcnt_1080p_start    <= '1' when vcnt_1080p = conv_std_logic_vector(1,11) else '0';
    vcnt_1080p_end      <= '1' when vcnt_1080p = conv_std_logic_vector(1125,11) else '0';

    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                vcnt_1080p_start_d  <= vcnt_1080p_start;
                if (vcnt_1080p_start='1' and vcnt_1080p_start_d='0') then
                    trs_f_1080i <= (not trs_f_1080i);
                end if;
            end if;
        end if;
    end process;
    
  
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                vid_dout    <= vid_in_dly3;
                vid_fvh     <= odd_even_gen & v_blank_gen & h_dly(2);

                -- Active video starts from line 42
                if (vcnt_1080p_start='1') then      -- always ignore line 1
                    vid_line_en <= '0';
                elsif (vcnt_1080p(0)=trs_f_1080i) or                          -- normal 1080p signal
                      (vcnt_1080p_end='1' and trs_f_1080i='0') then             -- both mode, append one more VANC line at end of field 1  
                    vid_line_en <= '1';
                else
                    vid_line_en <= '0';
                end if;
                
                if (vcnt_1080p_2frame(0) = '0') then
                    vid_line_en_2frame <= '1';
                else
                    vid_line_en_2frame <= '0';
                end if;
                
                vid_line_en_dly1  <=  vid_line_en;
                vid_line_en_dly2  <=  vid_line_en_2frame;
            end if;
        end if;
    end process;



    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
    
                if (vid_line_en_dly2 = '0')then
                    rd_en_count <= "00000000000";
                else
                    rd_en_count <= rd_en_count+1;
                end if;
            end if;
        end if;
    end process;

       
    oVID_CLK_EN <= clk_half_ce when conv_en = '1' else iVID_CLK_EN;
    oVID_DOUT   <= fifo_dout(19 downto 0) when conv_en = '1' else iVID_DIN;
    oVID_FVH    <= fifo_dout(22 downto 20) when conv_en = '1' else iVID_FVH;


    fifo_rst <= h_rise and (not vid_line_en);--vcnt_1080p_start;-- 
    fifo_din <= vid_fvh & vid_dout;

    wr_en   <= iVID_CLK_EN and vid_line_en_dly2;
    rd_en   <= clk_half_ce  and (not empty);

p2i_fifo : fifo_generator_1
      PORT MAP (
        rst => '0',
        wr_clk => iVID_CLK,
        rd_clk => iVID_CLK,
        din => fifo_din,
        wr_en => wr_en,
        rd_en => rd_en,
        dout => fifo_dout,
        full => full,
        empty => empty,
        rd_data_count => rd_data_count,
        wr_data_count => wr_data_count
      );


    std_in <= iVID_STD;
    oVID_STD <= std_out when conv_en = '1' else iVID_STD;
    
    with std_in select
    std_out    <=  --vidStd_1080psf_23 when vidStd_1080p_23,
                    --vidStd_1080psf_24 when vidStd_1080p_24,
                    --vidStd_1080i_50   when vidStd_1080p_25, 
                    --vidStd_1080i_59   when vidStd_1080p_29,
                    --vidStd_1080i_60   when vidStd_1080p_30,
                    vidStd_1080i_50   when vidStd_1080p_50, 
                    vidStd_1080i_59   when vidStd_1080p_59,
                    vidStd_1080i_60   when vidStd_1080p_60,
                    std_in when others;
   
end RTL;





