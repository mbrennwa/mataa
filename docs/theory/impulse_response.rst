.. _theory-impulse-response:

The impulse response and convolution
====================================

*What the impulse response is, how it connects the input and output of a
linear system through convolution, and what units MATAA uses for it.*

Convolution
-----------

A measurement gives the input signal :math:`x[n]` and the output signal
:math:`y[n]` of a system as samples at the sampling rate :math:`f_s`. For a
linear time-invariant system, such as a loudspeaker or an amplifier, the output
is the convolution of the input with the impulse response :math:`h[k]`:

.. math:: y[n] = (h * x)[n] = \sum_k h[k]\, x[n-k].

Each output sample is a weighted sum of the present and past input samples, and
:math:`h[k]` are the weights. Once ``h`` is known, the output of the system for
any input can be calculated.

Why *impulse* response? If the input is a single sample of 1 V and all other
samples are zero, then :math:`y[n] = h[n]`. So ``h`` is the response to one input
sample of 1 V (the *impulse*). This is what MATAA calls the impulse response (for
example the output ``h`` of :mat:func:`mataa_measure_IR`).

Unit of the impulse response
----------------------------

According to the above convolution equation, the unit of ``h`` is a ratio of the
output unit to the input unit:

- Loudspeaker (input in V, output sound pressure in Pa): Pa/V.
- Amplifier (input and output in V): V/V.
- Uncalibrated data, in digital full scale: FS/FS.

Step response
-------------

An input that is 1 V from :math:`n = 0` onwards gives

.. math:: y[n] = \sum_{k \le n} h[k].

The step response is the running sum of ``h``, ``cumsum (h)``
(:mat:func:`mataa_IR_to_SR`). It has the same unit as ``h``.

The frequency response
----------------------

The Fourier transform of ``h`` is the transfer function,

.. math:: H(f) = \sum_k h[k]\, e^{-\mathrm{i}\,2\pi f k / f_s},

with the same unit as ``h``. :mat:func:`mataa_IR_to_FR` calculates it with the
discrete Fourier transform of ``h``, without any scaling factor. For a sine wave
input of frequency :math:`f` and RMS amplitude :math:`U`, the RMS amplitude of
the output is :math:`|H(f)| \cdot U`, and :math:`|H(f)|` is the ratio of the
output to the input amplitude. Its level in dB depends on the unit:

- Loudspeaker (Pa/V): with the reference 20 µPa per V, the level is the sound
  pressure level for 1 V RMS drive, ``dB-SPL @ 1 Vrms``.
- Amplifier (V/V): with the reference 1 V/V, the level is the gain in dB,
  ``dB-V/V``.

See :ref:`the dB units <calibration-levels-in-db>`.

Drive level
-----------

Because ``h`` is a ratio of output to input, it does not depend on the level of
the test signal (for a linear system). To get the output for a given input,
convolve it with the input. To get the frequency response for a drive signal
with an RMS voltage of :math:`U`, whatever its form, multiply ``h`` by :math:`U`. For example, with a drive signal
of 2.83 Vrms:

.. code-block:: octave

   [mag,phase,f,unit_mag] = mataa_IR_to_FR (h * 2.83, t, [], 'Pa');   % dB-SPL at 2.83 V RMS

The unit of ``h * 2.83`` is Pa, so ``mag`` is in dB-SPL.

This holds for the linear part of the response only. A nonlinear system does not
have one impulse response, and the harmonics measured with the Farina method
belong to the drive level of the measurement. See :doc:`farina`.
