function mataa_test_FR_smooth

% function mataa_test_FR_smooth
%
% DESCRIPTION:
% Test for mataa_FR_smooth (issue #125). Checks that the number of output
% points is limited by the smoothing width (not by the number of input
% points), and that flat and sloped (in dB per octave) responses remain flat
% and sloped after smoothing. Also mataa_FR_smooth_erb (issue #127): a delay
% in the data must not change the smoothed magnitude.
%
% EXAMPLE:
% > addpath /path/to/mataa/tests
% > mataa_test_FR_smooth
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
if isempty (script_dir), script_dir = pwd; end
addpath (fullfile (script_dir,'..','mataa_tools'));

% linearly spaced input, like the output of an FFT of a 65296-sample IR at 48 kHz:
N  = 65296;
f  = (1:N/2) * 48000/N;
w  = 1/3;

% flat response:
[m,p,fs] = mataa_FR_smooth (zeros(size(f)),zeros(size(f)),f,w);
assert (numel (fs) < 1000, 'too many output points: %i', numel (fs));
assert (max (abs (m)) < 1e-9, 'flat magnitude is not flat');
assert (max (abs (p)) < 1e-9, 'flat phase is not flat');

% 6 dB/octave slope (linear in log2 f) must stay a straight line (slope preserved):
mag = 6*log2 (f);
[m,p,fs] = mataa_FR_smooth (mag,mag,f,w);
slope = diff (m) ./ diff (log2 (fs));
core = fs(2:end) > 1000 & fs(2:end) < f(end)/2^w; % above 1 kHz (enough samples per band), away from the upper edge
assert (all (abs (slope(core) - 6) < 0.1), 'slope not preserved');

% smoothing must not increase the point count with input length:
[~,~,f2] = mataa_FR_smooth (zeros(1,4*numel(f)),zeros(1,4*numel(f)),(1:4*numel(f))*48000/(8*N),w);
assert (abs (numel (f2) - numel (fs)) < 0.1*numel (fs) + 40, 'point count depends on input length');

% no smoothing if interval is below data resolution:
[m,~,fs] = mataa_FR_smooth (mag,mag,f,1e-9);
assert (isequal (fs,f(:).'), 'f changed although no smoothing was needed');

% orientation of the output follows the input:
[m,p,fs] = mataa_FR_smooth (mag(:),mag(:),f(:),w);
assert (iscolumn (m) && iscolumn (p) && iscolumn (fs), 'column vectors in, column vectors out');
[m,p,fs] = mataa_FR_smooth (mag,mag,f,w);
assert (isrow (m) && isrow (p) && isrow (fs), 'row vectors in, row vectors out');

% --- mataa_FR_smooth_erb (issue #127): a delay in the data must not change the smoothed magnitude:
f  = (20:20:20000)';
m0 = 6*sin (2*pi*log2 (f/100)/3) + 3*(f > 3000); % some structure in the magnitude
tau = 3e-3; % flight time
ph0 = 30*cos (log2 (f)); % some phase (deg.)
phd = ph0 - 360*f*tau;   % same phase plus a pure delay (deg.)
[ma,pa] = mataa_FR_smooth_erb (m0,ph0,f,1);
[mb,pb] = mataa_FR_smooth_erb (m0,phd,f,1);
assert (max (abs (mb - ma)) < 1e-9, 'smoothed magnitude depends on the delay');
% the delay survives in the smoothed phase, including at the ends of the band (the window is symmetric in ERB, not in Hz,
% so the smoothed phase deviates slightly from linear: < 0.5 % of the delay phase):
assert (all (abs ((pb - pa) + 360*f*tau) < 0.005*360*f*tau + 3), 'delay lost in the smoothed phase');
% flat response with delay stays flat, also with a wrapped input phase:
[m,p] = mataa_FR_smooth_erb (zeros (size (f)),mod (-360*f*tau + 180,360) - 180,f,1);
assert (max (abs (m)) < 1e-9, 'flat magnitude with delay is not flat');
assert (all (abs (p + 360*f*tau) < 0.005*360*f*tau + 3), 'wrapped phase with delay: phase not recovered');
% smoothing in fact smooths:
mp = zeros (size (f)); mp(500) = 20;
ms = mataa_FR_smooth_erb (mp,zeros (size (f)),f,1);
assert (max (ms) < 20 && max (ms) > 0, 'narrow peak not smoothed');

disp ('mataa_test_FR_smooth: OK');
