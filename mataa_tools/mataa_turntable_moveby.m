function mataa_turntable_moveby(tt, angle)

% function mataa_turntable_moveby(tt, angle);
%
% DESCRIPTION:
% Rotate the turntable by a given angle relative to the current orientation. This call waits for the movement to complete and for the settling time given to mataa_turntable_open. The timeout for the movement is the timeout given to mataa_turntable_open plus the expected duration of the move (about 0.37 s per degree, from the measured 3.7 s per 10 degrees at speed levels of 40 and above; faster levels are not calibrated, so the timeout is generous there).
%
% With the cable lock on (default, see mataa_turntable_open), the turntable stays within -180 to +180 degrees from zero and never crosses the +/-180 degree position, so the cables to the loudspeaker do not wind up. The target is the current angle plus the given angle, taken modulo 360 to -180..+180 degrees. Where the rotation would cross +/-180 degrees, the turntable takes the long way through 0 degrees to the same target; a rotation by 360 degrees or more ends at the same target as the rotation modulo 360. A target of +/-180 degrees is reached from the side the turntable is on. With the lock off, the turntable rotates by the given angle.
%
% NOTE: the controller rounds each commanded step (e.g. 5 degrees is applied as 4.99 degrees), and the errors accumulate over repeated calls. mataa_turntable_moveto corrects this using the position readback.
%
% INPUT:
% tt: turntable connection handle (see mataa_turntable_open).
% angle: rotation angle in degrees. Positive angles are clockwise.
%
% EXAMPLE:
%   mataa_turntable_moveby (tt, 10);   % 10 degrees clockwise
%   mataa_turntable_moveby (tt, -10);  % 10 degrees counterclockwise
%   % lock on, turntable at 170 degrees: moves -340 degrees through 0 to -170 degrees (not +20 degrees across 180):
%   mataa_turntable_moveby (tt, 20);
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

validateattributes(angle, {'numeric'}, {'real','scalar','finite'});
angle = double(angle);
if tt.isLocked()
	rotation = tt.trackedRotation();
	tt.moveBy(tt.lockTarget(rotation + angle, angle) - rotation);
else
	tt.moveBy(angle);
end
