.. _data-calibration:

Data Calibration
================

Without calibration, MATAA works with the raw numbers that the sound card
sends and receives: a test signal runs from -1 to +1 (digital full scale),
and a recorded signal is a fraction of full scale. Calibration turns these
numbers into physical units, for example volts at the DUT input and pascals
at the microphone. It also removes the frequency response of the
measurement hardware (for example the response of a measurement microphone)
from the result.

The measurement chain
---------------------

The calibration describes the hardware of the
:ref:`measurement set-up <measurement-setup>`:

.. figure:: figures/measurement_setup.png
   :class: only-light
   :alt: Measurement setup: soundcard output, amplifier A, DUT, sensor B, amplifier C, filter D, soundcard input

.. only:: html

   .. figure:: figures/measurement_setup_dark.png
      :class: only-dark
      :alt: Measurement setup: soundcard output, amplifier A, DUT, sensor B, amplifier C, filter D, soundcard input

MATAA groups everything except the DUT into three blocks, and the calibration
must reflect the hardware you actually have in each of them:

- **DAC** (upper dashed box): the sound card output plus everything between it
  and the DUT, such as a buffer or power amplifier (A). Its *sensitivity* is
  the voltage at the DUT input for a digital value of 1.0 (unit V).
- **SENSOR** (B): whatever picks up the DUT output: a measurement microphone,
  an accelerometer, or simply a wire for electronic measurements. Its
  sensitivity is the output voltage per unit of the measured quantity (for
  example V/Pa for a microphone, V/V for a wire).
- **ADC** (lower dashed box): the sound card input plus everything between the
  sensor and it, such as a microphone preamplifier (C) and an anti-aliasing
  filter (D). Its sensitivity is the digital value for 1 V at the sensor
  output (unit 1/V).

If you add, remove or change any of these elements, or change a gain setting
(an amplifier volume knob, the sound card input gain, the operating system
mixer), the calibration no longer matches and must be changed too.

Each block may also have a frequency-dependent *transfer function* (gain in dB
relative to its sensitivity), for example the frequency response of
a microphone from its calibration certificate.

What MATAA does with it
-----------------------

The signal at the DUT input is calculated by
:mat:func:`mataa_signal_calibrate_DUTin`:

.. code-block:: text

   DUT input = digital signal x DAC sensitivity            (unit: V)

The signal at the DUT output is calculated by
:mat:func:`mataa_signal_calibrate_DUTout`:

.. code-block:: text

   DUT output = recorded signal / ADC sensitivity / SENSOR sensitivity

The unit of the DUT output follows from the units of the SENSOR and ADC:
a V/Pa microphone with a 1/V ADC gives pascals, and a V/V wire
gives volts. If the SENSOR or ADC has a transfer function, the recorded signal
is divided by it in the frequency domain. If the transfer function is
given as magnitude only, MATAA calculates its phase assuming a minimum-phase
system. Outside the frequency range of the table, the first and last values
are used.

You rarely call these two functions directly: the measurement functions do it
for you when you give them calibration data (see
:ref:`calibration-in-measurements`).

.. _calibration-files:

Calibration files
-----------------

Calibration data are plain text files. MATAA ships its files in the
``calibration/`` folder, and your own files can be anywhere. They are read by :mat:func:`mataa_load_calibration`. There are two kinds:

- **Device files** describe one block: a DAC, an ADC, or a SENSOR (or
  MICROPHONE).
- **Chain files** describe a complete measurement chain by linking one DAC, one
  SENSOR and one ADC file. Measurement functions normally get a chain file.

Where the files are found
~~~~~~~~~~~~~~~~~~~~~~~~~

When you pass a file name to a MATAA function, the file is searched for in
this order:

1. the name itself, if it is an absolute path (``~`` stands for your home
   folder), for example ``'~/mycal/MY_CHAIN.txt'``
2. relative to the current folder
3. relative to MATAA's ``calibration/`` folder, for example
   ``'GENERIC_ELECTRONIC_CHAIN.txt'`` or ``'extras/RTX6001_ELECTRONIC-AUTOSCALING_CHAIN_LEFT.txt'``
