# This file is part of MATAA.
# Copyright (C) 2026 Matthias S. Brennwald.
# SPDX-License-Identifier: GPL-3.0-or-later

import os
import sys

sys.path.insert(0, os.path.abspath("_ext"))

project = "MATAA"
author = "Matthias S. Brennwald"
copyright = "Matthias S. Brennwald"
extensions = [
    "sphinx.ext.autodoc",
    "sphinxcontrib.matlab",
    "sphinx.ext.mathjax",
    "mataa_headers",   # docs/_ext: plain-text headers -> RST, reference pages
]
primary_domain = "mat"
matlab_src_dir = os.path.abspath("..")
matlab_short_links = True
html_theme = "furo"
# Furo shades the section targeted by a URL anchor (#...) with an olive/yellow
# background; disable that highlight.
html_theme_options = {
    "light_css_variables": {"color-highlight-on-target": "transparent"},
    "dark_css_variables": {"color-highlight-on-target": "transparent"},
}
exclude_patterns = ["_build", "spike.rst"]

# linkcheck: hosts that block automated requests (the links work in a browser).
linkcheck_ignore = [
    r"https://www\.analog\.com/.*",
]

# Files served as they are, e.g. downloads/MATAA_aX_original.pdf at the site root.
html_extra_path = ["extra"]

# PDF (pdflatex): Unicode symbols used in running text.
latex_elements = {
    "preamble": r"\DeclareUnicodeCharacter{2248}{\ensuremath{\approx}}",
}
