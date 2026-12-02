"""Sphinx extension for the plain-text MATAA m-file headers.

* Converts the plain-text header sections (DESCRIPTION:, INPUT:, ...) to RST on
  the fly, so the headers stay readable with Octave's 'help'.
* Links every 'mataa_*' function name mentioned in a header to its entry.
* Generates the function reference pages (grouped by file-name prefix) before
  the build, into <srcdir>/reference/ (not tracked by git).
"""

import os
import re

from docutils import nodes
from sphinx import addnodes

# Section headings recognised in the headers (anything else stays body text,
# so parameters called 'T' or 'S' in an INPUT block are not mistaken for one).
SECTIONS = {
    "DESCRIPTION", "INPUT", "OUTPUT", "EXAMPLE", "EXAMPLES", "EXAMPLE(S)", "NOTE",
    "NOTES", "NOTE(S)",
    "WARNING", "WARNING NOTE", "REFERENCES", "HISTORY", "FORMAT", "SEE ALSO",
    "DISCLAIMER",
}

# File-name prefix (mataa_<prefix>_...) -> reference page. Anything not listed
# goes to "Utilities". Order here is the order in the table of contents.
CATEGORIES = [
    ("Audio input and output", ["audio"]),
    ("Measurement", ["measure", "stimulus"]),
    ("Turntable", ["turntable"]),
    ("Signals", ["signal", "t", "f", "phase", "spectrum", "convolve",
                 "deConvolve", "hilbert", "interp", "minimum", "smooth",
                 "realFT", "realFT0", "realIFT", "realIFT0", "running", "select"]),
    ("Impulse and frequency responses", ["IR", "FR", "guess"]),
    ("Impedance and loudspeakers", ["impedance", "speaker"]),
    ("Plotting", ["plot"]),
    ("Data import and export", ["import", "export", "file", "load"]),
]
OTHER = "Utilities"

_name = re.compile(r"mataa_\w*\w")
_section = re.compile(r"^([A-Z][A-Z ]*[A-Z](?:\(S\))?):\s*(.*)$")


def _slug(title):
    return re.sub(r"\W+", "_", title.lower()).strip("_")


def _scan(root):
    """Return {directory: [function names]} for the documented directories."""
    out = {}
    for d in ("mataa_tools", "calibration", "mataa_scripts"):
        path = os.path.join(root, d)
        out[d] = sorted(
            (f[:-2] for f in os.listdir(path) if f.endswith(".m")),
            key=str.lower,
        )
    return out


def _category(name):
    parts = name.split("_")
    prefix = parts[1] if len(parts) > 1 else ""
    for title, prefixes in CATEGORIES:
        if prefix in prefixes:
            return title
    return OTHER


def _write(path, lines):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as fh:
        fh.write("\n".join(lines) + "\n")


def generate_reference(app):
    root = app.config.matlab_src_dir
    files = _scan(root)
    app.env.mataa_known = {n: d for d, names in files.items() for n in names}
    outdir = os.path.join(app.srcdir, "reference")

    pages = {title: [] for title, _ in CATEGORIES}
    pages[OTHER] = []
    for name in files["mataa_tools"]:
        pages[_category(name)].append(("mataa_tools", name, "function"))
    pages["Calibration functions"] = [
        ("calibration", n, "function") for n in files["calibration"]]
    pages["Scripts"] = [("mataa_scripts", n, "script") for n in files["mataa_scripts"]]

    toc = []
    for title, entries in pages.items():
        if not entries:
            continue
        slug = _slug(title)
        toc.append(slug)
        lines = [title, "=" * len(title), ""]
        for module, name, kind in entries:
            if kind == "function":
                lines += [f".. mat:autofunction:: {module}.{name}", ""]
            else:
                lines += [f".. mat:autoscript:: {module}.{name}", ""]
        _write(os.path.join(outdir, slug + ".rst"), lines)

    _write(os.path.join(outdir, "index.rst"), [
        "Function reference", "==================", "",
        "Generated from the headers of the m-files. Do not edit by hand.", "",
        ".. toctree::", "   :maxdepth: 1", ""] + [f"   {s}" for s in toc])


