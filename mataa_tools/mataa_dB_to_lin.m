function [x, unit] = mataa_dB_to_lin (L, dB_unit, kind)

% function [x, unit] = mataa_dB_to_lin (L, dB_unit, kind)
%
% DESCRIPTION:
% Convert levels in dB to RMS values or mean squares in a linear unit. This is the inverse of mataa_lin_to_dB, which defines the dB references and explains the difference between levels (dB-V, dB-SPL, dB-FS) and ratios (dB-V/V, dB-Pa/FS, ...).
% All levels (dB-V, dB-SPL and dB-FS) are expressed in terms of RMS amplitudes. The reference amplitudes are 1 V, 20 uPa and the RMS amplitude of a full-scale sinusoid (AES17), respectively. A full-scale sine is therefore at 0 dB-FS.
%   'dB-FS'  --> unit 'FS' (0 dB-FS = 1/sqrt(2) FS RMS, a full-scale sine)
%   'dB-V'   --> unit 'V'  (0 dB-V = 1 V RMS)
%   'dB-SPL' --> unit 'Pa' (0 dB-SPL = 20 uPa RMS)
%   'dB-SPL @ 1 Vrms' --> unit 'Pa/V' (0 dB = 20 uPa/V)
%   'dB-X/Y' --> unit 'X/Y' (0 dB = 1 X/Y), e.g. 'dB-V/V' --> 'V/V', 'dB-FS/FS' --> 'FS/FS' (0 dB = 1 FS/FS, not 1/sqrt(2)), 'dB-Pa/FS' --> 'Pa/FS'
%   'dB-X'   --> unit 'X' (0 dB = 1 X), e.g. 'dB-A' --> 'A'
%   'dB'     --> unit 'V/V' (0 dB = 1 V/V) with a warning (the label does not say what the ratio is; use 'dB-X/Y' to state it).
% The older spellings 'dB-FS(rms)', 'dB-V(rms)' and 'dB-SPL(rms)' (returned by older versions of mataa_IR_to_FR) are accepted.
% Labels with a space instead of a hyphen (e.g. 'dB FS'), the label 'dB-Pa' (Pa is 'dB-SPL') or 'dB-Pa/V' (Pa/V is 'dB-SPL @ 1 Vrms'), and labels with '???' or without a unit ('dB-') give an error.
%
% INPUT:
% L: levels in dB.
% dB_unit: dB unit of L (see above).
% kind (optional): 'rms' (default): x = ref * 10^(L/20). 'power': x = ref^2 * 10^(L/10).
%
% OUTPUT:
% x: RMS values (kind = 'rms') or mean squares (kind = 'power'), same size as L.
% unit: linear unit of x (for kind = 'power': the unit of the RMS value).
%
% EXAMPLE:
%   [x, u] = mataa_dB_to_lin (0, 'dB-FS')   % x = 0.7071, u = 'FS'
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
	error ('mataa_dB_to_lin: need L and dB_unit.');
end
if nargin < 3 || isempty (kind)
	kind = 'rms';
end

u = regexprep (dB_unit, '\(rms\)$', '');
switch u
	case 'dB-FS'
		unit = 'FS';
	case 'dB-V'
		unit = 'V';
	case 'dB-SPL'
		unit = 'Pa';
	case 'dB-SPL @ 1 Vrms'
		unit = 'Pa/V';
	case 'dB'
		warning ('mataa:dB_to_lin:bare_dB', 'mataa_dB_to_lin: ''dB'' does not say what the ratio is, assuming V/V. Use ''dB-X/Y'' to state it (e.g. ''dB-V/V'' or ''dB-Pa/FS'').');
		unit = 'V/V';
	otherwise
		if ~strncmp (u, 'dB-', 3) || all (isspace (u(4:end))) || ~isempty (strfind (u, '???')) || any (strcmp (u(4:end), {'Pa', 'Pa/V'}))
			error (sprintf ('mataa_dB_to_lin: unknown dB unit ''%s'' (known: dB-FS, dB-V, dB-SPL, dB-SPL @ 1 Vrms, dB-X, dB-X/Y).', dB_unit));
		end
		unit = u(4:end); % named unit or ratio of units, reference 1
end

[~, ~, ref] = mataa_lin_to_dB (1, unit); % the reference is defined in mataa_lin_to_dB only

switch lower (kind)
	case 'rms'
		x = ref * 10.^(L/20);
	case 'power'
		x = ref^2 * 10.^(L/10);
	otherwise
		error ('mataa_dB_to_lin: kind must be ''rms'' or ''power''.');
end
