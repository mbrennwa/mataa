MATAA
=====

**Mat's Audio Analyzer** is a toolbox for audio measurements and analysis with
`GNU Octave <https://octave.org>`_. It plays a test signal through the sound
card to the device under test (DUT), records the response at the same time, and
analyses it. The DUT can be a loudspeaker, an amplifier, a filter, or anything
else that takes an audio signal.

.. image:: images/landing_light.png
   :alt: Impulse response, SPL, impedance and directivity of a loudspeaker
   :class: only-light
   :width: 100%

.. only:: html

   .. image:: images/landing_dark.png
      :alt: Impulse response, SPL, impedance and directivity of a loudspeaker
      :class: only-dark
      :width: 100%

Impulse response, SPL, impedance and directivity of a loudspeaker, measured and
analysed with MATAA (data from the `CAFMEH project
<https://github.com/mbrennwa/cafmeh>`_; the script that draws the figure is
``docs/figures/make_landing_figure.m``).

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
