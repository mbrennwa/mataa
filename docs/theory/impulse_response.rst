.. _theory-impulse-response:

The impulse response and its unit
=================================

*Why MATAA reports the impulse response of a loudspeaker in Pa/V and that of an
amplifier in V/V, and what the numbers in* ``h`` *mean.*

The convolution and the unit of h(t)
------------------------------------

For a linear time-invariant system, the output :math:`y(t)` is the convolution of
the input :math:`x(t)` with the impulse response :math:`h(t)`:

.. math:: y(t) = (h * x)(t) = \int h(\tau)\, x(t - \tau)\, \mathrm{d}\tau.

For a loudspeaker, :math:`x` is the voltage at the terminals (in V) and
:math:`y` the sound pressure (in Pa). The integral contains :math:`\mathrm{d}\tau`
(in s), so the units on the right-hand side are the unit of :math:`h` times
V times s. The left-hand side is in Pa, hence

.. math:: [h(t)] = \frac{\text{Pa}}{\text{V}\cdot\text{s}}.

The input :math:`x(t) = \delta(t)` is an impulse with an area of 1 V·s. The
output is then :math:`y(t) = h(t)`: the impulse response is the pressure
produced by an input impulse with an area of 1 V·s.

The step response is the response to an input that jumps from 0 to 1 V at
:math:`t = 0`. It is the integral of the impulse response,

.. math:: s(t) = \int_0^t h(\tau)\, \mathrm{d}\tau,

and its unit is Pa/V (the integral removes the :math:`1/\text{s}`).

Sampled data
------------

A measurement gives samples :math:`x[n] = x(n\Delta)` and :math:`y[n] = y(n\Delta)`
at the sampling interval :math:`\Delta = 1/f_s`. The integral becomes a sum with
:math:`\mathrm{d}\tau \to \Delta`:

.. math:: y[n] \approx \sum_k h(k\Delta)\, x[n-k]\, \Delta.

The factor :math:`\Delta` can be absorbed into the impulse response:

.. math:: h[k] = h(k\Delta)\,\Delta, \qquad y[n] = \sum_k h[k]\, x[n-k].

This is the *discrete-time impulse response*. It is what MATAA calls ``h``
(for example the output of :mat:func:`mataa_measure_IR`). Its unit is
:math:`\text{Pa}/(\text{V}\cdot\text{s}) \cdot \text{s} = \text{Pa}/\text{V}`:
there is no :math:`\Delta` in the sum, so no seconds in the unit.

- A single input sample of 1 V (all other samples zero) gives :math:`y[n] = h[n]`.
  So ``h`` is the response to one sample of 1 V.
- An input that is 1 V from :math:`n = 0` onwards gives
  :math:`y[n] = \sum_{k \le n} h[k]`. The step response is the running sum of
  ``h``, ``cumsum (h)``, and has the same unit as ``h`` (:mat:func:`mataa_IR_to_SR`).
- To get the continuous-time impulse response from the samples, divide by
  :math:`\Delta`: :math:`h(t_n) \approx h[n]\, f_s`, in Pa/(V·s). This is as accurate
  as the signals are band-limited.

Why not use the samples :math:`h(t_n)`?
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Take a device with a gain of 0.5 and nothing else, :math:`y(t) = 0.5\, x(t)`. Its
continuous impulse response is :math:`h(t) = 0.5\, \delta(t)`, which has no
finite samples. The discrete-time impulse response is simply :math:`h[0] = 0.5` and
:math:`h[k] = 0` for :math:`k > 0`, and :math:`y[n] = 0.5\, x[n]` is exact. This
is also what the deconvolution in :mat:func:`mataa_measure_IR` returns.

For a smooth system, such as a loudspeaker, the samples of ``h`` depend on the
sampling rate: :math:`h[n] \approx h(t_n)/f_s`, so doubling :math:`f_s` halves
the individual samples (they are spread over twice as many). What does not
depend on the sampling rate is the sum of ``h`` (the gain at 0 Hz) and the
transfer function :math:`H(f)` below. This is why levels are compared in the
frequency domain, and why the sum, the step response and the frequency
response need no factor of :math:`\Delta`.

The frequency response
----------------------

The Fourier transform of the sampled ``h`` is the transfer function,

.. math:: H(f) = \sum_k h[k]\, e^{-\mathrm{i}\,2\pi f k \Delta},

with the unit Pa/V. :mat:func:`mataa_IR_to_FR` calculates it with the discrete
Fourier transform of ``h``, without any factor of :math:`\Delta`. For a sine
wave of 1 V RMS, the RMS sound pressure at the frequency :math:`f` is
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
