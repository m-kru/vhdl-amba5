library ieee;
  use ieee.std_logic_1164.all;

library types;
  use types.fstring.all;

library work;
  use work.axi_stream.all;

-- The packet_tap package implements module for splitting off a copy of AXI stream packet.
package packet_tap is

  -- packet_tap_t internal state.
  type tap_state_t is (
    TAP_IDLE,          -- The tap is waiting for the input packet
    TAP_IGNORE_PACKET, -- The tap is ignoring current input packet
    TAP_COPY_PACKET    -- The tap is copying current input packet
  );

  -- The packet_tap_t allows splitting off a copy of AXI stream packet.
  --
  -- The packet copy can be used for any purpose.
  -- However, it is usually used for logging, monitoring or debugging.
  --
  -- As the tap only observes the input stream, it does not drive the input stream ready signal.
  -- This implies that the output stream can not support backpressure.
  -- There is no output stream ready signal in the clock function.
  -- It is assumed to always be set to '1'.
  --
  -- NOTE: The tap supports only Continuous packets.
  -- The stream must have the Continuous_Packets property of the AXI5-Stream specification
  -- In practice, the tap can handle a single packet in case of transfer interleaving if
  -- id and dest in the clock function match only that particular packet.
  type packet_tap_t is record
    -- Configuration elements
    REPORT_PREFIX : fstr256_t; -- Optional REPORT_PREFIX used in report messages.
    -- Output elements
    ostrm : stream1024_t; -- Copied output stream
    -- Internal elements
    state : tap_state_t;
  end record;

  -- Initializes packet_tap_t to the default TAP_IDLE state.
  function init (REPORT_PREFIX : string := "axi_stream: packet_tap: ") return packet_tap_t;

  -- Clocks the packet_tap_t state.
  -- Narrower input streams are converted to stream1024_t internally.
  --
  -- A beat is transferred when (istrm.valid = '1' and iready = '1').
  --
  -- The iready parameter shall be driven by the module owning the input stream handshake.
  -- Tie it to '1', if the input stream sink is always ready.
  --
  -- The tap_next parameter determines whether next packet should be tapped.
  -- It is sampled on the first transferred beat of each packet.
  -- Pulsing tap_next during a packet is simply ignored.
  --
  -- The id and dest parameters are bit patterns and are used to identify packets that shall be tapped.
  -- The VHDL-2008 matching operator ?= is used.
  -- Use '-' to match anything.
  function clock (
    pkt_tap  : packet_tap_t;
    istrm    : stream8_t;
    iready   : std_logic;
    tap_next : std_logic := '1';
    id       : std_logic_vector(7 downto 0) := (others => '-');
    dest     : std_logic_vector(7 downto 0) := (others => '-')
  ) return packet_tap_t;

  function clock (
    pkt_tap  : packet_tap_t;
    istrm    : stream16_t;
    iready   : std_logic;
    tap_next : std_logic := '1';
    id       : std_logic_vector(7 downto 0) := (others => '-');
    dest     : std_logic_vector(7 downto 0) := (others => '-')
  ) return packet_tap_t;

  function clock (
    pkt_tap  : packet_tap_t;
    istrm    : stream32_t;
    iready   : std_logic;
    tap_next : std_logic := '1';
    id       : std_logic_vector(7 downto 0) := (others => '-');
    dest     : std_logic_vector(7 downto 0) := (others => '-')
  ) return packet_tap_t;

  function clock (
    pkt_tap  : packet_tap_t;
    istrm    : stream64_t;
    iready   : std_logic;
    tap_next : std_logic := '1';
    id       : std_logic_vector(7 downto 0) := (others => '-');
    dest     : std_logic_vector(7 downto 0) := (others => '-')
  ) return packet_tap_t;

  function clock (
    pkt_tap  : packet_tap_t;
    istrm    : stream128_t;
    iready   : std_logic;
    tap_next : std_logic := '1';
    id       : std_logic_vector(7 downto 0) := (others => '-');
    dest     : std_logic_vector(7 downto 0) := (others => '-')
  ) return packet_tap_t;

  function clock (
    pkt_tap  : packet_tap_t;
    istrm    : stream256_t;
    iready   : std_logic;
    tap_next : std_logic := '1';
    id       : std_logic_vector(7 downto 0) := (others => '-');
    dest     : std_logic_vector(7 downto 0) := (others => '-')
  ) return packet_tap_t;

  function clock (
    pkt_tap  : packet_tap_t;
    istrm    : stream512_t;
    iready   : std_logic;
    tap_next : std_logic := '1';
    id       : std_logic_vector(7 downto 0) := (others => '-');
    dest     : std_logic_vector(7 downto 0) := (others => '-')
  ) return packet_tap_t;

  function clock (
    pkt_tap  : packet_tap_t;
    istrm    : stream1024_t;
    iready   : std_logic;
    tap_next : std_logic := '1';
    id       : std_logic_vector(7 downto 0) := (others => '-');
    dest     : std_logic_vector(7 downto 0) := (others => '-')
  ) return packet_tap_t;

