.. _working-with-mataa:

Working with MATAA
==================

You work with MATAA by typing commands at the Octave prompt or by writing them
into scripts. Each MATAA function does one step: generate a test signal,
measure, transform, plot. ``help mataa_xxx`` shows how a function is used, and
the :doc:`function reference </reference/index>` lists them all by topic. If
you are new to Octave, see :ref:`getting-started-with-octave`.

This page walks through a first analysis, a first measurement, and
a loudspeaker measurement.

A first analysis (no hardware needed)
-------------------------------------

MATAA includes a measured impulse response, so you can try the analysis tools
straight away: the tweeter of the `CAFMEH <https://github.com/mbrennwa/cafmeh>`_
loudspeaker, measured outdoors on axis at 1 m, with a test signal of 1 V RMS.
The data are in Pa/V: the sound pressure per volt of drive, so they do not
depend on the level of the test signal.

Load the impulse response and plot it:

.. literalinclude:: ../../mataa_scripts/mataa_example_getting_started.m
   :language: octave
   :start-after: % [load]
   :end-before: % [load-end]

The plot shows the direct sound from the tweeter, followed by a long, weak tail
with noise and reflections. Keep only the first 5 ms (*gating*), and fade out
the end with a half window so the cut does not cause ripple in the frequency
response. In a room, end the gate before the first reflection from the floor,
walls or objects:

.. literalinclude:: ../../mataa_scripts/mataa_example_getting_started.m
   :language: octave
   :start-after: % [gate]
   :end-before: % [gate-end]

Calculate the frequency response, smoothed to 1/12 octave, and plot it. Because
the data are in Pa/V, the magnitude is in dB-SPL @ 1 Vrms, the sound pressure
level for a drive level of 1 V RMS:

.. literalinclude:: ../../mataa_scripts/mataa_example_getting_started.m
   :language: octave
   :start-after: % [response]
   :end-before: % [response-end]

To get the sound pressure at another drive level, for example 2.83 V RMS (1 W
into 8 Ω), multiply the impulse response by the drive level and give the unit
of the result (Pa):

.. literalinclude:: ../../mataa_scripts/mataa_example_getting_started.m
   :language: octave
   :start-after: % [drive]
   :end-before: % [drive-end]

Other views of the same data, for example the step response and the
energy-time curve:

.. literalinclude:: ../../mataa_scripts/mataa_example_getting_started.m
   :language: octave
   :start-after: % [more]
   :end-before: % [more-end]

All these commands are in the script ``mataa_example_getting_started``; run it
to see the plots.

The 5 ms gate limits the frequency resolution: below about 200 Hz
(1/5 ms) the result is not reliable. The script ``mataa_demo_loudspeaker``
runs a similar analysis step by step and adds a cumulative spectral decay
(waterfall) plot.

A first measurement: loopback
-----------------------------

Before measuring a real device, measure the sound card itself. Make sure PlayRec
is installed and your audio device is selected as described in
:ref:`using-playrec`, then connect the sound card output directly to its input
with a cable (left output to left input). ``mataa_selftest`` checks that the
audio input and output work.

Measure the impulse response of the cable with a one-second sine sweep at
48 kHz, allowing 0.2 s for the latency of the sound card:

.. code-block:: octave

   fs = 48000;
   s = mataa_signal_generator ('sweep', fs, 1, [20 20000]);
   [h,t,unit] = mataa_measure_IR (s, fs, 1, 0.2);
   [mag,phase,f,unit_mag] = mataa_IR_to_FR (h, t, 1/24, unit);
   mataa_plot_FR (mag, phase, f, 'loopback', [], 0, unit_mag);

For the impulse response and its unit, see :doc:`/theory/impulse_response`.
Without calibration, the unit is ``FS/FS`` (digital full scale per digital full
scale) and the magnitude is the gain in dB-FS/FS. The frequency response should
be flat over most of the audio range. Roll-off at the low and high ends comes
from the sound card. To get the gain in V/V, give a calibration file (see
:ref:`data-calibration`). The example uses ``GENERIC_ELECTRONIC_CHAIN.txt``, which
comes with MATAA. Its values are placeholders, so use a file that describes your
sound card to get the correct gain. The amplitude of the test signal (here
0.5 V) sets the level of the measurement, but not the result:

.. code-block:: octave

   [h,t,unit] = mataa_measure_IR (0.5*s, fs, 1, 0.2, 0, 'GENERIC_ELECTRONIC_CHAIN.txt', 'V');
   [mag,phase,f,unit_mag] = mataa_IR_to_FR (h, t, 1/24, unit);   % unit is 'V/V', gain in dB-V/V

The same commands measure amplifiers, filters and other electronic devices:
put the DUT between the output and the input.

Measuring a loudspeaker
-----------------------

