function mataa_test_examples

% function mataa_test_examples
%
% DESCRIPTION:
% Runs the example scripts that the manual includes (mataa_scripts/mataa_example_*.m) and checks their results. Plots are drawn into invisible figures. No audio hardware is needed.
%
% EXAMPLE:
% > addpath /path/to/mataa/tests
% > mataa_test_examples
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

script_dir = fileparts(mfilename('fullpath'));
if isempty(script_dir)
	script_dir = pwd;
end
root = fileparts(script_dir);
addpath(fullfile(root, 'mataa_tools'));
addpath(fullfile(root, 'mataa_scripts'));
more('off');
set(0, 'defaultfigurevisible', 'off');

% Working with MATAA: first analysis
mataa_example_getting_started;
assert (strcmp (unit,'Pa'));
assert (t(1) == 0 && abs (t(end) - 0.0035) < 1e-4);   % 3.5 ms gate
assert (strcmp (unit_mag,'dB-SPL'));
assert (all (isfinite (mag)));
L1k = interp1 (f,mag,1000);
assert (L1k > 60 && L1k < 90);   % 0.1414 V RMS at 1 m
close all

disp ('mataa_test_examples: all checks passed.')
