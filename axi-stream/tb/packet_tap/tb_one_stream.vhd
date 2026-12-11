library ieee;
  use ieee.std_logic_1164.all;

library types;
  use types.data.data8_t;

library amba5_axi_stream;
  use amba5_axi_stream.axi_stream.all;
  use amba5_axi_stream.checker;
  use amba5_axi_stream.packet_tap.all;

entity tb_one_stream is
end entity;

architecture test of tb_one_stream is

  constant CLK_PERIOD : time := 10 ns;
  signal clk : std_logic := '0';

  constant STREAM_ID   : std_logic_vector(7 downto 0) := x"A5";
  constant STREAM_DEST : std_logic_vector(7 downto 0) := x"2F";

  function make_beat (
    data : data8_t;
    last : std_logic := '0';
    strb : std_logic_vector(0 downto 0) := "1"
  ) return stream8_t is
  begin
    return init(
      data => data, strb => strb, user => "1", valid => '1',
      last => last, id => STREAM_ID, dest => STREAM_DEST
    );
  end function;

  constant IDLE_BEAT    : stream8_t := init;
  constant FIRST_BEAT   : stream8_t := make_beat(x"11");
  constant MIDDLE_BEAT  : stream8_t := make_beat(x"22", strb => "0");
  constant LAST_BEAT    : stream8_t := make_beat(x"33", last => '1');
  constant IGNORED_HEAD : stream8_t := make_beat(x"44");
  constant IGNORED_TAIL : stream8_t := make_beat(x"55", last => '1');
  constant SINGLE_BEAT  : stream8_t := make_beat(x"66", last => '1');

  signal istrm    : stream8_t := IDLE_BEAT;
  signal iready   : std_logic := '1';
  signal tap_next : std_logic := '0';
  signal tap      : packet_tap_t := init;

begin

  clk <= not clk after CLK_PERIOD / 2;


  DUT : process (clk)
  begin
    if rising_edge(clk) then
      tap <= clock(
        tap, istrm, iready, tap_next, id => STREAM_ID, dest => STREAM_DEST
      );
    end if;
  end process;


  stream_checkers : process (clk)
    variable ick : checker.checker_t := checker.init("input stream checker: ");
    variable ock : checker.checker_t := checker.init("tap output checker: ");
  begin
    if rising_edge(clk) then
      ick := checker.clock(ick, istrm, iready);
      assert ick.errors_o = INTERFACE_ERRORS_NONE
        report "invalid input stream" severity failure;

      ock := checker.clock(ock, tap.ostrm);
      assert ock.errors_o = INTERFACE_ERRORS_NONE
        report "invalid tap output stream" severity failure;
    end if;
  end process;


  main : process

    procedure cycle (
      beat        : stream8_t;
      msg         : string;
      ready       : std_logic := '1';
      sel_next    : std_logic := '1';
      expect_copy : boolean := false
    ) is
    begin
      istrm <= beat;
      iready <= ready;
      tap_next <= sel_next;

      wait until falling_edge(clk);

      if expect_copy then
        assert tap.ostrm = to_stream1024(beat)
          report msg & ": copied beat differs from input" severity failure;
      else
        assert tap.ostrm.valid = '0'
          report msg & ": unexpected valid tap output" severity failure;
      end if;
    end procedure;

  begin
    cycle(IDLE_BEAT, "idle input");

    cycle(FIRST_BEAT,  "stalled first beat", ready => '0', sel_next => '0');

    cycle(FIRST_BEAT,  "accepted first beat", expect_copy => true);
    cycle(MIDDLE_BEAT, "middle beat with sel_next low", sel_next => '0', expect_copy => true);
    cycle(IDLE_BEAT,   "valid gap within selected packet", sel_next => '0');
    cycle(LAST_BEAT,   "stalled final beat", ready => '0', sel_next => '0');
    cycle(LAST_BEAT,   "accepted final beat", sel_next => '0', expect_copy => true);

    cycle(IGNORED_HEAD, "unselected packet first beat", sel_next => '0');
    cycle(IGNORED_TAIL, "stalled final beat of unselected packet", ready => '0');
    cycle(IGNORED_TAIL, "unselected packet final beat with sel_next high");
    cycle(SINGLE_BEAT,  "selected single-beat packet", expect_copy => true);
    cycle(SINGLE_BEAT,  "unselected single-beat packet", sel_next => '0');
    cycle(IDLE_BEAT,    "idle after final packet");

    std.env.finish;
  end process;

end architecture;
