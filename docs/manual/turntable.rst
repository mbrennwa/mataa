.. _turntable:

Turntable
=========

MATAA can control a programmable turntable for polar measurements, for example
to measure the off-axis response of a loudspeaker. At present, MATAA supports
the ComXim turntables over their USB serial interface. MATAA was tested on
Linux with an NT600RUBL100ProV6 (firmware V2R05C02).

Requirements
------------

- The Octave package **instrument-control** (Debian/Ubuntu:
  ``sudo apt install octave-instrument-control``, elsewhere
  ``pkg install -forge instrument-control``). See :ref:`octave-packages`.
- Read and write access to the serial device. On Debian and Ubuntu, add your
  user to the ``dialout`` group (``sudo adduser $USER dialout``, then log out
  and in again).
- Command acknowledgments enabled on the controller (the factory default).

The turntable appears as a serial device such as ``/dev/ttyUSB0``. The name
under ``/dev/serial/by-id/`` (for example
``/dev/serial/by-id/usb-1a86_USB_Serial-if00-port0``) does not change when
other USB serial devices are plugged in, so it is the better choice in scripts.

Usage
-----

.. code-block:: octave

   tt = mataa_turntable_open ('/dev/ttyUSB0');
   mataa_turntable_zero (tt);        % current orientation is 0 degrees
   mataa_turntable_moveto (tt, 30);  % absolute angle: 30 degrees from zero
   mataa_turntable_moveby (tt, 10);  % relative rotation: 10 degrees farther
   angle = mataa_turntable_position (tt)
   clear tt                          % closes the connection (also happens automatically when tt goes out of scope)

Positive angles are clockwise. Each move waits until the controller reports
that the movement is complete (``TB_END`` event) and then for the settling time
given to :mat:func:`mataa_turntable_open`. Absolute moves
(:mat:func:`mataa_turntable_moveto`) and :mat:func:`mataa_turntable_position`
need position readback (firmware V2R03C01 or later).

A polar measurement is a loop over the angles:

.. code-block:: octave

   angles = -90:10:90;
   settling = 2;  % seconds to wait after each move, so the DUT stops swaying
   tt = mataa_turntable_open ('/dev/ttyUSB0', [], settling);  % [] = default timeout
   mataa_turntable_zero (tt);  % loudspeaker on axis
   for k = 1:numel (angles)
       mataa_turntable_moveto (tt, angles(k), 0.02);
       % measure here, e.g. with mataa_measure_IR, and store the result
   end
   mataa_turntable_moveto (tt, 0);  % back on axis
   clear tt  % closes the connection

Use :mat:func:`mataa_turntable_moveto` rather than repeated
:mat:func:`mataa_turntable_moveby` calls: the controller rounds every step (see
below), and only absolute moves correct the accumulated error.

If a command times out, MATAA refuses further commands on that connection,
because a late reply from the controller could be taken as the answer to the
next command. Check that the turntable is idle, then close and reopen the
connection.

Cable lock
----------

A turntable can rotate any number of turns, which winds up the cables to the
loudspeaker on the platter. By default, MATAA keeps the rotation within -180 to
+180 degrees from zero and never crosses the ±180° position. Where the shortest
way would cross it, the turntable takes the long way through 0°:

.. code-block:: octave

   mataa_turntable_moveto (tt, 160);
   mataa_turntable_moveto (tt, -170);  % moves -330 degrees through 0, not +30 degrees across 180
   mataa_turntable_moveto (tt, 170);
   mataa_turntable_moveby (tt, 20);    % moves -340 degrees through 0 to -170 degrees

:mat:func:`mataa_turntable_moveby` moves to the current angle plus the given
angle, modulo 360 (a move by 370 degrees moves by 10 degrees). The turntable
reaches ±180° from the side it is on and leaves it only backwards: at +180°
(reached clockwise), a move to -170° goes -350° through 0°.
:mat:func:`mataa_turntable_position` returns +180 or -180 accordingly (the
controller itself does not distinguish them).

The lock needs position readback (firmware V2R03C01 or later). When the
connection is opened, MATAA starts from the controller reading, assuming that
the cables are not wound up at that point (for example by an earlier session
without the lock, or by another program). If the controller reads ±180°, the
side is not known, and a warning (``MATAA:TurntableAtEndStop``) asks you to
check the cables. After each move, MATAA compares the controller reading with
the rotation it expects. A difference of more than 1° (the table was moved
outside MATAA, or a move went wrong) gives a warning
(``MATAA:TurntablePositionDrift``); check the cables. Zero the turntable
(:mat:func:`mataa_turntable_zero`) only when the cables are not wound up.

