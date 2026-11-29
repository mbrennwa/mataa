MATAA (Mat's Audio Analyzer)

MATAA is an extremely flexible and versatile audio analysis system. Similarly to many other computer-based audio analysis systems, MATAA applies a test signal to the device under test and simultaneously records the response signal for subsequent analysis. MATAA uses a computer soundcard to play and record test signals to and from a device under test.

MATAA runs on all sorts of computer platforms because it uses GNU Octave or Matlab (these are powerful number crunching programs which provide a huge toolbox of routines for data analysis and processing). For this reason, MATAA is extremely flexible and easily extendible with custom test signals, data analysis methods, plotting procedures, and scrips to automate measurements.

Further instructions on how to install and use MATAA are available in the manual provided with MATAA.

ComXim programmable turntables can be controlled over USB serial on Linux.
GNU Octave users need the optional instrument-control package (on Debian
and Ubuntu: octave-instrument-control). MATLAB uses its serialport interface.
The controller must have command acknowledgments enabled (the default).

    tt = mataa_turntable_open('/dev/ttyUSB0');
    cleanup = onCleanup(@() mataa_turntable_close(tt));
    mataa_turntable_zero(tt);
    mataa_turntable_moveto(tt, 30); % Absolute angle: 30 degrees from zero.
    mataa_turntable_moveby(tt, 10); % Relative rotation: 10 degrees farther.
    angle = mataa_turntable_position(tt);
    clear cleanup;

Moves wait for the controller's TB_END event. See help mataa_turntable_open
for timeout and settling time options. Absolute moves require position
readback. After a timeout, check that the turntable is idle before reopening
the connection.

MATAA is distributed as free software under the GNU General Public License (see LICENSE.txt).

Copyright (C) 2006-2016 Matthias S. Brennwald.
Contact: info@audioroot.net
