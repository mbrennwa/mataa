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
any input can be calculated. This is what MATAA calls ``h`` (for example the
output of :mat:func:`mataa_measure_IR`).

Unit of the impulse response
----------------------------

The sum has no other factors, so ``h`` is a ratio of the output unit to the
input unit:

- Loudspeaker (input in V, output sound pressure in Pa): Pa/V.
- Amplifier (input and output in V): V/V.
- Uncalibrated data, in digital full scale: FS/FS.

Why *impulse* response? If the input is a single sample of 1 V and all other
samples are zero, then :math:`y[n] = h[n]`. So ``h`` is the response to one input
sample of 1 V (the *impulse*).

Step response
-------------

An input that is 1 V from :math:`n = 0` onwards gives

.. math:: y[n] = \sum_{k \le n} h[k].

The step response is the running sum of ``h``, ``cumsum (h)``
(:mat:func:`mataa_IR_to_SR`). It has the same unit as ``h``. The last value of
the step response (the sum of all samples of ``h``) is the gain at 0 Hz.

The frequency response
----------------------

The Fourier transform of ``h`` is the transfer function,

.. math:: H(f) = \sum_k h[k]\, e^{-\mathrm{i}\,2\pi f k / f_s},

with the same unit as ``h``. :mat:func:`mataa_IR_to_FR` calculates it with the
discrete Fourier transform of ``h``, without any scaling factor. For a sine wave
of 1 V RMS, the RMS sound pressure at the frequency :math:`f` is
:math:`|H(f)| \cdot 1\ \text{V}`. The level of :math:`|H(f)|` in dB, with the
reference 20 µPa per V, is therefore the sound pressure level for 1 V RMS drive:
``dB-SPL @ 1 Vrms``. For an amplifier, :math:`|H(f)|` is a ratio of two voltages
(V/V) with the reference 1, and its level is the gain in dB (``dB-V/V``).
See :ref:`the dB units <calibration-levels-in-db>`.

Drive level
-----------

Because ``h`` is a ratio of output to input, it does not depend on the level of
the test signal (for a linear system). To get the output for a given input,
convolve it with the input, or, for a sine of :math:`U` volts RMS, multiply ``h``
by :math:`U`:

.. code-block:: octave

   [mag,phase,f,unit_mag] = mataa_IR_to_FR (h * 2.83, t, [], 'Pa');   % dB-SPL at 2.83 V RMS

The unit of ``h * 2.83`` is Pa, so the result is in dB-SPL.

This holds for the linear part of the response only. A nonlinear system does not
have one impulse response, and the harmonics measured with the Farina method
belong to the drive level of the measurement. See :doc:`farina`.

Relation to the continuous-time impulse response
------------------------------------------------

In continuous time, the convolution is an integral,

.. math:: y(t) = \int h(\tau)\, x(t - \tau)\, \mathrm{d}\tau,

and :math:`h(t)` is the output for an input impulse :math:`\delta(t)`. Because
:math:`\mathrm{d}\tau` is a time, the unit of :math:`h(t)` has an extra 1/s:
Pa/(V·s) for a loudspeaker and 1/s for an amplifier. Textbooks and some other
software use this definition.

The two are related by the sampling interval :math:`1/f_s`:

.. math:: h[k] \approx h(k/f_s) / f_s, \qquad h(t_n) \approx h[n]\, f_s.

For a smooth system, such as a loudspeaker, the samples of ``h`` therefore depend
on the sampling rate: doubling :math:`f_s` halves the individual samples (they
are spread over twice as many). What does not depend on the sampling rate is the
sum of ``h`` (the gain at 0 Hz) and the transfer function :math:`H(f)`. This is
why levels are compared in the frequency domain.

A device with a gain of 0.5 and nothing else has :math:`h[0] = 0.5` and
:math:`h[k] = 0` for :math:`k > 0`, and :math:`y[n] = 0.5\, x[n]` is exact. In
continuous time, the same device has :math:`h(t) = 0.5\, \delta(t)`, which has
no finite sample values.
