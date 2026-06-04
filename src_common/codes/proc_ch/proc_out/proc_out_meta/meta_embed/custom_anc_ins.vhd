--*******************************************************************************************************************
-- Description:
--      该模块用于插入用户自定义的辅助数据，最多255个字节
--  
--      处理延时： 5 clocks （with iVID_CE）
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2019/11/12  ligx        Initial version  
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity custom_anc_ins is
port (
    -- Video Input
    iVID_CLK            : in    std_logic;                      -- video clock
    iVID_CE             : in    std_logic;                      -- 27M/74M/148M
    iVID_FVH            : in    std_logic_vector(2 downto 0);   -- video FHV signal, Falling of H should be aligned to the first active video pixel
    iVID_DATA           : in    std_logic_vector(19 downto 0);  -- 10b for SD; 20b for HD/3G;
    iVID_STD            : in    std_logic_vector(8 downto 0);   -- video standard
    --Metadata Input from proc_buff (proc_out_strg2meta)
    iMETA_CLK           : in    std_logic;
    iMETA_START         : in    std_logic;         
    iMETA_VALID         : in    std_logic;            
    iMETA_DATA          : in    std_logic_vector(7 downto 0);
    iMETA_DCNT          : in    std_logic_vector(10 downto 0);
    -- Controls
    iMETA_EMB_EN        : in    std_logic;                      -- general control for enabling metdata insertion
    iMETA_EMB_FIELD     : in    std_logic;                      -- control insert metadata in field 1 ('0') or both fields ('1') for interlaced standard
    iMETA_EMB_LINE      : in    std_logic_vector(5 downto 0);   -- specify the metadata location,for both fields when iMETA_EMB_FIELD='1'
    iMETA_EMB_DID       : in    std_logic_vector(7 downto 0);   -- DID value for the metadata
    iMETA_EMB_SDID      : in    std_logic_vector(7 downto 0);   -- SDID value for the metadata     
    -- Video Output with Embeded Metadata 
    oVID_FVH            : out   std_logic_vector(2 downto 0);   -- video FHV signal
    oVID_DATA           : out   std_logic_vector(19 downto 0)   -- data out with embedded metadata,10b for SD; 20b for HD/3G;
);
end custom_anc_ins;

architecture rtl of custom_anc_ins is    

    signal meta_emb_mask    : std_logic;
    signal meta_data_dc     : std_logic_vector(7 downto 0);
    signal meta_data_area   : std_logic;
    
    signal meta_fifo_rst    : std_logic;
    signal meta_fifo_wen    : std_logic;
    signal meta_fifo_wdata  : std_logic_vector(7 downto 0);
    signal meta_fifo_ren    : std_logic;
    signal meta_fifo_rdata  : std_logic_vector(7 downto 0);

    signal meta_emb_en      : std_logic;
    signal meta_space_start : std_logic;
    signal meta_vid_fvh     : std_logic_vector(2 downto 0);
    signal meta_vid_data    : std_logic_vector(19 downto 0);
       
--    attribute mark_debug    : string;
--    attribute mark_debug of meta_emb_mask   : signal is "true";
--    attribute mark_debug of meta_data_dc    : signal is "true";
--    attribute mark_debug of meta_data_area  : signal is "true";
--    attribute mark_debug of meta_fifo_wen   : signal is "true";
--    attribute mark_debug of meta_fifo_rst   : signal is "true";
--    attribute mark_debug of meta_emb_en     : signal is "true";
--    attribute mark_debug of meta_space_start: signal is "true";
--    attribute mark_debug of iVID_CE         : signal is "true";
--    attribute mark_debug of oVID_FVH        : signal is "true";
--    attribute mark_debug of oVID_DATA       : signal is "true";
    
