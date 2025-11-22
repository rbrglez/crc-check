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
        -- In Stream Interface
        ------------------------------------------------------------------------
        o_in_stream_ready : out std_logic;
        i_in_stream_valid : in  std_logic := '1';
        i_in_stream_last  : in  std_logic := '0';
        i_in_stream_be    : in  std_logic_vector(G_DATA_WIDTH / 8 - 1 downto 0);
        i_in_stream_data  : in  std_logic_vector(G_DATA_WIDTH - 1 downto 0);

        ------------------------------------------------------------------------
        -- Out Stream Interface
        ------------------------------------------------------------------------
        i_out_stream_ready : in  std_logic := '1';
        o_out_stream_valid : out std_logic;
        o_out_stream_last  : out std_logic;
        o_out_stream_be    : out std_logic_vector(G_DATA_WIDTH / 8 - 1 downto 0);
        o_out_stream_data  : out std_logic_vector(G_DATA_WIDTH - 1 downto 0)
    );
end entity crc_check;

architecture rtl of crc_check is

    ----------------------------------------------------------------------------
    -- Constants
    ----------------------------------------------------------------------------


    ----------------------------------------------------------------------------
    -- Types
    ----------------------------------------------------------------------------
    type reg_t is record
        pl_ready : std_logic;
    end record;

    ----------------------------------------------------------------------------
    -- Two Process signals
    ----------------------------------------------------------------------------
    signal r      : reg_t;
    signal r_next : reg_t;

    ----------------------------------------------------------------------------
    -- Instantiation signals
    ----------------------------------------------------------------------------

begin


    ----------------------------------------------------------------------------
    -- Dummy
    ----------------------------------------------------------------------------

    o_out_stream_valid <= i_in_stream_valid;
    o_out_stream_last  <= i_in_stream_last;
    o_out_stream_be    <= i_in_stream_be;
    o_out_stream_data  <= i_in_stream_data;

    o_in_stream_ready <= i_out_stream_ready;

    ----------------------------------------------------------------------------
    -- Assertions
    ----------------------------------------------------------------------------
    --    assert C_ZERO_WORDS_MODE = "no_segment" or C_ZERO_WORDS_MODE = "always_segment"
    --        report "stream_segment: G_ZERO_WORDS_MODE must be NO_SEGMENT or ALWAYS_SEGMENT"
    --        severity error;

    ----------------------------------------------------------------------------
    -- Combinatorial process
    ----------------------------------------------------------------------------
    p_comb : process(all)
        variable v : reg_t;
    begin
        -- Hold variables stable
        v := r;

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
                r.pl_ready <= '0';
            end if;
        end if;
    end process;

    --    ----------------------------------------------------------------------------
    --    -- Instantiations
    --    ----------------------------------------------------------------------------
    --    in_pl_concat_data <= in_pl_last & i_in_stream_data;
    --    o_in_stream_ready <= r_next.pl_ready;
    --
    --    u_pl_stage : entity olo.olo_base_pl_stage
    --        generic map (
    --            Width_g    => G_DATA_WIDTH + 1,
    --            UseReady_g => true,
    --            Stages_g   => 1
    --        )
    --        port map (
    --            Clk => i_clk,
    --            Rst => i_rst,
    --
    --            In_Valid => in_pl_valid,
    --            In_Ready => in_pl_ready,
    --            In_Data  => in_pl_concat_data,
    --
    --            Out_Valid => o_out_stream_valid,
    --            Out_Ready => i_out_stream_ready,
    --            Out_Data  => out_pl_concat_data
    --        );
    --
    --    o_out_stream_last <= out_pl_concat_data(G_DATA_WIDTH);
    --    o_out_stream_data <= out_pl_concat_data(G_DATA_WIDTH - 1 downto 0);

end architecture rtl;
