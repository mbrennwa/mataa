function mataa_test_signal_processing

% function mataa_test_signal_processing
%
% DESCRIPTION:
% Tests signal-processing functions with known results (issues #51, #52, #53, #58, #63, #64, #103, #105, #108): impulse response -> frequency response -> impulse response round trip (mataa_IR_to_FR, mataa_FR_to_IR) for even and odd lengths, with the units returned by mataa_IR_to_FR, with an odd length given explicitly (also mataa_realIFT0, mataa_convolve), and on an irregular grid with a wrapped phase, the step response of a unit impulse (mataa_IR_to_SR), mataa_realIFT with row vectors, the centring of mataa_running_mean, removal of a pure delay from the phase (mataa_phase_remove_trend), the matrix shape of mataa_signal_spectrogram with smoothing, mataa_FR_inbox_convert with Vb but without r, and mataa_signal_autocorr. mataa_signal_generator (#105): sweep_smooth with a duration that crashed, error for an MLS order out of range, no reseeding of rand.
%
% EXAMPLE:
%   addpath /path/to/mataa/tests
%   mataa_test_signal_processing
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

fs = 48000;

% --- IR -> FR -> IR round trip (#52):
for N = [64 65]
	h = zeros (N,1);
	h(5) = 1; h(6) = -0.5; h(9) = 0.25;
	[mag,phase,f] = mataa_IR_to_FR (h, fs, [], 'FS');
	out = evalc ('[h2,t2] = mataa_FR_to_IR (mag, phase, f, ''dB-FS'');');
	__check (isempty (strfind (out, 'irregular')), sprintf ('FR_to_IR: no irregular-grid warning for a regular grid (N = %i)', N));
	__check (numel (h2) == N, sprintf ('FR_to_IR: output length (N = %i, got %i)', N, numel (h2)));
	__check (max (abs (h2 - (h - mean (h)))) < 1e-9, sprintf ('FR_to_IR: impulse response restored without time shift (N = %i)', N));
	__check (abs (t2(2) - 1/fs) < 1e-12, sprintf ('FR_to_IR: time step (N = %i)', N));
end

% --- unit strings of mataa_IR_to_FR are accepted by mataa_FR_to_IR (#108):
h = zeros (64,1); h(5) = 1; h(6) = -0.5;
for u = {'FS', 'V', 'Pa'}
	[mag,phase,f,unit_mag] = mataa_IR_to_FR (h, fs, [], u{1});
	out = evalc ('[h2,t2,unit_h] = mataa_FR_to_IR (mag, phase, f, unit_mag);');
	__check (isempty (strfind (out, 'unknown unit')) && strcmp (unit_h, u{1}), sprintf ('FR_to_IR: unit %s from IR_to_FR (got %s)', unit_mag, unit_h));
	__check (max (abs (h2 - (h - mean (h)))) < 1e-9, sprintf ('FR_to_IR: amplitude with unit %s', unit_mag));
end

% --- odd length with a real spectrum at the highest frequency (#108):
N = 101; n = (0:N-1)';
x = cos (2*pi*3*n/N) + sin (2*pi*7*n/N); % band-limited: S is real at the highest frequency
[mag,phase,f] = mataa_IR_to_FR (x, fs, [], 'FS');
evalc ('[x2,t2] = mataa_FR_to_IR (mag, phase, f, ''dB-FS'', N);'); % evalc: no DC warning in the output
__check (numel (x2) == N && max (abs (x2 - x)) < 1e-9 && abs (t2(2) - 1/fs) < 1e-12, 'FR_to_IR: odd length N given');
[S,fS] = mataa_realFT0 (x, n/fs);
[x3,t3] = mataa_realIFT0 (S, fS, N);
__check (numel (x3) == N && max (abs (x3 - x)) < 1e-9 && abs (t3(2) - 1/fs) < 1e-12, 'realIFT0: odd length L given');
__check (numel (mataa_realIFT0 (S, fS)) == N-1, 'realIFT0: without L, a real value at the highest frequency gives an even length (documented guess)');
try
	mataa_realIFT0 (S, fS, N+1);
	__check (false, 'realIFT0: L that does not fit the spectrum must give an error');
catch err
	__check (~isempty (strfind (err.message, 'L must be')), 'realIFT0: error message for a wrong L');
end
z = mataa_convolve (x, [1 ; zeros(N-1,1)]);
__check (numel (z) == N && max (abs (z - x)) < 1e-12, 'convolve: odd length, unit impulse');
z = mataa_convolve ([zeros(N-1,1) ; 1], [1 ; 2 ; zeros(N-2,1)]);
__check (abs (z(N) - 1) < 1e-12 && abs (z(1) - 2) < 1e-12, 'convolve: circular wrap-around');

% --- irregular frequency grid with a large phase (delay): phase unwrapped before resampling (#108):
f = (5:10:5000)'; % no f = 0, and the first step is 5 Hz instead of 10 Hz: resampled
tau = 0.01; % 10 ms delay
phase = mod (-360*f*tau + 180, 360) - 180; % wrapped phase
out = evalc ('[h2,t2] = mataa_FR_to_IR (zeros (size (f)), phase, f, ''dB-V'');');
__check (~isempty (strfind (out, 'irregular')), 'FR_to_IR: irregular grid resampled');
[hmax,k] = max (h2);
__check (abs (t2(k) - tau) <= t2(2) && hmax > 0.99, sprintf ('FR_to_IR: delayed impulse after resampling a wrapped phase (peak %g, was 0.90 with interpolation of the wrapped phase)', hmax));

% --- irregular grid without f = 0: magnitude below the lowest frequency is a linear ramp in natural units from 0 at f = 0, not a brick-wall cut (#108):
f = logspace (log10 (1000), log10 (20000), 300)';
evalc ('[h2,t2] = mataa_FR_to_IR (zeros (size (f)), zeros (size (f)), f, ''dB-V'');');
[m2,p2,f2] = mataa_IR_to_FR (h2, t2, [], 'V');
k = find (f2 < f(1));
__check (numel (k) > 10 && max (abs (10.^(m2(k)/20) - f2(k)/f(1))) < 1e-9, 'FR_to_IR: linear magnitude ramp between f = 0 and the lowest frequency');

% --- step response of a unit impulse (#103):
[s,ts] = mataa_IR_to_SR ([1;0;0;0], 1000);
__check (isequal (s, [1;1;1;1]) && isequal (ts, (0:3)'/1000), 'IR_to_SR: unit impulse gives a unit step');
s = mataa_IR_to_SR ([0.5 0.25 0 0], 1000);
__check (isequal (s, [0.5 0.75 0.75 0.75]), 'IR_to_SR: first sample kept, row vector');

% --- mataa_signal_generator (#105): sweep_smooth with a duration that crashed (fade-out one sample shorter than the fade-in), MLS order out of range:
[s,t] = mataa_signal_generator ('sweep_smooth', 48000, 48021/48000, [20 20000]);
__check (numel (s) == 48021 && s(1) == 0 && s(end) == 0, 'signal_generator: sweep_smooth, fade-in and fade-out of the same length');
try
	mataa_signal_generator ('mls', 48000, [], 30);
	ok = false;
catch err
	ok = ~isempty (strfind (err.message, 'between 2 and 24'));
end
__check (ok, 'signal_generator: error for an MLS order out of range');
rand ('state', 42); r = rand (481,1); % the white noise uses rand (480,1), the next value is r(481)
rand ('state', 42); mataa_signal_generator ('white', 48000, 0.01);
__check (rand () == r(481), 'signal_generator: the state of rand is not reset (no rand (''seed'', clock))');

% --- mataa_realIFT with row vectors (#52):
S = fft ([1 2 3 4 3 2 1 0]);
[s,t] = mataa_realIFT (S(2:5), (1:4)/8);
__check (numel (s) == 8 && abs (sum (s)) < 1e-12, 'realIFT: row vectors');

% --- mataa_running_mean is centred (#53):
x = zeros (50,1); x(26) = 1;
y = mataa_running_mean (x, 5);
__check (isequal (find (abs (y) > 1e-12)', 24:28), 'running_mean: centred on the input sample');

% --- phase of a pure delay is removed completely (#51):
f = (10:10:20000)';
phase = -360 * f * 1e-3; % 1 ms delay, degrees
[p,delay] = mataa_phase_remove_trend (phase, f);
__check (abs (delay - 1e-3) < 1e-12 && max (abs (p)) < 1e-6, 'phase_remove_trend: pure delay removed');

% --- spectrogram with smoothing returns a matrix (#63):
[s,t] = mataa_signal_generator ('sweep_lin', fs, 0.2, [1000 10000]);
out = evalc ('[m,tm,fm] = mataa_signal_spectrogram (s, t, 0.05);');
__check (isempty (strfind (out, 'unit of input data not given')), 'spectrogram: no unit warning without smoothing');
__check (isequal (size (m), [numel(fm) numel(tm)]), 'spectrogram: size without smoothing');
[m,tm,fm] = mataa_signal_spectrogram (s, t, 0.05, 1/3);
__check (isequal (size (m), [numel(fm) numel(tm)]), 'spectrogram: size with smoothing');

% --- mataa_FR_inbox_convert with Vb but without r (#64):
f = (10:10:200)';
mag = 100 - 40*log10 (f/10);
__check (isequal (mataa_FR_inbox_convert (mag, f, 50), mataa_FR_inbox_convert (mag, f, 50, 1)), 'FR_inbox_convert: r defaults to 1 m');

% --- mataa_signal_autocorr (#58): compare with the direct sum; sine with known period:
randn ('state', 1);
s = randn (500,1) + 0.3;
[c,T] = mataa_signal_autocorr (s, fs);
x = s - mean (s);
c_ref = arrayfun (@(k) sum (x(1:end-k) .* x(1+k:end)), (0:numel(x)-1)') / sum (x.^2);
__check (numel (c) == numel (s) && max (abs (c - c_ref)) < 1e-12 && abs (T(2) - 1/fs) < 1e-15, 'signal_autocorr: equal to the direct sum');
s = sin (2*pi*(0:999)'/50); % period 50 samples
c = mataa_signal_autocorr (s', (0:999)/fs); % row vectors
[~,k] = max (c(26:75)); % first maximum after T = 0
__check (c(1) == 1 && k+25 == 51, 'signal_autocorr: sine period');

disp ('mataa_test_signal_processing: all checks passed.');

function __check (cond, msg)
if ~cond
	error (sprintf ('mataa_test_signal_processing: %s.', msg));
end
