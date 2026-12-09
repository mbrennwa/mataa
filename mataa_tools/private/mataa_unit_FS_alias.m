function unit = mataa_unit_FS_alias (unit)

% function unit = mataa_unit_FS_alias (unit)
%
% DESCRIPTION:
% Internal helper (#119): the unit 'digital' of a test signal amplitude (a fraction of digital full scale, -1...+1) is deprecated. Use 'FS' instead. This function returns 'FS' for 'digital' (any case) and warns about the deprecation (warning identifier mataa:deprecated_unit_digital). All other units are returned unchanged.
%
% INPUT:
% unit: unit of a test signal amplitude (string), e.g. 'FS', 'V', or 'digital'
%
% OUTPUT:
% unit: 'FS' if the input was 'digital', otherwise the input unit
%
% EXAMPLE:
%   unit = mataa_unit_FS_alias ('digital'); % warns, returns 'FS'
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

if ischar (unit) && strcmpi (unit, 'digital')
	warning ('mataa:deprecated_unit_digital', 'The unit ''digital'' is deprecated, use ''FS'' (digital full scale) instead.');
	unit = 'FS';
end
