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

entity tail_mark_tb is
    generic(
        G_DATA_WIDTH      : positive := 8 * 3;
        G_TAIL_MARK_BEATS : positive := 3
    );
end entity tail_mark_tb;

architecture tb of tail_mark_tb is

    ----------------------------------------------------------------------------
    -- Constants
    ----------------------------------------------------------------------------
    constant C_CLK_PERIOD : time := 10 ns;

    ----------------------------------------------------------------------------
    -- Types
    ----------------------------------------------------------------------------
    type t_stream_master is record
        valid : std_logic;
        last  : std_logic;
        be    : std_logic_vector(G_DATA_WIDTH / 8 - 1 downto 0);
        data  : std_logic_vector(G_DATA_WIDTH - 1 downto 0);
    end record;

    type t_stream_slave is record
        ready : std_logic;
    end record;

    ----------------------------------------------------------------------------
    -- DUT
    ----------------------------------------------------------------------------
    signal i_clk : std_logic;
    signal i_rst : std_logic;

    signal in_mst : t_stream_master;
    signal in_slv : t_stream_slave;

    signal out_mst : t_stream_master;
    signal out_slv : t_stream_slave;

    ----------------------------------------------------------------------------
    -- Procedures
    ----------------------------------------------------------------------------
    procedure pushDataBeat (
            signal clk : in  std_logic;
            signal mst : out t_stream_master;
            signal slv : in  t_stream_slave;

            data : in std_logic_vector(G_DATA_WIDTH - 1 downto 0);
            last : in std_logic                                       := '0';
            be   : in std_logic_vector(G_DATA_WIDTH / 8 - 1 downto 0) := (others => '1');

            constant timeout : time := 1 us
        ) is
    begin
        mst.data  <= data;
        mst.last  <= last;
        mst.be    <= be;
        mst.valid <= '1';
        wait for 1 ps;
        if (slv.ready /= '1') then
            wait until slv.ready = '1' for timeout;
            assert (slv.ready = '1')
                report "pushDataBeat(): Handshake Failed"
                severity error;
        end if;
        wait until rising_edge(clk);
        mst.valid <= '0';
    end procedure pushDataBeat;