end package;


package body packet_tap is

  function init (REPORT_PREFIX : string := "axi_stream: packet_tap: ") return packet_tap_t is
  begin
    return (
      REPORT_PREFIX => to_fstr256(REPORT_PREFIX),
      ostrm         => work.axi_stream.init,
      state         => TAP_IDLE
    );
  end function;


  function clock_idle (
    pkt_tap  : packet_tap_t;
    istrm    : stream1024_t;
    iready   : std_logic;
    tap_next : std_logic;
    id       : std_logic_vector(7 downto 0);
    dest     : std_logic_vector(7 downto 0)
  ) return packet_tap_t is
    variable pt : packet_tap_t := pkt_tap;
  begin
    if istrm.valid = '1' and iready = '1' and
       (istrm.id ?= id) = '1' and (istrm.dest ?= dest) = '1' then
      if tap_next = '1' then
        pt.ostrm.valid := '1';
        if istrm.last /= '1' then
          pt.state := TAP_COPY_PACKET;
        end if;
      elsif istrm.last /= '1' then
        pt.state := TAP_IGNORE_PACKET;
      end if;
    end if;

    return pt;
  end function;


  function clock_ignore (
    pkt_tap : packet_tap_t;
    istrm   : stream1024_t;
    iready  : std_logic;
    id      : std_logic_vector(7 downto 0);
    dest    : std_logic_vector(7 downto 0)
  ) return packet_tap_t is
    variable pt : packet_tap_t := pkt_tap;
  begin
    if is_last(istrm) and iready = '1' and
       (istrm.id ?= id) = '1' and (istrm.dest ?= dest) = '1' then
      pt.state := TAP_IDLE;
    end if;

    return pt;
  end function;


  function clock_copy (
    pkt_tap : packet_tap_t;
    istrm   : stream1024_t;
    iready  : std_logic;
    id      : std_logic_vector(7 downto 0);
    dest    : std_logic_vector(7 downto 0)
  ) return packet_tap_t is
    variable pt : packet_tap_t := pkt_tap;
  begin
    if istrm.valid = '1' and iready = '1' and
       (istrm.id ?= id) = '1' and (istrm.dest ?= dest) = '1' then
      pt.ostrm.valid := '1';
      if istrm.last = '1' then
        pt.state := TAP_IDLE;
      end if;
    end if;

    return pt;
  end function;


  function clock (
    pkt_tap  : packet_tap_t;
    istrm    : stream1024_t;
    iready   : std_logic;
    tap_next : std_logic := '1';
    id       : std_logic_vector(7 downto 0) := (others => '-');
    dest     : std_logic_vector(7 downto 0) := (others => '-')
  ) return packet_tap_t is
    variable pt : packet_tap_t := pkt_tap;
  begin
    pt.ostrm := istrm;
    pt.ostrm.valid := '0';

    case pt.state is
    when TAP_IDLE          => pt := clock_idle   (pt, istrm, iready, tap_next, id, dest);
    when TAP_IGNORE_PACKET => pt := clock_ignore (pt, istrm, iready,           id, dest);
    when TAP_COPY_PACKET   => pt := clock_copy   (pt, istrm, iready,           id, dest);
    when others => report "unimplemented state " & tap_state_t'image(pt.state) severity failure;
    end case;

    if pt.ostrm.valid = '1' then
      if pkt_tap.state = TAP_IDLE then
        report to_string(pt.REPORT_PREFIX) & "starting packet copy";
      end if;
      if pt.ostrm.last = '1' then
        report to_string(pt.REPORT_PREFIX) & "finished packet copy";
      end if;
    end if;

    return pt;
  end function;


  function clock (
    pkt_tap  : packet_tap_t;
    istrm    : stream8_t;
    iready   : std_logic;
    tap_next : std_logic := '1';
    id       : std_logic_vector(7 downto 0) := (others => '-');
    dest     : std_logic_vector(7 downto 0) := (others => '-')
  ) return packet_tap_t is
  begin
    return clock(pkt_tap, to_stream1024(istrm), iready, tap_next, id, dest);
  end function;


  function clock (
    pkt_tap  : packet_tap_t;
    istrm    : stream16_t;
    iready   : std_logic;
    tap_next : std_logic := '1';
    id       : std_logic_vector(7 downto 0) := (others => '-');
    dest     : std_logic_vector(7 downto 0) := (others => '-')
  ) return packet_tap_t is
  begin
    return clock(pkt_tap, to_stream1024(istrm), iready, tap_next, id, dest);
  end function;


  function clock (
    pkt_tap  : packet_tap_t;
    istrm    : stream32_t;
    iready   : std_logic;
    tap_next : std_logic := '1';
    id       : std_logic_vector(7 downto 0) := (others => '-');
    dest     : std_logic_vector(7 downto 0) := (others => '-')
  ) return packet_tap_t is
  begin
    return clock(pkt_tap, to_stream1024(istrm), iready, tap_next, id, dest);
  end function;


  function clock (
    pkt_tap  : packet_tap_t;
    istrm    : stream64_t;
    iready   : std_logic;
    tap_next : std_logic := '1';
    id       : std_logic_vector(7 downto 0) := (others => '-');
    dest     : std_logic_vector(7 downto 0) := (others => '-')
  ) return packet_tap_t is
  begin
    return clock(pkt_tap, to_stream1024(istrm), iready, tap_next, id, dest);
  end function;


  function clock (
    pkt_tap  : packet_tap_t;
    istrm    : stream128_t;
    iready   : std_logic;
    tap_next : std_logic := '1';
    id       : std_logic_vector(7 downto 0) := (others => '-');
    dest     : std_logic_vector(7 downto 0) := (others => '-')
  ) return packet_tap_t is
  begin
    return clock(pkt_tap, to_stream1024(istrm), iready, tap_next, id, dest);
  end function;


  function clock (
    pkt_tap  : packet_tap_t;
    istrm    : stream256_t;
    iready   : std_logic;
    tap_next : std_logic := '1';
    id       : std_logic_vector(7 downto 0) := (others => '-');
    dest     : std_logic_vector(7 downto 0) := (others => '-')
  ) return packet_tap_t is
  begin
    return clock(pkt_tap, to_stream1024(istrm), iready, tap_next, id, dest);
  end function;


  function clock (
    pkt_tap  : packet_tap_t;
    istrm    : stream512_t;
    iready   : std_logic;
    tap_next : std_logic := '1';
    id       : std_logic_vector(7 downto 0) := (others => '-');
    dest     : std_logic_vector(7 downto 0) := (others => '-')
  ) return packet_tap_t is
  begin
    return clock(pkt_tap, to_stream1024(istrm), iready, tap_next, id, dest);
  end function;

end package body packet_tap;
