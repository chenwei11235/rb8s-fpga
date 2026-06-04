--*******************************************************************************************************************
-- Description:
--
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2019/11/12  ligx        Initial version
--  1.2     2019/11/20  ligx        Add port oCOLOR_INFO
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.array_data_pkg.all;
use work.vam_proc_pkg.all;

entity proc_out_meta is
generic(
    gPROC_OUT_EN        : std_logic_vector(15 downto 0) := x"FFFF";
    gPROC_META_EN       : std_logic_vector(15 downto 0) := x"FFFF"
);
port (
    -- Video Input
    iVID_CLK            : in    tD1_x16;        -- video clock
    iVID_CE             : in    tD1_x16;        -- 27M/74M/148M
    iVID_FVH            : in    tD3_x16;        -- video FHV signal
    iVID_DATA           : in    tD20_x16;       -- 10b for SD; 20b for HD/3G;
    iVID_STD            : in    tD9_x16;    
    --Metadata Input from proc_buff
    iMETA_CLK           : in    tD1_x16;
    iMETA_VALID         : in    tD1_x16;            
    iMETA_DATA          : in    tD8_x16;
    iMETA_DCNT          : in    tD11_x16;
    -- Controls
    iPROC_OUT_CTRL_x16  : in    tPROC_OUT_CTRL_x16;  
    -- Color infomation
    oCOLOR_INFO         : out   tD4_x16;            -- b[3:2]:Colorimetry;  b[1:0]:Transfer Characteristics;
    -- Video Output with Embeded Metadata 
    oVID_CE             : out   tD1_x16;            -- 27M/74M/148M
    oVID_FVH            : out   tD3_x16;            -- video FHV signal
    oVID_DATA           : out   tD20_x16            -- 10b for SD; 20b for HD/3G;
);
end proc_out_meta;

architecture rtl of proc_out_meta is 

    signal pipe_dly_din     : tD23_x16;
    signal pipe_dly_dout    : tD23_x16;
    
begin    
    
    metadata_group: for i in 0 to 15 generate
        
        color_info_dec_inst : entity work.color_info_dec
        Port map(
        --Metadata Input from proc_buff (proc_out_strg2meta)
            iMETA_CLK       => iMETA_CLK(i),    
            iMETA_VALID     => iMETA_VALID(i),            
            iMETA_DATA      => iMETA_DATA(i),
            iMETA_DCNT      => iMETA_DCNT(i),
            
            oCOLOR_INFO     => oCOLOR_INFO(i)    -- b[3:2]:Colorimetry;  b[1:0]:Transfer Characteristics;
        );
        
        ----------------------------------------------
        -- metadata processing enabled
        ----------------------------------------------
        metadata_enable: if (gPROC_OUT_EN(i)='1' and gPROC_META_EN(i)='1') generate
            oVID_CE(i)      <= iVID_CE(i);
            meta_emb_top_inst: entity work.meta_emb_top
            generic map(
                gCUSTOM_ANC_EN      => '1'
                )
            port map(
                -- Video Input
                iVID_CLK            => iVID_CLK(i),     -- video clock
                iVID_CE             => iVID_CE(i),      -- 27M/74M/148M
                iVID_FVH            => iVID_FVH(i),     -- video FHV signal
                iVID_DATA           => iVID_DATA(i),    -- 10b for SD; 20b for HD/3G;
                iVID_STD            => iVID_STD(i),   
                --Metadata Input from proc_buff  
                iMETA_CLK           => iMETA_CLK(i),       
                iMETA_VALID         => iMETA_VALID(i),             
                iMETA_DATA          => iMETA_DATA(i),
                iMETA_DCNT          => iMETA_DCNT(i),
                -- Controls
                iMETA_EMB_CTRL      => iPROC_OUT_CTRL_x16(i).meta_emb_ctrl,
                -- Video Output with Embeded Metadata 
                oVID_FVH            => oVID_FVH(i),      -- video FHV signal
                oVID_DATA           => oVID_DATA(i)     -- 10b for SD; 20b for HD/3G;
            );
        end generate metadata_enable;
        
        ----------------------------------------------
        -- metadata processing disabled
        ----------------------------------------------
        -- metadata processing disabled but proc out channel is enabled
        -- delay appropriate clocks to aligned with the other metadata processing channels, for UHD 12G merging or Quad Link Phase alignment
        metadata_disable: if (gPROC_OUT_EN(i)='1' and gPROC_META_EN(i)='0') generate
            pipe_dly_din(i) <= iVID_FVH(i) & iVID_DATA(i);
            oVID_CE(i)      <= iVID_CE(i);
            oVID_FVH(i)     <= pipe_dly_dout(i)(22 downto 20);
            oVID_DATA(i)    <= pipe_dly_dout(i)(19 downto 0);
            pipe_delay_inst: entity work.pipe_delay
            generic map(
                gBUS_WID    => 23,
                gDELAYS     => 5
            )
            port map(
                iCLK        => iVID_CLK(i),
                iCLK_EN     => iVID_CE(i),
                -- bus delay
                iDIN_BUS    => pipe_dly_din(i),
                oDOUT_BUS   => pipe_dly_dout(i),
                -- bit delay
                iDIN_BIT    => '0',
                oDOUT_BIT   => open
            );
        end generate metadata_disable;
        
        ----------------------------------------------
        -- metadata processing bypass
        ----------------------------------------------
        -- proc out channel is disabled, bypass inputs to outputs directly
        metadata_bypass: if gPROC_OUT_EN(i)='0' generate
            oVID_CE(i)      <= iVID_CE(i);
            oVID_FVH(i)     <= iVID_FVH(i);
            oVID_DATA(i)    <= iVID_DATA(i);
        end generate metadata_bypass;
    
    end generate metadata_group;
        
end rtl;