begin

    -----------------------------------------------------------
    -- Metdata Streaming Filter
    -----------------------------------------------------------
    process(iMETA_CLK)
    begin
        if (iMETA_CLK'event and iMETA_CLK='1') then
            if (iMETA_VALID='1')then                
                -- get the mask bit, update every frame/field
                if (iMETA_DCNT=conv_std_logic_vector(28,11)) then   -- for customer ANC flags
                    meta_emb_mask   <= iMETA_DATA(0);
                end if;
                
                -- get the DC (data count) value
                if (iMETA_DCNT=conv_std_logic_vector(64,11)) then   -- the first data is DC
                    meta_data_dc    <= iMETA_DATA;
                end if;
                
                -- generate area flag for the customer metadata, constant 255 bytes length
                if (iMETA_DCNT=conv_std_logic_vector(64,11)) then
                    meta_data_area  <= '1';
                elsif (iMETA_DCNT=conv_std_logic_vector(319,11)) then
                    meta_data_area  <= '0';
                end if;
            end if;
        end if;
    end process;
    meta_fifo_rst   <= iMETA_START;
    meta_fifo_wen   <= meta_data_area and iMETA_VALID;
    meta_fifo_wdata <= iMETA_DATA;

    -----------------------------------------------------------
    -- Buffer
    -----------------------------------------------------------
    meta_buffer:entity work.async_fifo_top
    generic map(
        RAM_TYPE            => "block",
        FIFO_DEPTH_LOG2     => 8,           -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH          => 8,     
        ALMOST_FULL_OFFSET  => 2,           -- offset to full status
        ALMOST_EMPTY_OFFSET => 4            -- offset to empty status
    )
    port map(
        iRST            => meta_fifo_rst,        -- reset, active high
        
        iWR_CLK         => iMETA_CLK,
        iWR_EN          => meta_fifo_wen,      
        iWR_DIN         => meta_fifo_wdata,
        
        iRD_CLK         => iVID_CLK,
        iRD_EN          => meta_fifo_ren,
        oRD_DOUT        => meta_fifo_rdata,
            
        oFULL           => open,
        oALMOST_FULL    => open,
        oEMPTY          => open,
        oALMOST_EMPTY   => open,
        oOVERFLOW       => open
    );
    
    -----------------------------------------------------------
    -- Embed Space Flag
    -----------------------------------------------------------
    -- meta_emb_en is frame-accurated control
    -- since meta_emb_mask is updated in a very short time after vid_end, it is definitely a latest value before the metadata insertion line comes
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            meta_emb_en <= iMETA_EMB_EN and (not meta_emb_mask);
        end if;
    end process;
    meta_space_inst: entity work.meta_space
    port map(
        -- video timing
        iVID_CLK    => iVID_CLK,
        iVID_CE     => iVID_CE,
        iVID_FVH    => iVID_FVH,
        iVID_DATA   => iVID_DATA,
        iVID_STD    => iVID_STD,
        -- controls
        iEMB_EN     => meta_emb_en,
        iEMB_FIELD  => iMETA_EMB_FIELD, -- '0' insert in field one; '1' insert in both fields
        iEMB_LINE   => iMETA_EMB_LINE,
        -- flag out
        oSPACE_START=> meta_space_start,-- one clock high to indicating where the first data of ANC packet (TRS 0x000) should be located
        oVID_FVH    => meta_vid_fvh,    -- delayed output, aligned to oSPACE_START
        oVID_DATA   => meta_vid_data    -- delayed output, aligned to oSPACE_START
    );
    
    -----------------------------------------------------------
    -- ANC Embedder
    -----------------------------------------------------------
    meta_inserter_inst: entity work.meta_inserter
    port map(
        -- video timing
        iVID_CLK    => iVID_CLK,
        iVID_CE     => iVID_CE,
        iVID_FVH    => meta_vid_fvh,
        iVID_DATA   => meta_vid_data,
        iVID_STD    => iVID_STD,
        iSPACE_START=> meta_space_start,
        -- controls
        iEMB_DID    => iMETA_EMB_DID,
        iEMB_SDID   => iMETA_EMB_SDID,
        iEMB_DC     => meta_data_dc,   -- data count
        -- metadata buffer interface
        oFIFO_REN   => meta_fifo_ren,
        iFIFO_DATA  => meta_fifo_rdata,
        -- embedded output
        oVID_FVH    => oVID_FVH,
        oVID_DATA   => oVID_DATA
    );
        
end rtl;
