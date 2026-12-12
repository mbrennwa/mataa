MATAA (Mat's Audio Analyser)

MATAA is an extremely flexible and versatile audio analysis system. Similarly to many other computer-based audio analysis systems, MATAA applies a test signal to the device under test and simultaneously records the response signal for subsequent analysis. MATAA uses a computer soundcard to play and record test signals to and from a device under test.

MATAA runs on all sorts of computer platforms because it uses GNU Octave (a powerful number crunching program which provides a huge toolbox of routines for data analysis and processing). For this reason, MATAA is extremely flexible and easily extendible with custom test signals, data analysis methods, plotting procedures, and scripts to automate measurements.

The manual (installation, measurements, calibration, theory, and the reference of all functions) is at https://mataa.readthedocs.io.

Installation on Debian, Ubuntu and derivatives: download the installer, read it, and run it as your normal user:

    curl -O https://raw.githubusercontent.com/mbrennwa/mataa/main/install.sh
    less install.sh
    bash install.sh

It installs Octave and the packages, MATAA and PlayRec, sets up the Octave search path and the audio devices, and offers to run the self-test. See the Installation chapter of the manual for details and for the manual installation.

ComXim programmable turntables can be controlled over USB serial for polar
measurements (optional instrument-control package of GNU Octave; on Debian and
Ubuntu: octave-instrument-control). See the Turntable chapter of the manual
for set-up, examples and notes on the ComXim hardware (power-up behaviour,
speed, firmware differences, lost steps under heavy loads).

Contributing
Bug reports and pull requests are welcome at https://github.com/mbrennwa/mataa.
Every function is documented in the comment header of its m-file. This header
is what 'help mataa_xxx' shows, and the online manual is generated from it, so
a new or changed function needs its header updated in the same commit. The
header format and the checks to run before a pull request are described in
docs/contributing/headers.rst (also in the manual, under Contributing).

MATAA is free software under the GNU General Public License, version 3 or (at your option) any later version (see LICENSE.txt).

Copyright (C) 2006-2016 Matthias S. Brennwald.
Contact: mbrennwa@gmail.com
