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
