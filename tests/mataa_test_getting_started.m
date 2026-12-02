function mataa_test_getting_started

% function mataa_test_getting_started
%
% DESCRIPTION:
% Runs the analysis commands of the 'Getting started' page of the manual (docs/manual/working.rst), which includes the marked blocks of this file. Uses the example impulse response of the CAFMEH loudspeaker, so no audio hardware is needed. Plots are drawn into invisible figures.
%
% EXAMPLE:
% > addpath /path/to/mataa/tests
% > mataa_test_getting_started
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
addpath(fullfile(fileparts(script_dir), 'mataa_tools'));
more('off');
set(0, 'defaultfigurevisible', 'off');

% [load]
[h,t,unit] = mataa_IR_demo ('CAFMEH');   % tweeter, on axis at 1 m, in pascals
mataa_plot_IR (h,t,'CAFMEH, 1 m');
% [load-end]
assert (strcmp (unit,'Pa'));

% [gate]
[t_start,t_rise] = mataa_guess_IR_start (h,t);    % where the impulse begins
[h,t] = mataa_signal_crop (h,t,t_start,t_start+0.0035);   % 3.5 ms, before the first reflection
h = mataa_signal_window (h,'hann_half');          % fade out smoothly at the end
mataa_plot_IR (h,t,'gated');
% [gate-end]
assert (t(1) == 0 && abs (t(end) - 0.0035) < 1e-4);

% [response]
[mag,phase,f,unit_mag] = mataa_IR_to_FR (h,t,1/12,unit);   % in dB-SPL, smoothed to 1/12 octave
mataa_plot_FR (mag,phase,f,'CAFMEH, gated');
% [response-end]
assert (strcmp (unit_mag,'dB-SPL'));
assert (all (isfinite (mag)));
L1k = interp1 (f,mag,1000);
assert (L1k > 60 && L1k < 90);   % 0.1414 V RMS at 1 m

% [more]
s = mataa_IR_to_SR (h,t);           % step response
mataa_plot_SR (s,t,'CAFMEH');
[etc,t_etc] = mataa_IR_to_ETC (h,t);    % energy-time curve
mataa_plot_ETC_dB (etc,t_etc,'CAFMEH');
% [more-end]

close all
disp ('mataa_test_getting_started: all checks passed.')