For a loudspeaker, the chain is amplifier, loudspeaker and measurement
microphone with its preamplifier (see :ref:`measurement-setup`). With
a calibration file for this chain, the impulse response comes out in Pa/V (sound
pressure per volt of drive at the loudspeaker) and the frequency response in
dB-SPL @ 1 Vrms. As above, the generic file ``GENERIC_ACOUSTIC_CHAIN.txt`` in the
example only has placeholder values:

.. code-block:: octave

   fs = 48000;
   s = mataa_signal_generator ('sweep', fs, 1, [20 20000]);
   [h,t,unit] = mataa_measure_IR (s, fs, 1, 0.2, 0, 'GENERIC_ACOUSTIC_CHAIN.txt', 'V');   % unit is 'Pa/V'

Gate the impulse response before the first reflection, as in the first
analysis (look at the plot to find where it arrives), and calculate the
frequency response. :mat:func:`mataa_IR_window` finds the start of the impulse
response, keeps 0.2 ms before and 4 ms after it, and fades the section in and
out smoothly (here over the last 2 ms):

.. code-block:: octave

   [h,t] = mataa_IR_window (h, t, 0.0002, 0.004, 0.002);   % first reflection after 4 ms
   [mag,phase,f,unit_mag] = mataa_IR_to_FR (h, t, 1/12, unit);
   mataa_plot_FR (mag, phase, f, 'on axis, 1 m', [], 0, unit_mag);   % dB-SPL @ 1 Vrms

The result does not depend on the amplitude of the test signal (see
:doc:`/theory/impulse_response` for the unit of the impulse response). To get the
sound pressure level at a given drive level, for example 2.83 V RMS, multiply
the impulse response by the drive level and give the unit of the result:

.. code-block:: octave

   [mag,phase,f,unit_mag] = mataa_IR_to_FR (h * 2.83, t, 1/12, 'Pa');   % dB-SPL at 2.83 V RMS

For the background on gating and its limits, see *How Loudspeaker Impulse
Responses Become Sound Pressure Level (SPL) Plots* in the reading list below.

With a second sound card channel, MATAA can also record the signal at the
loudspeaker terminals as a reference and remove the response of the amplifier
and sound card from the result (``loopback`` argument of
:mat:func:`mataa_measure_IR`, see :ref:`sound-channel-allocation`).

Ready-made scripts
------------------

The scripts in ``mataa_scripts/`` combine these steps for typical
measurements. They ask for the measurement parameters and the calibration
file(s), and save the data. Leave the calibration prompt empty to use the
generic chain (``GENERIC_ACOUSTIC_CHAIN.txt`` for acoustic,
``GENERIC_ELECTRONIC_CHAIN.txt`` for electronic and impedance measurements), or
type the name of the chain file that describes your hardware (see
:doc:`calibration`). Variables that are already set in the workspace, for
example ``calfile``, are used without asking.

.. list-table::
   :header-rows: 1
   :widths: 35 65

   * - Script
     - Purpose
   * - ``mataa_acoustic_measure``, ``mataa_acoustic_process``
     - Measure and process the impulse response of a loudspeaker.
   * - ``mataa_electronic_measure``
     - Impulse response and transfer function of electronic devices.
   * - ``mataa_electronic_HD_analysis``
     - Harmonic distortion of an amplifier or similar device.
   * - ``mataa_impedance_measure``, ``mataa_impedance_process``
     - Measure and process impedance.
   * - ``mataa_demo_loudspeaker``
     - Analysis demo with the example impulse response (no hardware).
   * - ``mataa_selftest``
     - Check the MATAA set-up and the audio hardware.

Further reading
---------------

This manual is not an introduction to measurement techniques. Some
recommended sources:

1. M.S. Brennwald: `How Loudspeaker Impulse Responses Become Sound Pressure
   Level (SPL) Plots: The Good, the Bad, and the Ugly
   <https://mbrennwa.github.io/how-impulse-responses-become-spl-plots/how-impulse-responses-become-spl-plots.pdf>`_
   (PDF).

2. M.S. Brennwald: *MATAA: A Free Computer-Based Audio Analysis System*,
   audioXpress (7), 2007, with worked examples:
   `original <../downloads/MATAA_aX_original.pdf>`_,
   `more readable version <../downloads/MATAA_aX_readable.pdf>`_.

3. J. d’Appolito: *Testing Loudspeakers*, Audio Amateur Press, Peterborough,
   New Hampshire, USA, 1987.

4. J. d’Appolito: *Testing Loudspeakers: Which Measurements Matter* (Parts 1
   and 2), audioXpress (9, 10), 2008.

5. L. Olson: *A MLSSA Gallery*, 2006, http://www.nutshellhifi.com/MLS/