4. on the Octave search path (folders added with ``addpath``)

The ``FILE`` lines of a chain file are searched for relative to the folder of
the chain file first, then in steps 1, 3 and 4. A chain file in your own folder
can therefore name device files in the same folder as well as files shipped
with MATAA:

.. code-block:: text

   % ~/mycal/MY_CHAIN.txt
   TYPE = CHAIN
   FILE = MY_DAC.txt              % ~/mycal/MY_DAC.txt
   FILE = GENERIC_EXAMPLE_MICROPHONE.txt   % from MATAA's calibration/ folder
   FILE = MY_ADC.txt              % ~/mycal/MY_ADC.txt

Keeping your own files outside the MATAA folder means they are not touched
when you update MATAA. If a file name exists in more than one place, the first
match in the order above is used.

File format
~~~~~~~~~~~

- ``%`` starts a comment, either on its own line or after a value.
- Settings are written as ``keyword = value``. Keywords are not
  case-sensitive.
- Any other non-empty line is a row of the transfer function table:
  frequency (Hz), gain (dB, relative to the sensitivity), and optionally phase
  (degrees).
  Columns are separated by spaces or tabs, and the rows may be in any order.

.. list-table:: Keywords
   :header-rows: 1
   :widths: 30 70

   * - Keyword
     - Meaning
   * - ``name``
     - Name of the device, shown in messages.
   * - ``type``
     - ``DAC``, ``ADC``, ``SENSOR``, ``MICROPHONE`` (same as ``SENSOR``) or
       ``CHAIN``.
   * - ``sensitivity``
     - Value and unit, separated by a space, for example ``2.5 V``. See the
       table of units below.
   * - ``sensitivity_autoscalefunction``
     - Instead of a fixed sensitivity: an Octave function call that reads the
       current sensitivity from the hardware (see :ref:`calibration-autoscaling`).
   * - ``FILE``
     - Chain files only: name of a device file to include. Use one ``FILE`` line
       each for the DAC, SENSOR and ADC.

Write the unit in the file exactly as shown in the table:

.. list-table:: Sensitivity units
   :header-rows: 1
   :widths: 20 20 60

   * - Type
     - Unit
     - Meaning
   * - DAC
     - ``V``
     - Voltage at the DUT input for a digital value of 1.0.
   * - ADC
     - ``1/V``
     - Digital value for 1 V at the sensor output.
   * - SENSOR, MICROPHONE
     - ``V/Pa``, ``mV/Pa``, ``V/V``, ...
     - Output voltage per unit of the measured quantity. ``mV/Pa`` is
       converted to ``V/Pa`` when the file is loaded. The part after the ``/``
       becomes the unit of the calibrated DUT output signal.

Notes on the transfer function:

- The phase column is optional, and none of the files shipped with MATAA
  uses it. The phase is in degrees, like everywhere else in MATAA. It may be
  wrapped to ±180° (as on many calibration certificates); MATAA unwraps it
  before interpolating. Give the phase in every row or in none.
  Without it, the phase is calculated assuming minimum phase,
  which is right for typical microphones.
- A transfer function is used for SENSOR and ADC files. A DAC transfer
  function is ignored (with a warning), and a chain file should not contain
  one.

Example device file (microphone):

.. code-block:: text

   % Calibration data for my measurement microphone
   name = MY MICROPHONE (SN 12345)
   type = MICROPHONE
   sensitivity = 12.5 mV/Pa     % from the calibration certificate, at 1 kHz

   % Frequency response from the certificate:
   % frequency (Hz)   gain (dB, relative to the sensitivity)
   20       -0.5
   100       0.0
   1000      0.0
   10000     1.2
   20000    -1.5

Example chain file:

.. code-block:: text

   type = chain
   FILE = MY_DAC.txt              % sound card output (+ amplifier)
   FILE = MY_MICROPHONE.txt       % sensor
   FILE = MY_ADC.txt              % sound card input (+ microphone preamplifier)

