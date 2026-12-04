function mataa_test_impedance_fit

% function mataa_test_impedance_fit
%
% DESCRIPTION:
% Tests mataa_impedance_fit_speaker_LR2 with synthetic impedance data of two different loudspeakers (issue #54): the second fit in the same session must use its own data, i.e. give the same result as fitting the second loudspeaker alone, and the fitted resonance frequencies must be close to the true values.
%
% EXAMPLE:
%   addpath /path/to/mataa/tests
%   mataa_test_impedance_fit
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

script_dir = fileparts (mfilename ('fullpath'));
if isempty (script_dir)
	script_dir = pwd;
end
addpath (fullfile (fileparts (script_dir), 'mataa_tools'));
more ('off');

f = logspace (log10 (10), log10 (5000), 300)';
[mA,pA] = mataa_impedance_speaker_model_LR2 (f, 6.0, 40, 0.4, 4, 0.5e-3, 1.0e-3, 5);
[mB,pB] = mataa_impedance_speaker_model_LR2 (f, 3.2, 90, 0.7, 6, 0.2e-3, 0.4e-3, 3);

% B alone:
[Rdc_B,f0_B] = mataa_impedance_fit_speaker_LR2 (f, mB, pB);

% A, then B in the same session:
[Rdc_A,f0_A] = mataa_impedance_fit_speaker_LR2 (f, mA, pA);
[Rdc_B2,f0_B2] = mataa_impedance_fit_speaker_LR2 (f, mB, pB);

__check (abs (f0_A - 40) < 2 && abs (Rdc_A - 6) < 0.3, sprintf ('speaker A fitted (f0 = %g Hz, Rdc = %g Ohm)', f0_A, Rdc_A));
__check (abs (f0_B - 90) < 4 && abs (Rdc_B - 3.2) < 0.2, sprintf ('speaker B fitted (f0 = %g Hz, Rdc = %g Ohm)', f0_B, Rdc_B));

% all seven parameters, noise-free model data: the fit recovers them to about 1e-4 (#114; the checks above allow 5 %, which would also pass a poor fit):
P = {[6.0, 40, 0.4, 4, 0.5e-3, 1.0e-3, 5], [3.2, 90, 0.7, 6, 0.2e-3, 0.4e-3, 3]}; % Rdc, f0, Qe, Qm, L1, L2, R2
for k = 1:2
	p = num2cell (P{k});
	[m,ph] = mataa_impedance_speaker_model_LR2 (f, p{:});
	r = cell (1,7);
	[r{:}] = mataa_impedance_fit_speaker_LR2 (f, m, ph);
	err = max (abs (cell2mat (r) ./ P{k} - 1));
	__check (err < 1e-3, sprintf ('speaker %i: all parameters (Rdc, f0, Qe, Qm, L1, L2, R2) within 0.1 %% (max. relative error %g)', k, err));
end
__check (f0_B2 == f0_B && Rdc_B2 == Rdc_B, sprintf ('second fit uses its own data (f0 = %g Hz after A, %g Hz alone)', f0_B2, f0_B));

disp ('mataa_test_impedance_fit: all checks passed.');

function __check (cond, msg)
if ~cond
	error (sprintf ('mataa_test_impedance_fit: %s.', msg));
end
