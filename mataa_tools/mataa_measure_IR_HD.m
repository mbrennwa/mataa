function hi = mataa_measure_IR_HD (varargin)

% function hi = mataa_measure_IR_HD (P, T, fs, N, tL, latency, cal, A, unit)
%
% DESCRIPTION:
% Deprecated: use [hd, info] = mataa_measure_HD_farina (...) instead (#119). This function is kept for old scripts and will be removed in a later release. It calls mataa_measure_HD_farina with the same arguments and returns the old layout: one struct array with mag_unit, h_unit and onset_found in every element. The values are at the measured drive level (Pa / dB-SPL), as before.
%
% INPUT:
% see mataa_measure_HD_farina
%
% OUTPUT:
% hi: vector of structs with measured data (hi(1): fundamental, hi(k): k-th harmonic), see mataa_measure_HD_farina. In addition to the fields of hd, every element has the fields mag_unit, h_unit and onset_found.
%
% SEE ALSO:
% mataa_measure_HD_farina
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
% Copyright (C) 2017, 2026 Matthias S. Brennwald.
% Contact: mbrennwa@gmail.com
% Further information: https://mbrennwa.github.io/mataa
% SPDX-License-Identifier: GPL-3.0-or-later

warning ('mataa_measure_IR_HD: deprecated, use mataa_measure_HD_farina instead.');
[hi, info] = mataa_measure_HD_farina (varargin{:});
for k = 1:numel (hi)
	hi(k).mag_unit    = info.mag_unit;
	hi(k).h_unit      = info.h_unit;
	hi(k).onset_found = info.onset_found;
end
