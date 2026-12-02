.. _overview:

Overview
========

MATAA (Mat's Audio Analyser) is a toolbox for audio measurements and analysis. It uses the computer's sound card (or an external audio interface) to feed a test signal to the device under test (DUT) and to record the response of the DUT at the same time. The response is then analysed with the MATAA tools.

MATAA is not a single program, but a collection of small functions (the *tools*, see the :doc:`function reference </reference/index>`) for `GNU Octave <https://octave.org>`_. They acquire, process, transform and plot audio data: impulse, step and frequency responses, harmonic distortion, impedance, and more. The tools can be combined in any way you like. A few scripts for typical measurements are included, for example to measure the impulse response of a loudspeaker. Writing commands and scripts instead of clicking in a graphical interface makes you think about how a measurement works, and once a script works it is easy to repeat a measurement.

Because MATAA runs in Octave, everything Octave offers for processing, plotting and exporting data is available, too. If you are new to Octave, see :ref:`getting-started-with-octave`.

MATAA is developed on Linux. Support for macOS and Windows has been contributed by other users and is less well tested.

MATAA is free software (GPL). The source code and the issue tracker are at https://github.com/mbrennwa/mataa. For background, see the article M.S. Brennwald, "MATAA: A Free Computer-Based Audio Analysis System", audioXpress (7), 2007 (`original <https://mbrennwa.github.io/mataa/documentation/MATAA_aX_original.pdf>`_, `more readable version <https://mbrennwa.github.io/mataa/documentation/MATAA_aX_readable.pdf>`_).