begin

    ----------------------------------------------------------------------------
    -- DUT
    ----------------------------------------------------------------------------
    dut : entity work.tail_mark
        generic map (
            G_DATA_WIDTH      => G_DATA_WIDTH,
            G_TAIL_MARK_BEATS => G_TAIL_MARK_BEATS
        )
        port map (
            i_clk => i_clk,
            i_rst => i_rst,

            o_in_ready => in_slv.ready,
            i_in_valid => in_mst.valid,
            i_in_last  => in_mst.last,
            i_in_be    => in_mst.be,
            i_in_data  => in_mst.data,

            i_out_ready => out_slv.ready,
            o_out_valid => out_mst.valid,
            o_out_last  => out_mst.last,
            o_out_be    => out_mst.be,
            o_out_data  => out_mst.data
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

        out_slv.ready <= '1';

        ------------------------------------------------------------------------
        -- Reset
        ------------------------------------------------------------------------
        i_rst <= '1';
        tb_clk_period(i_clk, 10);
        i_rst <= '0';

        ------------------------------------------------------------------------
        -- TEST
        ------------------------------------------------------------------------

        pushDataBeat(i_clk, in_mst, in_slv, x"010009");
        pushDataBeat(i_clk, in_mst, in_slv, x"010008");
        pushDataBeat(i_clk, in_mst, in_slv, x"010007");
        pushDataBeat(i_clk, in_mst, in_slv, x"010006");
        pushDataBeat(i_clk, in_mst, in_slv, x"010005");
        pushDataBeat(i_clk, in_mst, in_slv, x"010004");
        pushDataBeat(i_clk, in_mst, in_slv, x"010003");
        pushDataBeat(i_clk, in_mst, in_slv, x"010002");
        pushDataBeat(i_clk, in_mst, in_slv, x"010001", last => '1');
        tb_clk_period(i_clk, 10);

        pushDataBeat(i_clk, in_mst, in_slv, x"020007");
        pushDataBeat(i_clk, in_mst, in_slv, x"020006");
        pushDataBeat(i_clk, in_mst, in_slv, x"020005");
        pushDataBeat(i_clk, in_mst, in_slv, x"020004");
        pushDataBeat(i_clk, in_mst, in_slv, x"020003");
        tb_clk_period(i_clk, 10);
        pushDataBeat(i_clk, in_mst, in_slv, x"020002");
        pushDataBeat(i_clk, in_mst, in_slv, x"020001", last => '1');
        tb_clk_period(i_clk, 10);

        pushDataBeat(i_clk, in_mst, in_slv, x"030007");
        pushDataBeat(i_clk, in_mst, in_slv, x"030006");
        pushDataBeat(i_clk, in_mst, in_slv, x"030005");
        pushDataBeat(i_clk, in_mst, in_slv, x"030004");
        pushDataBeat(i_clk, in_mst, in_slv, x"030003");
        pushDataBeat(i_clk, in_mst, in_slv, x"030002");
        tb_clk_period(i_clk, 10);
        pushDataBeat(i_clk, in_mst, in_slv, x"030001", last => '1');
        tb_clk_period(i_clk, 10);



        pushDataBeat(i_clk, in_mst, in_slv, x"110007");
        pushDataBeat(i_clk, in_mst, in_slv, x"110006");
        pushDataBeat(i_clk, in_mst, in_slv, x"110005");
        pushDataBeat(i_clk, in_mst, in_slv, x"110004");
        pushDataBeat(i_clk, in_mst, in_slv, x"110003");
        pushDataBeat(i_clk, in_mst, in_slv, x"110002");
        pushDataBeat(i_clk, in_mst, in_slv, x"110001", last => '1');
        pushDataBeat(i_clk, in_mst, in_slv, x"220009");
        pushDataBeat(i_clk, in_mst, in_slv, x"220008");
        pushDataBeat(i_clk, in_mst, in_slv, x"220007");
        pushDataBeat(i_clk, in_mst, in_slv, x"220006");
        pushDataBeat(i_clk, in_mst, in_slv, x"220005");
        pushDataBeat(i_clk, in_mst, in_slv, x"220004");
        pushDataBeat(i_clk, in_mst, in_slv, x"220003");
        tb_clk_period(i_clk, 10);
        pushDataBeat(i_clk, in_mst, in_slv, x"220002");
        pushDataBeat(i_clk, in_mst, in_slv, x"220001", last => '1');
        pushDataBeat(i_clk, in_mst, in_slv, x"330003");
        pushDataBeat(i_clk, in_mst, in_slv, x"330006");
        pushDataBeat(i_clk, in_mst, in_slv, x"330005");
        pushDataBeat(i_clk, in_mst, in_slv, x"330004");
        pushDataBeat(i_clk, in_mst, in_slv, x"330003");
        pushDataBeat(i_clk, in_mst, in_slv, x"330002");
        tb_clk_period(i_clk, 10);
        pushDataBeat(i_clk, in_mst, in_slv, x"330001", last => '1');
        tb_clk_period(i_clk, 10);



        pushDataBeat(i_clk, in_mst, in_slv, x"A1A2A3");
        pushDataBeat(i_clk, in_mst, in_slv, x"A4A5A6");
        pushDataBeat(i_clk, in_mst, in_slv, x"A7A8A9");
        pushDataBeat(i_clk, in_mst, in_slv, x"B1B2B3");
        pushDataBeat(i_clk, in_mst, in_slv, x"B4B5B6");
        pushDataBeat(i_clk, in_mst, in_slv, x"B7B8B9", last => '1');
        tb_clk_period(i_clk, 10);

        pushDataBeat(i_clk, in_mst, in_slv, x"C1C2C3");
        pushDataBeat(i_clk, in_mst, in_slv, x"C4C5C6");
        pushDataBeat(i_clk, in_mst, in_slv, x"C7C8C9");
        pushDataBeat(i_clk, in_mst, in_slv, x"D1D2D3");
        pushDataBeat(i_clk, in_mst, in_slv, x"D4D5D6");
        pushDataBeat(i_clk, in_mst, in_slv, x"D7D8D9", last => '1');
        tb_clk_period(i_clk, 10);

        pushDataBeat(i_clk, in_mst, in_slv, x"221100");
        pushDataBeat(i_clk, in_mst, in_slv, x"554433");
        pushDataBeat(i_clk, in_mst, in_slv, x"887766");
        pushDataBeat(i_clk, in_mst, in_slv, x"BBAA99");
        pushDataBeat(i_clk, in_mst, in_slv, x"EEDDCC");
        pushDataBeat(i_clk, in_mst, in_slv, x"0000FF", last => '1', be => "001");
        tb_clk_period(i_clk, 10);

        pushDataBeat(i_clk, in_mst, in_slv, x"FFEEDD");
        pushDataBeat(i_clk, in_mst, in_slv, x"CCBBAA");
        pushDataBeat(i_clk, in_mst, in_slv, x"998877");
        pushDataBeat(i_clk, in_mst, in_slv, x"665544");
        pushDataBeat(i_clk, in_mst, in_slv, x"332211");
        pushDataBeat(i_clk, in_mst, in_slv, x"000000", last => '1', be => "001");
        tb_clk_period(i_clk, 10);

        pushDataBeat(i_clk, in_mst, in_slv, x"123456");
        pushDataBeat(i_clk, in_mst, in_slv, x"789ABC");
        pushDataBeat(i_clk, in_mst, in_slv, x"123DEF");
        pushDataBeat(i_clk, in_mst, in_slv, x"456789");
        pushDataBeat(i_clk, in_mst, in_slv, x"ABCDEF");
        pushDataBeat(i_clk, in_mst, in_slv, x"123456");
        pushDataBeat(i_clk, in_mst, in_slv, x"789ABC");
        pushDataBeat(i_clk, in_mst, in_slv, x"000DEF", last => '1', be => "011");
        tb_clk_period(i_clk, 20);

        ------------------------------------------------------------------------
        -- FINISH
        ------------------------------------------------------------------------
        tb_finish;

    end process;

end architecture tb;