function mataa_test_measure_HD_farina

% function mataa_test_measure_HD_farina
%
% DESCRIPTION:
% Tests mataa_measure_HD_farina end to end without audio hardware (issue #104). PlayRec, the PlayRec initialisation and the user prompt (input, answered N) are replaced by test functions: the "audio interface" passes the test signal through a polynomial DUT, y = x + a2*x^2 + a3*x^3, delayed by a few samples. For a sine of amplitude A this gives a fundamental of amplitude A*(1 + 3/4*a3*A^2) (RMS level in dB-FS: 20*log10 of that), HD2 = a2*A^2/2 and HD3 = a3*A^3/4. Checks: fundamental level and HD2/HD3 percentages across the accurate band, a sweep that ends at fs/2 (no level offset, no aliasing), the ringing before each peak kept (accurate low end), the phase referred to the beginning of each impulse (small, smooth group delay), and the error for a T that is too short for P. Also an impulse response (echo) longer than the latency padding, which must not be cut by the circular convolution (#130). Also a recording without signal (silent DUT): the measurement completes (no prompt) with a warning (#133). The test uses a temporary HOME directory, so the user's settings file is not touched (Linux and macOS only).
%
% EXAMPLE:
%   addpath /path/to/mataa/tests
%   mataa_test_measure_HD_farina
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
	disp ('mataa_test_measure_HD_farina: skipped on Windows.');
	return
end

global __dut_a2 __dut_a3 __dut_delay __dut_echo __dut_gain
__dut_echo = []; __dut_gain = 1;
home0 = getenv ('HOME');
home = tempname ();
mkdir (home);
setenv ('HOME', home);
stubs = tempname ();
mkdir (stubs);
__write (fullfile (stubs, 'playrec.m'), {
	'function out = playrec (cmd, varargin)'
	'global __dut_a2 __dut_a3 __dut_delay __dut_echo __dut_gain'
	'persistent page_data is_init'
	'switch cmd'
	'	case ''playrec'''
	'		page_data = varargin{1}(:, 1:numel (varargin{4}));'
	'		out = 1;'
	'	case ''getRec'''
	'		x = [zeros(__dut_delay, columns (page_data)) ; page_data(1:end-__dut_delay, :)];'
	'		out = x + __dut_a2 * x.^2 + __dut_a3 * x.^3;'
	'		out = __dut_gain * out; % gain of the DUT (0: no signal)'
	'		if ~isempty (__dut_echo), d = __dut_echo(1); out = out + __dut_echo(2) * [zeros(d, columns (out)) ; out(1:end-d, :)]; end % echo: [delay (samples), gain]'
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
__write (fullfile (stubs, 'input.m'), {
	'function a = input (prompt, varargin)'
	'a = ''N'';'});
w = warning ('off', 'all');
addpath (stubs);
unwind_protect
	evalc ('mataa_settings (''reset'');');
	mataa_settings ('audio_InputDeviceName', 'TEST DEVICE');
	mataa_settings ('audio_OutputDeviceName', 'TEST DEVICE');

	fs = 48000;
	__dut_delay = 37;

	% P = 8, T = 2 s: the old sweep ended at 24.13 kHz (aliasing) and the
	% pieces lost the ringing before the peak (low end too low).
	% A = 0.5 keeps the DUT output below full scale.
	__dut_a2 = 0.04; __dut_a3 = 0.08;
	A = 0.5;
	P = 8;
	evalc ('[hi, info] = mataa_measure_HD_farina (P, 2, fs, 3, 0.03, 0.1, [], A);'); % assignment inside evalc: [~, x] = evalc (...) needs Octave >= 9
	__check (info.onset_found && all ([hi.t_pre_fit]), 'P=8: grid or pre-window not fitted');
	fLo = fs / 2^P;
	fHi = (fs/2) * 2^(-1/24);
	a1 = A * (1 + 0.75*__dut_a3*A^2);
	% No calibration: unit 'FS', so mag is in dB-FS (AES17: a sine of amplitude a1 FS is at 20*log10(a1) dB-FS).
	__check (strcmp (info.mag_unit, 'dB-FS') && strcmp (info.h_unit, 'FS'), sprintf ('P=8: unexpected units %s, %s', info.mag_unit, info.h_unit));
	% per-harmonic data only; the data common to all harmonics are in info (#119):
	__check (all (ismember ({'mag','phase','percent','f','h','t','t_start','t_ref','tL_fit','t_pre_fit'}, fieldnames (hi))) && ~any (ismember ({'mag_unit','h_unit','onset_found'}, fieldnames (hi))), 'P=8: fields of hd');
	% drive level (A is the peak of the sweep, no cal and unit digital: FS), actual sweep duration, accurate range:
	__check (abs (info.drive_rms - A/sqrt (2)) < 1e-12 && strcmp (info.drive_unit, 'FS'), 'P=8: drive level in info');
	__check (abs (info.T - 2) < 0.1 && abs (info.f_lo - fs/2^P) < 1e-9 && abs (info.f_hi - (fs/2) * 2^(-1/24)) < 1e-9, sprintf ('P=8: sweep duration %g s, accurate range %g ... %g Hz', info.T, info.f_lo, info.f_hi));
	L1 = 20*log10 (a1);
	% The simulated DUT has no anti-aliasing filter: its x^2 and x^3 products of sweep
	% frequencies above fs/6 alias into the band. The full band is checked with the linear DUT below.
	fMax = fs / 6;
	f = hi(1).f; i = (f >= 1.1*fLo) & (f <= fMax);
	__check (max (abs (hi(1).mag(i) - L1)) < 0.02, sprintf ('P=8: fundamental level off by %g dB', max (abs (hi(1).mag(i) - L1))));
	hd_exp = [__dut_a2*A^2/2 __dut_a3*A^3/4] / a1 * 100;
	for k = 2:3
		f = hi(k).f; i = (f >= 1.1*fLo) & (f <= min (fMax, fHi / k / 1.1));
		err = max (abs (hi(k).percent(i) / hd_exp(k-1) - 1));
		__check (err < 0.02, sprintf ('P=8: HD%d off by %g %% of its value', k, 100*err));
	end
	% Phase refers to the beginning of each impulse: group delay is small and positive (the peak follows the beginning). A wrong sign or a bad unwrap gives a large or erratic group delay.
	for k = 1:3
		__gd (hi(k), 1.1*fLo, min (fMax, fHi / k / 1.1), sprintf ('P=8, harmonic %d', k));
	end

	% P = 10, T = 1 s: the old sweep ended at 21.3 kHz and read 1 dB too high.
	% The pre-window does not fit here (harmonic 2 is too close), the level must still be right.
	__dut_a2 = 0; __dut_a3 = 0;
	P = 10;
	evalc ('hi = mataa_measure_HD_farina (P, 1, fs, 1, 0.03, 0.1);');
	fLo = fs / 2^P;
	f = hi(1).f; i = (f >= 500) & (f <= fHi / 1.1);
	L1 = 0; % full-scale sine: 0 dB-FS
	__check (max (abs (hi(1).mag(i) - L1)) < 0.03, sprintf ('P=10: fundamental level off by %g dB', max (abs (hi(1).mag(i) - L1))));
	__gd (hi(1), 500, fHi / 1.1, 'P=10, fundamental');

	% impulse response longer than the latency padding (#130): a linear DUT with an echo 30 ms after the direct sound, tL = 50 ms, latency = 20 ms. The circular convolution cut the fundamental at the end of the record and lost the echo (flat response instead of the comb |1 + 0.5*exp(-i*w*0.03)|):
	__dut_a2 = 0; __dut_a3 = 0; __dut_echo = [round(0.03*fs) 0.5];
	P = 8;
	evalc ('hi = mataa_measure_HD_farina (P, 2, fs, 2, 0.05, 0.02, [], 0.5);');
	__dut_echo = [];
	fLo = fs / 2^P;
	f = hi(1).f; i = (f >= 1.1*fLo) & (f <= fHi / 1.1);
	Lx = 20*log10 (0.5 * abs (1 + 0.5*exp (-2i*pi*f(i)*round(0.03*fs)/fs)));
	__check (max (abs (hi(1).mag(i) - Lx)) < 0.1, sprintf ('IR longer than the latency: fundamental off by %g dB from the comb of the echo', max (abs (hi(1).mag(i) - Lx))));

	% no signal at the input (microphone unplugged, DUT off; #133): the impulse response is all zeros, mataa_guess_IR_start fails. No prompt (the measurement must not block), the measurement completes with a warning; no such warning for a clean measurement:
	__dut_a2 = 0.04; __dut_a3 = 0.08; __dut_gain = 0;
	warning ('on', 'all');
	msg = evalc ('hn = mataa_measure_HD_farina (8, 2, fs, 3, 0.03, 0.1, [], 0.5);');
	warning ('off', 'all');
	__dut_gain = 1;
	__check (numel (hn) == 3 && ~isempty (strfind (msg, 'does not look well-shaped')), 'silent DUT: measurement completes with the warning');
	warning ('on', 'all');
	msg = evalc ('hn = mataa_measure_HD_farina (8, 2, fs, 3, 0.03, 0.1, [], 0.5);');
	warning ('off', 'all');
	__check (isempty (strfind (msg, 'does not look well-shaped')), 'clean record: no warning about the shape of the impulse response');

	% deprecated name: warns and returns the old layout (mag_unit, h_unit and onset_found in every element), same values (#119):
	__dut_a2 = 0.04; __dut_a3 = 0.08;
	warning ('on', 'all');
	msg = evalc ('hw = mataa_measure_IR_HD (8, 2, fs, 3, 0.03, 0.1, [], A);');
	warning ('off', 'all');
	evalc ('[hn, in] = mataa_measure_HD_farina (8, 2, fs, 3, 0.03, 0.1, [], A);');
	__check (~isempty (strfind (msg, 'mataa_measure_IR_HD: deprecated, use mataa_measure_HD_farina instead')), 'mataa_measure_IR_HD: warning');
	__check (numel (hw) == 3 && all (ismember ({'mag_unit','h_unit','onset_found'}, fieldnames (hw))) && all (strcmp ({hw.mag_unit}, in.mag_unit)) && all (strcmp ({hw.h_unit}, in.h_unit)) && all ([hw.onset_found] == in.onset_found), 'mataa_measure_IR_HD: old layout with mag_unit, h_unit and onset_found in every element');
	__check (max (abs (hw(1).mag - hn(1).mag)) < 1e-9 && max (abs (hw(2).percent - hn(2).percent)) < 1e-9, 'mataa_measure_IR_HD: same values as mataa_measure_HD_farina');

	% T too short for P: error instead of a silent (all-zero) sweep.
	try
		evalc ('mataa_measure_HD_farina (14, 1, fs, 1, 0.01, 0.1);');
		ok = false;
	catch err
		ok = ~isempty (strfind (err.message, 'too short'));
	end
	__check (ok, 'T too short for P is not detected');
unwind_protect_cleanup
	rmpath (stubs);
	warning (w);
	setenv ('HOME', home0);
	confirm_recursive_rmdir (false, 'local');
	rmdir (stubs, 's');
	rmdir (home, 's');
	clear -global __dut_a2 __dut_a3 __dut_delay __dut_echo __dut_gain
end

disp ('mataa_test_measure_HD_farina: all checks passed.');

function __gd (u, f1, f2, what)
% Straight line through the phase: the slope is the delay from the beginning to the peak (u.f is already divided by the harmonic number, so the slope is k times that delay). It is small and positive. A wrong sign of the t_ref correction gives about -2*t_ref, a bad unwrap gives jumps of 360 degrees.
i = find ((u.f >= f1) & (u.f <= f2));
c = polyfit (u.f(i), u.phase(i), 1);
gd = -c(1) / 360;
res = max (abs (u.phase(i) - polyval (c, u.f(i))));
if gd < 0 || gd > 1e-3 || res > 90
	error (sprintf ('mataa_test_measure_HD_farina: %s: phase delay %g s (expected 0 .. 1 ms), deviation from a straight line %g deg.', what, gd, res));
end

function __write (file, lines)
fid = fopen (file, 'wt');
fprintf (fid, '%s\n', lines{:});
fclose (fid);

function __check (cond, msg)
if ~cond
	error (sprintf ('mataa_test_measure_HD_farina: %s.', msg));
end
