function [L, dB_unit, ref] = mataa_lin_to_dB (x, unit, kind)

% function [L, dB_unit, ref] = mataa_lin_to_dB (x, unit, kind)
%
% DESCRIPTION:
% Convert RMS values or mean squares in a linear unit to levels in dB, with the dB reference that belongs to the unit. This is the one place where MATAA defines its dB references and dB unit names; mataa_dB_to_lin is the inverse.
% All absolute amplitude levels (dB-V, dB-SPL and dB-FS) are expressed in terms of RMS amplitudes. The reference amplitudes are 1 V, 20 uPa and the RMS amplitude of a full-scale sinusoid (AES17), respectively. A full-scale sine is therefore at 0 dB-FS (and a full-scale square wave at +3.01 dB-FS).
%   unit = 'FS' (digital full scale, samples from -1 to +1) --> 'dB-FS', reference 1/sqrt(2) FS (RMS amplitude of a full-scale sine, AES17).
%   unit = 'V'   --> 'dB-V',   reference 1 V RMS.
%   unit = 'Pa'  --> 'dB-SPL', reference 20 uPa RMS.
%   Any other unit (also '???' or empty) gives an error: a level in dB needs a defined reference. Uncalibrated data are in 'FS'.
%
% INPUT:
% x: RMS values (kind = 'rms') or mean squares (kind = 'power'), in the unit given by 'unit'. For kind = 'rms', the sign is ignored (abs(x)).
% unit: unit of x: 'FS', 'V' or 'Pa' (for kind = 'power': the unit of the RMS value, e.g. 'V' for mean squares in V^2).
% kind (optional): 'rms' (default): L = 20*log10(abs(x)/ref). 'power': L = 10*log10(x/ref^2).
%
% OUTPUT:
% L: levels in dB (same size as x). x = 0 gives -Inf.
% dB_unit: name of the dB unit (see above).
% ref: RMS reference value in the unit of x.
%
% EXAMPLE:
%   [L, u] = mataa_lin_to_dB (1/sqrt(2), 'FS')   % full-scale sine: L = 0, u = 'dB-FS'
%   [L, u] = mataa_lin_to_dB (0.5, 'FS', 'power') % same, from its mean square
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

if nargin < 2
	error ('mataa_lin_to_dB: need x and unit.');
end
if nargin < 3 || isempty (kind)
	kind = 'rms';
end

if ~ischar (unit)
	unit = '';
end
switch unit
	case 'FS'
		ref = 1/sqrt(2);
		dB_unit = 'dB-FS';
	case 'V'
		ref = 1;
		dB_unit = 'dB-V';
	case 'Pa'
		ref = 20E-6;
		dB_unit = 'dB-SPL';
	otherwise
		error (sprintf ('mataa_lin_to_dB: no dB reference for unit ''%s'' (known units: FS, V, Pa). Uncalibrated data are in ''FS''; ''???'' means the units of the calibration data do not match (see mataa_signal_calibrate_DUTout).', unit));
end

switch lower (kind)
	case 'rms'
		L = 20 * log10 (abs (x) / ref);
	case 'power'
		L = 10 * log10 (x / ref^2);
	otherwise
		error ('mataa_lin_to_dB: kind must be ''rms'' or ''power''.');
end
