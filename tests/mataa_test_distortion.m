function mataa_test_distortion

% function mataa_test_distortion
%
% DESCRIPTION:
% Tests mataa_measure_sine_distortion and mataa_measure_HD_noise with a simulated nonlinear DUT, y = x + a2*x^2 + a3*x^3, whose harmonics are known exactly (issues #72, #73, #79). PlayRec and its initialisation are replaced by test functions that apply a latency (in samples, the fractional part before the nonlinearity), the nonlinearity and a little noise. Checks: zero-to-peak amplitudes with the windows 'none', 'hann' and 'flattop'; harmonic phases relative to the fundamental (sine phases), independent of the latency; phase averaging over repeats with different latencies for a harmonic at +/-pi. The test uses a temporary HOME directory, so the user's settings file is not touched (Linux and macOS only).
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

global __delays __n_rec
a2 = 0.02; a3 = 0.01; % DUT nonlinearity
home0 = getenv ('HOME');
home = tempname ();
mkdir (home);
setenv ('HOME', home);
stubs = tempname ();
mkdir (stubs);
__write (fullfile (stubs, 'playrec.m'), {
	'function out = playrec (cmd, varargin)'
	'global __delays __n_rec'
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
	'		y = y + 1e-6*randn (size (y));'
	'		out = [zeros(di, columns (y)) ; y(1:end-di,:)];'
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
__write (fullfile (stubs, 'mataa_audio_playrec_init.m'), {
	'function ok = mataa_audio_playrec_init (varargin)'
	'ok = true;'});
w = warning ('off', 'all');
addpath (stubs);
unwind_protect
	evalc ('mataa_settings (''reset'');');
	mataa_settings ('audio_PlayRec_InputDeviceName', 'TEST DEVICE');
	mataa_settings ('audio_PlayRec_OutputDeviceName', 'TEST DEVICE');

	fs = 48000; T = 0.2; f0 = 1000; A = 0.5; N_h = 3;
	% expected: fundamental A + 3/4*a3*A^3; 2nd harmonic a2*A^2/2 at phase -pi/2; 3rd harmonic a3*A^3/4 at phase pi
	HD_amp = [A + 0.75*a3*A^3, a2*A^2/2, a3*A^3/4];
	HD_phase = [0, -pi/2, pi];

	% amplitudes with different windows (#79):
	for win = {'none', 'hann', 'flattop'}
		__delays = 2400; __n_rec = 0;
		evalc ('HD = mataa_measure_HD_noise (f0, T, fs, N_h, 0.1, [], A, ''digital'', win{1});');
		__check (max (abs (HD(1,:) ./ HD_amp - 1)) < 0.01, sprintf ('amplitudes with window ''%s'' (got %s, expected %s)', win{1}, mat2str (HD(1,:), 4), mat2str (HD_amp, 4)));
	end

	% phases relative to the fundamental, independent of the latency (#72). The fractional part of the latency shifts the phase of the fundamental (like a real DUT); the harmonics are created after the delay, so their phases relative to the fundamental stay the same:
	for d = [2400 2417.3 2453.7]
		__delays = d; __n_rec = 0;
		evalc ('HD = mataa_measure_HD_noise (f0, T, fs, N_h, 0.1, [], A, ''digital'', ''hann'');');
		dphi = angle (exp (1i * (HD(2,:) - HD_phase)));
		__check (max (abs (dphi)) < 0.01, sprintf ('phases with latency %i samples (got %s, expected %s)', d, mat2str (HD(2,:), 3), mat2str (HD_phase, 3)));
	end

	% averaging over repeats with different (integer) latencies (#73): the raw phase of the 2nd harmonic is pi, and the noise makes it jump between +pi and -pi from one repeat to the next; a plain mean of the angles would give about 0:
	__delays = [2400 2417 2453 2431 2409 2444]; __n_rec = 0;
	evalc ('HD = mataa_measure_HD_noise (f0, T, fs, N_h, 0.1, [], A, ''digital'', ''hann'', [], [], 6);');
	__check (__n_rec == 6, 'six repeats');
	dphi = angle (exp (1i * (HD(2,:) - HD_phase)));
	__check (max (abs (dphi)) < 0.01 && max (abs (HD(1,:) ./ HD_amp - 1)) < 0.01, sprintf ('averaged phases and amplitudes (phases %s)', mat2str (HD(2,:), 3)));
unwind_protect_cleanup
	rmpath (stubs);
	warning (w);
	setenv ('HOME', home0);
	confirm_recursive_rmdir (false, 'local');
	rmdir (stubs, 's');
	rmdir (home, 's');
	clear -global __delays __n_rec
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
