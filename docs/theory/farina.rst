.. _theory-farina:

The Farina harmonic distortion method
=====================================

*Measuring impulse response and harmonic distortion with exponential sine
sweeps.* MATAA uses this method in :mat:func:`mataa_measure_HD_farina`.

The familiar linear case
------------------------

For a linear time-invariant system, the measured output is the convolution of
the excitation and the impulse response:

.. math:: y(t) = h(t) * x(t).

Here :math:`x(t)` is the stimulus, :math:`h(t)` the impulse response,
:math:`y(t)` the measured output, and :math:`*` denotes convolution. Fourier
transformation gives

.. math:: Y(f) = H(f)\,X(f), \qquad H(f) = \frac{Y(f)}{X(f)}.

Inverse Fourier transformation recovers :math:`h(t)`. Farina's approach uses the
same basic deconvolution idea but chooses an excitation that separates harmonic
distortion in time.

The exponential sine sweep
--------------------------

The instantaneous frequency of an exponential sine sweep (ESS) increases
exponentially:

.. math:: f(t) = f_1 e^{t/L}, \qquad L = \frac{T}{\ln(f_2/f_1)}, \quad 0 \le t \le T.

The phase and excitation are

.. math:: \phi(t) = 2\pi f_1 L \bigl(e^{t/L} - 1\bigr), \qquad x(t) = \sin\phi(t).

The essential property is that multiplying frequency by :math:`n` corresponds
to a fixed shift in time:

.. math:: \boxed{f(t + \Delta t_n) = n f(t), \qquad \Delta t_n = L \ln n.}

For example, a 10-second sweep from 20 Hz to 20 kHz has
:math:`L = 10/\ln(1000)` ≈ 1.448 s.

What happens in a nonlinear system?
-----------------------------------

Consider the illustrative memoryless polynomial system

.. math:: y(t) = a_1 x(t) + a_2 x^2(t) + a_3 x^3(t).

With :math:`x(t) = \sin\phi(t)`, the identities

.. math::

   \sin^2\phi &= \tfrac12 - \tfrac12 \cos(2\phi), \\
   \sin^3\phi &= \tfrac34 \sin\phi - \tfrac14 \sin(3\phi)

show that the output contains the fundamental and the second and third
harmonics. The cubic term also contributes to the fundamental, so the measured
fundamental need not equal the infinitesimal-signal linear response.

Why deconvolution shifts harmonics in time
------------------------------------------

When the stimulus is at frequency :math:`f(t)`, the system may generate
a second harmonic at :math:`2f(t)`. But the original sweep reaches that
frequency only at :math:`t + L\ln 2`. The second-harmonic chirp therefore
resembles an earlier version of the excitation. After inverse filtering, it
produces a localised response *before* the fundamental impulse. The same holds
for higher harmonics.

For the 20 Hz – 20 kHz, 10-second example, the expected offsets relative to the
fundamental are:

.. list-table::
   :header-rows: 1
   :widths: 40 60

   * - Harmonic order :math:`n`
     - Advance :math:`\Delta t_n = L \ln n`
   * - 2
     - 1.003 s
   * - 3
     - 1.591 s
   * - 4
     - 2.007 s
   * - 5
     - 2.330 s

These are separations between the peaks of the recovered responses, not
guaranteed distortion-free windows: finite impulse-response duration and
ringing matter.

How the inverse filter works
----------------------------

We seek a filter :math:`g(t)` for which

.. math:: x(t) * g(t) \approx \delta(t - t_0).

In the frequency domain an ideal inverse, where :math:`X(f) \neq 0`, is

.. math:: G(f) = \frac{e^{-j 2\pi f t_0}}{X(f)}.

For the sweep :math:`x(t) = \sin\phi(t)` defined above, Farina's commonly used
time-domain inverse-filter construction is

.. math:: \boxed{g(t) = C\, e^{-t/L}\, x(T - t), \qquad 0 \le t \le T,}

with :math:`g(t) = 0` outside this interval. Here :math:`C` is a normalisation
constant, and the exponential envelope compensates for the logarithmic sweep's
frequency-dependent spectral energy. Substituting the sweep phase gives the
explicit expression

.. math:: \boxed{g(t) = C\, e^{-t/L} \sin\!\left[2\pi f_1 L \left(e^{(T-t)/L} - 1\right)\right].}

The factor :math:`x(T-t)` reverses the sweep in time, while :math:`e^{-t/L}`
reduces its amplitude as the reversed sweep moves from high to low frequencies.
This is a practical approximate inverse for a finite sweep, not an exact
reciprocal :math:`1/X(f)` at every frequency. Convolving the measured output
with the inverse gives

.. math:: z(t) = y(t) * g(t).

For a linear time-invariant system,

.. math:: z(t) = h(t) * x(t) * g(t) \approx h(t - t_0).

For a nonlinear system, additional harmonic responses appear at earlier times.
Finite sweep duration, tapering, bandwidth limitations, and inverse-filter
regularisation prevent a perfectly ideal delta function.

The exact phase relationship
----------------------------

Starting from the ESS phase,

.. math:: \phi(t) = 2\pi f_1 L \bigl(e^{t/L} - 1\bigr),

consider the :math:`n`-th harmonic phase :math:`n\phi(t)`. Since
:math:`e^{\Delta t_n / L} = n`,

