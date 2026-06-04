//-----------------------------------------------------------------------------------------
//  This module is used to generate VHF bit from seperate sync signal VS,HS,DE,F of SD/HD HDMI. 
//-----------------------------------------------------------------------------------------
//-- Rev  Author      Date            Changes
//-- ---- ------      ---------- ---------------------------------------------------
//-- 1.0  XX          20XX/XX/XX  Initial Version
//-- 1.1  KZ          2017/08/21  Add port is_24p to support 1080p/24,23 format
//-- 1.2  ligx        2018/04/26  fixed generate falling edge of fbit position in 1080i standard and rising edge of vbit in 525i
//-----------------------------------------------------------------------------------------

module VHF_generator(
  rst,
  clk,
  f_in,
  vs_in,
  hs_in,
  de_in,
  video_datain,

  hd_sdn,
  ntsc_paln,
  i1080_720p,
  rx_3g_1_5gn,
  is_24p,
  
  f_out,
  v_out,
  h_out,
  ync_out,
  pic_out,
  video_dataout
);

input           rst;
input           clk;
input           f_in;
input           vs_in;
input           hs_in;
input           de_in;
input           ntsc_paln;
input           hd_sdn;
input           i1080_720p;
input           rx_3g_1_5gn;
input           is_24p;
input   [19:0]  video_datain;

output          f_out;
output          v_out;
output          h_out;
output          ync_out;
output          pic_out;
output  [19:0]  video_dataout;

reg             f_out;
reg             v_out;
reg             h_out;
reg             ync_out;
reg             pic_out;
reg   [19:0]  video_dataout;

reg     [19:0]  video_dataout_reg;

//(*mark_debug="true"*) reg             f_in_r;
//(*mark_debug="true"*) reg             f_in_rr;
//(*mark_debug="true"*) reg             f_in_rrr;
//(*mark_debug="true"*) reg             vs_in_r;
//(*mark_debug="true"*) reg             hs_in_r;
//(*mark_debug="true"*) reg             de_in_r;
//(*mark_debug="true"*) reg     [10:0]  v_count;
//(*mark_debug="true"*) reg     [11:0]  h_count;
reg             f_in_r;
reg             f_in_rr;
reg             f_in_rrr;
reg             vs_in_r;
reg             hs_in_r;
reg             de_in_r;
reg     [10:0]  v_count;
reg     [11:0]  h_count;
//(*mark_debug="true"*)  reg     [11:0]  h_count;

//note: the values here is decided according to the relationship between the Hs,de,f,vs and video_datain
//wire [11:0]  total_line_width_b= hd_sdn ? (i1080_720p ? (ntsc_paln ? 2200 : 2640 ) : (ntsc_paln ? 1650 : 1980 ) ) : (ntsc_paln ? 1716 : 1728);    
//wire [11:0]  falling_edge_H_b  = hd_sdn ? (i1080_720p ? (192)                      : (260)                      ) : (ntsc_paln ? 114  : 138);        
//wire [11:0]  rising_edge_H_b   = hd_sdn ? (i1080_720p ? (2112)                     : (1540)                     ) : (ntsc_paln ? 1554 :1578);
//wire [10:0]  falling_edge_F_b  = hd_sdn ? (i1080_720p ? (1)                        : (1)                        ) : (ntsc_paln ? 3    : 2);
//wire [10:0]  rising_edge_F_b   = hd_sdn ? (i1080_720p ? (563)                      : (1)                        ) : (ntsc_paln ? 265  : 314);
//wire [10:0]  rising_edge_V1_b  = hd_sdn ? (i1080_720p ? (1123)                     : (745)                      ) : (ntsc_paln ? 525  : 624); //525
//wire [10:0]  rising_edge_V2_b  = hd_sdn ? (i1080_720p ? (560)                      : (745)                      ) : (ntsc_paln ? 262  : 311); //263
//wire [10:0]  falling_edge_V1_b = hd_sdn ? (i1080_720p ? (20)                       : (25)                       ) : (ntsc_paln ? 19   : 23);  //19
//wire [10:0]  falling_edge_V2_b = hd_sdn ? (i1080_720p ? (583)                      : (25)                       ) : (ntsc_paln ? 282  : 336); //282

