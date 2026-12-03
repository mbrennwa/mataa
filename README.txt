MATAA (Mat's Audio Analyser)

MATAA is an extremely flexible and versatile audio analysis system. Similarly to many other computer-based audio analysis systems, MATAA applies a test signal to the device under test and simultaneously records the response signal for subsequent analysis. MATAA uses a computer soundcard to play and record test signals to and from a device under test.

MATAA runs on all sorts of computer platforms because it uses GNU Octave (a powerful number crunching program which provides a huge toolbox of routines for data analysis and processing). For this reason, MATAA is extremely flexible and easily extendible with custom test signals, data analysis methods, plotting procedures, and scripts to automate measurements.

The manual (installation, measurements, calibration, theory, and the reference of all functions) is at https://mataa.readthedocs.io.

Installation on Debian, Ubuntu and derivatives: download the installer, read it, and run it as your normal user:

    curl -O https://raw.githubusercontent.com/mbrennwa/mataa/main/install.sh
    less install.sh
    bash install.sh

It installs Octave and the packages, MATAA and PlayRec, sets up the Octave search path and the audio devices, and offers to run the self-test. See the Installation chapter of the manual for details and for the manual installation.

ComXim programmable turntables can be controlled over USB serial on Linux.
You need the optional instrument-control package of GNU Octave (on Debian
and Ubuntu: octave-instrument-control).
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

ComXim notes (tested with an NT600RUBL100ProV6, firmware V2R05C02, which
appears as /dev/serial/by-id/usb-1a86_USB_Serial-if00-port0):
- The controller starts with the rotation parameters stored in its flash.
  The factory default is continuous rotation, so the table spins after
  power-up. CT+SETSTOP(); stops it, and so does any single move
  (mataa_turntable_moveby).
- To make the table stay still at power-up, store stepped mode with zero
  angle, e.g. with a serial terminal or a short script (115200 baud):
      CT();  CT+SETMODE(1);  CT+SETANGLE(0);  CT+SETREPEATTIMES(0);
      CT+SETPAUSETIME(0);  CT+SAVECONF();
  This was verified on one unit (no movement after a power cycle). To restore
  the factory behavior: CT+SETMODE(0);  CT+SAVECONF();
  Note that single moves overwrite the controller's current (unsaved) step
  angle, so do not send CT+SAVECONF(); after moving unless the angle is
  reset to 0 first, or the table will step at the next power-up.
- Test load for the slip measurements below (60 cm platter): a 32 kg block
  (80 cm x 52 cm x 32 cm, long side flat, centered on the platter) plus a 28 kg
  weight centered on the platter rim. Marks were compared by eye (about 1 mm,
  or 0.2 degrees at the rim).
- The controller reports its own commanded angle, not a measured one, so lost
  steps are invisible in mataa_turntable_position. With a heavy platter load,
  fast speed levels lost about 0.2 degrees at every start/stop (7.6 degrees
  over 36 moves of 10 degrees at level 1, mark 4 cm off on a 60 cm platter),
  while levels 40 and 60 stayed within about 0.2 degrees (1 mm). Level 40 and
  above are equally slow (about 3.7 s per 10 degree move), so
  mataa_turntable_open sends CT+SETSPEED(40) by default; use its fourth
  argument to change it (0..127, higher is slower). With the count zeroed at
  aligned marks, 72 moves of 5 degrees at level 40 left the controller count at
  -0.54 degrees (2.8 mm at the rim) while the mark was 5 mm (0.95 degrees)
  behind, so most of the lag is the controller rounding each 5 degree step to
  4.99 degrees, and only about 0.4 degrees (0.006 degrees per move, near the
  reading precision) is unexplained, probably slip. 36 moves of 10 degrees left
  the mark 1 mm ahead (0.2 degrees), also close to the rounding drift. The
  rounding is visible to the controller, so mataa_turntable_moveto corrects it
  (consider a tolerance of 0.02 degrees); repeated mataa_turntable_moveby calls
  let it accumulate.
  No acceleration setting exists in the CT command list.
- Position readback (CT+GETOFFSETANGLE, firmware V2R03C01 and later) returns
  a signed angle in degrees (-180 to 180) followed by a degree sign in GBK
  encoding, which MATAA handles.
- CT+TURNSINGLE needs firmware V2R04C02 or later; older firmware only knows
  the misspelled CT+TRUNSINGLE. MATAA tries TURNSINGLE first and falls back
  automatically. CT+GETFWV(); returns the firmware version.
- The command list is in section 6.3 of the manufacturer's user guide. A copy
  (English V1.5, 2025) is in docs/hardware/. Copyright ComXim.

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
