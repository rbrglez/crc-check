--------------------------------------------------------------------------------
-- tail_mark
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
entity tail_mark is
    generic (
        G_DATA_WIDTH      : positive;
        G_TAIL_MARK_BEATS : positive -- number of last data beats to mark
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
        -- Out Tail Mark
        ------------------------------------------------------------------------
        o_tail_mark_valid : out std_logic;
        o_tail_mark_level : out std_logic_vector(log2ceil(G_TAIL_MARK_BEATS + 5 + 1) - 1 downto 0);

        ------------------------------------------------------------------------
        -- Out Interface
        ------------------------------------------------------------------------
        i_out_ready : in  std_logic := '1';
        o_out_valid : out std_logic;
        o_out_last  : out std_logic;
        o_out_be    : out std_logic_vector(G_DATA_WIDTH / 8 - 1 downto 0);
        o_out_data  : out std_logic_vector(G_DATA_WIDTH - 1 downto 0)
    );
end entity tail_mark;

architecture rtl of tail_mark is

    ----------------------------------------------------------------------------
    -- Constants
    ----------------------------------------------------------------------------
    -- Last + Be + Data
    constant C_BUFFER_CONCAT_WIDTH : positive := 1 + G_DATA_WIDTH / 8 + G_DATA_WIDTH;

    -- TODO: calculate the true number!
    -- TODO: I have added 5, after experimenting with the testbench. Calculate this value!
    constant C_BUFFER_DEPTH       : positive := G_TAIL_MARK_BEATS + 5;
    constant C_BUFFER_LEVEL_WIDTH : positive := log2ceil(C_BUFFER_DEPTH + 1);

    ----------------------------------------------------------------------------
    -- Types
    ----------------------------------------------------------------------------
    type state_t is (
            Idle_s,
            Tail_s
        );

    type reg_t is record
        in_itf_en       : std_logic;
        in_itf_en_delay : std_logic;
        out_itf_en      : std_logic;
        --
        tail_mark_valid : std_logic;
        tail_mark_count : unsigned(log2ceil(G_TAIL_MARK_BEATS + 1) - 1 downto 0);
        --
        state : state_t;
    end record;

    ----------------------------------------------------------------------------
    -- Two Process signals
    ----------------------------------------------------------------------------
    signal r      : reg_t;
    signal r_next : reg_t;

    ----------------------------------------------------------------------------
    -- Instantiation signals
    ----------------------------------------------------------------------------
    signal in_buffer_valid  : std_logic;
    signal in_buffer_ready  : std_logic;
    signal in_buffer_concat : std_logic_vector(C_BUFFER_CONCAT_WIDTH - 1 downto 0);
    signal in_buffer_level  : std_logic_vector(C_BUFFER_LEVEL_WIDTH - 1 downto 0);

    signal out_buffer_valid  : std_logic;
    signal out_buffer_ready  : std_logic;
    signal out_buffer_concat : std_logic_vector(C_BUFFER_CONCAT_WIDTH - 1 downto 0);
    signal out_buffer_level  : std_logic_vector(C_BUFFER_LEVEL_WIDTH - 1 downto 0);


    signal tmv : std_logic;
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
    o_in_ready      <= in_buffer_ready and r.in_itf_en;
    in_buffer_valid <= i_in_valid and r.in_itf_en;


    in_buffer_concat <= i_in_last & i_in_be & i_in_data;

    u_buffer_fifo : entity olo.olo_base_fifo_sync
        generic map (
            Width_g => C_BUFFER_CONCAT_WIDTH,
            Depth_g => C_BUFFER_DEPTH
        )
        port map (
            Clk => i_clk,
            Rst => i_rst,

            In_Ready => in_buffer_ready,
            In_Valid => in_buffer_valid,
            In_Data  => in_buffer_concat,
            In_Level => in_buffer_level,

            Out_Ready => out_buffer_ready,
            Out_Valid => out_buffer_valid,
            Out_Data  => out_buffer_concat,
            Out_Level => out_buffer_level
        );

    o_out_last <= out_buffer_concat(C_BUFFER_CONCAT_WIDTH - 1);
    o_out_be   <= out_buffer_concat(C_BUFFER_CONCAT_WIDTH - 2 downto G_DATA_WIDTH);
    o_out_data <= out_buffer_concat(G_DATA_WIDTH - 1 downto 0);

    -- Disable/Enable output handshaking
    o_out_valid      <= out_buffer_valid and r.out_itf_en;
    out_buffer_ready <= i_out_ready and r.out_itf_en;

    ----------------------------------------------------------------------------
    -- Combinatorial process
    ----------------------------------------------------------------------------
    p_comb : process(all)
        variable v                 : reg_t;
        variable InLastDataBeat_v  : std_logic;
        variable OutLastDataBeat_v : std_logic;
    begin
        -- Hold variables stable
        v := r;

        InLastDataBeat_v  := i_in_valid and o_in_ready and i_in_last;
        OutLastDataBeat_v := o_out_valid and i_out_ready and o_out_last;

        v.in_itf_en_delay := r.in_itf_en;

        ------------------------------------------------------------------------
        -- Input Interface
        ------------------------------------------------------------------------
        if (InLastDataBeat_v = '1') then
            -- Input interface is disabled, when last data beat is in the buffer
            v.in_itf_en := '0';
        elsif (OutLastDataBeat_v = '1') then
            -- Enable input interface again, when whole packet has come from fifo buffer
            v.in_itf_en := '1';
        end if;

        ------------------------------------------------------------------------
        -- Output Interface
        ------------------------------------------------------------------------
        if (unsigned(out_buffer_level) > G_TAIL_MARK_BEATS or r.in_itf_en = '0') then
            -- Enable output interface, when buffer is big enouth OR
            -- if last data beat is in the buffer (I know this if input interface is disabled)
            v.out_itf_en := '1';
        else
            v.out_itf_en := '0';
        end if;

        ------------------------------------------------------------------------
        -- Tail Mark
        ------------------------------------------------------------------------
        case (r.state) is
            --------------------------------------------------------------------
            when Idle_s =>
                if r.in_itf_en = '0' then
                    v.tail_mark_valid := '1';
                    v.state           := Tail_s;
                end if;
            --------------------------------------------------------------------
            when Tail_s =>
                v.tail_mark_valid := '1';

                if (v.in_itf_en = '1') then
                    v.tail_mark_valid := '0';
                    v.state           := Idle_s;
                end if;

            --------------------------------------------------------------------
            when others =>
                null;
        end case;

        -- Apply to record
        r_next <= v;

    end process;

    o_tail_mark_level <= out_buffer_level(o_tail_mark_level'range);
    o_tail_mark_valid <= r.tail_mark_valid;

    ----------------------------------------------------------------------------
    -- Sequential process
    ----------------------------------------------------------------------------
    p_seq : process(i_clk)
    begin
        if rising_edge(i_clk) then
            r <= r_next;
            if (i_rst = '1') then
                r.out_itf_en <= '0';
                r.in_itf_en  <= '1';
                --
                r.tail_mark_valid <= '0';
                --
                r.state <= Idle_s;
            end if;
        end if;
    end process;


end architecture rtl;
