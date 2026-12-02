import os

project = "MATAA"
author = "Matthias S. Brennwald"
extensions = ["sphinx.ext.autodoc", "sphinxcontrib.matlab", "sphinx.ext.mathjax"]
primary_domain = "mat"
matlab_src_dir = os.path.abspath("..")
matlab_short_links = True
html_theme = "furo"
exclude_patterns = ["_build"]


# --- plain-text MATAA headers -> RST ---------------------------------------
import re

def _esc(text):
    """Escape characters that RST would read as inline markup."""
    text = re.sub(r"([\\*|`])", r"\\\1", text)
    return re.sub(r"(?<=\w)_(?=\W|$)", r"\\_", text)  # trailing _ = RST link


_SECTION = re.compile(r"^([A-Z][A-Z ]+):\s*(.*)$")


def _mataa_docstring(app, what, name, obj, options, lines):
    out, body, mode = [], [], None

    def flush():
        nonlocal body
        if mode is not None:
            while body and not body[-1].strip():
                body.pop()
            if mode == "EXAMPLE":
                out.extend(["::", ""] + ["   " + l for l in body] + [""])
            else:
                out.extend(("| " + _esc(l)) if l.strip() else "" for l in body)
                out.append("")
        body = []

    for line in list(lines):
        m = _SECTION.match(line)
        if m:
            flush()
            if m.group(1) == "DISCLAIMER":
                mode = None
                break
            mode = m.group(1)
            out.extend([f"**{mode.capitalize()}**", ""])
            if m.group(2):
                body.append(m.group(2))
        elif mode is None:
            if line.strip() and not line.startswith("function"):
                out.append(line)   # text before the first section
        else:
            body.append(line)
    else:
        flush()
    if mode == "DISCLAIMER" or mode is None:
        pass
    flush() if mode not in (None, "DISCLAIMER") and body else None
    lines[:] = out


def setup(app):
    app.connect("autodoc-process-docstring", _mataa_docstring)
