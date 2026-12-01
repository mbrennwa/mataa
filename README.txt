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

ComXim notes (tested with a unit that appears as /dev/serial/by-id/usb-1a86_USB_Serial-if00-port0):
- The controller starts with the rotation parameters stored in its flash.
  The factory default is continuous rotation, so the table spins after
  power-up. There is no stop command; any single move (mataa_turntable_moveby)
  ends the spin.
- To make the table stay still at power-up, store stepped mode with zero
  angle, e.g. with a serial terminal or a short script (115200 baud):
      CT();  CT+SETMODE(1);  CT+SETANGLE(0);  CT+SETREPEATTIMES(0);
      CT+SETPAUSETIME(0);  CT+SAVECONF();
  This was verified on one unit (no movement after a power cycle). To restore
  the factory behavior: CT+SETMODE(0);  CT+SAVECONF();
- Position readback (CT+GETOFFSETANGLE) returns a signed angle in degrees
  (-180 to 180) followed by a degree sign in GBK encoding, which MATAA handles.
  GETOFFSETANGLE and SETZERO are not in the MT380/600 V1.3 manual but work on
  the tested unit.
- This firmware accepts only the misspelled CT+TRUNSINGLE; MATAA tries
  CT+TURNSINGLE first and falls back automatically.
- The ComXim protocol is described in the manufacturer's "MT series remote
  intelligent turntable manual" (see comxim.com), section 9. A copy is in
  documentation/comxim/ (Chinese, V1.3, 2018; copyright Shenzhen Kangxin).

MATAA is distributed as free software under the GNU General Public License (see LICENSE.txt).

Copyright (C) 2006-2016 Matthias S. Brennwald.
Contact: info@audioroot.net