wire [11:0]  total_line_width_b= hd_sdn ? (i1080_720p ? (ntsc_paln ? 2200 : 2640 ) : (ntsc_paln ? 1650 : 1980 ) ) : (ntsc_paln ? 858 : 864);    
wire [11:0]  falling_edge_H_b  = hd_sdn ? (i1080_720p ? (192)                      : (260)                      ) : (ntsc_paln ? 57  : 69);        
wire [11:0]  rising_edge_H_b   = hd_sdn ? (i1080_720p ? (2112)                     : (1540)                     ) : (ntsc_paln ? 777 :789);
//wire [10:0]  falling_edge_F_b  = hd_sdn ? (i1080_720p ? (1)                        : (1)                        ) : (ntsc_paln ? 3    : 2);
wire [10:0]  falling_edge_F_b  = hd_sdn ? (i1080_720p ? (1125)                        : (1)                        ) : (ntsc_paln ? 3    : 2);
wire [10:0]  rising_edge_F_b   = hd_sdn ? (i1080_720p ? (563)                      : (1)                        ) : (ntsc_paln ? 265  : 314);
wire [10:0]  rising_edge_V1_b  = hd_sdn ? (i1080_720p ? (1123)                     : (745)                      ) : (ntsc_paln ? 525  : 624); //525
//wire [10:0]  rising_edge_V2_b  = hd_sdn ? (i1080_720p ? (560)                      : (745)                      ) : (ntsc_paln ? 262  : 311); //263
wire [10:0]  rising_edge_V2_b  = hd_sdn ? (i1080_720p ? (560)                      : (745)                      ) : (ntsc_paln ? 263  : 311); //263
wire [10:0]  falling_edge_V1_b = hd_sdn ? (i1080_720p ? (20)                       : (25)                       ) : (ntsc_paln ? 19   : 23);  //19
wire [10:0]  falling_edge_V2_b = hd_sdn ? (i1080_720p ? (583)                      : (25)                       ) : (ntsc_paln ? 282  : 336); //282

wire [11:0]  total_line_width_3g= is_24p ? 2750 : (ntsc_paln ? 2200 : 2640); 
//wire [11:0]  falling_edge_H_3g  = is_24p ? 302  : 192;
//wire [11:0]  rising_edge_H_3g   = is_24p ? 2222 : 2112;
wire [11:0]  falling_edge_H_3g  = 192;
wire [11:0]  rising_edge_H_3g   = 2112;
wire [10:0]  falling_edge_F_3g  = 1125;// 1; //////////////////////////
wire [10:0]  rising_edge_F_3g   = 1125;// 1; //////////////////////////
wire [10:0]  rising_edge_V1_3g  = 1121;
wire [10:0]  rising_edge_V2_3g  = 1121;
wire [10:0]  falling_edge_V1_3g = 41;
wire [10:0]  falling_edge_V2_3g = 41;

wire [11:0]  total_line_width= rx_3g_1_5gn ? total_line_width_3g : total_line_width_b; 
wire [11:0]  falling_edge_H  = rx_3g_1_5gn ? falling_edge_H_3g   : falling_edge_H_b; ;
wire [11:0]  rising_edge_H   = rx_3g_1_5gn ? rising_edge_H_3g    : rising_edge_H_b; ;
wire [10:0]  falling_edge_F  = rx_3g_1_5gn ? falling_edge_F_3g   : falling_edge_F_b; ;
wire [10:0]  rising_edge_F   = rx_3g_1_5gn ? rising_edge_F_3g    : rising_edge_F_b; ;
wire [10:0]  rising_edge_V1  = rx_3g_1_5gn ? rising_edge_V1_3g   : rising_edge_V1_b; ;
wire [10:0]  rising_edge_V2  = rx_3g_1_5gn ? rising_edge_V2_3g   : rising_edge_V2_b; ;
wire [10:0]  falling_edge_V1 = rx_3g_1_5gn ? falling_edge_V1_3g  : falling_edge_V1_b; ;
wire [10:0]  falling_edge_V2 = rx_3g_1_5gn ? falling_edge_V2_3g  : falling_edge_V2_b; ;

always @ (posedge clk or posedge rst)
  begin
    if(rst)
    begin
      f_in_r <= 1'b0;
      f_in_rr<= 1'b0;
      f_in_rrr<= 1'b0;
      vs_in_r<= 1'b0;
      hs_in_r<= 1'b0;
      de_in_r<= 1'b0;
    end
    else
    begin
      f_in_r <= f_in;
      f_in_rr <= f_in_r;
      f_in_rrr <= f_in_rr;
      vs_in_r<= vs_in;
      hs_in_r<= hs_in;
      de_in_r<= de_in;
    end
        
  end

