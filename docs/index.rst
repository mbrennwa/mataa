Mat's Audio Analyser (MATAA)
============================

MATAA is a toolbox for audio measurements and analysis with
`GNU Octave <https://octave.org>`_. It plays a test signal through a sound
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

MATAA can:

- Measure the impulse, step and frequency response of loudspeakers and
  electronics
- Measure electrical impedance
- Measure non-linear distortion (harmonics, THD+N, multitone, GedLee, ...)
- Calibrate the data in physical units, from files that describe the measurement chain (soundcard, microphone, sensors, ...)
- Control programmable turntables for polar measurements

MATAA is made of small Octave functions that you can combine in your own
scripts, and you have the whole of Octave for processing, plotting and exporting
data. A script records exactly how a measurement is made and how the data are
processed, so you can repeat both at any time with a single command.

MATAA is developed on Linux.

Contents
--------

- :doc:`manual/installation`
- :doc:`manual/setup`
- :doc:`manual/working`
- :doc:`manual/calibration`
- :doc:`theory/impulse_response`
- :doc:`theory/ir_to_spl`
- :doc:`theory/farina`
- :doc:`reference/index`
- :doc:`contributing/headers`
- :doc:`contributing/code_style`

.. note::

   MATAA is free software (GPL version 3 or later). The source code is at
   https://github.com/mbrennwa/mataa. Report issues and bugs at
   https://github.com/mbrennwa/mataa/issues.

.. toctree::
   :hidden:
   :maxdepth: 2
   :caption: Manual

   manual/installation
   manual/setup
   manual/working
   manual/calibration
   manual/turntable
   manual/primer

.. toctree::
   :hidden:
   :maxdepth: 2
   :caption: Theory

   theory/impulse_response
   theory/ir_to_spl
   theory/farina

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
   contributing/code_style
   license