Files shipped with MATAA
~~~~~~~~~~~~~~~~~~~~~~~~

- **Templates:** ``GENERIC_DAC.txt``, ``GENERIC_ADC.txt``,
  ``GENERIC_EXAMPLE_MICROPHONE.txt``, ``LOOPBACK_SENSOR.txt`` (a wire,
  1 V/V), and the chains ``GENERIC_ACOUSTIC_CHAIN.txt`` (with a microphone)
  and ``GENERIC_ELECTRONIC_CHAIN.txt`` (electronic, with the wire).
  ``FLAT_SOUNDCARD.txt`` and ``FLAT_MICROPHONE.txt`` describe ideal flat
  devices.
- **Real devices:** the Behringer UMC202HD and the RTX6001 audio analyser in
  all its level settings (fixed and :ref:`autoscaling
  <calibration-autoscaling>`). ``EARTHWORKS_M23_EXAMPLE_MICROPHONE.txt`` is
  the calibration of one particular microphone, as an example of real
  certificate data. Every microphone is different, so use the data of your
  own microphone.
- **Example chains** in ``extras/``: the RTX6001 with a direct connection at
  fixed ranges (``RTX6001_ELECTRONIC-DIRECT_CHAIN_*``) or with autoscaling
  (``RTX6001_ELECTRONIC-AUTOSCALING_CHAIN_LEFT/RIGHT.txt``), and with a flat
  microphone (``RTX6001_ACOUSTIC-FLATMIC_CHAIN_1V-OUT-SE_100mV-IN.txt``).

Keep the calibration files for your own hardware in a folder of your own (see
`Where the files are found`_), not in MATAA's ``calibration/`` folder.

Check a file by loading it:

.. code-block:: octave

   cal = mataa_load_calibration ('GENERIC_ACOUSTIC_CHAIN.txt')

A chain gives a struct with the fields ``DAC``, ``SENSOR`` and ``ADC``.

.. _calibration-in-measurements:

Using calibration in measurements
---------------------------------

The measurement functions take the calibration as an argument called ``cal``,
usually followed by the amplitude and unit of the test signal, for example
:mat:func:`mataa_measure_IR`, :mat:func:`mataa_measure_HD_noise`,
:mat:func:`mataa_measure_sine_distortion`, :mat:func:`mataa_measure_HD_farina`,
:mat:func:`mataa_measure_impedance` and the underlying
:mat:func:`mataa_measure_signal_response`. ``cal`` can be the name of a
calibration file or a struct loaded with :mat:func:`mataa_load_calibration`.

**Test signal level.** With ``unit = 'V'``, the test signal amplitude is
given in volts at the DUT input, and MATAA uses the DAC sensitivity to set
the digital level. MATAA warns if the requested voltage exceeds what the DAC
can deliver. With ``unit = 'FS'`` (the default), the amplitude is
a fraction of digital full scale. (The older name ``'digital'`` still works but
is deprecated and gives a warning.)

.. code-block:: octave

   % 1 kHz sine with 0.5 V peak at the DUT input, harmonic distortion in volts:
   [HD,fHD,THD,THDN,L,f,unit] = mataa_measure_HD_noise (1000, 1, 48000, 10, 0.2, 'GENERIC_ELECTRONIC_CHAIN.txt', 0.5, 'V');

**Two channels (DUT and REF).** If two channels are recorded, each needs its
own calibration, given as a cell array in the order of the channels: the
DUT channel first, then the REF channel. A typical case is a loudspeaker
measurement with a microphone in the DUT channel and a loopback cable in the
REF channel:

.. code-block:: octave

   fs = 48000;
   s = mataa_signal_generator ('sweep', fs, 1, [20 20000]);
   cal = {'GENERIC_ACOUSTIC_CHAIN.txt', 'GENERIC_ELECTRONIC_CHAIN.txt'};
   [h,t,unit] = mataa_measure_IR (s, fs, 1, 0.2, 1, cal, 'V');   % unit is 'Pa/V'

