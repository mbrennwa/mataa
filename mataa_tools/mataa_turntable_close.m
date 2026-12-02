function mataa_turntable_close(tt)

% function mataa_turntable_close(tt);
%
% DESCRIPTION:
% Close a turntable connection opened by mataa_turntable_open.
%
% INPUT:
% tt: turntable connection handle (see mataa_turntable_open).
%
% EXAMPLE:
% > tt = mataa_turntable_open ('/dev/ttyUSB0');
% > mataa_turntable_close (tt);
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

tt.close();
end
