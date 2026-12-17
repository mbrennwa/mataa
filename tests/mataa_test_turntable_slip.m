function mataa_test_turntable_slip(port, speedLevel, step, nSteps, radius_mm)

% function mataa_test_turntable_slip(port, speedLevel, step, nSteps, radius_mm)
%
% DESCRIPTION:
% Test a ComXim turntable for lost steps with your real load. Put a mark on the platter and one on the fixed base and align them. The function zeroes the controller's angle count, moves nSteps times by step degrees, and prints the controller's final angle count and the marker offset predicted by it. Then you measure the offset between the two marks and enter it. The controller rounds each step (e.g. 5 degrees is applied as 4.99 degrees), which its count shows. Any difference between the marker and the count is lost steps (slip) or overshoot at the end of each move, which the controller cannot see. The test opens the turntable without the cable lock (see mataa_turntable_open), because it makes a full turn by default: make sure the cables to the platter allow this, or use fewer steps.
%
% INPUT:
% port: serial device, e.g. '/dev/ttyUSB0'.
% speedLevel (optional): ComXim speed level 0..127 (higher is slower). Default: 40.
% step (optional): step size in degrees. Negative values rotate counterclockwise. Default: 10.
% nSteps (optional): number of steps. Default: enough for one full turn.
% radius_mm (optional): radius of the marker on the platter in millimeters. Default: 300.
%
% EXAMPLE:
% 72 steps of 5 degrees at speed level 40 on a 60 cm platter:
%   addpath /path/to/mataa/mataa_tools /path/to/mataa/tests
%   mataa_test_turntable_slip ('/dev/ttyUSB0', 40, 5, 72, 300)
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

if nargin < 1 || isempty(port),       error('PORT is required.'); end
if nargin < 2 || isempty(speedLevel), speedLevel = 40; end
if nargin < 3 || isempty(step),       step = 10; end
if nargin < 4 || isempty(nSteps),     nSteps = round(360 / abs(step)); end
if nargin < 5 || isempty(radius_mm),  radius_mm = 300; end

validateattributes(step, {'numeric'}, {'real','scalar','finite','nonzero'});
validateattributes(nSteps, {'numeric'}, {'real','scalar','integer','positive'});
validateattributes(radius_mm, {'numeric'}, {'real','scalar','positive'});

total = step * nSteps;
printf('Test: %d x %g deg at speed level %d (total %g deg, marker radius %g mm).\n', ...
	nSteps, step, speedLevel, total, radius_mm);
printf('Align the platter mark with the base mark, then press Enter.\n');
input('', 's');

tt = mataa_turntable_open(port, 120, 0, speedLevel, false); % no cable lock: the test makes a full turn by default (#158)

mataa_turntable_zero(tt);
t0 = tic;
for k = 1:nSteps
	mataa_turntable_moveby(tt, step);
	if mod(k, 10) == 0 || k == nSteps
		printf('  step %d / %d, %.0f s\n', k, nSteps, toc(t0));
	end
end
count = mataa_turntable_position(tt);
printf('Done in %.0f s. Controller count: %+.2f deg.\n', toc(t0), count);

% All offsets below are "ahead in the direction of travel" (positive) or
% "behind" (negative). The controller count is wrapped to +-180 degrees, so
% compare it with the commanded total modulo 360.
wrap = @(a) a - 360 * round(a / 360);
mm_per_deg = radius_mm * pi / 180;
predicted_deg = sign(step) * wrap(count - total);   % turned more/less than commanded
predicted_mm = predicted_deg * mm_per_deg;
printf('The controller count predicts a marker offset of %+.2f deg (%+.1f mm) from\n', ...
	predicted_deg, predicted_mm);
printf('its own step rounding alone.\n');

printf('Measure the marker offset in mm (+ = platter mark ahead in the direction\n');
printf('of travel, - = behind) and enter it: ');
measured_mm = input('');
measured_deg = measured_mm / mm_per_deg;
extra_mm = measured_mm - predicted_mm;
extra_deg = extra_mm / mm_per_deg;

printf('\nMarker:       %+.1f mm (%+.2f deg)\n', measured_mm, measured_deg);
printf('Count says:   %+.1f mm (%+.2f deg)\n', predicted_mm, predicted_deg);
printf('Unexplained:  %+.1f mm (%+.2f deg), %+.4f deg per move\n', ...
	extra_mm, extra_deg, extra_deg / nSteps);
printf('Reading precision is about 1 mm (%.2f deg).\n', 1 / mm_per_deg);
if abs(extra_mm) <= 1.5
	printf('Result: no lost steps beyond the reading precision.\n');
elseif extra_mm < 0
	printf('Result: the platter lagged (lost steps) by %.2f deg in total.\n', abs(extra_deg));
else
	printf('Result: the platter overshot by %.2f deg in total (e.g. at braking).\n', abs(extra_deg));
end

printf('The turntable is at the controller angle %+.2f deg. To bring it home: mataa_turntable_moveto(tt, 0).\n', count);