To turn the lock off (for example with a slip ring, or for a full turn), open
the turntable with ``lock = false``:

.. code-block:: octave

   tt = mataa_turntable_open ('/dev/ttyUSB0', [], [], [], false);

Plotting the polar response
---------------------------

:mat:func:`mataa_plot_polars` plots the frequency responses at all angles: the
levels as curves (upper panel) and, as a map over frequency and angle, the
levels relative to the mean level within ±10° of the axis (lower panel). It
takes frequency-domain data, so process the impulse responses first. The right
gate and smoothing depend on the measurement (distance to the nearest
reflection, arrival time of the sound at each angle). For example, with the
impulse responses stored as ``H{k}``, ``T{k}`` (unit ``unit``) in the loop
above:

.. code-block:: octave

   M = F = cell (size (angles));
   for k = 1:numel (angles)
       t0 = mataa_guess_IR_start (H{k}, T{k});
       [h, t] = mataa_signal_crop (H{k}, T{k}, t0 - 0.2e-3, t0 + 5e-3);  % gate: 5 ms after the arrival of the sound
       [h, t] = mataa_signal_pad_zeros (h, t, 0.1);                       % fine frequency grid
       [mag, phase, f, unit_mag] = mataa_IR_to_FR (h, t, [], unit);
       [M{k}, ~, F{k}] = mataa_FR_smooth (mag, phase, f, 1/12);
   end
   mataa_plot_polars (M, F, angles, 'horizontal', unit_mag, struct ('f_range', [300 20000]));

For a loudspeaker that is symmetric about the axis, measure from 0° to 90° only
and add ``'mirror', true`` to the options. The options also select the panels,
the reference level, the colours and the style of the map (colour bands,
continuous colours, contour lines); see :mat:func:`mataa_plot_polars`.

ComXim notes
------------

Power-up behaviour
   The controller starts with the rotation parameters stored in its flash. The
   factory default is continuous rotation, so the table spins after power-up.
   ``CT+SETSTOP();`` stops it, and so does any single move
   (:mat:func:`mataa_turntable_moveby`). To make the table stay still at
   power-up, store stepped mode with zero angle, for example with a serial
   terminal at 115200 baud::

      CT();  CT+SETMODE(1);  CT+SETANGLE(0);  CT+SETREPEATTIMES(0);
      CT+SETPAUSETIME(0);  CT+SAVECONF();

   This was verified on one unit (no movement after a power cycle). To restore
   the factory behaviour: ``CT+SETMODE(0);  CT+SAVECONF();``. Single moves
   overwrite the controller's current (unsaved) step angle, so do not send
   ``CT+SAVECONF();`` after moving unless the angle is reset to 0 first, or the
   table will step at the next power-up.

Speed
   :mat:func:`mataa_turntable_open` sends ``CT+SETSPEED`` every time because the
   controller forgets the speed at power-up. The level is 0 to 127, higher is
   slower, and the default is 40 (see the next section). Levels above about 40
   are no slower (about 3.7 s per 10 degree move). There is no acceleration
   setting. The expected duration of a move
   (0.37 s per degree) is added to the
   timeout of the move, so the timeout given to
   :mat:func:`mataa_turntable_open` only needs to cover the controller's response time.

