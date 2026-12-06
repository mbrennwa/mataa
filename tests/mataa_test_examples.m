function mataa_test_examples

% function mataa_test_examples
%
% DESCRIPTION:
% Runs the example scripts that the manual includes (mataa_scripts/mataa_example_*.m) and checks their results. Plots are drawn into invisible figures. No audio hardware is needed.
%
% EXAMPLE:
%   addpath /path/to/mataa/tests
%   mataa_test_examples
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
assert (strcmp (unit,'Pa/V'));
assert (t(1) == 0 && abs (t(end) - 0.0035) < 1e-4);   % 3.5 ms gate
assert (strcmp (unit_mag,'dB-SPL @ 1 Vrms') && strcmp (unit283,'dB-SPL'));
assert (all (isfinite (mag)));
L1k = interp1 (f,mag,1000);
assert (L1k > 77 && L1k < 107);   % at 1 V RMS, 1 m
L1k283 = interp1 (f283,mag283,1000);
assert (abs (L1k283 - L1k - 20*log10 (2.83)) < 0.01);   % 2.83 V RMS is 9.04 dB above 1 V RMS
close all

% Theory: from impulse response to SPL curve
mataa_example_IR_to_SPL;
assert (strcmp (unit,'Pa/V'));
assert (abs (numel (h) - 140) <= 1);              % article: N = 140
assert (abs (f(1) - 1/T) < 0.02/T && abs (df - f(1)) < 1e-6 * f(1));   % f_1 = df = 1/T, about 317 Hz
assert (hw(1) == h(1) && hw(end) == 0);           % window: flat start, zero at the end
assert (abs (f_p(1) - 10) < 0.5);                 % 0.1 s record: 10 Hz grid
L_ref = interp1 (f_ref,mag_ref,1000); L_p = interp1 (f_p,mag_p,1000);
assert (abs (L_p - L_ref) < 3);                   % processed curve follows the reference at 1 kHz
close all

% mataa_IR_demo: units and default (#119)
[h12,t12,u12] = mataa_IR_demo ('12PR320');
[hc,tc,uc] = mataa_IR_demo ('CAFMEH');
[hd,td,ud] = mataa_IR_demo;
[hf,tf,uf] = mataa_IR_demo ('FE108');
[hi,ti,ui] = mataa_IR_demo ('DIRAC');
[hx,tx,ux] = mataa_IR_demo ('EXP');
assert (strcmp (u12,'Pa/V') && strcmp (uc,'Pa/V') && strcmp (uf,'FS/FS') && strcmp (ui,'FS/FS') && strcmp (ux,'FS/FS'));
assert (isequal (hd,h12) && isequal (td,t12) && strcmp (ud,u12));   % DEFAULT is 12PR320
[magi,~,~,uu] = mataa_IR_to_FR (hi,ti,[],ui);
assert (strcmp (uu,'dB-FS/FS'));
assert (max (abs (magi)) < 1e-9);   % DIRAC: unity gain (0 dB) at all frequencies

disp ('mataa_test_examples: all checks passed.')
