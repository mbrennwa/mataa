function mataa_test_distortion

% function mataa_test_distortion
%
% DESCRIPTION:
% Tests mataa_measure_sine_distortion and mataa_measure_HD_noise with a simulated nonlinear DUT, y = x + a2*x^2 + a3*x^3, whose harmonics are known exactly (issues #72, #73, #79, #105). PlayRec and its initialisation are replaced by test functions that apply a latency (in samples, the fractional part before the nonlinearity), the nonlinearity and a little noise. Checks: zero-to-peak amplitudes with the windows 'none', 'hann' and 'flattop'; harmonic phases relative to the fundamental (sine phases), independent of the latency; phase averaging over repeats with different latencies for a harmonic at +/-pi. The test uses a temporary HOME directory, so the user's settings file is not touched (Linux and macOS only). THD+N equals THD (no noise to speak of) with the windows none, hann and flattop (#105). With white noise of known level, THD+N equals the expected value within 0.1 dB, with every window and with N_avg = 4 (#105). The analysed part is found independently of a click in the zero padding and of the latency (#133). THD is NA (with a warning) if no harmonic lies within the frequency range fLow ... fHigh (#135). With an AC-coupled input (high-pass), THD+N without a window equals THD only with a settling time T_settle (#118).
%
% EXAMPLE:
%   addpath /path/to/mataa/tests
%   mataa_test_distortion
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

if strcmp (mataa_computer, 'PCWIN')
	disp ('mataa_test_distortion: skipped on Windows.');
	return
end

global __delays __n_rec __hp_a __noise __click
__click = [];
__noise = 1e-6; % RMS of the white noise added by the DUT
a2 = 0.02; a3 = 0.01; % DUT nonlinearity
home0 = getenv ('HOME');
home = tempname ();
mkdir (home);
setenv ('HOME', home);
stubs = tempname ();
mkdir (stubs);
__write (fullfile (stubs, 'playrec.m'), {
	'function out = playrec (cmd, varargin)'
	'global __delays __n_rec __hp_a __noise __click'
	'persistent page_data is_init'
	'switch cmd'
	'	case ''playrec'''
	'		page_data = varargin{1}(:, 1:numel (varargin{4}));'
	'		out = 1;'
	'	case ''getRec'''
	'		__n_rec = __n_rec + 1;'
	'		d = __delays(min (__n_rec, end));'
	'		di = floor (d); df = d - di;'
	'		x = page_data;'
	'		N = rows (x); k = [0:ceil(N/2)-1, -floor(N/2):-1]'';'
	'		x = real (ifft (fft (x) .* exp (-2i*pi*k*df/N)));'
	sprintf('		y = x + %g*x.^2 + %g*x.^3;', a2, a3)
	'		randn (''state'', __n_rec);'
	'		y = y + __noise*randn (size (y));'
	'		if ~isempty (__hp_a), y = filter ([1 -1], [1 -__hp_a], y); end % AC-coupled input (first-order high-pass)'
	'		out = [zeros(di, columns (y)) ; y(1:end-di,:)];'
	'		if ~isempty (__click), out(__click(1)) = out(__click(1)) + __click(2); end % click (e.g. pop of the audio input): [sample index, amplitude]'
	'	case ''getDevices'''
	'		out = struct (''deviceID'', 0, ''name'', ''TEST DEVICE'', ''hostAPI'', ''ALSA'', ''defaultSampleRate'', 48000, ''inputChans'', 8, ''outputChans'', 8);'
	'	case ''init'''
	'		is_init = true; out = [];'
	'	case ''isInitialised'''
	'		out = ~isempty (is_init) && is_init;'
	'	case ''reset'''
	'		is_init = false; out = [];'
	'	otherwise'
	'		out = [];'
	'end'});
__write (fullfile (stubs, 'mataa_audio_init.m'), {
	'function ok = mataa_audio_init (varargin)'
	'ok = true;'});
w = warning ('off', 'all');
addpath (stubs);
unwind_protect
	evalc ('mataa_settings (''reset'');');
	mataa_settings ('audio_InputDeviceName', 'TEST DEVICE');
	mataa_settings ('audio_OutputDeviceName', 'TEST DEVICE');

	fs = 48000; T = 0.2; f0 = 1000; A = 0.5; N_h = 3;
	% expected: fundamental A + 3/4*a3*A^3; 2nd harmonic a2*A^2/2 at phase -pi/2; 3rd harmonic a3*A^3/4 at phase pi
	HD_amp = [A + 0.75*a3*A^3, a2*A^2/2, a3*A^3/4];
	HD_phase = [0, -pi/2, pi];

	% amplitudes with different windows (#79):
	for win = {'none', 'hann', 'flattop'}
		__delays = 2400; __n_rec = 0;
		evalc ('HD = mataa_measure_HD_noise (f0, T, fs, N_h, 0.1, [], A, ''FS'', win{1});');
		__check (max (abs (HD(1,:) ./ HD_amp - 1)) < 0.01, sprintf ('amplitudes with window ''%s'' (got %s, expected %s)', win{1}, mat2str (HD(1,:), 4), mat2str (HD_amp, 4)));
	end

	% no harmonic within the frequency range (fHigh < 2*f0, #135): THD is NA, not 0 (which reads as 'no distortion'), with a warning:
	__delays = 2400; __n_rec = 0;
	w0 = warning ('on', 'all'); % enabled, and read from the output of evalc: lastwarn is not updated for disabled warnings in all Octave versions
	msg = evalc ('[HD,fHD,THD,THDN] = mataa_measure_HD_noise (f0, T, fs, N_h, 0.1, [], A, ''FS'', ''none'', 100, 1.5*f0);');
	warning (w0);
	__check (isna (THD) && ~isempty (strfind (msg, 'no harmonic')) && isfinite (THDN) && abs (HD(1,1) / HD_amp(1) - 1) < 0.01, sprintf ('THD without harmonics in the frequency range is NA (got %g)', THD));

	% THD+N with different windows (#105): without noise to speak of, THD+N equals THD; it was too high by sqrt(enbw) with a window (x1.22 with 'hann', x1.9 with 'flattop'). fLow = 100 Hz removes the DC offset of the DUT (a2*x^2), which a window spreads into the lowest bins:
	THD_ref = sqrt (sum (HD_amp(2:end).^2)) / HD_amp(1);
	for win = {'none', 'hann', 'flattop'}
		__delays = 2400; __n_rec = 0;
		evalc ('[HD,fHD,THD,THDN] = mataa_measure_HD_noise (f0, T, fs, N_h, 0.1, [], A, ''FS'', win{1}, 100);');
		__check (abs (THDN/THD_ref - 1) < 0.02 && abs (THD/THD_ref - 1) < 0.01, sprintf ('THD+N with window ''%s'' (THD+N %.5f, THD %.5f, expected %.5f)', win{1}, THDN, THD, THD_ref));
	end

	% THD+N with noise of known level (#105): the DUT adds white noise with RMS sigma. In the frequency range fLow ... fHigh, without the bins next to the fundamental that mataa_measure_HD_noise leaves out (f0 +/- 50 bins), the noise has the power sigma^2 * 2*M/n (M bins, n samples). Expected THD+N = sqrt (harmonics^2 + noise^2) / fundamental (RMS ratios):
	__noise = 0.004; T_n = 1; fLow = 100; fHigh = 20000;
	n = round (T_n*fs); fb = [1:n/2]'*fs/n; dfx = min (max (50*fs/n, 1), f0/2);
	M = sum (fb >= fLow & fb <= fHigh & (fb < f0-dfx | fb > f0+dfx));
	THDN_ref = sqrt (THD_ref^2 + __noise^2*2*M/n / (HD_amp(1)/sqrt(2))^2);
	for win = {'none', 'hann', 'flattop'}
		__delays = 2400; __n_rec = 0;
		evalc ('[HD,fHD,THD,THDN] = mataa_measure_HD_noise (f0, T_n, fs, N_h, 0.1, [], A, ''FS'', win{1}, fLow, fHigh);');
		__check (abs (20*log10 (THDN/THDN_ref)) < 0.1, sprintf ('THD+N with noise, window ''%s'' (THD+N %.5f, expected %.5f, %+.2f dB)', win{1}, THDN, THDN_ref, 20*log10 (THDN/THDN_ref)));
	end
	% averaging over repeats keeps the noise level (power average; a mean of the amplitudes gave -0.6 dB with N_avg = 4):
	__delays = 2400; __n_rec = 0;
	evalc ('[HD,fHD,THD,THDN] = mataa_measure_HD_noise (f0, T_n, fs, N_h, 0.1, [], A, ''FS'', ''hann'', fLow, fHigh, 4);');
	__check (abs (20*log10 (THDN/THDN_ref)) < 0.1, sprintf ('THD+N with noise, N_avg = 4 (THD+N %.5f, expected %.5f, %+.2f dB)', THDN, THDN_ref, 20*log10 (THDN/THDN_ref)));
	__noise = 1e-6;

	% phases relative to the fundamental, independent of the latency (#72). The fractional part of the latency shifts the phase of the fundamental (like a real DUT); the harmonics are created after the delay, so their phases relative to the fundamental stay the same:
	for d = [2400 2417.3 2453.7]
		__delays = d; __n_rec = 0;
		evalc ('HD = mataa_measure_HD_noise (f0, T, fs, N_h, 0.1, [], A, ''FS'', ''hann'');');
		dphi = angle (exp (1i * (HD(2,:) - HD_phase)));
		__check (max (abs (dphi)) < 0.01, sprintf ('phases with latency %i samples (got %s, expected %s)', d, mat2str (HD(2,:), 3), mat2str (HD_phase, 3)));
	end

	% averaging over repeats with different (integer) latencies (#73): the raw phase of the 2nd harmonic is pi, and the noise makes it jump between +pi and -pi from one repeat to the next; a plain mean of the angles would give about 0:
	__delays = [2400 2417 2453 2431 2409 2444]; __n_rec = 0;
	evalc ('HD = mataa_measure_HD_noise (f0, T, fs, N_h, 0.1, [], A, ''FS'', ''hann'', [], [], 6);');
	__check (__n_rec == 6, 'six repeats');
	dphi = angle (exp (1i * (HD(2,:) - HD_phase)));
	__check (max (abs (dphi)) < 0.01 && max (abs (HD(1,:) ./ HD_amp - 1)) < 0.01, sprintf ('averaged phases and amplitudes (phases %s)', mat2str (HD(2,:), 3)));

	% settling of an AC-coupled input with window 'none' (#118): a first-order high-pass with time constant 0.01 s turns the DC offset of the DUT (a2*x^2) into a decaying step at the start of the signal. Without settling time, the step is in the analysed part and raises THD+N; with T_settle = 1 s it has decayed, and THD+N equals THD again:
	__hp_a = exp (-1/(0.01*fs));
	__delays = 2400; __n_rec = 0;
	evalc ('[HD,fHD,THD,THDN0] = mataa_measure_HD_noise (f0, T, fs, N_h, 0.1, [], A, ''FS'', ''none'', 20, [], 1, 0);');
	__n_rec = 0;
	evalc ('[HD,fHD,THD,THDN1] = mataa_measure_HD_noise (f0, T, fs, N_h, 0.1, [], A, ''FS'', ''none'', 20, [], 1, 1);');
	__hp_a = [];
	__check (THDN0/THD_ref > 1.03, sprintf ('AC-coupled input, no settling time: THD+N too high (THD+N %.5f, THD %.5f)', THDN0, THD_ref));
	__check (abs (THDN1/THD_ref - 1) < 0.005, sprintf ('AC-coupled input, T_settle = 1 s: THD+N %.5f, expected %.5f', THDN1, THD_ref));
	% placement of the analysed part (#133): a click before the signal (e.g. the pop when an audio input opens) that is below the clipping level but more than twice the signal must not move the analysed part. Low signal level (A = 0.2), click of 0.9 FS in the zero padding before the signal (the max. amplitude threshold would take the click for the signal):
	A2 = 0.2; HD_amp2 = [A2 + 0.75*a3*A2^3, a2*A2^2/2, a3*A2^3/4];
	for d = [2400 2400.5]
		__delays = d; __click = [300 0.9]; __n_rec = 0;
		evalc ('[HD,fHD,THD,THDN] = mataa_measure_HD_noise (f0, T, fs, N_h, 0.1, [], A2, ''FS'', ''hann'', 100);');
		__click = [];
		__check (max (abs (HD(1,:) ./ HD_amp2 - 1)) < 0.01, sprintf ('click before the signal (delay %g): amplitudes %s, expected %s', d, mat2str (HD(1,:), 4), mat2str (HD_amp2, 4)));
	end
	% two tones (IM distortion): the envelope has a beat and goes to zero, the analysed part must still be found (a search for the longest part of the envelope above a threshold finds a single beat only, #139). T longer than T_settle, and T_settle = 0. Expected: amplitude A/2 of each tone (plus the small contribution of a3), noise floor far below the tones:
	for c = {{1, 0.5}, {0.2, 0}}
		__delays = 2400; __n_rec = 0;
		evalc ('[L,f,fi,L0] = mataa_measure_sine_distortion ([10000 11000], c{1}{1}, fs, 0.1, [], A, ''FS'', ''none'', 1, c{1}{2});');
		k = (f > 15000) & (f < 18000);
		fl = 20*log10 (median (L(k,1)) / L0);
		L0x = A/2 + a3 * 9/4 * (A/2)^3; % y = x + a3*x^3 with two tones of amplitude A/2
		__check (abs (L0/L0x - 1) < 0.03 && fl < -110, sprintf ('two tones, T = %g, T_settle = %g: level %.4f (expected %.4f), noise floor %.1f dB', c{1}{1}, c{1}{2}, L0, L0x, fl));
	end
	% invalid window or N_avg: error before anything is played; empty values are the defaults (#145):
	for c = {{'nowin', 1, 'window'}, {'hann', 0, 'N_avg'}, {'hann', 1.5, 'N_avg'}}
		__delays = 2400; __n_rec = 0;
		try
			evalc ('mataa_measure_HD_noise (f0, T, fs, N_h, 0.1, [], A, ''FS'', c{1}{1}, [], [], c{1}{2});');
			ok = false;
		catch err
			ok = ~isempty (strfind (err.message, c{1}{3}));
		end
		__check (ok && __n_rec == 0, sprintf ('window %s, N_avg = %g: error before the measurement', c{1}{1}, c{1}{2}));
	end
	evalc ('HD = mataa_measure_HD_noise (f0, T, fs, N_h, 0.1, [], A, ''FS'', [], [], [], []);');
	__check (__n_rec == 1 && max (abs (HD(1,:) ./ HD_amp - 1)) < 0.01, 'window = [] and N_avg = [] are the defaults');
	% no settling time and no window: the analysed part is the signal (no zero padding, nothing cut off), for latencies that are not a multiple of the period of the sine:
	THD_ref = sqrt (sum (HD_amp(2:end).^2)) / HD_amp(1);
	for d = [2400.3 2400.5 2403.4 2407.37 3000.6]
		__delays = d; __n_rec = 0;
		evalc ('[HD,fHD,THD,THDN] = mataa_measure_HD_noise (f0, T, fs, N_h, 0.1, [], A, ''FS'', ''none'', 100, [], 1, 0);');
		__check (abs (THDN/THD_ref - 1) < 0.01 && abs (HD(1,1)/HD_amp(1) - 1) < 0.001, sprintf ('T_settle = 0, no window, delay %g: THD+N %.5f, expected %.5f', d, THDN, THD_ref));
	end
unwind_protect_cleanup
	rmpath (stubs);
	warning (w);
	setenv ('HOME', home0);
	confirm_recursive_rmdir (false, 'local');
	rmdir (stubs, 's');
	rmdir (home, 's');
	clear -global __delays __n_rec __hp_a __noise __click
end

disp ('mataa_test_distortion: all checks passed.');

function __write (file, lines)
fid = fopen (file, 'wt');
fprintf (fid, '%s\n', lines{:});
fclose (fid);

function __check (cond, msg)
if ~cond
	error (sprintf ('mataa_test_distortion: %s.', msg));
end