.. math::

   \phi(t + \Delta t_n) &= 2\pi f_1 L \bigl(n e^{t/L} - 1\bigr), \\
   n\phi(t) &= \phi(t + \Delta t_n) - 2\pi f_1 L (n - 1).

Thus the :math:`n`-th harmonic chirp is a time-advanced version of the original
chirp, up to a constant phase offset. This is the mathematical basis for the
temporal separation. The phase offset and finite-band effects can affect the
detailed shape of the extracted response, but not the nominal offset
:math:`-L\ln n`.

What is a harmonic response?
----------------------------

A simplified model with nonlinear terms followed by linear filters is

.. math:: y(t) = h_1(t) * x(t) + h_2(t) * x^2(t) + h_3(t) * x^3(t) + \cdots.

The separated harmonic responses are *not* generally identical to the kernels
:math:`h_k(t)`. The cubic term contributes both to the fundamental and to the
third harmonic; the fourth-order term contributes to the second and fourth
harmonics. Recovering the underlying polynomial or Hammerstein kernels requires
further processing. Systems with nonlinear memory may not be described
adequately by this simplified model.

Harmonic distortion versus frequency
------------------------------------

After isolating and windowing the harmonic responses, Fourier transformation
gives their spectra. Let :math:`A_n(nf; f)` denote the appropriately calibrated
amplitude of the :math:`n`-th harmonic at physical frequency :math:`nf` when the
stimulus fundamental is :math:`f`. Then

.. math::

   \mathrm{HD}_n(f) = \frac{A_n(nf; f)}{A_1(f; f)}, \qquad
   \mathrm{THD}(f) = \frac{\sqrt{\sum_{n=2}^{N} A_n(nf; f)^2}}{A_1(f; f)}.

The frequency-axis mapping and amplitude normalisation are essential: the
:math:`n`-th harmonic at fundamental frequency :math:`f` is physically located at
:math:`nf`. Inverse-filter response and windowing must be handled consistently
to obtain quantitative distortion ratios.

Practical limitations
---------------------

- **Sweep duration.** Longer sweeps increase the time separation
  :math:`L\ln n`, which helps when room decay or low-frequency ringing is long.
- **Finite bandwidth.** Measuring the third harmonic of a 10 kHz fundamental
  requires response and recording bandwidth extending to 30 kHz.
- **Time windows.** Windows that are too short truncate a response; windows
  that are too long can include adjacent harmonic responses or reflections.
- **Nonstationarity.** Heating, compression, and other changes during the sweep
  can compromise separation and interpretation.
- **Nonlinear memory.** The technique separates harmonic components effectively
  under suitable conditions but does not provide a complete universal model of
  loudspeaker nonlinearity.

Central insight
---------------

The entire technique rests on the identity

.. math:: \boxed{n f(t) = f\bigl(t + L \ln n\bigr).}

A harmonic generated *now* has the frequency that the original exponential
sweep will reach *later*. Deconvolution therefore places the harmonic response
earlier than the fundamental. The distortion is separated primarily *in time*,
rather than by frequency filtering.

In MATAA
--------

:mat:func:`mataa_measure_HD_farina` plays an exponential sweep that spans an
integer number of octaves :math:`P` and ends exactly at the Nyquist frequency.
The sweep starts and ends at phase zero, so its length is adjusted slightly from
the requested ``T`` (the actual length is printed). The function deconvolves the
response with the inverse filter and cuts out the responses of the
fundamental and the harmonics at their offsets :math:`L\ln n`. The recovered
impulses are band-limited, so they ring before their peak as well as after it,
down to the lowest accurate frequency :math:`f_\mathrm{Lo} = f_s/2^P`. Each
piece therefore starts :math:`4/f_\mathrm{Lo}` before the beginning of its
impulse and is kept for a time ``tL`` after it (the arrival of the first
reflection), unless the next harmonic arrives sooner. Both ends of each piece
are faded with a half-sine before its spectrum is calculated. If the harmonics
are too close for the full part before an impulse, a warning is shown; a longer
sweep or a shorter ``tL`` helps. The phase of each piece refers to the
beginning of its impulse. The result contains the frequency response of the
fundamental and of each harmonic, and the harmonic levels relative to the
fundamental.

The results belong to the drive level of the measurement. The function returns
it in the second output (``info.drive_rms``, in ``info.drive_unit``), together
with the actual sweep duration and the range of accurate frequencies. The
pieces are harmonic responses, not the kernels :math:`h_k(t)`: their levels grow
roughly as :math:`A^k` with the drive amplitude :math:`A`, and the odd orders
also contribute to the fundamental, so they cannot be scaled to another drive
level. Only if the harmonics are small compared with the fundamental is the
fundamental piece divided by the drive level a good approximation of the
linear impulse response in output/input units (for example Pa/V), which
:mat:func:`mataa_measure_IR` measures directly.

References
----------

- A. Farina: "Simultaneous Measurement of Impulse Response and Distortion with
  a Swept-Sine Technique", 108th AES Convention, Paris, 2000, preprint 5093.
- I. H. Chan: "Swept Sine Chirps for Measuring Impulse Response", Stanford
  Research Systems, 2010,
  https://www.thinksrs.com/downloads/PDFs/ApplicationNotes/SR1_SweptSine.pdf
