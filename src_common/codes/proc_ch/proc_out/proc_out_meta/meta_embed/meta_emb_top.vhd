--*******************************************************************************************************************
-- Description:
--      top file for all kinds of metadata processing
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2019/11/14  ligx        Initial version        
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.meta_proc_pkg.all;

entity meta_emb_top is
generic(
    gCUSTOM_ANC_EN      : std_logic:='1'    -- enable customer metadata insertion
    );
port (
    -- Video Input
    iVID_CLK            : in    std_logic;                      -- video clock
    iVID_CE             : in    std_logic;                      -- 27M/74M/148M
    iVID_FVH            : in    std_logic_vector(2 downto 0);   -- video FHV signal
    iVID_DATA           : in    std_logic_vector(19 downto 0);  -- 10b for SD; 20b for HD/3G;
    iVID_STD            : in    std_logic_vector(8 downto 0);   -- video standard
    --Metadata Input from proc_buff
    iMETA_CLK           : in    std_logic;         
    iMETA_VALID         : in    std_logic;            
    iMETA_DATA          : in    std_logic_vector(7 downto 0);
    iMETA_DCNT          : in    std_logic_vector(10 downto 0);
    -- Controls
    iMETA_EMB_CTRL      : in    tMETA_EMB_CTRL;                   -- refer to meta_proc_pkg    
    -- Video Output with Embeded Metadata 
    oVID_FVH            : out   std_logic_vector(2 downto 0);   -- video FHV signal
    oVID_DATA           : out   std_logic_vector(19 downto 0)   -- data out with embedded metadata, 10b for SD; 20b for HD/3G;
);
end meta_emb_top;

architecture rtl of meta_emb_top is
    
    signal meta_valid       : std_logic;
    signal meta_data        : std_logic_vector(7 downto 0);
    signal meta_dcnt        : std_logic_vector(10 downto 0);
    signal meta_start       : std_logic;
    
--    attribute mark_debug    : string;
--    attribute mark_debug of meta_valid  : signal is "true";
--    attribute mark_debug of meta_data   : signal is "true";
--    attribute mark_debug of meta_dcnt   : signal is "true";
--    attribute mark_debug of meta_start  : signal is "true";
    
begin    
    
    -- Metdata Streaming Start Flag
    process(iMETA_CLK)
    begin
        if (iMETA_CLK'event and iMETA_CLK='1') then
            meta_valid  <= iMETA_VALID;
            meta_data   <= iMETA_DATA;
            meta_dcnt   <= iMETA_DCNT;
            if (iMETA_VALID='1' and iMETA_DCNT=conv_std_logic_vector(0,11)) then
                meta_start  <= '1';
            else
                meta_start  <= '0';
            end if;
        end if;
    end process;
    
    custome_anc_ins_en : if gCUSTOM_ANC_EN='1' generate
        custom_anc_ins_inst: entity work.custom_anc_ins
        port map(
            -- Video Input
            iVID_CLK            => iVID_CLK,    -- video clock
            iVID_CE             => iVID_CE,     -- 27M/74M/148M
            iVID_FVH            => iVID_FVH,    -- video FHV signal, Falling of H should be aligned to the first active video pixel
            iVID_DATA           => iVID_DATA,   -- 10b for SD; 20b for HD/3G;
            iVID_STD            => iVID_STD,    
            --Metadata Input from proc_buff
            iMETA_CLK           => iMETA_CLK,
            iMETA_START         => meta_start,        
            iMETA_VALID         => meta_valid,        
            iMETA_DATA          => meta_data,
            iMETA_DCNT          => meta_dcnt,
            -- Controls
            iMETA_EMB_EN        => iMETA_EMB_CTRL.cust_anc_emb_en,
            iMETA_EMB_FIELD     => iMETA_EMB_CTRL.cust_anc_emb_field,   -- control insert metadata in field 1 ('0') or both fields ('1')
            iMETA_EMB_LINE      => iMETA_EMB_CTRL.cust_anc_emb_line,
            iMETA_EMB_DID       => iMETA_EMB_CTRL.cust_anc_emb_did,
            iMETA_EMB_SDID      => iMETA_EMB_CTRL.cust_anc_emb_sdid,
            -- Video Output with Embeded Metadata 
            oVID_FVH            => oVID_FVH,    -- video FHV signal
            oVID_DATA           => oVID_DATA    -- 10b for SD; 20b for HD/3G;
        );
    end generate custome_anc_ins_en;
    
end rtl;
