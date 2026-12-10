function mataa_test_measure_IR_external

% function mataa_test_measure_IR_external
%
% DESCRIPTION:
% Tests mataa_measure_IR_external without audio hardware and without playback (#119). The recording functions (mataa_audio_record_open, mataa_audio_record) and the prompt (input) are replaced by test functions: the "recording" is the stimulus file, delayed and scaled by a gain that can be set. Checks that h is not scaled by the level of the stimulus (same h for a stimulus file at two levels), the unit of h (FS/FS without cal, Pa/FS with a microphone cal file), and the size and position of the impulse. With N = 3 takes at different delays (fractions of a sample), the takes are aligned before averaging (#132). Needs xcorr (Octave package signal), as mataa_test_external_stimulus. The test uses a temporary HOME directory, so the user's settings file is not touched (Linux and macOS only).
%
% EXAMPLE:
%   addpath /path/to/mataa/tests
%   mataa_test_measure_IR_external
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


more ('off');
script_dir = fileparts (mfilename ('fullpath'));
if isempty (script_dir)
	script_dir = pwd;
end
addpath (fullfile (fileparts (script_dir), 'mataa_tools'));

if strcmp (mataa_computer, 'PCWIN')
	disp ('mataa_test_measure_IR_external: skipped on Windows.');
	return
end

global __rec_file __rec_gain __rec_delay __rec_n
__rec_n = 0;

home0 = getenv ('HOME');
home = tempname ();
mkdir (home);
setenv ('HOME', home);
stubs = tempname ();
mkdir (stubs);
wavs = {[tempname() '.wav'], [tempname() '.wav']};
unwind_protect
	__write (fullfile (stubs, 'input.m'), {'function a = input (varargin)', 'a = '''';', 'end'});
	__write (fullfile (stubs, 'mataa_audio_record_open.m'), {'function mataa_audio_record_open (varargin)', 'end'});
	__write (fullfile (stubs, 'mataa_audio_record.m'), {
		'function y = mataa_audio_record (fs, T, channel)'
		'global __rec_file __rec_gain __rec_delay __rec_n'
		'__rec_n = __rec_n + 1;'
		'd = __rec_delay(min (__rec_n, end)); % delay (samples) of this take; one value for all takes or one per take'
		's = mataa_stimulus_wav_read (__rec_file); s = s(:);'
		'di = floor (d); fr = d - di;'
		'if fr > 0 % fractional delay in the frequency domain (zero padded, so nothing wraps around)'
		'	n = 2*numel (s); m = (0:n-1)''; m(m > n/2) = m(m > n/2) - n;'
		'	S = fft ([s ; zeros(numel (s), 1)]) .* exp (-2i*pi*m*fr/n); S(n/2+1) = real (S(n/2+1));'
		'	s = real (ifft (S));'
		'end'
		'y = zeros (round (T * fs), 1);'
		'k = di + (1:numel (s)); k = k(k <= numel (y));'
		'y(k) = __rec_gain * s(1:numel (k));'
		'end'});
	warning ('off', 'Octave:shadowed-function');
	addpath (stubs);
	evalc ('mataa_settings (''reset'');');
	mataa_settings ('channel_DUT', 1);

	fs = 48000;
	x = mataa_signal_generator ('sweep', fs, 0.2, [100 fs/2]);
	x = x(:);
	fudge = 0.05;
	% the "recording" has the stimulus file delayed by 5 ms (flight time) plus the fudge, and scaled by the gain of the DUT:
	__rec_delay = round (fudge * fs) + round (0.005 * fs);
	gain = 0.4;

	% stimulus file at full level, and the same stimulus at half the level (the DUT gain is the same):
	mataa_stimulus_wav_write (x, fs, wavs{1}, 0.1, 0.02);
	mataa_stimulus_wav_write (0.5 * x, fs, wavs{2}, 0.1, 0.02);

	__rec_file = wavs{1}; __rec_gain = gain;
	evalc ('[h1, t1, u1] = mataa_measure_IR_external (wavs{1}, fudge);');
	__rec_file = wavs{2}; __rec_gain = gain;
	evalc ('[h2, t2, u2] = mataa_measure_IR_external (wavs{2}, fudge);');
	__check (strcmp (u1, 'FS/FS') && strcmp (u2, 'FS/FS'), sprintf ('unit without cal is <%s> / <%s>, expected FS/FS', u1, u2));
	[m1, k1] = max (abs (h1));
	[m2, k2] = max (abs (h2));
	__check (abs (m1/gain - 1) < 0.05, sprintf ('h peak is %g, expected about %g (DUT gain, no scaling by the stimulus level)', m1, gain));
	__check (k1 == k2 && max (abs (h1 - h2)) < 1e-3 * m1, 'h depends on the level of the stimulus file');
	% the function delays the recording by 10 ms; the crop of the file window starts at the file start (the flight time is cut), so the impulse is a little after 10 ms:
	__check (t1(k1) >= 0.010 && t1(k1) < 0.020, sprintf ('h peak at %g s, expected between 0.010 and 0.020 s', t1(k1)));

	% with a microphone calibration: the unit is Pa/FS and h is the DUT gain divided by the sensitivity of the microphone (FLAT_MICROPHONE.txt: 15 mV/Pa):
	__rec_file = wavs{1}; __rec_gain = gain;
	evalc ('[h3, t3, u3] = mataa_measure_IR_external (wavs{1}, fudge, 1, ''FLAT_MICROPHONE.txt'');');
	__check (strcmp (u3, 'Pa/FS'), sprintf ('unit with microphone cal is <%s>, expected Pa/FS', u3));
	__check (abs (max (abs (h3)) * 0.015 / gain - 1) < 0.05, sprintf ('h peak with microphone cal is %g Pa/FS, expected about %g', max (abs (h3)), gain/0.015));

	% N = 3 takes with different delays (fractions of a sample and whole samples, #132): the takes are aligned before averaging, so the average has the same frequency response as a single take (no loss of treble):
	__rec_file = wavs{1}; __rec_gain = gain;
	d0 = __rec_delay;
	__rec_delay = d0; __rec_n = 0;
	evalc ('h1 = mataa_measure_IR_external (wavs{1}, fudge, 1);');
	__rec_delay = d0 + [0 0.5 1.3]; __rec_n = 0;
	evalc ('h4 = mataa_measure_IR_external (wavs{1}, fudge, 3);');
	__rec_delay = d0;
	n = min (numel (h1), numel (h4));
	H1 = abs (fft (h1(1:n))); H4 = abs (fft (h4(1:n)));
	fk = (0:n-1)' * fs / n;
	k = find (fk >= 1000 & fk <= 15000);
	dB = 20*log10 (H4(k) ./ H1(k));
	__check (max (abs (dB)) < 0.05, sprintf ('3 takes with different delays: average differs from a single take by up to %.2f dB (1 ... 15 kHz)', max (abs (dB))));
unwind_protect_cleanup
	rmpath (stubs);
	setenv ('HOME', home0);
	for k = 1:numel (wavs)
		if exist (wavs{k}, 'file'), delete (wavs{k}); end
	end
	confirm_recursive_rmdir (0, 'local');
	rmdir (stubs, 's');
	rmdir (home, 's');
end

disp ('mataa_test_measure_IR_external: all checks passed.');

function __write (file, lines)
fid = fopen (file, 'w');
fprintf (fid, '%s\n', lines{:});
fclose (fid);

function __check (cond, msg)
if ~cond
	error (sprintf ('mataa_test_measure_IR_external: %s.', msg));
end
