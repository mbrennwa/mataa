function tt = mataa_turntable_open(port, timeout, settlingTime, speedLevel, lock)

% function tt = mataa_turntable_open(port, timeout, settlingTime, speedLevel, lock);
%
% DESCRIPTION:
% Open a ComXim USB serial turntable at 115200 baud. Open the connection while the turntable is idle and use it exclusively. GNU Octave requires the optional instrument-control package (Debian/Ubuntu: octave-instrument-control).
%
% The controller does not report a measured angle. It reports its own commanded angle, so steps lost under load are not visible in mataa_turntable_position. In tests with a NT600RUBL100ProV6 and a heavy platter load (60 kg on a 60 cm platter), speed levels up to about 20 lost position (about 0.2 degrees per move, mostly at the start and end of each move), whereas levels 40 and above were slow enough not to lose measurable steps. Levels above about 40 are no slower. See tests/mataa_test_turntable_slip.m and the Turntable chapter of the manual.
%
% Cable lock: a turntable can rotate any number of turns, which winds up the cables connected to the loudspeaker on the platter. With the lock on (default), MATAA keeps track of the rotation from zero and keeps it within -180 to +180 degrees: mataa_turntable_moveto and mataa_turntable_moveby never cross the +/-180 degree position, but take the long way through 0 degrees. The lock needs position readback (firmware V2R03C01 or later). When the connection is opened, the tracked rotation starts from the controller reading (-180 to +180 degrees). This assumes that the cables are not wound up at that point (e.g. by an earlier session with the lock off, or by another program). If the controller reads +/-180 degrees, the side the turntable came from is not known, and a warning (MATAA:TurntableAtEndStop) asks to check the cables. After each move, MATAA compares the controller reading with the tracked rotation; a difference of more than 1 degree gives a warning (MATAA:TurntablePositionDrift).
%
% INPUT:
% port: serial device, e.g. '/dev/ttyUSB0' or '/dev/serial/by-id/usb-1a86_USB_Serial-if00-port0'.
% timeout (optional): timeout in seconds per command. For movements, the expected duration of the move is added to this. Default: 60.
% settlingTime (optional): time in seconds to wait after the controller reports movement complete. Default: 0.
% speedLevel (optional): integer 0..127, sent to the controller as CT+SETSPEED on every open because the controller forgets it at power-up. Higher numbers are slower. Default: 40.
% lock (optional): cable lock, true or false (see above). Default: true.
%
% OUTPUT:
% tt: turntable connection handle, to be used with the other mataa_turntable_* functions. The port is closed automatically when tt goes out of scope (e.g. when the function that opened it ends or fails) or is cleared. mataa_turntable_close closes it explicitly.
%
% EXAMPLE:
%   tt = mataa_turntable_open ('/dev/ttyUSB0');
%   mataa_turntable_zero (tt);        % current orientation is 0 degrees
%   mataa_turntable_moveto (tt, 30);  % absolute angle: 30 degrees from zero
%   mataa_turntable_moveby (tt, 10);  % relative rotation: 10 degrees farther
%   angle = mataa_turntable_position (tt)
%   tt = mataa_turntable_open ('/dev/ttyUSB0', [], [], [], false);  % without cable lock (the turntable may rotate any number of turns)
%
% DISCLAIMER:
% This file is part of MATAA.
%
% MATAA is free software; you can redistribute it and/or modify
% it under the terms of the GNU General Public License as published by
% the Free Software Foundation; either version 3 of the License, or
% (at your option) any later version.
%
% MATAA is distributed in the hope that it will be useful,
% but WITHOUT ANY WARRANTY; without even the implied warranty of
% MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
% GNU General Public License for more details.
%
% You should have received a copy of the GNU General Public License
% along with MATAA. If not, see <https://www.gnu.org/licenses/>.
%
% Copyright (C) 2026 Matthias S. Brennwald.
% Contact: mbrennwa@gmail.com
% Further information: https://mbrennwa.github.io/mataa
% SPDX-License-Identifier: GPL-3.0-or-later

if isstring(port) && isscalar(port)
	port = char(port);
end
validateattributes(port, {'char'}, {'row','nonempty'});
if nargin < 2 || isempty(timeout)
	timeout = 60;
end
if nargin < 3 || isempty(settlingTime)
	settlingTime = 0;
end
if nargin < 4 || isempty(speedLevel)
	speedLevel = 40;
end
if nargin < 5 || isempty(lock)
	lock = true;
end
validateattributes(lock, {'logical','numeric'}, {'scalar','nonnan'});
validateattributes(speedLevel, {'numeric'}, {'real','scalar','integer','>=',0,'<=',127});
validateattributes(timeout, {'numeric'}, {'real','scalar','finite','positive'});
validateattributes(settlingTime, {'numeric'}, {'real','scalar','finite','nonnegative'});

try
	pkg('load', 'instrument-control');
catch err
	error('MATAA:TurntableDependency', ...
		'ComXim support requires Octave instrument-control: %s', err.message);
end

tt = mataa_comxim_turntable(port, double(timeout), double(settlingTime), double(speedLevel), logical(lock));
