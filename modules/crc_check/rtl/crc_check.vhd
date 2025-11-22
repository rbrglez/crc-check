--------------------------------------------------------------------------------
-- crc_check
--------------------------------------------------------------------------------

--------------------------------------------------------------------------------
-- Libraries
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library olo;
use olo.olo_base_pkg_math.all;
use olo.olo_base_pkg_string.all;

--------------------------------------------------------------------------------
-- Entity
--------------------------------------------------------------------------------
entity crc_check is
    generic (
        G_DATA_WIDTH : positive
    );
    port (
        i_clk : in std_logic;
        i_rst : in std_logic;

        ------------------------------------------------------------------------
        -- In Interface
        ------------------------------------------------------------------------
        o_in_ready : out std_logic;
        i_in_valid : in  std_logic := '1';
        i_in_last  : in  std_logic := '0';
        i_in_be    : in  std_logic_vector(G_DATA_WIDTH / 8 - 1 downto 0);
        i_in_data  : in  std_logic_vector(G_DATA_WIDTH - 1 downto 0);

        ------------------------------------------------------------------------
        -- Out Interface
        ------------------------------------------------------------------------
        i_out_ready : in  std_logic := '1';
        o_out_valid : out std_logic;
        o_out_last  : out std_logic;
        o_out_be    : out std_logic_vector(G_DATA_WIDTH / 8 - 1 downto 0);
        o_out_data  : out std_logic_vector(G_DATA_WIDTH - 1 downto 0)
    );
end entity crc_check;

architecture rtl of crc_check is

    ----------------------------------------------------------------------------
    -- Constants
    ----------------------------------------------------------------------------
    -- Last + Be + Data
    constant C_PL_CONCAT_WIDTH : positive := 1 + G_DATA_WIDTH / 8 + G_DATA_WIDTH;

    -- TODO: calculate the true number!
    constant C_BUFFER_DEPTH       : positive := 16;
    constant C_BUFFER_LEVEL_WIDTH : positive := log2ceil(C_BUFFER_DEPTH + 1);
    ----------------------------------------------------------------------------
    -- Types
    ----------------------------------------------------------------------------
    type reg_t is record
        in_itf_en      : std_logic;
        out_itf_en     : std_logic;
        last_in_buffer : std_logic;
        last_beat_cnt  : natural;
    end record;

    ----------------------------------------------------------------------------
    -- Two Process signals
    ----------------------------------------------------------------------------
    signal r      : reg_t;
    signal r_next : reg_t;

    ----------------------------------------------------------------------------
    -- Instantiation signals
    ----------------------------------------------------------------------------
    signal in_buffer_valid       : std_logic;
    signal in_buffer_ready       : std_logic;
    signal in_buffer_concat_data : std_logic_vector(C_PL_CONCAT_WIDTH - 1 downto 0);
    signal in_buffer_level       : std_logic_vector(C_BUFFER_LEVEL_WIDTH - 1 downto 0);

    signal out_buffer_valid       : std_logic;
    signal out_buffer_ready       : std_logic;
    signal out_buffer_last        : std_logic;
    signal out_buffer_be          : std_logic_vector(G_DATA_WIDTH / 8 - 1 downto 0);
    signal out_buffer_data        : std_logic_vector(G_DATA_WIDTH - 1 downto 0);
    signal out_buffer_concat_data : std_logic_vector(C_PL_CONCAT_WIDTH - 1 downto 0);
    signal out_buffer_level       : std_logic_vector(C_BUFFER_LEVEL_WIDTH - 1 downto 0);

begin

    ----------------------------------------------------------------------------
    -- Assertions
    ----------------------------------------------------------------------------
    --    assert C_ZERO_WORDS_MODE = "no_segment" or C_ZERO_WORDS_MODE = "always_segment"
    --        report "stream_segment: G_ZERO_WORDS_MODE must be NO_SEGMENT or ALWAYS_SEGMENT"
    --        severity error;

    ----------------------------------------------------------------------------
    -- Instantiations
    ----------------------------------------------------------------------------
    o_in_ready <= in_buffer_ready and r.in_itf_en;
    in_buffer_valid <= i_in_valid and r.in_itf_en;


    in_buffer_concat_data <= i_in_last & i_in_be & i_in_data;

    u_buffer_fifo : entity olo.olo_base_fifo_sync
        generic map (
            Width_g => C_PL_CONCAT_WIDTH,
            Depth_g => C_BUFFER_DEPTH
        )
        port map (
            Clk => i_clk,
            Rst => i_rst,

            In_Ready => in_buffer_ready,
            In_Valid => in_buffer_valid,
            In_Data  => in_buffer_concat_data,
            In_Level => in_buffer_level,

            Out_Ready => out_buffer_ready,
            Out_Valid => out_buffer_valid,
            Out_Data  => out_buffer_concat_data,
            Out_Level => out_buffer_level
        );

    -- TODO: control out_buffer_ready, to be disabled until Out_Level isn't high
    -- enough! (meaning that delay is long enough)
    out_buffer_last <= out_buffer_concat_data(C_PL_CONCAT_WIDTH - 1);
    out_buffer_be   <= out_buffer_concat_data(C_PL_CONCAT_WIDTH - 2 downto G_DATA_WIDTH);
    out_buffer_data <= out_buffer_concat_data(G_DATA_WIDTH - 1 downto 0);

    -- TODO: Do I even need this????
    o_out_last <= out_buffer_last;
    o_out_be   <= out_buffer_be;
    o_out_data <= out_buffer_data;

    -- Disable/Enable output handshaking
    o_out_valid      <= out_buffer_valid and r.out_itf_en;
    out_buffer_ready <= i_out_ready and r.out_itf_en;

    ----------------------------------------------------------------------------
    -- Combinatorial process
    ----------------------------------------------------------------------------
    p_comb : process(all)
        variable v : reg_t;
    begin
        -- Hold variables stable
        v := r;

        ------------------------------------------------------------------------
        -- TMP
        ------------------------------------------------------------------------
        if (i_in_valid = '1' and o_in_ready = '1') then
            if (i_in_last = '1') then
                v.in_itf_en := '0';
                v.last_in_buffer := '1';
            end if;
        end if;


        if (unsigned(out_buffer_level) > 3 or r.last_in_buffer = '1') then
            v.out_itf_en := '1';
        else
            v.out_itf_en := '0';
        end if;

        if (out_buffer_last = '1') then
            -- TODO: Do I have to look at out buffer level?

            v.last_in_buffer := '0';

            if (unsigned(out_buffer_level) > 3) then
                v.out_itf_en := '1';
            else
                v.out_itf_en := '0';
            end if;


        end if;

        if (r.last_in_buffer = '1') then
            if (o_out_valid = '1' and i_out_ready = '1') then
                if (o_out_last = '1') then
                    -- Enable input again after whole packet is processed
                    v.in_itf_en := '1';
                end if;
                v.last_beat_cnt := r.last_beat_cnt + 1;
            end if;

        else
            v.last_beat_cnt := 0;
        end if;

        -- Apply to record
        r_next <= v;

    end process;

    ----------------------------------------------------------------------------
    -- Sequential process
    ----------------------------------------------------------------------------
    p_seq : process(i_clk)
    begin
        if rising_edge(i_clk) then
            r <= r_next;
            if (i_rst = '1') then
                r.out_itf_en <= '0';
                r.in_itf_en <= '1';

                r.last_in_buffer <= '0';

                r.last_beat_cnt <= 0;
            end if;
        end if;
    end process;


end architecture rtl;
