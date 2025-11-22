--------------------------------------------------------------------------------
-- stream_last_append
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library xbc;
context xbc.xbc_testbench_context;

library olo;
use olo.olo_base_pkg_logic.all;
use olo.olo_base_pkg_math.all;

entity crc_check_tb is
    generic(
        G_DATA_WIDTH : positive := 8 * 3
    );
end entity crc_check_tb;

architecture tb of crc_check_tb is

    constant C_CLK_PERIOD : time := 10 ns;

    ----------------------------------------------------------------------------
    -- DUT
    ----------------------------------------------------------------------------
    signal i_clk : std_logic;
    signal i_rst : std_logic;

    signal o_in_stream_ready : std_logic;
    signal i_in_stream_valid : std_logic := '1';
    signal i_in_stream_last  : std_logic := '0';
    signal i_in_stream_be    : std_logic_vector(G_DATA_WIDTH / 8 - 1 downto 0);
    signal i_in_stream_data  : std_logic_vector(G_DATA_WIDTH - 1 downto 0);

    signal i_out_stream_ready : std_logic := '1';
    signal o_out_stream_valid : std_logic;
    signal o_out_stream_last  : std_logic;
    signal o_out_stream_be    : std_logic_vector(G_DATA_WIDTH / 8 - 1 downto 0);
    signal o_out_stream_data  : std_logic_vector(G_DATA_WIDTH - 1 downto 0);

begin

    ----------------------------------------------------------------------------
    -- DUT
    ----------------------------------------------------------------------------
    dut : entity work.crc_check
        generic map (
            G_DATA_WIDTH => G_DATA_WIDTH
        )
        port map (
            i_clk => i_clk,
            i_rst => i_rst,

            o_in_stream_ready => o_in_stream_ready,
            i_in_stream_valid => i_in_stream_valid,
            i_in_stream_last  => i_in_stream_last,
            i_in_stream_be    => i_in_stream_be,
            i_in_stream_data  => i_in_stream_data,

            i_out_stream_ready => i_out_stream_ready,
            o_out_stream_valid => o_out_stream_valid,
            o_out_stream_last  => o_out_stream_last,
            o_out_stream_be    => o_out_stream_be,
            o_out_stream_data  => o_out_stream_data
        );

    ----------------------------------------------------------------------------
    -- Clock generation
    ----------------------------------------------------------------------------
    tb_clock(i_clk, C_CLK_PERIOD);

    ----------------------------------------------------------------------------
    -- Simulation process
    ----------------------------------------------------------------------------
    p_sim : process is

    begin

        ------------------------------------------------------------------------
        -- Init Signals
        ------------------------------------------------------------------------
        i_rst <= '0';

        ------------------------------------------------------------------------
        -- Reset
        ------------------------------------------------------------------------
        i_rst <= '1';
        tb_clk_period(i_clk, 10);
        i_rst <= '0';

        ------------------------------------------------------------------------
        -- NEW TEST
        ------------------------------------------------------------------------


        tb_clk_period(i_clk, 100);

        ------------------------------------------------------------------------
        -- FINISH
        ------------------------------------------------------------------------
        tb_finish;

    end process;

end architecture tb;