always @ (posedge clk or posedge rst)
  begin
    if(rst)
      h_count <= 12'h000;
    else

      if(hd_sdn == 1'b0)
          if( hs_in_r & ( ~ hs_in ) )           //falling edge
          
            h_count <= 12'h001;
          else
            h_count <= h_count + 1'b1;
      else
          if( ~ ( hs_in_r | ( ~ hs_in ) ) )     //rising edge
          
            h_count <= 12'h001;
          else
            h_count <= h_count + 1'b1;
            
  end
//H generator
always @ (posedge clk or posedge rst)
  begin
    if(rst)
      h_out <= 1'b0;
    else
      if( h_count == falling_edge_H)        //falling_edge_H   
        h_out <= 1'b0;
      else if( h_count == rising_edge_H)    //rising_edge_H    
        h_out <= 1'b1;      
      else
        h_out <= h_out;           
  end

always @ (posedge clk or posedge rst)
  begin
    if(rst)
      v_count <= 11'h000;
    else

      if(((hd_sdn == 1'b1) && (i1080_720p == 1'b0))|(rx_3g_1_5gn == 1'b1))        //720p / 3g
          if(~ ( vs_in_r|( ~ vs_in ) ) )
            v_count <= 11'h001;
          else if(h_count == total_line_width)            //total_line_width  
            v_count <= v_count + 1'b1;
          else
            v_count <= v_count; 

      else                                                //other
          if(~ ( f_in_r|( ~ f_in_rr ) ) )
            v_count <= 11'h001;
          else if(h_count == total_line_width)            //total_line_width  
            v_count <= v_count + 1'b1;
          else
            v_count <= v_count; 

  end
//V generator
always @ (posedge clk or posedge rst)
  begin
    if(rst)
        v_out <= 1'b0;
    else 
        if( ( (v_count == rising_edge_V1) & (h_count == rising_edge_H) ) )     //  rising_edge_V1   rising_edge_H
          v_out <= 1'b1;
        else if( ( (v_count == falling_edge_V1)& (h_count == rising_edge_H) ) )//  falling_edge_V1  rising_edge_H
          v_out <= 1'b0;
        else if( ( (v_count == rising_edge_V2) & (h_count == rising_edge_H) ) )//  rising_edge_V2   rising_edge_H
          v_out <= 1'b1;
        else if( ( (v_count == falling_edge_V2)& (h_count == rising_edge_H) ) )//  falling_edge_V2  rising_edge_H
          v_out <= 1'b0;
        else
          v_out <= v_out;
      
  end
//F generator
always @ (posedge clk or posedge rst)
  begin
    if(rst)
      f_out <= 1'b0;
    else if( ((hd_sdn == 1'b1) & (i1080_720p == 1'b0))|(rx_3g_1_5gn == 1'b1))
        f_out <= 1'b0;       
    else
      if( ( ( v_count == falling_edge_F) & ( h_count == rising_edge_H) ) )      //  falling_edge_F   rising_edge_H
        f_out <= 1'b0;
      else if( ( ( v_count == rising_edge_F) & ( h_count == rising_edge_H) ) )  //  rising_edge_F    rising_edge_H
        f_out <= 1'b1;
      else
        f_out <= f_out; 
  end 


//generate the additional blank lines from 480 active lines format to 486 active lines format when ntsc
//odd: 243; even : 243

always @ (posedge clk or posedge rst)

  begin
    if(rst)
      video_dataout <= 20'h000;
    else if((ntsc_paln == 1'b1) & (hd_sdn == 1'b0))
        begin
          if(v_count == 260)
            begin

                video_dataout[19:10]  <=  10'h040;
                video_dataout[9:0]  <=  10'h200;
            
            end 
          else if(v_count == 261)
            begin

                video_dataout[19:10]  <=  10'h040;
                video_dataout[9:0]  <=  10'h200;

            end 
          else if(v_count == 262)
            begin

               video_dataout[19:10]  <=  10'h040;
               video_dataout[9:0]  <=  10'h200;

            end 
//          else if(v_count == 263)
//            begin
//              case (h_count[0])
//                1:    video_dataout[9:0]  <=  10'h040;
//                0:    video_dataout[9:0]  <=  10'h200;
//              endcase
//            end 
          else if(v_count == 523)
            begin

                video_dataout[19:10]  <=  10'h040;
                video_dataout[9:0]  <=  10'h200;

            end 
          else if(v_count == 524)
            begin

                video_dataout[19:10]  <=  10'h040;
                video_dataout[9:0]  <=  10'h200;

            end 
          else if(v_count == 525)
            begin

               video_dataout[19:10]  <=  10'h040;
               video_dataout[9:0]  <=  10'h200;

            end 
          else 
            begin
              video_dataout <= video_datain;
            end 
        end     
    else
        video_dataout <= video_datain;  
    
  end 

//assign video_dataout = ((hd_sdn == 1'b1) & (i1080_720p == 1'b0)) ? video_datain : video_dataout_reg;

always @ (posedge clk or posedge rst)
  begin
    if(rst)
    begin
      pic_out <= 1'b0;
    end
    else if(( v_count == falling_edge_F) & ( h_count == rising_edge_H))
//    else if(( f_out == 1'b0) & ( f_out_r == 1'b1))
    begin
      pic_out <= ~ pic_out;
    end     
    else
    begin
      pic_out <= pic_out;  
    end

  end


always @ (posedge clk or posedge rst)
  begin
    if(rst)
    begin
      ync_out <= 1'b0;
    end
//    else if(h_count[0] == 1'b0)
//    begin
//      ync_out <= 1'b0;
//    end     
//    else
//    begin
//      ync_out <= 1'b1;
//    end

    else
    begin
      ync_out <=  h_count[0];  // 1 for y and 0 for c
    end

  end

endmodule