function [L, dB_unit, ref] = mataa_lin_to_dB (x, unit, kind)

% function [L, dB_unit, ref] = mataa_lin_to_dB (x, unit, kind)
%
% DESCRIPTION:
% Convert RMS values or mean squares in a linear unit to levels in dB, with the dB reference that belongs to the unit. This is the one place where MATAA defines its dB references and dB unit names; mataa_dB_to_lin is the inverse.
% There are two kinds of dB values. A LEVEL is a physical quantity relative to a commonly accepted reference (e.g. a voltage relative to 1 V). A RATIO is the dimensionless ratio of two physical values (e.g. the gain of an amplifier in V/V, or a loudspeaker impulse response in Pa/V), with reference 1.
% All levels (dB-V, dB-SPL and dB-FS) are expressed in terms of RMS amplitudes. The reference amplitudes are 1 V, 20 uPa and the RMS amplitude of a full-scale sinusoid (AES17), respectively. A full-scale sine is therefore at 0 dB-FS (and a full-scale square wave at +3.01 dB-FS).
%   unit = 'FS' (digital full scale, samples from -1 to +1) --> 'dB-FS', reference 1/sqrt(2) FS (RMS amplitude of a full-scale sine, AES17).
%   unit = 'V'   --> 'dB-V',   reference 1 V RMS.
%   unit = 'Pa'  --> 'dB-SPL', reference 20 uPa RMS.
% Ratios of a quantity in the output of a device and the input of the device are written 'X/Y':
%   unit = 'Pa/V' (e.g. impulse response of a loudspeaker) --> 'dB-SPL @ 1 Vrms', reference 20 uPa/V. This is the sound pressure level at a drive level of 1 V RMS. The 'dB-SPL' part is for the level (in Pa), the '@ 1 Vrms' part says that the data are per volt of drive. Multiply the impulse response (or frequency response) by the drive level U (in V RMS) to get the SPL at that drive level, with unit 'Pa'.
%   any other unit 'X/Y' (e.g. 'V/V', 'FS/FS', 'Pa/FS') --> 'dB-X/Y' (e.g. 'dB-V/V', 'dB-FS/FS', 'dB-Pa/FS'), reference 1.
%   any other single unit 'X' (e.g. 'A') --> 'dB-X', reference 1.
% For a ratio of a value in unit 'X' to a value in unit 'Y', the dB reference is 1 X per 1 Y, so 0 dB means that the value of the ratio is 1 (also if X and Y are different units, e.g. 0 dB-FS/V is 1 FS per V). Values are in base units (V, Pa, FS), not mV etc. A ratio has no sine reference: only 'dB-FS' uses 1/sqrt(2) FS, whereas 'dB-FS/FS' uses 1 FS/FS (a signal of 1 FS RMS is +3.01 dB-FS, a gain of 1 FS/FS is 0 dB-FS/FS). The exception is 'Pa/V', which uses the dB-SPL reference of 20 uPa/V (1 Pa/V is about 94 dB-SPL @ 1 Vrms). MATAA does not produce units like 'FS/V' at present.
% A unit with '???' (the units of the calibration data do not match, see mataa_signal_calibrate_DUTout) or an empty unit gives an error: a level in dB needs a reference. Uncalibrated data are in 'FS' or 'FS/FS'.
%
% INPUT:
% x: RMS values (kind = 'rms') or mean squares (kind = 'power'), in the unit given by 'unit'. For kind = 'rms', the sign is ignored (abs(x)).
% unit: unit of x, e.g. 'FS', 'V', 'Pa', 'Pa/V', 'V/V' (for kind = 'power': the unit of the RMS value, e.g. 'V' for mean squares in V^2).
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
%   [L, u] = mataa_lin_to_dB (0.05, 'Pa/V')       % loudspeaker with 50 mPa per volt: L = 67.96, u = 'dB-SPL @ 1 Vrms'
%   [L, u] = mataa_lin_to_dB (10, 'V/V')          % amplifier with gain of 10: L = 20, u = 'dB-V/V'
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
	case 'Pa/V'
		ref = 20E-6;
		dB_unit = 'dB-SPL @ 1 Vrms';
	otherwise
		if all (isspace (unit)) || ~isempty (strfind (unit, '???'))
			error (sprintf ('mataa_lin_to_dB: no dB reference for unit ''%s''. Uncalibrated data are in ''FS'' or ''FS/FS''; ''???'' means the units of the calibration data do not match (see mataa_signal_calibrate_DUTout).', unit));
		end
		ref = 1; % named unit or ratio of units: reference is 1
		dB_unit = ['dB-' unit];
end

switch lower (kind)
	case 'rms'
		L = 20 * log10 (abs (x) / ref);
	case 'power'
		L = 10 * log10 (x / ref^2);
	otherwise
		error ('mataa_lin_to_dB: kind must be ''rms'' or ''power''.');
end
