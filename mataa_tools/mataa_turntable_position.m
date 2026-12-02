function angle = mataa_turntable_position(tt)

% function angle = mataa_turntable_position(tt);
%
% DESCRIPTION:
% Read the controller's angular offset from the zero position (see mataa_turntable_zero). This requires position readback support (firmware V2R03C01 or later). The returned angle is the controller's own count of the commanded movement, not a measured angle. The range is -180 to +180 degrees.
%
% INPUT:
% tt: turntable connection handle (see mataa_turntable_open).
%
% OUTPUT:
% angle: angle in degrees. Positive angles are clockwise.
%
% EXAMPLE:
% > angle = mataa_turntable_position (tt)
%
% DISCLAIMER:
% This file is part of MATAA.
%
% MATAA is free software; you can redistribute it and/or modify
% it under the terms of the GNU General Public License as published by
% the Free Software Foundation; either version 2 of the License, or
% (at your option) any later version.
%
% MATAA is distributed in the hope that it will be useful,
% but WITHOUT ANY WARRANTY; without even the implied warranty of
% MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
% GNU General Public License for more details.
%
% You should have received a copy of the GNU General Public License
% along with MATAA; if not, write to the Free Software
% Foundation, Inc., 51 Franklin St, Fifth Floor, Boston, MA  02110-1301  USA
%
% Copyright (C) 2026 Matthias S. Brennwald.
% Contact: mbrennwa@gmail.com
% Further information: https://mbrennwa.github.io/mataa

angle = tt.command('CT+GETOFFSETANGLE();', 'position');
end
