#!/usr/bin/env python3
# This file is part of MATAA.
# Copyright (C) 2026 Matthias S. Brennwald.
# SPDX-License-Identifier: GPL-3.0-or-later

"""Check the m-file headers against the MATAA header standard.

    python3 docs/lint_headers.py            # warn only
    python3 docs/lint_headers.py --strict   # exit status 1 if anything is found
    python3 docs/lint_headers.py --check-args   # also compare INPUT/OUTPUT names
                                                # with the function signature

See docs/contributing/headers.rst for the rules.
"""

import argparse
import difflib
import re
import sys
from pathlib import Path

SECTIONS = {
    "DESCRIPTION", "INPUT", "OUTPUT", "EXAMPLE", "EXAMPLES", "EXAMPLE(S)",
    "NOTE", "NOTES", "NOTE(S)", "WARNING", "WARNING NOTE", "REFERENCES",
    "HISTORY", "FORMAT", "SEE ALSO", "DISCLAIMER",
}
DIRS = ("mataa_tools", "calibration", "mataa_scripts")  # not private/

SIG = re.compile(
    r"^function\s+(?:(?:\[(?P<outs>[^\]]*)\]|(?P<out>\w+))\s*=\s*)?"
    r"(?P<name>\w+)\s*(?:\((?P<args>[^)]*)\))?\s*;?\s*$")
HEADING = re.compile(r"^%\s?([A-Za-z][A-Za-z() ]*[A-Za-z)]):")
# A section name that is not followed directly by ':' (e.g. 'EXAMPLE-1:', 'EXAMPLE 2 (...):',
# 'EXAMPLE(S):') is not recognised as a heading and renders as body text.
LOOSE = re.compile(r"^%\s?(DESCRIPTION|INPUT|OUTPUT|EXAMPLES?|NOTES?|WARNING|REFERENCES|HISTORY|FORMAT|SEE ALSO)"
                   r"(?P<rest>[-\s(0-9][^:]*:)")
# A command prompt ('% > x = 1;' or '% >> x = 1;') prevents copy-pasting examples into Octave.
PROMPT = re.compile(r"^%\s*>>?\s")
VARLINE = re.compile(r"^%\s?([\w.]+(?:\s*,\s*[\w.]+)*)(?:\s*\([^)]*\))?:")


def names(text):
    # Octave allows default values in the signature (rebase_time = true); keep the name only.
    return [n.split("=")[0].strip() for n in (text or "").split(",") if n.strip()]


def header_lines(lines):
    """Comment lines directly after the function line (or at the top, for scripts)."""
    i = 1 if lines and lines[0].startswith("function") else 0
    while i < len(lines) and not lines[i].strip():
        i += 1
    out = []
    while i < len(lines) and (lines[i].startswith("%") or not lines[i].strip()):
        out.append(lines[i])
        i += 1
    return out


def check(path, check_args):
    problems = []
    text = path.read_text(errors="replace").replace("\r\n", "\n").replace("\r", "\n")
    lines = text.split("\n")
    is_function = bool(lines) and lines[0].startswith("function")
    sig = SIG.match(lines[0]) if is_function else None

    if is_function:
        if lines[0].rstrip().endswith(";"):
            problems.append("function line ends in ';' (the doc tool skips it)")
        if sig is None:
            problems.append("cannot parse the function line")

    head = header_lines(lines)
    found = {}
    for n, line in enumerate(head):
        loose = LOOSE.match(line)
        if loose:
            problems.append(f"'{line[1:].strip()[:40]}' is not a section heading; "
                            f"use '{loose.group(1)}:' alone on the line")
        if PROMPT.match(line):
            problems.append(f"'{line.strip()[:40]}': no '>' prompt in examples; "
                            f"indent the command instead ('%   ...')")
        m = HEADING.match(line)
        if not m:
            continue
        word = m.group(1).strip()
        if word in SECTIONS:
            found[word] = n
            continue
        up = word.upper()
        alone = line.rstrip().endswith(":")   # heading on a line of its own
        if up in SECTIONS and alone:
            problems.append(f"'{word}:' should be '{up}:'")
        elif word.isupper():
            close = difflib.get_close_matches(up, SECTIONS, n=1, cutoff=0.8)
            if close:
                problems.append(f"'{word}:' looks like the section '{close[0]}:'")

    if not head:
        problems.append("no header comment found")
    for need in ("DESCRIPTION", "DISCLAIMER"):
        if need not in found:
            problems.append(f"missing {need}:")
    if sig:
        if names(sig.group("args")) and "INPUT" not in found:
            problems.append("function has arguments but no INPUT:")
        if (names(sig.group("outs")) or sig.group("out")) and "OUTPUT" not in found:
            problems.append("function has return values but no OUTPUT:")

    if check_args and sig:
        def documented(section):
            if section not in found:
                return None
            names_ = set()
            for line in head[found[section] + 1:]:
                if HEADING.match(line) and HEADING.match(line).group(1).strip() in SECTIONS:
                    break
                v = VARLINE.match(line)
                if v:
                    names_.update(n.strip() for n in v.group(1).split(","))
            return names_
        for section, declared in (
                ("INPUT", names(sig.group("args"))),
                ("OUTPUT", names(sig.group("outs")) or names(sig.group("out")))):
            doc = documented(section)
            if doc is None:
                continue
            declared = [d for d in declared if d not in ("varargin", "varargout", "~")]
            missing = [d for d in declared if d not in doc]
            if missing:
                problems.append(f"{section}: not documented: {', '.join(missing)}")
    return problems


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--strict", action="store_true", help="exit 1 if any problem is found")
    ap.add_argument("--check-args", action="store_true",
                    help="compare INPUT/OUTPUT names with the signature")
    ap.add_argument("root", nargs="?", default=Path(__file__).resolve().parents[1])
    opts = ap.parse_args()

    total = files = 0
    for d in DIRS:
        for path in sorted(Path(opts.root, d).glob("*.m")):
            files += 1
            for p in check(path, opts.check_args):
                total += 1
                print(f"{path.relative_to(opts.root)}: {p}")
    print(f"\n{files} files checked, {total} problem(s).")
    return 1 if (total and opts.strict) else 0


if __name__ == "__main__":
    sys.exit(main())
