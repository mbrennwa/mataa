.. _theory-ir-to-spl:

From impulse response to SPL curve
==================================

This page is a hands-on companion to the article `How Loudspeaker Impulse
Responses Become Sound Pressure Level (SPL) Plots: The Good, the Bad, and the
Ugly
<https://mbrennwa.github.io/how-impulse-responses-become-spl-plots/how-impulse-responses-become-spl-plots.pdf>`_.
The article explains the theory; this page shows the MATAA commands that
reproduce each step, in the same order. Read the article section first, then
try the commands.

All commands are in the script ``mataa_example_IR_to_SPL``, which also
produces the figures on this page.

The impulse response
--------------------

*Article: section 3, "The Impulse Response and its Fourier Transform".*

The example data are the impulse response of a 12PR320 woofer, measured on
axis at 1 m with a test signal of 1 V RMS and without room reflections. The
data are in Pa/V (sound pressure per volt of drive; at 1 V RMS, this is the
same number as the sound pressure in Pa). See :doc:`impulse_response` for the
unit of the impulse response.

.. literalinclude:: ../../mataa_scripts/mataa_example_IR_to_SPL.m
   :language: octave
   :start-after: % [load]
   :end-before: % [load-end]

The sound arrives at the microphone after 3.08 ms (the flight time). The article
adds two synthetic room reflections to these data; the first one arrives
3.15 ms after the direct sound, at 6.23 ms. Only the direct sound before it is
usable: the *gate* (blue).

.. figure:: ../images/ir_to_spl_ir_light.png
   :class: only-light
   :alt: Impulse response of the 12PR320 woofer, with the gated part highlighted

.. only:: html

   .. figure:: ../images/ir_to_spl_ir_dark.png
      :class: only-dark
      :alt: Impulse response of the 12PR320 woofer, with the gated part highlighted

Time gating
-----------

*Article: section 4, "From a Real-World Impulse Response to its SPL Curve: Time
Gating".*

Cut out the direct sound and calculate its SPL curve. Without the ``unit``
argument, :mat:func:`mataa_IR_to_FR` would not know the unit of the data;
with ``'Pa/V'`` it returns dB-SPL @ 1 Vrms, the sound pressure level at 1 V RMS
drive.

.. literalinclude:: ../../mataa_scripts/mataa_example_IR_to_SPL.m
   :language: octave
   :start-after: % [gate]
   :end-before: % [gate-end]

The gated part has about 140 samples and lasts :math:`T` = 3.15 ms, so the SPL data come at
frequencies spaced by :math:`\Delta f = 1/T` ≈ 317 Hz, starting at 317 Hz. Each dot is one
frequency value; the steps show the width of each frequency bin.

.. figure:: ../images/ir_to_spl_gated_light.png
   :class: only-light
   :alt: SPL of the gated impulse response, one dot per frequency bin

.. only:: html

   .. figure:: ../images/ir_to_spl_gated_dark.png
      :class: only-dark
      :alt: SPL of the gated impulse response, one dot per frequency bin

Windowing
---------

*Article: section 5.1, "Is the Gated Impulse Response Periodic?".*

The Fourier transform treats the gated impulse response as one period of
a signal that repeats forever. Where one period ends and the next begins, the
signal jumps:

.. figure:: ../images/ir_to_spl_periodic_light.png
   :class: only-light
   :alt: Gated impulse response (blue) and its periodic continuation (grey)

.. only:: html

   .. figure:: ../images/ir_to_spl_periodic_dark.png
      :class: only-dark
      :alt: Gated impulse response (blue) and its periodic continuation (grey)

A window function brings the end of the gated impulse response smoothly to
zero. :mat:func:`mataa_signal_window` with a half window and ``len = 1/3``
keeps the first third unchanged and fades out the rest, like the window in the
article:

.. literalinclude:: ../../mataa_scripts/mataa_example_IR_to_SPL.m
   :language: octave
   :start-after: % [window]
   :end-before: % [window-end]

.. figure:: ../images/ir_to_spl_window_light.png
   :class: only-light
   :alt: Gated impulse response before (grey) and after (blue) windowing, and the window (red)

.. only:: html

   .. figure:: ../images/ir_to_spl_window_dark.png
      :class: only-dark
      :alt: Gated impulse response before (grey) and after (blue) windowing, and the window (red)

Zero padding
------------

*Article: section 5.2, "Is the Gated Impulse Response too Short?".*

:mat:func:`mataa_signal_pad_zeros` appends zeros up to a total length of 0.1 s,
so the SPL curve is calculated on a 10 Hz grid. This adds no information: the
data below :math:`1/T` ≈ 317 Hz are still not determined by the measurement.

.. literalinclude:: ../../mataa_scripts/mataa_example_IR_to_SPL.m
   :language: octave
   :start-after: % [zeropad]
   :end-before: % [zeropad-end]

Putting it together
-------------------

*Article: section 6, "Putting the Pieces Together: The Good, the Bad, and the
Ugly".*

Compare the processed curve with the gated data and with a reference from the
first 15.5 ms of the reflection-free impulse response:

.. literalinclude:: ../../mataa_scripts/mataa_example_IR_to_SPL.m
   :language: octave
   :start-after: % [reference]
   :end-before: % [reference-end]

.. figure:: ../images/ir_to_spl_result_light.png
   :class: only-light
   :alt: SPL curves: reference, gated, and windowed and zero-padded

.. only:: html

   .. figure:: ../images/ir_to_spl_result_dark.png
      :class: only-dark
      :alt: SPL curves: reference, gated, and windowed and zero-padded

Above about 317 Hz, the processed curve (blue) follows the reference (red),
but the window has smoothed away some detail. Below 317 Hz (dashed), it is
a by-product of the zero padding and lies well below the reference.

:mat:func:`mataa_IR_to_FR` can also do gating, windowing and zero padding in
one call, with the optional ``preproc`` argument (see
:mat:func:`mataa_IR_window` for the gate and fades). It returns only
the frequencies from :math:`f_\mathrm{min} = 1/T` upwards, so the
part below 317 Hz that the measurement doesn't determine is left out:

.. literalinclude:: ../../mataa_scripts/mataa_example_IR_to_SPL.m
   :language: octave
   :start-after: % [onecall]
   :end-before: % [onecall-end]
