function angle = mataa_turntable_position(tt)

% function angle = mataa_turntable_position(tt);
%
% DESCRIPTION:
% Read the controller's angular offset from the zero position (see mataa_turntable_zero). This requires position readback support (firmware V2R03C01 or later). The returned angle is the controller's own count of the commanded movement, not a measured angle. The range is -180 to +180 degrees.
%
% With the cable lock on (default, see mataa_turntable_open), the returned angle is the rotation tracked by MATAA: the controller reading, with the side of the +/-180 degree position the turntable is on (the controller does not distinguish +180 and -180 degrees). If the controller reading differs from the tracked rotation by more than 1 degree (the turntable was moved outside MATAA, or a move went wrong), a warning (MATAA:TurntablePositionDrift) asks to check the cables, and the tracked rotation is set from the controller reading (nearest to the tracked rotation, so it can then be outside -180 to +180 degrees).
%
% INPUT:
% tt: turntable connection handle (see mataa_turntable_open).
%
% OUTPUT:
% angle: angle in degrees. Positive angles are clockwise.
%
% EXAMPLE:
%   angle = mataa_turntable_position (tt)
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

angle = tt.position();
