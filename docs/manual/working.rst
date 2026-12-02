.. _working-with-mataa:

Working with MATAA
==================

.. note::

   This page was converted from the old Texinfo manual and has not been
   revised yet. Some of it is out of date (see `issue #28
   <https://github.com/mbrennwa/mataa/issues/28>`_).

This manual assumes you know what kind of measurements you are after, and why. This manual is not an introduction to acoustic measurement principles. Please refer to other sources to find background information on techniques and methods for measurements in electroacoustic systems. Some documents that I can recommend:

1. J. d’Appolito: Testing Loudspeakers, Audio Amateur Press, Peterborough, New Hampshire, USA, 1987.

2. J. d’Appolito: Testing Loudspeakers: Which Measurements Matter (Parts 1 and 2), audioXpress (9,10), 2008.

3. L. Olson: A MLSSA Gallery, 2006, http://www.nutshellhifi.com/MLS/ (last checked 5 May 2007)

4. M.S. Brennwald: MATAA: A Free Computer-Based Audio Analysis System, audioXpress (7), 2007. Copies of this article are distributed together with MATAA (in the ``documentation`` folder), and are available online: `original <https://mbrennwa.github.io/mataa/documentation/MATAA_aX_original.pdf>`_ and `more readable version <https://mbrennwa.github.io/mataa/documentation/MATAA_aX_readable.pdf>`_.

5. M.S. Brennwald: How Loudspeaker Impulse Responses Become Sound Pressure Level (SPL) Plots: The Good, the Bad, and the Ugly. Available online: `HTML <https://mbrennwa.github.io/how-impulse-responses-become-spl-plots/>`_ and `PDF <https://mbrennwa.github.io/how-impulse-responses-become-spl-plots/how-impulse-responses-become-spl-plots.pdf>`_.

The workflow with MATAA can be separated into two parts. First, you need to figure out how to setup the connections between the DUT and the soundcard (see :ref:`measurement setup <measurement-setup>`). Second, you will type commands into Octave telling MATAA to carry out the tests, process the data, or plot the results. This second step requires you to know how to work with Octave (see :ref:`Getting started with Octave <getting-started-with-octave>`). You will also need to know the names of the MATAA commands and how they work.

Information on the MATAA commands is available in the :doc:`function reference </reference/index>`. You may also use the online help system on Octave by typing ``help <command>`` into the Octave command prompt. For instance, if you need to know how to use the signal generator command ``mataa_signal_generator``, type ``help mataa_signal_generator``. This help system is not limited to the MATAA commands, but works for all Octave commands (for example, if you want to find out how to save data from within Octave to disk, type ``help save``).

For a few worked examples on how to use MATAA in real-world applications, please refer to the MATAA article published in audioXpress (“MATAA: A Free Computer-Based Audio Analysis System”, included with the MATAA package).
