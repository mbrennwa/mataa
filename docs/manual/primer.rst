.. _getting-started-with-octave:

Getting started with Octave
===========================

GNU Octave is a free numerical computing environment. Its name for data is the *matrix*, a collection of numbers arranged in a rectangle. This includes scalars (a 1 x 1 matrix) and vectors (for example a 3 x 1 matrix for a vector with 3 elements).

MATAA mostly uses scalars and vectors. A test signal of 2000 samples is stored in a vector with 2000 elements. This is either a *column* vector (a 2000 x 1 matrix, elements arranged vertically) or a *row* vector (a 1 x 2000 matrix). MATAA lets you choose; I usually prefer column vectors, because data stored in a text file is easier to read that way.

Typing ``help`` at the Octave prompt shows an overview, and ``help fft`` shows how to use the ``fft`` command (fast Fourier transform). ``doc fft`` opens the full manual page. This works for the MATAA commands, too, for example ``help mataa_signal_generator``.

To learn Octave, see:

- The Octave manual: https://docs.octave.org/latest/
- The Octave wiki: https://wiki.octave.org/
- Wikipedia: https://en.wikipedia.org/wiki/GNU_Octave