:mat:func:`mataa_measure_impedance` uses the same chain for both of its
channels, so it takes a single ``cal``.

**Without calibration.** If ``cal`` is not given (or empty), the data are not
calibrated: the results are in digital full scale. The returned unit of an
impulse response from :mat:func:`mataa_measure_IR` is ``'FS/FS'`` (levels in
dB-FS/FS, see below), and that of a level measurement is ``'FS'`` (dB-FS).

.. _calibration-levels-in-db:

Absolute levels, ratios, and dB units in MATAA
----------------------------------------------

There are two kinds of dB values. A *level* is a physical
quantity relative to a commonly accepted reference. A *ratio* is one physical
quantity divided by another, for example the output voltage of an amplifier
divided by its input voltage (unit V/V), or the sound pressure of a loudspeaker
divided by its drive voltage (unit Pa/V).
All levels (dB-V, dB-SPL and dB-FS) are expressed in terms of RMS amplitudes.
The reference amplitudes are 1 V, 20 µPa and the RMS amplitude of a full-scale
sinusoid (AES17), respectively. A full-scale sine is therefore at 0 dB-FS (and
a full-scale square wave at +3.01 dB-FS). The conversions are done by
:mat:func:`mataa_lin_to_dB` and :mat:func:`mataa_dB_to_lin`:

.. list-table::
   :header-rows: 1
   :widths: 20 30 50

   * - Unit
     - dB unit
     - Reference
   * - ``V``
     - ``dB-V``
     - 1 V RMS
   * - ``Pa``
     - ``dB-SPL``
     - 20 µPa RMS
   * - ``FS``
     - ``dB-FS``
     - 1/√2 FS RMS (full-scale sine)
   * - ``Pa/V``
     - ``dB-SPL @ 1 Vrms``
     - 20 µPa per V: the sound pressure level at a drive level of 1 V RMS
   * - any other ratio ``X/Y`` (``V/V``, ``FS/FS``, ``Pa/FS``, ...)
     - ``dB-X/Y`` (``dB-V/V``, ``dB-FS/FS``, ``dB-Pa/FS``, ...)
     - 1 ``X/Y``
   * - any other single unit ``X``
     - ``dB-X``
     - 1 ``X``

A ratio of two values with the same unit is dimensionless and could be labelled
just ``dB``. MATAA uses ``dB-X/X`` instead (for example ``dB-V/V``,
``dB-FS/FS``), so that :mat:func:`mataa_dB_to_lin` can recover the linear unit.

The dB reference of a ratio with unit ``X/Y`` is 1 ``X/Y`` (for example,
0 dB-V/V means an output of 1 V for an input of 1 V). The exception is ``Pa/V``,
which uses the dB-SPL reference of 20 µPa per V. Output and input are RMS
amplitudes. For a sine wave, the ratio is the same with zero-to-peak or
peak-to-peak amplitudes, as long as both use the same one. Values are in base
units (V, Pa, FS), not mV etc. The full-scale sine reference applies only to
``dB-FS``, not to ratios: 0 dB-FS/FS is a gain of 1. Uncalibrated data are in ``FS`` (levels in dB-FS) or,
for impulse responses from :mat:func:`mataa_measure_IR`, in ``FS/FS``. A unit
that contains ``???`` (the units of the calibration data do not match) or an
empty unit has no dB reference and gives an error. A bare ``dB`` is read as
``dB-V/V``, with a warning.

The impulse response of a loudspeaker is in Pa/V and does not depend on the
drive level (see :doc:`/theory/impulse_response`). To get the sound pressure level at a drive level of *U* volts RMS,
multiply the impulse response by *U* and use the unit ``Pa``:
``mataa_IR_to_FR (h * U, t, [], 'Pa')`` gives dB-SPL at *U* V RMS.

.. _calibration-autoscaling:

Autoscaling
-----------

Some hardware has switchable level ranges. Instead of keeping a separate
calibration file for every range, a device file can name a function that
reads the current range from the hardware:

