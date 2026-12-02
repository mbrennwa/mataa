MATAA
=====

**Mat's Audio Analyzer** is a toolbox for audio measurements and analysis with
`GNU Octave <https://octave.org>`_. It plays a test signal through the sound
card to the device under test (DUT), records the response at the same time, and
analyses it. The DUT can be a loudspeaker, an amplifier, a filter, or anything
else that takes an audio signal.

.. image:: images/impulse_response.png
   :alt: Impulse response of a tweeter
   :width: 100%

.. list-table::
   :widths: 50 50
   :class: borderless

   * - .. image:: images/spl.png
          :alt: SPL curves of a loudspeaker
          :width: 100%
     - .. image:: images/distortion.png
          :alt: Harmonic distortion of a loudspeaker driver
          :width: 100%
   * - .. image:: images/impedance.png
          :alt: Impedance of a loudspeaker driver
          :width: 100%
     - .. image:: images/directivity.png
          :alt: Horizontal directivity map of a loudspeaker
          :width: 100%

Impulse response, SPL, harmonic distortion, impedance and directivity of a
loudspeaker, measured and analysed with MATAA (examples from the `CAFMEH
project <https://github.com/mbrennwa/cafmeh>`_).

MATAA can:

- measure the impulse, step and frequency response of loudspeakers and
  electronics (scripts for typical measurements are included, see
  :doc:`reference/scripts`),
- measure harmonic distortion and electrical impedance,
- calibrate the data in physical units, from files that describe the sound card,
  the microphone and the rest of the measurement chain (see
  :doc:`manual/calibration`),
- control a ComXim programmable turntable for polar measurements.

MATAA is made of small Octave functions that you can combine in your own
scripts, and you have the whole of Octave for processing, plotting and exporting
data. MATAA is developed on Linux.

Contents
--------

- :doc:`manual/installation`
- :doc:`manual/working`
- :doc:`manual/calibration`
- :doc:`reference/index`
- :doc:`contributing/headers`

.. note::

   MATAA is free software (GPL). The source code is at
   https://github.com/mbrennwa/mataa. Report issues and bugs at
   https://github.com/mbrennwa/mataa/issues. This documentation is under
   construction.

.. toctree::
   :hidden:
   :maxdepth: 2
   :caption: Manual

   manual/overview
   manual/installation
   manual/working
   manual/calibration
   manual/primer

.. toctree::
   :hidden:
   :maxdepth: 2
   :caption: Reference

   reference/index

.. toctree::
   :hidden:
   :maxdepth: 2
   :caption: Appendix

   manual/testtone

.. toctree::
   :hidden:
   :maxdepth: 2
   :caption: Contributing

   contributing/headers
   license