def _esc(text):
    """Escape characters that RST would read as inline markup."""
    text = re.sub(r"([\\*|`])", r"\\\1", text)
    return re.sub(r"(?<=\w)_(?=\W|$)", r"\\_", text)  # trailing _ = RST link


def _link(text, known, self_name):
    def sub(m):
        n = m.group(0)
        if n not in known or n == self_name:
            return n
        nxt = m.string[m.end():m.end() + 1]
        # RST only allows whitespace or some punctuation right after a role
        tail = "" if nxt == "" or nxt in " \t.,;:!?)]}'\"/-" else "\\ "
        return f":mat:func:`{n}`{tail}"
    return _name.sub(sub, text)


_var = re.compile(r"^(\s*)([\w.]+(?:\s*,\s*[\w.]+)*)(\s*\([^)]*\))?:(\s|$)")


def _vars(line, known, self_name):
    """'name (optional): text' -> '``name`` (optional): text' (monospace)."""
    m = _var.match(line)
    if not m:
        return _link(_esc(line), known, self_name)
    lead, names, extra, sp = m.groups()
    rest = line[m.end():]
    names = ", ".join(f"``{n.strip()}``" for n in names.split(","))
    return (names + _esc(extra or "") + ":" + sp
            + _link(_esc(rest), known, self_name))


def process_signature(app, what, name, obj, options, signature, return_annotation):
    """Show the return values after the arguments: name(args) -> [outputs]."""
    retv = getattr(obj, "retv", None)
    if retv:
        return signature, ", ".join(retv)
    return None


def octave_signatures(app, doctree):
    """Turn 'name(args) -> outs' into the Octave form '[outs] = name(args)'."""
    for sig in doctree.findall(addnodes.desc_signature):
        rets = list(sig.findall(addnodes.desc_returns))
        if not rets:
            continue
        outs = re.sub(r"^\s*->\s*", "", rets[0].astext())   # Sphinx adds " -> "
        rets[0].parent.remove(rets[0])
        lhs = f"[{outs}] = " if "," in outs else f"{outs} = "
        sig.insert(0, nodes.Text(lhs))


def process_docstring(app, what, name, obj, options, lines):
    known = getattr(app.env, "mataa_known", {})
    self_name = name.split(".")[-1]
    out, body, mode = [], [], None

    def flush():
        nonlocal body
        if mode is not None:
            while body and not body[-1].strip():
                body.pop()
            if mode.startswith("EXAMPLE"):
                out.extend(["::", ""] + ["   " + l for l in body] + [""])
            else:
                for l in body:
                    if not l.strip():
                        out.append("")
                    elif mode in ("INPUT", "OUTPUT"):
                        out.append("| " + _vars(l, known, self_name))
                    else:
                        out.append("| " + _link(_esc(l), known, self_name))
                out.append("")
        body = []

    for line in list(lines):
        m = _section.match(line)
        if m and m.group(1) in SECTIONS:
            flush()
            if m.group(1) == "DISCLAIMER":
                mode = None
                break
            mode = m.group(1)
            out.extend([f"**{mode.capitalize()}**", ""])
            if m.group(2):
                body.append(m.group(2))
        elif mode is None:
            if line.startswith("function"):
                continue   # the heading already shows the signature
            elif line.strip():
                out.append(line)
        else:
            body.append(line)
    else:
        flush()
    lines[:] = out


def setup(app):
    app.connect("builder-inited", generate_reference)
    app.connect("autodoc-process-docstring", process_docstring)
    app.connect("autodoc-process-signature", process_signature)
    app.connect("doctree-read", octave_signatures)
    return {"parallel_read_safe": False}