.. code-block:: text

   name = RTX6001 AUTOSCALING INPUT (LEFT CHANNEL)
   type = ADC
   sensitivity_autoscalefunction = RTX6001_AUTOSCALINGFUNCTION_ADC('LEFT')

:mat:func:`mataa_measure_signal_response` calls
:mat:func:`mataa_cal_autoscale` before every measurement, which runs these
functions and uses the sensitivities they return. Changing the range on the
front panel between two measurements is therefore taken into account.

**RTX6001.** MATAA ships autoscaling files for the RTX6001 inputs
(``RTX6001_INPUT_AUTOSCALING_LEFT/RIGHT.txt``) and outputs
(``RTX6001_OUTPUT_AUTOSCALING_BALANCED_*`` and ``..._SE_*``). The functions
``RTX6001_AUTOSCALINGFUNCTION_ADC``, ``..._DAC_BALANCED`` and ``..._DAC_SE``
read the level settings over USB with the ``RTX6001_USB_STATUS`` helper
program; see the :ref:`installation notes <rtx6001>` for setting it up.
``extras/RTX6001_ELECTRONIC-AUTOSCALING_CHAIN_LEFT.txt`` is a complete chain for electronic
measurements that you can use as a starting point.

**Other hardware.** Write a function that returns a struct with a ``DAC`` or
``ADC`` field containing ``name``, ``sensitivity`` and ``sensitivity_unit``,
put it in a folder of your own that you add with ``addpath``, and name it in
the device file. A function can build on an existing one, for example by
adding the gain of a power amplifier after the RTX6001 output:

.. code-block:: octave

   function c = MY_AUTOSCALINGFUNCTION_DAC (channel)
     c = RTX6001_AUTOSCALINGFUNCTION_DAC_BALANCED (channel);
     c.DAC.sensitivity = c.DAC.sensitivity * 19.9;   % measured gain of the amplifier
     c.DAC.name = [c.DAC.name ' + MY AMPLIFIER'];
   end

Making your own calibration files
---------------------------------

You need a voltmeter that measures AC voltage (RMS) correctly at the test
frequency, and for acoustic measurements the data of your microphone. For
a sine signal, peak = RMS × :math:`\sqrt{2}`.

1. **Fix the settings.** Calibration is only valid for fixed volume settings.
   Set the operating system mixer to 100 % (or another value you can restore)
   and note the positions of all gain knobs.

2. **DAC.** Play a full-scale 1 kHz sine and measure the RMS voltage at the
   point that connects to the DUT (after the amplifier A, if you use one)::

      fs = 48000;
      s = mataa_signal_generator ('sine', fs, 10, 1000);
      mataa_measure_signal_response (s, fs, 0.2, 1, 1);

   The DAC sensitivity is the measured RMS voltage × :math:`\sqrt{2}`, in V.

3. **ADC.** Feed a 1 kHz sine with a known voltage into the point where the
   sensor connects (in front of the preamplifier C, if you use one) and record
   it without calibration::

      [out,in,t] = mataa_measure_signal_response (zeros(fs,1), fs, 0.2, 1, 1);
      A = sqrt(2) * sqrt(mean(out(:,1).^2))   % digital peak amplitude

   The ADC sensitivity is ``A`` divided by the peak input voltage, in
   1/V. Use a level well below clipping. A loopback cable from the
   calibrated DAC output to the input works as a voltage source.

4. **SENSOR.** For a microphone, take the sensitivity (usually in mV/Pa)
   and the frequency response from its calibration certificate. For
   electronic measurements, use ``LOOPBACK_SENSOR.txt``.

5. **Chain.** Write a chain file with the three ``FILE`` lines, load it with
   :mat:func:`mataa_load_calibration` to check it, and use it in your
   measurements.

6. **Check.** Measure a known signal with the complete chain: for
   electronic measurements, a loopback cable should give a gain of 1 (0 dB);
   for acoustic measurements, a sound level calibrator (94 dB-SPL = 1 Pa RMS)
   on the microphone should read 1.41 Pa peak.
