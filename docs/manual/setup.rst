.. _measurement-setup:

Measurement set-up
==================

During a measurement, MATAA sends a test signal through the sound card to the
device under test (DUT) and records the response of the DUT at the same time.
The figure shows the building blocks. Depending on the measurement, some of
them are not needed.

.. figure:: figures/measurement_setup.png
   :class: only-light
   :alt: Measurement setup: soundcard output, amplifier A, DUT, sensor B, amplifier C, filter D, soundcard input

.. only:: html

   .. figure:: figures/measurement_setup_dark.png
      :class: only-dark
      :alt: Measurement setup: soundcard output, amplifier A, DUT, sensor B, amplifier C, filter D, soundcard input

- **Sound card output.** Set the output level as high as possible for a good
  signal-to-noise ratio. A sound card output can drive headphones, but usually
  not a loudspeaker or another low impedance.
- **Buffer or amplifier (A)** to drive the DUT, for example a power amplifier
  for a loudspeaker.
- **DUT:** a loudspeaker, crossover, amplifier, filter, or anything else that
  takes an audio signal.
- **Sensor (B)** that converts the DUT output to a voltage: a measurement
  microphone, an accelerometer, or for electronic DUTs simply a wire. Terminate
  an electronic DUT with its normal load (a resistor of the same impedance, or
  the drivers for a crossover). Attenuate signals that exceed the input range
  of the next stage, and protect the input when you measure high voltages, for
  example in tube amplifiers.
- **Buffer or amplifier (C)** to match the sensor to the sound card input, for
  example a microphone preamplifier.
- **Anti-aliasing filter (D)** to remove frequencies above half the sampling
  rate before the A/D converter. Most sound cards have one built in. It is not
  needed if the DUT signal contains no such frequencies, for example when you
  measure a loudspeaker at a sampling rate of 96 kHz.
- **Sound card input.** Set the input gain as high as possible without
  clipping.

The sampling rate sets the upper frequency limit (half the sampling rate) and
the amount of data: 44.1 or 48 kHz is fine for most audio measurements, and
higher rates give more bandwidth.

To get results in physical units (volts, pascals), MATAA needs to know the
sensitivities of these blocks: see :ref:`data-calibration`.

.. _sound-channel-allocation:

Sound channels
--------------

Most measurements use one channel for the DUT. A second channel can record
a reference signal, which is needed for impedance measurements (see
:mat:func:`mataa_measure_impedance`) and can remove the response of the
measurement equipment from other measurements. The figure shows typical ways
to record the reference signal.

.. figure:: figures/ref_signal_paths.png
   :class: only-light
   :alt: Three ways to record the reference signal (A, B, C)

.. only:: html

   .. figure:: figures/ref_signal_paths_dark.png
      :class: only-dark
      :alt: Three ways to record the reference signal (A, B, C)

By default, MATAA records the DUT on the left channel and the reference on
the right channel. On a 3.5 mm jack, the left channel is the tip, the right
channel the ring, and ground the sleeve. Change the allocation with
``mataa_settings ('channel_DUT', ...)`` and ``mataa_settings ('channel_REF', ...)``.
These settings select the input channels. A single test signal is played on
all outputs from 1 up to the highest input channel used, so with
``channel_DUT = 2`` the signal is on outputs 1 and 2.

.. figure:: figures/Jack.png
   :class: only-light
   :alt: Contacts of a 3.5 mm stereo jack: tip DUT, ring REF, sleeve GND

.. only:: html

   .. figure:: figures/Jack_dark.png
      :class: only-dark
      :alt: Contacts of a 3.5 mm stereo jack: tip DUT, ring REF, sleeve GND

Interchannel delay
------------------

Some sound cards record one channel up to several tens of microseconds later
than the other. This spoils measurements that compare the two channels, in
particular impedance measurements. :mat:func:`mataa_measure_impedance`
corrects for the delay stored in the MATAA settings (in seconds, default 0),
for example for 17 µs:

.. code-block:: octave

   mataa_settings ('interchannel_delay', 17E-6);

To find the delay, measure the impedance of a plain resistor: the result
should be flat. If it is not, adjust the setting until it is.

Specific sound cards
--------------------

.. _rtx6001:

RTX6001 audio analyser
~~~~~~~~~~~~~~~~~~~~~~

The RTX6001 is a USB audio analyser with accurate, switchable input and output
levels. MATAA can read the level settings over USB and use them for
calibration (see :ref:`calibration-autoscaling`). To set this up:

1. Linux only: allow access to the RTX6001 without root rights with a udev
   rule. Create the file
   ``/etc/udev/rules.d/90-RTX6001-hidraw-permissions.rules`` containing::

     ATTRS{idVendor}=="0d9a" , ATTRS{idProduct}=="00df" , MODE="0666"

   and reload the rules with ``udevadm control --reload-rules && udevadm
   trigger`` (or restart the computer).

2. Install Python 3 with the hidapi package (Debian and Ubuntu:
   ``sudo apt install python3-hid``; elsewhere ``pip install hidapi``).

3. Make sure that ``calibration/RTX6001_USB_STATUS`` is executable, switch on
   the RTX6001, connect it, and run ``RTX6001_USB_STATUS``. It prints the
   current level settings.

4. In Octave, ``cal = mataa_cal_autoscale ('extras/RTX6001_ELECTRONIC-AUTOSCALING_CHAIN_LEFT.txt')``
   should show the current settings as calibration data.
