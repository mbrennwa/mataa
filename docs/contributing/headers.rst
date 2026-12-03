Writing function headers
========================

The comment block at the top of each m-file is the only documentation of that
function. Octave's ``help mataa_xxx`` prints it as it is, and this manual's
function reference is generated from it at build time. Nothing else needs to be
updated when a function changes.

Because ``help`` shows the raw text, headers are **plain text**: do not use
reStructuredText or Markdown markup in them.

Template
--------

.. code-block:: octave

   function [y, t] = mataa_xxx (x, fs, N)

   % function [y, t] = mataa_xxx (x, fs, N)
   %
   % DESCRIPTION:
   % What the function does, in a few sentences. Mention related functions by name, for example mataa_yyy.
   %
   % INPUT:
   % x: input signal (vector)
   % fs: sampling frequency (Hz)
   % N (optional): number of points (default: N = length (x))
   %
   % OUTPUT:
   % y: result
   % t: time values (s)
   %
   % EXAMPLE:
   %   [y, t] = mataa_xxx (x, 44100);
   %
   % DISCLAIMER:
   % This file is part of MATAA.
   % (license text and copyright, copy from any other file)

   (code starts here)

Rules
-----

**Function line.** The first line is the ``function`` line. It must **not** end
in a semicolon: the documentation tool skips functions whose signature ends
in ``;``. The same signature is repeated as the first comment line.

**Sections.** A section starts with its name in capitals followed by a colon,
at the beginning of a comment line. These names are recognised:

``DESCRIPTION``, ``INPUT``, ``OUTPUT``, ``EXAMPLE`` (or ``EXAMPLES``),
``NOTE`` (or ``NOTES``), ``WARNING``, ``REFERENCES``, ``HISTORY``, ``FORMAT``,
``SEE ALSO`` and ``DISCLAIMER``.

Every function needs at least ``DESCRIPTION`` and ``DISCLAIMER``. Add ``INPUT``
and ``OUTPUT`` whenever the function has arguments or return values. Text
after ``DISCLAIMER`` is not shown in the manual. Any other capitalised word
followed by a colon is treated as ordinary text, so spelling a section name
wrongly (``OUPTUT:``) silently turns it into body text.

**Variables.** List each argument and return value on its own line as
``name: description``, or ``name (optional): description``. The name is set in
the code font in the manual. Several names may share a line
(``Rdc, f0, Qe: ...``). Put a continuation of a description on the same line,
as the manual shows each source line on its own line.

**Paragraphs.** Because each source line is shown as a line, write a paragraph
as one long line and do not wrap it by hand. Use a blank comment line (``%``)
between paragraphs.

**Examples.** Lines under ``EXAMPLE`` are shown unchanged in a code block.
Indent commands by three spaces after the ``%`` (``%   x = 1;``), without
a prompt such as ``>`` or ``>>``, so they can be copied straight into Octave.
Text that explains the example is not indented. For several examples, use one ``EXAMPLES:``
section and introduce each example with a caption line in parentheses, for
example ``% (calibrated, 0.5 V test signal):``. Numbered headings such as
``EXAMPLE-1:`` or ``EXAMPLE 2 (...):`` are not recognised, and the lint
reports them.

**Links.** Any ``mataa_xxx`` function name that appears in a header is linked
to its entry in the manual automatically. ``SEE ALSO`` is not needed; use it
only for a deliberate list.

**Categories.** The reference groups functions by the part of the file name
after ``mataa_`` (``mataa_plot_*`` is under Plotting, and so on). Choose
a file name that fits one of the existing groups; the table is in
``docs/_ext/mataa_headers.py``.

Scripts
-------

Scripts (``mataa_scripts/``) have no ``function`` line and no arguments. Give
them a ``DESCRIPTION`` and a ``DISCLAIMER`` in the same layout.

Checking your header
--------------------

Run the same checks as the automatic tests on GitHub, from the repository
root::

   pip install -r docs/requirements.txt codespell
   python3 docs/lint_headers.py --strict --check-args   # header format
   codespell                                            # spelling
   sphinx-build -W -b html docs docs/_build/html         # the manual

A header is fine if the lint reports no problems, its page appears under the
expected category with all sections, and the build prints no warnings. Every
push and pull request runs these checks (``.github/workflows/docs.yml``);
a weekly run also checks the external links.
