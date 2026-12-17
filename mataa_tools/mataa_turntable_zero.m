function mataa_turntable_zero(tt)

% function mataa_turntable_zero(tt);
%
% DESCRIPTION:
% Define the current turntable orientation as zero degrees. With the cable lock on (default, see mataa_turntable_open), the turntable is then kept within -180 to +180 degrees from this orientation. Zero the turntable only when the cables to the loudspeaker are not wound up.
%
% INPUT:
% tt: turntable connection handle (see mataa_turntable_open).
%
% EXAMPLE:
%   mataa_turntable_zero (tt);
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

tt.zero();
