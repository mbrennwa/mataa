function mataa_turntable_moveto(tt, angle, tolerance)

% function mataa_turntable_moveto(tt, angle, tolerance);
%
% DESCRIPTION:
% Move the turntable to an absolute angle (degrees clockwise from the defined zero, see mataa_turntable_zero). Angles are taken modulo 360. This requires position readback support. If the turntable is already within the tolerance of the target angle, the function returns without moving. Otherwise, it waits for completion and settling, then verifies the reported position and throws an error if it is not within the tolerance.
%
% With the cable lock on (default, see mataa_turntable_open), the turntable stays within -180 to +180 degrees from zero and never crosses the +/-180 degree position, so the cables to the loudspeaker do not wind up. Where the shortest path would cross +/-180 degrees, the turntable takes the long way through 0 degrees. A target of +180 or -180 degrees is reached from the side the turntable is on (from zero: +180 clockwise, -180 counterclockwise), and the turntable leaves it only backwards. With the lock off, the turntable takes the shortest path; at 180 degrees it moves clockwise.
%
% NOTE: the position is the controller's own angle count, not a measurement. Steps lost under load are not seen (see mataa_turntable_open).
%
% INPUT:
% tt: turntable connection handle (see mataa_turntable_open).
% angle: target angle in degrees.
% tolerance (optional): tolerance in degrees. Default: 0.1.
%
% EXAMPLE:
%   mataa_turntable_moveto (tt, 30);         % move to 30 degrees
%   mataa_turntable_moveto (tt, 350, 0.02);  % move to 350 degrees (i.e. -10 degrees) with 0.02 degrees tolerance
%   % lock on, turntable at 160 degrees: moves -330 degrees through 0 (not +30 degrees across 180):
%   mataa_turntable_moveto (tt, -170);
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

if nargin < 3 || isempty(tolerance)
	tolerance = 0.1;
end
validateattributes(angle, {'numeric'}, {'real','scalar','finite'});
validateattributes(tolerance, {'numeric'}, ...
	{'real','scalar','finite','positive','<',180});

angle = double(angle);
if tt.isLocked()
	position = tt.position(); % tracked rotation
	target = tt.lockTarget(angle, angle);
	delta = target - position; % does not cross +/-180 degrees
	if abs(angleDifference(target, position)) <= tolerance % (+180 and -180 degrees are the same orientation)
		return
	end
else
	target = mod(angle, 360);
	delta = angleDifference(target, mataa_turntable_position(tt));
	if abs(delta) <= tolerance
		return
	end
end

mataa_turntable_moveby(tt, delta);
position = mataa_turntable_position(tt);
if abs(angleDifference(target, position)) > tolerance
	error('MATAA:TurntablePositionMismatch', ...
		'Turntable reported %.4g degrees after moving to %.4g degrees (tolerance %.4g).', ...
		position, target, tolerance);
end

function delta = angleDifference(target, position)
delta = 180 - mod(180 - (target - position), 360);
