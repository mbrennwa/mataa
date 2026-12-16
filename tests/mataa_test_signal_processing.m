function mataa_test_signal_processing

% function mataa_test_signal_processing
%
% DESCRIPTION:
% Tests signal-processing functions with known results (issues #51, #52, #53, #58, #63, #64, #103, #105, #108, #130, #138): impulse response -> frequency response -> impulse response round trip (mataa_IR_to_FR, mataa_FR_to_IR) for even and odd lengths, with the units returned by mataa_IR_to_FR, with an odd length given explicitly (also mataa_realIFT0, mataa_convolve), and on an irregular grid with a wrapped phase, the step response of a unit impulse (mataa_IR_to_SR), mataa_realIFT with row vectors, the centring of mataa_running_mean, removal of a pure delay from the phase (mataa_phase_remove_trend), the matrix shape of mataa_signal_spectrogram with smoothing, mataa_FR_inbox_convert with Vb but without r, and mataa_signal_autocorr. mataa_signal_generator (#105): sweep_smooth with a duration that crashed, error for an MLS order out of range, no reseeding of rand. Also (#109, #113): spectrogram levels independent of dt, TBES without wrap-around, guess_IR_start with fc = 0, hilbert for odd/even lengths and matrices, signal_window with len = 1, signal_pad_zeros with t0 not starting at 0, column vectors of IR_to_FR (smoothing), FR_smooth and IR_to_ETC, FR_smooth_erb (mag, phase, f), FR_extend_LF with level, phase and delay offsets, IR_to_FR_LFextend. mataa_lin_to_dB and mataa_dB_to_lin (#119): RMS references (dB-FS after AES17, dB-V, dB-SPL), ratios (Pa/V is dB-SPL @ 1 Vrms, V/V, FS/FS, Pa/FS and other units X/Y are dB-X/Y with reference 1, other single units dB-X), errors for ??? and ambiguous labels, bare dB with its warning, mean squares, the older spellings with '(rms)', and the round trip (also through mataa_IR_to_FR and mataa_FR_to_IR). mataa_IR_window (#151): t0 from mataa_guess_IR_start, section with absolute times, quarter sine/cosine fades, separate fade shapes, no fades, sampling rate and row vectors, clipping at both ends of the data with warnings and nominal fade shapes, given t0 instead of guess_IR_start, errors for bad arguments. mataa_IR_to_CSD (#147): the slice at T = 0 equals mataa_IR_to_FR (unit impulse at t = 0, decaying cosine), the window of a later slice rises from T-dT to T. Zero padding (#50): mataa_signal_pad_zeros to 1/df gives frequency values spaced by df in mataa_IR_to_FR and mataa_IR_to_CSD, with unchanged values at the original frequencies. mataa_IR_to_FR with preproc (#50): equals mataa_IR_window + mataa_signal_pad_zeros + mataa_IR_to_FR without the frequencies below f_min = 1/t_len, spacing preproc.df, defaults, smoothing, no preproc, f_min of a clipped preproc, errors for bad preproc structs.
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

% mataa_IR_deconvolve (#130): a delayed, scaled copy gives a delayed, scaled impulse; a reference that is zero (no loopback signal) gives h = 0 with a warning, not NaN:
randn ('state', 1);
x = [randn(240, 1) ; zeros(16, 1)]; % ends with zeros, so the delayed copy is complete and the deconvolution exact
y = 0.5 * [zeros(3,1) ; x(1:end-3)];
h = mataa_IR_deconvolve (y, x, 1, 0); % reg = 0: plain division, exact
h_exp = -0.5/512 * ones (256, 1); h_exp(4) = h_exp(4) + 0.5; % 0.5 at sample 4, minus the mean over the padded length 2*256 (DC removed)
[~, k] = max (abs (h));
__check (k == 4 && max (abs (h - h_exp)) < 1e-9, sprintf ('IR_deconvolve: delayed impulse (peak %g at sample %i)', h(k), k));
% regularisation (#130): sweep_smooth (100 Hz ... 10 kHz, its fades leave about -135 dB outside the band), DUT gain 0.5 with a delay of 20 samples and noise at -80 dB re 1 FS. The plain division boosts the noise outside the band, and cutting h to the length of the record spreads it over the band (IR noise floor about -24 dB, ripple about 4 dB); regularisation lowers the noise floor (reg = 1e-10: below -45 dB; default 1e-12, #146: about -30 dB) and keeps the band flat:
fs = 48000;
x = 0.5 * mataa_signal_generator ('sweep_smooth', fs, 1, [100 10000]);
x = [zeros(4800,1) ; x(:) ; zeros(4800,1)];
randn ('state', 3);
y = 0.5 * [zeros(20,1) ; x(1:end-20)] + 1e-4 * randn (size (x));
fk = (0:numel (x)-1)' * fs / numel (x);
ib = (fk >= 200) & (fk <= 8000);
for reg = {1e-10, [], 0}
	h = mataa_IR_deconvolve (y, x, 1, reg{1});
	nf = 20*log10 (std (h(2000:end)) / max (abs (h))); % noise floor, far from the impulse
	m = 20*log10 (abs (fft (h)));
	rip = max (m(ib)) - min (m(ib));
	if isequal (reg{1}, 1e-10) % stronger than the default: lower noise floor
		__check (nf < -45 && rip < 1, sprintf ('IR_deconvolve: reg = 1e-10, sweep_smooth with noise (IR noise floor %.1f dB, ripple %.2f dB)', nf, rip));
	elseif isempty (reg{1})
		__check (nf < -27 && rip < 1.5, sprintf ('IR_deconvolve: default regularisation, sweep_smooth with noise (IR noise floor %.1f dB, ripple %.2f dB in 200 Hz ... 8 kHz)', nf, rip));
	else
		__check (nf > -40 && rip > 2, sprintf ('IR_deconvolve: reg = 0 should show the noise boost of the plain division (IR noise floor %.1f dB, ripple %.2f dB)', nf, rip));
	end
end
w0 = warning ('on', 'all'); % enabled, and read from the output of evalc: lastwarn is not updated for disabled warnings in all Octave versions
msg = evalc ('h = mataa_IR_deconvolve (y, zeros (size (y)), 1);');
warning (w0);
__check (all (h == 0) && ~isempty (strfind (msg, 'reference signal is zero')), 'IR_deconvolve: zero reference gives h = 0 and a warning');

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

% signal_generator input checks and the sawtooth (#138): a sine at fs/2 would be all zeros; a logarithmic sweep needs two different frequencies; the sawtooth restarts exactly at each period (mod of float times can land just below the period and give +1 instead of -1):
w0 = warning ('off', 'all');
for c = {{'sine', 24000}, {'sweep', [1000 1000]}, {'sweep', [0 1000]}}
	try
		mataa_signal_generator (c{1}{1}, 48000, 0.1, c{1}{2});
		ok = false;
	catch
		ok = true;
	end
	__check (ok, sprintf ('signal_generator: %s with parameter %s is rejected', c{1}{1}, mat2str (c{1}{2})));
end
warning (w0);
for fsaw = [441 1000 50]
	fs_saw = 44100; if fsaw == 1000, fs_saw = 48000; end
	s = mataa_signal_generator ('saw', fs_saw, 1, fsaw);
	P = fs_saw / fsaw; % samples per period (integer here)
	if P == fix (P)
		__check (all (s(1:P:end) == -1) && all (s < 1) && max (abs (diff (s(1:P)) - 2/P)) < 1e-9, sprintf ('signal_generator: sawtooth %g Hz restarts exactly at -1 at each period', fsaw));
	end
end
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

% --- spectrogram levels do not depend on dt (#109):
x = 0.5 * sin (2*pi*1000*(0:fs-1)'/fs);
m1 = mataa_signal_spectrogram (x, fs, 0.1);
m2 = mataa_signal_spectrogram (x, fs, 0.01);
__check (abs (max (m1(:)) - 20*log10 (0.5)) < 0.01 && abs (max (m2(:)) - 20*log10 (0.5)) < 0.01, sprintf ('spectrogram: sine with amplitude 0.5 gives -6.02 dB with dt = 0.1 and 0.01 (got %.2f, %.2f)', max (m1(:)), max (m2(:))));
% spectrogram units: default FS (AES17 dB-FS, as above), in V the same sine (RMS 0.354 V) is at -9.03 dB-V:
[m1,~,~,u1] = mataa_signal_spectrogram (x, fs, 0.1);
[m3,~,~,u3] = mataa_signal_spectrogram (x, fs, 0.1, [], 'V');
__check (strcmp (u1, 'dB-FS') && strcmp (u3, 'dB-V') && abs (max (m3(:)) - 20*log10 (0.5/sqrt(2))) < 0.01, sprintf ('spectrogram: units dB-FS and dB-V (got <%s>, <%s>, %.2f dB-V)', num2str (u1), num2str (u3), max (m3(:))));

% --- TBES: linear convolution, a late reflection does not wrap to the start (#109):
h = zeros (4800,1); h(100) = 1; h(4700) = 1; % reflection 4600 samples = 95.8 periods at 1 kHz after the direct sound
[A,tau] = mataa_IR_to_TBES (h, fs, 1000);
k = tau > 90;
[~,j] = max (A(k)); tk = tau(k);
__check (max (A(tau > 4 & tau < 90)) < -60 && abs (tk(j) - 4600/48) < 0.1 && max (tau) > 99, 'IR_to_TBES: quiet between direct sound and reflection, reflection burst complete at the right time');

% --- mataa_guess_IR_start with fc = 0: no filter (#109):
h = zeros (1000,1); h(200) = 1; h(201) = -0.5;
__check (mataa_guess_IR_start (h, fs, 0, 0) == mataa_guess_IR_start (h, fs, [], 0), 'guess_IR_start: fc = 0 is the same as no filter');

% --- mataa_hilbert: exact for odd and even lengths, matrix input, length 1 (#109):
for N = [64 65]
	n = (0:N-1)';
	y = mataa_hilbert ([cos(2*pi*3*n/N) cos(2*pi*5*n/N)]);
	__check (max (max (abs (y - [sin(2*pi*3*n/N) sin(2*pi*5*n/N)]))) < 1e-12, sprintf ('hilbert: cos -> sin, two columns (N = %i)', N));
end
__check (mataa_hilbert (3) == 0 && isequal (size (mataa_hilbert (ones (1,9))), [1 9]), 'hilbert: length 1, row vector');

% --- mataa_signal_window with no samples in the fade range (#109):
__check (isequal (mataa_signal_window (ones (10,1), 'hann', [], 1), ones (10,1)), 'signal_window: len = 1 leaves the signal unchanged');

% --- mataa_signal_pad_zeros: T is a duration, also if t0 does not start at 0 (#109); length T is N*dt (N = T/dt samples, as for the frequency spacing 1/T of mataa_IR_to_FR, #50):
[s1,t1] = mataa_signal_pad_zeros (ones (10,1), 1 + (0:9)'/10, 2);
[s0,t0] = mataa_signal_pad_zeros (ones (10,1), (0:9)'/10, 2);
__check (numel (s1) == 20 && numel (s0) == 20 && abs (t1(end) - 2.9) < 1e-12 && abs (t0(end) - 1.9) < 1e-12 && sum (s1) == 10, 'signal_pad_zeros: N = T/dt samples, from t0(1) to t0(1) + T - dt');
[s2,t2] = mataa_signal_pad_zeros (ones (10,1), (0:9)'/10, 1);
__check (numel (s2) == 10 && isequal (s2, ones (10,1)), 'signal_pad_zeros: signal of length T is returned unchanged');

% --- column vectors (#109): mataa_IR_to_FR with smoothing, mataa_FR_smooth, mataa_IR_to_ETC:
h = zeros (4800,1); h(10) = 1; h(11) = -0.3;
[mag,phase,f] = mataa_IR_to_FR (h, fs, 1/6, 'FS');
__check (iscolumn (mag) && iscolumn (phase) && iscolumn (f), 'IR_to_FR: column vectors with smoothing');
[mr,pr,fr] = mataa_FR_smooth (mag', phase', f', 1/3);
__check (isrow (mr) && isrow (pr) && isrow (fr), 'FR_smooth: row vectors in, row vectors out');
[etc,t_etc] = mataa_IR_to_ETC (h, fs);
__check (iscolumn (etc) && iscolumn (t_etc) && numel (t_etc) == numel (h), 'IR_to_ETC: column vectors with t given as sample rate');

% --- mataa_FR_smooth_erb (mag, phase, f, width) like mataa_FR_smooth (#113):
f = logspace (1, 4, 300)';
[ms,ps,fs_erb] = mataa_FR_smooth_erb (zeros (size (f)), zeros (size (f)), f, 1);
__check (max (abs (ms)) < 1e-9 && max (abs (ps)) < 1e-9 && isequal (fs_erb, f), 'FR_smooth_erb: flat response stays flat, argument order mag, phase, f');
mag = zeros (size (f)); mag(150) = 20; % narrow peak
ms = mataa_FR_smooth_erb (mag, zeros (size (f)), f, 2);
__check (ms(150) < 10 && ms(150) > 0, 'FR_smooth_erb: narrow peak smoothed');

% --- mataa_FR_extend_LF: near-field (LF) data with level offset, 360 deg offset, no delay; far-field (HF) data with 1 ms delay (#109):
fc = 60; tau = 1e-3;
H = @(f) (1i*f/fc).^2 ./ (1 + 1i*sqrt(2)*f/fc + (1i*f/fc).^2); % 2nd-order high-pass
fh = logspace (log10 (200), 4, 300)'; fl = logspace (1, 3, 300)';
mh = 20*log10 (abs (H (fh))); ph = unwrap (angle (H (fh)))/pi*180 - 360*fh*tau;
ml = 20*log10 (abs (H (fl))) + 20; pl = unwrap (angle (H (fl)))/pi*180 + 360;
[m,p,f] = mataa_FR_extend_LF (fh, mh, ph, fl, ml, pl, 300, 800);
p_true = unwrap (angle (H (f)))/pi*180 - 360*f*tau;
p_true = p_true - 360*round ((p_true(end) - p(end))/360); % same unwrapping branch at the highest frequency
__check (max (abs (m - 20*log10 (abs (H (f))))) < 0.05 && max (abs (p - p_true)) < 1, sprintf ('FR_extend_LF: combined response (max errors %.3f dB, %.2f deg)', max (abs (m - 20*log10 (abs (H (f))))), max (abs (p - p_true))));

% --- mataa_IR_to_FR_LFextend: column vectors, unit also with N = 0, LF values equal to the full impulse response (#109):
h = zeros (9600,1); h(100) = 1; h(101) = -0.9; % decays slowly at low frequencies
[m0,p0,f0,u0] = mataa_IR_to_FR_LFextend (h, fs, 0, 0.005, 0.19, 0, [], 'V');
[m5,p5,f5,u5] = mataa_IR_to_FR_LFextend (h, fs, 0, 0.005, 0.19, 5, [], 'V');
__check (iscolumn (m5) && iscolumn (p5) && iscolumn (f5) && strcmp (u0, 'dB-V') && strcmp (u5, 'dB-V') && numel (f5) == numel (f0) + 5 && f5(1) < f0(1), 'IR_to_FR_LFextend: column vectors, unit with N = 0 and N = 5, extra LF values');
[mf,~,ff] = mataa_IR_to_FR (h(1:round(0.19*fs)+1), fs, [], 'V');
__check (abs (m5(1) - interp1 (ff, mf, f5(1))) < 0.5, 'IR_to_FR_LFextend: lowest value close to the response of the long time range');

% --- mataa_lin_to_dB / mataa_dB_to_lin: RMS references, dB unit names, power, legacy spellings, round trip:
[L,u] = mataa_lin_to_dB (1/sqrt(2), 'FS');
__check (abs (L) < 1e-12 && strcmp (u, 'dB-FS'), 'lin_to_dB: full-scale sine is 0 dB-FS (AES17)');
[L,u] = mataa_lin_to_dB (0.5, 'FS', 'power');
__check (abs (L) < 1e-12 && strcmp (u, 'dB-FS'), 'lin_to_dB: mean square of a full-scale sine is 0 dB-FS');
[L,u] = mataa_lin_to_dB (1, 'V');
__check (L == 0 && strcmp (u, 'dB-V'), 'lin_to_dB: 1 V RMS is 0 dB-V');
[L,u] = mataa_lin_to_dB (1, 'Pa');
__check (abs (L - 93.9794) < 1e-4 && strcmp (u, 'dB-SPL'), 'lin_to_dB: 1 Pa RMS is 94 dB-SPL');
__check (__fails (@() mataa_lin_to_dB (1, '???')) && __fails (@() mataa_lin_to_dB (1, '')) && __fails (@() mataa_lin_to_dB (1, '???/V')) && __fails (@() mataa_lin_to_dB (1, 'V/???')) && __fails (@() mataa_dB_to_lin (0, 'dB-???')) && __fails (@() mataa_dB_to_lin (0, 'dB-')) && __fails (@() mataa_dB_to_lin (0, 'dB FS')) && __fails (@() mataa_dB_to_lin (0, 'dB V')) && __fails (@() mataa_dB_to_lin (0, 'dB-Pa')) && __fails (@() mataa_dB_to_lin (0, 'dB-Pa/V')) && __fails (@() mataa_dB_to_lin (0, 'dB re 1 A')) && __fails (@() mataa_dB_to_lin (0, 'NOREF')), 'lin_to_dB / dB_to_lin: errors for unknown or ambiguous units and labels');
% Pa/V: SPL at 1 V RMS drive (reference 20 uPa/V):
[L,u,r] = mataa_lin_to_dB (0.02, 'Pa/V');
__check (abs (L - 60) < 1e-9 && strcmp (u, 'dB-SPL @ 1 Vrms') && r == 20E-6, 'lin_to_dB: Pa/V gives dB-SPL @ 1 Vrms, reference 20 uPa/V');
% ratios and named units have reference 1; labels dB-X/Y and dB-X:
[L,u,r] = mataa_lin_to_dB (10, 'V/V');
__check (abs (L - 20) < 1e-12 && strcmp (u, 'dB-V/V') && r == 1, 'lin_to_dB: V/V gain of 10 is 20 dB-V/V');
[L,u,r] = mataa_lin_to_dB (1, 'FS/FS');
__check (L == 0 && strcmp (u, 'dB-FS/FS') && r == 1, 'lin_to_dB: FS/FS has reference 1, not 1/sqrt(2)');
[L,u] = mataa_lin_to_dB (1, 'FS/V');
__check (L == 0 && strcmp (u, 'dB-FS/V'), 'lin_to_dB: FS/V has reference 1 (a ratio has no sine reference)');
[L,u] = mataa_lin_to_dB (1, 'Pa/FS');
__check (L == 0 && strcmp (u, 'dB-Pa/FS'), 'lin_to_dB: Pa/FS gives dB-Pa/FS');
[L,u] = mataa_lin_to_dB (0.1, 'A');
__check (abs (L + 20) < 1e-12 && strcmp (u, 'dB-A'), 'lin_to_dB: other named unit gives dB-X');
% FS (level) and FS/FS (ratio) must not be confused:
[x1,u1] = mataa_dB_to_lin (0, 'dB-FS');
[x2,u2] = mataa_dB_to_lin (0, 'dB-FS/FS');
__check (abs (x1 - 1/sqrt(2)) < 1e-12 && strcmp (u1, 'FS') && x2 == 1 && strcmp (u2, 'FS/FS'), 'dB_to_lin: dB-FS (1/sqrt(2) FS) and dB-FS/FS (1 FS/FS) are different');
x = [1e-3 0.3 2];
ok = true;
for uu = {'FS','V','Pa','Pa/V','V/V','FS/FS','Pa/FS','FS/V','A'}
	for kk = {'rms','power'}
		[L,du] = mataa_lin_to_dB (x, uu{1}, kk{1});
		[x2,u2] = mataa_dB_to_lin (L, du, kk{1});
		ok = ok && max (abs (x2./x - 1)) < 1e-12 && strcmp (u2, uu{1});
	end
end
__check (ok, 'lin_to_dB / dB_to_lin: round trip for FS, V, Pa, Pa/V, V/V, FS/FS, Pa/FS, FS/V, A, rms and power');
% mataa_IR_to_FR and mataa_FR_to_IR with the new units: the impulse response comes back unchanged (#119):
fs_ = 48000; t_ = (0:2047)'/fs_; h_ = exp (-t_*500) .* sin (2*pi*1000*t_);
ok = true;
for uu = {'Pa/V','V/V','FS/FS','Pa/FS','FS','Pa','V'}
	[mg,ph,ff,ud] = mataa_IR_to_FR (h_, t_, [], uu{1});
	[h2,t2,u2] = mataa_FR_to_IR (mg, ph, ff, ud, numel (h_));
	[h2,t2,u2] = mataa_FR_to_IR (mg, ph, ff, ud, numel (h_));
	ok = ok && strcmp (u2, uu{1}) && max (abs (h2(:) - (h_ - mean (h_)))) < 1e-9;
end
__check (ok, 'IR_to_FR / FR_to_IR: round trip for Pa/V, V/V, FS/FS, Pa/FS, FS, Pa, V');
% bare dB: V/V with a warning with its own identifier:
lastwarn ('', '');
evalc ('[xb,ub] = mataa_dB_to_lin (20, ''dB'');'); % (evalc: do not show the warning)
[~, wid] = lastwarn ();
__check (abs (xb - 10) < 1e-12 && strcmp (ub, 'V/V') && strcmp (wid, 'mataa:dB_to_lin:bare_dB'), 'dB_to_lin: bare dB is V/V with warning');
warning ('off', 'mataa:dB_to_lin:bare_dB');
msg = evalc ('mataa_dB_to_lin (20, ''dB'');');
warning ('on', 'mataa:dB_to_lin:bare_dB');
__check (isempty (msg), 'dB_to_lin: warning for bare dB can be switched off by its identifier');
% the labels produced by lin_to_dB never produce a warning:
lastwarn ('', '');
mataa_dB_to_lin (0, 'dB-V/V');
[~, wid] = lastwarn ();
__check (isempty (wid), 'dB_to_lin: no warning for dB-V/V');
[x2,u2] = mataa_dB_to_lin (0, 'dB-V(rms)');
[x3,u3] = mataa_dB_to_lin (0, 'dB-FS(rms)');
__check (x2 == 1 && strcmp (u2, 'V') && abs (x3 - 1/sqrt(2)) < 1e-12 && strcmp (u3, 'FS'), 'dB_to_lin: legacy spellings with (rms)');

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
% dB-SPL @ 1 Vrms (Pa/V) in, same conversion, unit carried through (#119):
[m1,u1] = mataa_FR_inbox_convert (mag, f, 50, 1, 'dB-SPL @ 1 Vrms');
[m2,u2] = mataa_FR_inbox_convert (mag, f, 50, 1, 'dB-SPL');
__check (max (abs (m1 - m2)) < 1e-12 && strcmp (u1, 'dB-SPL @ 1 Vrms') && strcmp (u2, 'dB-SPL'), 'FR_inbox_convert: dB-SPL @ 1 Vrms is converted like dB-SPL, unit carried through');
__check (__fails (@() mataa_FR_inbox_convert (mag, f, 50, 1, 'dB-V')), 'FR_inbox_convert: error for other units');

% --- mataa_FR_extend_LF: mix of row and column vectors; f1, f2 outside one of the data sets (#142):
fh = (200:10:5000)'; fl = (20:5:800)';
mf = @(f) 80 + 5*log10 (f); pf = @(f) -f/20;
[m0,p0,f0] = mataa_FR_extend_LF (fh, mf (fh), pf (fh), fl, mf (fl), pf (fl), 300, 600);
[m1,p1,f1] = mataa_FR_extend_LF (fh, mf (fh), pf (fh)', fl', mf (fl), pf (fl), 300, 600);
__check (max (abs (m1-m0)) < 1e-9 && max (abs (p1-p0)) < 1e-9 && isequal (f1, f0), 'FR_extend_LF: mix of rows and columns');
w0 = warning ('off', 'all');
fh = (100:10:5000)'; fl = (200:5:800)';
[m1,p1,f1] = mataa_FR_extend_LF (fh, mf (fh), pf (fh), fl, mf (fl), pf (fl), 150, 400); % f1 < min (fl)
__check (all (isfinite ([m1;p1])) && max (abs (m1 - mf (f1))) < 0.05, 'FR_extend_LF: f1 below the low-frequency data');
fh = (200:10:350)'; fl = (10:5:800)';
[m1,p1,f1] = mataa_FR_extend_LF (fh, mf (fh), pf (fh), fl, mf (fl), pf (fl), 250, 500); % f2 > max (fh)
__check (all (isfinite ([m1;p1])) && max (abs (m1 - mf (f1))) < 0.05, 'FR_extend_LF: f2 above the high-frequency data');

% --- signal and time vector of different lengths (#143):
for fn = {'mataa_realFT0', 'mataa_realFT', 'mataa_IR_to_ETC', 'mataa_IR_to_SR', 'mataa_signal_autocorr'}
	try
		feval (fn{1}, randn (100,1), (0:79)'/1000);
		ok = false;
	catch err
		ok = ~isempty (strfind (err.message, 'same length'));
	end
	__check (ok, sprintf ('%s: different lengths of signal and time are an error', fn{1}(7:end)));
end
for c = {{'mataa_IR_to_FR', [], 'FS'}, {'mataa_signal_crop', 0, 0.05}, {'mataa_signal_pad_zeros', 1}}
	try
		feval (c{1}{1}, randn (100,1), (0:79)'/1000, c{1}{2:end});
		ok = false;
	catch err
		ok = ~isempty (strfind (err.message, 'same length'));
	end
	__check (ok, sprintf ('%s: different lengths of signal and time are an error', c{1}{1}(7:end)));
end
warning (w0);

% --- mataa_IR_remove_echo: echo range up to the end of the signal (#145); in the middle as before:
t = (0:99)'/1000;
h1 = mataa_IR_remove_echo (ones (100,1), t, 0.0795, 1);
__check (all (isfinite (h1)) && all (h1(1:80) == 1) && h1(100) == 0 && abs (h1(90) - 9.5/19) < 0.05, 'IR_remove_echo: echo range up to the end');
h1 = mataa_IR_remove_echo (t, t, 0.02, 0.03);
__check (max (abs (h1 - t)) < 1e-12, 'IR_remove_echo: linear interpolation');

% --- mataa_FR_smooth: NaN and -Inf affect only the bands that contain them (#145):
f = (10:10:20000)'; m = 3*sin (f/2000); p = -f/50;
[m0,p0,f0] = mataa_FR_smooth (m, p, f, 1/12);
mb = m; mb(5) = -Inf; mb(1000) = NaN; % 50 Hz, 10 kHz
[m1,p1,f1] = mataa_FR_smooth (mb, p, f, 1/12);
k = ~(abs (log2 (f0/50)) < 0.4) & ~(abs (log2 (f0/10000)) < 1/24 + 0.01); % bands without the bad values (50 Hz: the data are sparse, the interpolation to the neighbours at 40 and 60 Hz is affected, plus half the smoothing window)
__check (sum (k) > 900 && all (isfinite (m1(k))) && max (abs (m1(k) - m0(k))) < 1e-9 && any (~isfinite (m1)), 'FR_smooth: NaN and -Inf stay local');

% --- row and column vectors mixed (#145):
f = (100:100:2000)'; p = -360*f*1e-3;
__check (isequal (size (mataa_phase_remove_delay (p, f', 1e-3)), size (p)) && max (abs (mataa_phase_remove_delay (p, f', 1e-3))) < 1e-9, 'phase_remove_delay: row and column');
[p1,d1] = mataa_phase_remove_trend (p', f, 100, 2000);
__check (isequal (size (p1), size (p')) && abs (d1 - 1e-3) < 1e-9, 'phase_remove_trend: row and column');
__check (isequal (mataa_FR_inbox_convert (p'+800, f, 20, 1)', mataa_FR_inbox_convert (p+800, f, 20, 1)), 'FR_inbox_convert: row and column');
for win = {'hann', 'hann_half'}
	__check (isequal (mataa_signal_window (ones (1,100), win{1}, [], 0.5)', mataa_signal_window (ones (100,1), win{1}, [], 0.5)), sprintf ('signal_window: row vector with len (%s)', win{1}));
end

% --- mataa_IR_deconvolve, default regularisation (#146): the weak bins of pink noise must not be attenuated (reg = 1e-10 did). Loopback without noise, so the true spectrum is 0 dB in all bins:
randn ('state', 2); rand ('state', 2);
x = [mataa_signal_generator('pink', 48000, 1) ; zeros(4800,1)];
h = mataa_IR_deconvolve (x, x, 1, [], 480);
H = 20*log10 (abs (fft (h))); fk = (0:numel (h)-1)'*48000/numel (h); k = fk > 100 & fk < 15000;
__check (max (abs (H(k))) < 0.1, sprintf ('IR_deconvolve: pink noise, max. error %.2f dB', max (abs (H(k)))));

% --- mataa_IR_to_FR: phase refers to t = 0 if t starts before 0, otherwise to the first sample (#146). Impulse 1 ms after t = 0, 10 ms kept before t = 0:
fs = 48000; h = zeros (4800,1); h(480+48+1) = 1;
[~,p1,f1] = mataa_IR_to_FR (h, ((0:4799)' - 480)/fs, [], 'V');
__check (max (abs (p1 + 360*f1*1e-3)) < 1e-6, 'IR_to_FR: phase refers to t = 0 if t starts before 0');
h = zeros (4800,1); h(49) = 1;
[~,p1,f1] = mataa_IR_to_FR (h, (0:4799)'/fs + 0.002, [], 'V');
__check (max (abs (p1 + 360*f1*1e-3)) < 1e-6, 'IR_to_FR: phase refers to the first sample if t starts after 0');

% --- warning if the phase is calculated with a sampling rate instead of time values, only if the phase is used:
w0 = warning ('on', 'all');
h = [1 ; zeros(199,1)];
m1 = evalc ('[mag,phase,f] = mataa_IR_to_FR (h, 48000, [], ''V'');');
m2 = evalc ('[mag,~,f] = mataa_IR_to_FR (h, 48000, [], ''V'');');
m3 = evalc ('mag = mataa_IR_to_FR (h, 48000, [], ''V'');');
m4 = evalc ('[mag,phase,f] = mataa_IR_to_FR (h, (0:199)''/48000, [], ''V'');');
m5 = evalc ('[mag,phase,f] = mataa_IR_to_FR_LFextend (h, 48000, 0, 0.001, 0.004, 2, [], ''V'');');
m6 = evalc ('[mag,phase,f] = mataa_IR_to_FR_LFextend (h, (0:199)''/48000, 0, 0.001, 0.004, 2, [], ''V'');');
m7 = evalc ('m = mataa_signal_spectrogram (randn (480,1), 48000, 0.002);');
warning (w0);
has = cellfun (@(m) ~isempty (strfind (m, 'instead of time values')), {m1, m2, m3, m4, m5, m6, m7});
__check (isequal (has, logical ([1 0 0 0 1 0 0])), sprintf ('phase with a sampling rate: warnings %s', mat2str (has)));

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

% --- mataa_IR_window (#151): gate and window around the start of the impulse response:
N = 2000; h = zeros (N,1); h(500) = 1; h(501) = -0.5; h(503) = 0.2; h = h + 1e-4*sin ((1:N)'/7); % impulse at t = 499/fs
t = (0:N-1)'/fs + 0.01; % time values not starting at 0
t_pre = 20/fs; t_len = 300/fs; t_tail = 100/fs;
t_start = mataa_guess_IR_start (h, t, [], 0);
[hw,tw,t0] = mataa_IR_window (h, t, t_pre, t_len, t_tail);
k = round ((tw - t(1))*fs) + 1; % sample indices of the section
w = hw ./ h(k); w(h(k) == 0) = NaN;
w_ref = ones (size (tw)); % expected window: quarter sine fade-in, quarter cosine fade-out
i = find (tw < t0-1e-6/fs); w_ref(i) = sin (pi/2*(0:numel(i)-1)'/(numel(i)-1));
i = find (tw > t0+t_len-t_tail+1e-6/fs); w_ref(i) = cos (pi/2*(0:numel(i)-1)'/(numel(i)-1));
__check (t0 == t_start, 'IR_window: t0 from guess_IR_start');
__check (iscolumn (hw) && iscolumn (tw) && numel (hw) == numel (tw) && all (abs (diff (tw) - 1/fs) < 1e-12), 'IR_window: column vectors, time step');
__check (tw(1) >= t0-t_pre-1e-12 && tw(1) < t0-t_pre+1/fs && tw(end) <= t0+t_len+1e-12 && tw(end) > t0+t_len-1/fs, 'IR_window: section t0-t_pre ... t0+t_len with absolute times');
__check (max (abs (hw - h(k).*w_ref)) < 1e-12, 'IR_window: quarter sine fade-in, 1 in between, quarter cosine fade-out');
__check (abs (hw(1)) < 1e-12 && abs (hw(end)) < 1e-12, 'IR_window: window is 0 at both ends');
[hf,tf,t0f] = mataa_IR_window (h, fs, t_pre, t_len, t_tail);
__check (max (abs (hf - hw)) < 1e-12 && max (abs (tf - (tw - t(1)))) < 1e-12 && abs (t0f - (t0 - t(1))) < 1e-12, 'IR_window: sampling rate instead of time values');
[hr,tr] = mataa_IR_window (h', t', t_pre, t_len, t_tail);
__check (isrow (hr) && isrow (tr) && isequal (hr', hw), 'IR_window: row vectors');
% separate fade-in and fade-out shapes:
hc = mataa_IR_window (h, t, t_pre, t_len, t_tail, {'rect','hann'});
i_in = tw < t0-1e-6/fs; i_out = tw > t0+t_len-t_tail+1e-6/fs; n = sum (i_out);
w_out = mataa_signal_window (ones (n,1), 'hann_half');
__check (isequal (hc(i_in), h(k(i_in))) && max (abs (hc(i_out) - h(k(i_out)).*w_out)) < 1e-12, 'IR_window: rect fade-in, hann fade-out');
__check (isequal (mataa_IR_window (h, t, t_pre, t_len, t_tail, {'sin','sin'}), hw), 'IR_window: cell with two equal shapes');
% no fades with t_pre = 0 and t_tail = 0:
[h0,t0w] = mataa_IR_window (h, t, 0, t_len, 0);
k0 = round ((t0w - t(1))*fs) + 1;
__check (isequal (h0, h(k0)) && t0w(1) >= t0-1e-6/fs, 'IR_window: no fades with t_pre = 0 and t_tail = 0');
% clipped at the start of the data, with a warning; the fade-in keeps its nominal shape:
w0 = warning ('on', 'all');
out = evalc ('[hp,tp] = mataa_IR_window (h, t, 600/fs, t_len, t_tail);');
out_ok = evalc ('mataa_IR_window (h, t, t_pre, t_len, t_tail);');
warning (w0);
__check (~isempty (strfind (out, 'starts before the data')) && isempty (strfind (out_ok, 'clipped')), 'IR_window: warning only if the section starts before the data');
n_out = -ceil ((t0-600/fs-t(1))*fs - 1e-9); % nominal fade-in samples before the data
n_in = sum (tp < t0-1e-6/fs); % fade-in samples in the data
w_nom = sin (pi/2*(0:n_out+n_in-1)'/(n_out+n_in-1));
__check (tp(1) == t(1) && n_out > 0 && max (abs (hp(1:n_in) - h(1:n_in).*w_nom(n_out+1:end))) < 1e-12 && hp(1) ~= 0, 'IR_window: clipped fade-in keeps its nominal shape');
% clipped at the end of the data:
w0 = warning ('on', 'all');
out = evalc ('[hp,tp] = mataa_IR_window (h, t, t_pre, 2000/fs, t_tail);');
warning (w0);
__check (~isempty (strfind (out, 'ends after the data')) && tp(end) == t(end) && isequal (hp(end-99:end), h(end-99:end)), 'IR_window: clipped at the end of the data, fade-out beyond the data');
% given t0 (instead of mataa_guess_IR_start):
[hg,tg,t0g] = mataa_IR_window (h, t, t_pre, t_len, t_tail, [], t0);
__check (t0g == t0 && isequal (hg, hw) && isequal (tg, tw), 'IR_window: given t0 equal to the guessed t0 gives the same result');
t0s = t0 + 50/fs; % start shifted by 50 samples
[hs,ts,t0s_out] = mataa_IR_window (h, t, t_pre, t_len, t_tail, [], t0s);
ks = round ((ts - t(1))*fs) + 1;
__check (t0s_out == t0s && max (abs (ts - tw - 50/fs)) < 1e-12 && max (abs (hs - h(ks).*w_ref)) < 1e-12, 'IR_window: section and fades follow a given t0');
__check (isequal (mataa_IR_window (h, t, t_pre, t_len, t_tail, 'sin', []), hw), 'IR_window: empty t0 uses guess_IR_start');
% errors:
__check (__fails (@() mataa_IR_window (h, t, t_pre, t_len, t_tail, [], [t0 t0])), 'IR_window: error for non-scalar t0');
__check (__fails (@() mataa_IR_window (h, t, t_pre, t_len, t_tail, [], NaN)), 'IR_window: error for t0 = NaN');
__check (__fails (@() mataa_IR_window (h, t, t_pre, t_len, 2*t_len)), 'IR_window: error for t_tail > t_len');
__check (__fails (@() mataa_IR_window (h, t, -t_pre, t_len, t_tail)), 'IR_window: error for t_pre < 0');
__check (__fails (@() mataa_IR_window (h, t, t_pre, 0, 0)), 'IR_window: error for t_len = 0');
__check (__fails (@() mataa_IR_window (h, t, t_pre, t_len, t_tail, {'sin'})), 'IR_window: error for a cell with one window shape');
__check (__fails (@() mataa_IR_window (h, t, t_pre, t_len, t_tail, 'gauss')), 'IR_window: error for a window shape with a parameter');
__check (__fails (@() mataa_IR_window (h, t, t_pre, t_len, t_tail, 'nonsense')), 'IR_window: error for an unknown window shape');

% --- mataa_IR_to_CSD (#147): the slice at T = 0 is the frequency response of the full impulse response; the window of a later slice rises from T-dT to T:
t = (0:4799)'/fs;
h = zeros (4800,1); h(1) = 1; % unit impulse at t = 0
m = mataa_IR_to_FR (h, t, [], 'FS');
[s,f,d] = mataa_IR_to_CSD (h, t, [0 1E-4], [], 'FS');
__check (max (abs (s(d == 0) - m)) < 1e-9, sprintf ('IR_to_CSD: slice at T = 0 of a unit impulse at t = 0 equals IR_to_FR (was 6 dB too low; max. difference %.3g dB)', max (abs (s(d == 0) - m))));
h = exp (-t/1e-3) .* cos (2*pi*2000*t); % decaying cosine
T = 0:1E-4:4E-3; dT = 1E-4;
m = mataa_IR_to_FR (h, t, [], 'FS');
[s,f,d] = mataa_IR_to_CSD (h, t, T, [], 'FS');
__check (max (abs (s(d == 0) - m)) < 1e-9, sprintf ('IR_to_CSD: slice at T = 0 of a decaying cosine equals IR_to_FR (was up to 17.6 dB off; max. difference %.3g dB)', max (abs (s(d == 0) - m))));
Tn = T(11); % 1 ms
w = double (t >= Tn); i = find (t > Tn-dT & t < Tn); w(i) = 0.5 + 0.5*sin (pi*(t(i)-Tn+dT/2)/dT);
m = mataa_IR_to_FR (w.*h, t, [], 'FS');
k = abs (d - Tn) < 1e-12;
__check (numel (unique (d)) == numel (T) && max (abs (s(k) - m)) < 1e-9, 'IR_to_CSD: slice at 1 ms equals IR_to_FR of the impulse response faded in over 0.9 ... 1 ms');

% --- zero padding (#50): mataa_signal_pad_zeros to 1/df gives frequency values spaced by df, and the values at the original frequencies are unchanged (interpolation only); also for the slices of mataa_IR_to_CSD:
t = (0:479)'/fs; % 10 ms
h = exp (-t/1e-3) .* cos (2*pi*2000*t);
[m,p,f] = mataa_IR_to_FR (h, t, [], 'FS');
df = 25; % 4 x finer than 1/(10 ms)
[hz,tz] = mataa_signal_pad_zeros (h, t, 1/df);
[mz,pz,fz] = mataa_IR_to_FR (hz, tz, [], 'FS');
__check (numel (hz) == 4*numel (h) && max (abs (diff (fz) - df)) < 1e-9, 'pad_zeros + IR_to_FR: frequency values spaced by df');
__check (max (abs (fz(4:4:end) - f)) < 1e-9 && max (abs (mz(4:4:end) - m)) < 1e-9 && max (abs (pz(4:4:end) - p)) < 1e-6, 'pad_zeros + IR_to_FR: magnitude and phase at the original frequencies unchanged');
[s,fc,d] = mataa_IR_to_CSD (hz, tz, [0 1E-4 2E-4], [], 'FS');
__check (max (abs (diff (unique (fc)) - df)) < 1e-9 && max (abs (s(d == 0) - mz)) < 1e-9, 'pad_zeros + IR_to_CSD: slices spaced by df, slice at T = 0 equals IR_to_FR of the padded impulse response');

% --- mataa_IR_to_FR with preproc (#50): same as mataa_IR_window + mataa_signal_pad_zeros + mataa_IR_to_FR, without the frequencies below f_min = 1/t_len:
t = (0:4799)'/fs; % 100 ms
h = zeros (size (t)); h(97) = 1; h(97:end) = h(97:end) + 0.3*exp (-(t(97:end)-t(97))/1e-3) .* cos (2*pi*2000*(t(97:end)-t(97))); % impulse at 2 ms
h(97+240) = h(97+240) + 0.5; % reflection 5 ms after the start
g.t_pre = 0.2E-3; g.t_len = 4E-3; g.t_tail = 2E-3; g.window_shape = 'hann'; g.t0 = t(97); g.df = 25;
[hw,tw] = mataa_IR_window (h, t, g.t_pre, g.t_len, g.t_tail, g.window_shape, g.t0);
[hw,tw] = mataa_signal_pad_zeros (hw, tw, 1/g.df);
[m,p,f] = mataa_IR_to_FR (hw, tw, [], 'FS');
[mg,pg,fg,ug,f_min] = mataa_IR_to_FR (h, t, [], 'FS', g);
k = find (f >= 250-1e-9);
__check (abs (f_min - 250) < 1e-9 && strcmp (ug, 'dB-FS'), 'IR_to_FR with preproc: f_min = 1/t_len');
__check (isequal (size (fg), size (f(k))) && max (abs (fg - f(k))) < 1e-9 && max (abs (mg - m(k))) < 1e-9 && max (abs (pg - p(k))) < 1e-6, 'IR_to_FR with preproc: equals IR_window + pad_zeros + IR_to_FR above f_min, nothing below f_min');
__check (max (abs (diff (fg) - g.df)) < 1e-9, 'IR_to_FR with preproc: frequency values spaced by preproc.df');
g2 = rmfield (g, {'df','t0','window_shape'});
[hw,tw] = mataa_IR_window (h, t, g2.t_pre, g2.t_len, g2.t_tail);
[m,~,f] = mataa_IR_to_FR (hw, tw, [], 'FS');
[mg,~,fg,~,f_min] = mataa_IR_to_FR (h, t, [], 'FS', g2);
k = find (f >= 250-1e-9);
__check (f_min == 250 && isequal (fg, f(k)) && max (abs (mg - m(k))) < 1e-9, 'IR_to_FR with preproc: no padding, t0 from guess_IR_start, default fades');
[mg,~,fg] = mataa_IR_to_FR (h, t, 1/6, 'FS', g);
__check (iscolumn (mg) && fg(1) >= 250-1e-6, 'IR_to_FR with preproc and smoothing: nothing below f_min');
[~,~,fg] = mataa_IR_to_FR (h, t, [], 'FS', []);
[~,~,f,~,f_min] = mataa_IR_to_FR (h, t, [], 'FS');
__check (isequal (fg, f) && abs (f(1) - fs/numel (h)) < 1e-9 && f_min == 0, 'IR_to_FR without preproc (or preproc = []): all frequencies, f_min = 0');
g3 = g; g3.t_len = 1; % gate reaches beyond the data: clipped, f_min from the clipped length
warning ('off', 'all'); [~,~,fg,~,f_min] = mataa_IR_to_FR (h, t, [], 'FS', rmfield (g3, 'df')); warning ('on', 'all');
__check (abs (f_min - 1/(t(end)+1/fs-t(97))) < 1e-9 && fg(1) >= f_min*(1-1e-9), 'IR_to_FR with preproc: f_min from the clipped gate length');
__check (__fails (@() mataa_IR_to_FR (h, t, [], 'FS', struct ('t_pre',0,'t_len',1E-3))), 'IR_to_FR: error if preproc.t_tail is missing');
__check (__fails (@() mataa_IR_to_FR (h, t, [], 'FS', setfield (g, 'tlen', 1))), 'IR_to_FR: error for an unknown preproc field');
__check (__fails (@() mataa_IR_to_FR (h, t, [], 'FS', 3)), 'IR_to_FR: error if preproc is not a struct');

disp ('mataa_test_signal_processing: all checks passed.');

function f = __fails (fn)
% true if fn () raises an error
try
	fn ();
	f = false;
catch
	f = true;
end

function __check (cond, msg)
if ~cond
	error (sprintf ('mataa_test_signal_processing: %s.', msg));
end