Replies and heartbeat
   Replies end with ``;`` (``CR+OK;``), the angle reply with CR LF. At the end
   of a move the controller sends ``CR+EVENT=TB_PAUSE;`` and about 0.17 s later
   ``CR+EVENT=TB_END;``. MATAA waits for ``TB_END`` and ignores ``TB_PAUSE``.
   Between replies, the controller sends ``#`` bytes about once per second
   (heartbeat). Sometimes a ``#`` takes the place of the ``;`` at the end of a
   reply (``CR+OK#``, seen once in about 300 replies). MATAA therefore takes
   ``#`` as the end of a reply. It also ends a reply where the next one starts
   (``CR+`` or ``OffsetAngle``), in case the terminator is lost otherwise or a
   reply was cut off (for example by closing the port during a reply), and it
   accepts ``CR+OK`` and ``CR+EVENT=TB_END`` with extra bytes at the end (seen:
   ``CR+OKG`` and ``CR+OK`` followed by the byte 0x8F, both followed by ``#``).
   A move is complete when ``TB_END`` arrives, also if its ``CR+OK`` was
   garbled. MATAA itself sends no heartbeat: the controller keeps the
   connection open without one.

Position readback
   The controller reports its own count of the commanded movement, not a
   measured angle, so lost steps do not show in
   :mat:func:`mataa_turntable_position`. The reply
   (``CT+GETOFFSETANGLE``) is a signed angle from -180 to 180 degrees followed
   by a degree sign in GBK encoding, which MATAA handles. The controller
   sometimes ignores a position request and only sends its ``#`` heartbeat
   bytes (seen once in a long polar measurement). MATAA therefore sends the
   request again if there is no reply within 3 s. Motion commands are never
   repeated.

Firmware differences
   - ``CT+TURNSINGLE`` needs firmware V2R04C02 or later. Older firmware only
     knows the misspelt ``CT+TRUNSINGLE``. MATAA tries ``TURNSINGLE`` first and
     falls back automatically.
   - Firmware V2R05C02 (and possibly others) rejects the bare ``CT();`` that
     :mat:func:`mataa_turntable_open` sends first to check the connection
     (``CR+ERR=52``, unknown command). The controller has answered, so MATAA
     ignores this error and continues.
   - ``CT+GETFWV();`` returns the firmware version.

Manual
   The command list is in section 6.3 of the manufacturer's user guide. A copy
   (English V1.5, 2025, copyright ComXim) is in ``docs/hardware/`` of the MATAA
   source.

Lost steps with heavy loads
---------------------------

These measurements were made with a 60 cm platter loaded with a 32 kg block
(80 cm x 52 cm x 32 cm, long side flat, centred on the platter) plus a 28 kg
weight centred on the platter rim. Marks on the platter and on the base were
compared by eye (about 1 mm, or 0.2 degrees at the rim).

- At fast speed levels the platter lost about 0.2 degrees at every start and
  stop: 36 moves of 10 degrees at level 1 left the mark 4 cm (7.6 degrees)
  behind. At levels 40 and 60 the error stayed within about 0.2 degrees
  (1 mm).
- With the count zeroed at aligned marks, 72 moves of 5 degrees at level 40
  left the controller count at -0.54 degrees (2.8 mm at the rim), while the
  mark was 5 mm (0.95 degrees) behind. Most of the lag is the controller
  rounding each 5 degree step to 4.99 degrees. Only about 0.4 degrees
  (0.006 degrees per move, near the reading precision) is unexplained,
  probably slip.
- 36 moves of 10 degrees left the mark 1 mm (0.2 degrees) ahead, also close to
  the rounding drift.

The rounding shows in the controller count, so
:mat:func:`mataa_turntable_moveto` corrects it (a tolerance of 0.02 degrees is
reasonable). Repeated :mat:func:`mataa_turntable_moveby` calls let it
accumulate.

To check your own turntable and load, use the interactive test
``tests/mataa_test_turntable_slip.m``. Align a mark on the platter with a mark
on the base, run the test, and enter the offset between the marks at the end.
The test compares it with the controller count and reports any lost steps::

   addpath /path/to/mataa/tests
   mataa_test_turntable_slip ('/dev/ttyUSB0', 40, 5, 72, 300)

The arguments are the port, the speed level, the step size (degrees), the
number of steps and the radius of the mark (mm).

Communication stress test
-------------------------

``tests/mataa_test_turntable_torture.m`` checks when the controller stops
answering. It talks to the controller directly, not through the MATAA driver.
It sends position queries and short back-and-forth moves with different pauses
between the commands, and it sends a query in the middle of a move. Every byte
sent and received is written to a log file with a time stamp. After a failure,
the test checks what brings the controller back (new queries or reopening the
port). At the end it prints a summary for each phase and pause::

   addpath /path/to/mataa/tests
   R = mataa_test_turntable_torture ('/dev/ttyUSB0');

See ``help mataa_test_turntable_torture`` for the options (speed level, step
size, repetitions, pauses, idle time, log file).

``tests/mataa_test_turntable_monkey.m`` uses the MATAA turntable functions as a
user or script would, but in random order, with random angles, random pauses,
idle times and reconnections. It logs each call and its result, and checks the
reported positions::

   R = mataa_test_turntable_monkey ('/dev/ttyUSB0', 30);  % 30 minutes
