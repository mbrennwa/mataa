Code style
==========

MATAA is written for GNU Octave. It uses Octave-specific language features and
does not aim to run under MATLAB.

- **Indentation**: one tab per level. The body of a function is not indented;
  ``case`` and ``otherwise`` are indented one level inside ``switch``, and a
  continuation line (``...``) one level more than the line it continues.
- **Blocks**: close every block (``if``, ``for``, ``while``, ``switch``,
  ``try``, ``unwind_protect``) with a plain ``end``, not ``endif``,
  ``endfor``, ``endfunction`` and so on.
- **Functions**: helper functions go at the end of the file, after the main
  function, as subfunctions. Do not close functions with ``end`` unless the
  file needs it (for example a ``classdef`` file).
- **Whitespace**: no trailing whitespace; the file ends with a single newline.
- Avoid functions that Octave has deprecated or removed (for example
  ``setstr``, use ``char``).
