function mataa_test_measure_signal_response

% function mataa_test_measure_signal_response
%
% DESCRIPTION:
% Tests mataa_measure_signal_response and functions that use it without audio hardware (issues #62, #70). PlayRec, the PlayRec initialisation and the user prompt (input) are replaced by test functions: the "audio interface" returns the test signal (loopback) with a gain that can be set per call. Checks: one over-range channel in a test signal with more than one channel, a channel above the DAC limit when the signal is given in volts, a repeated measurement after clipping, and the units returned for cal data without DAC or ADC data. Also checks mataa_measure_sine_distortion with a signal length T*fs that is not an integer, and the sample-rate error of mataa_measure_impedance (issue #70). The test uses a temporary HOME directory, so the user's settings file is not touched (Linux and macOS only).
%
% EXAMPLE:
%   addpath /path/to/mataa/tests
%   mataa_test_measure_signal_response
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
	disp ('mataa_test_measure_signal_response: skipped on Windows.');
	return
end

global __loopback_gain __answers __n_rec
home0 = getenv ('HOME');
home = tempname ();
mkdir (home);
setenv ('HOME', home);
stubs = tempname ();
mkdir (stubs);
__write (fullfile (stubs, 'playrec.m'), {
	'function out = playrec (cmd, varargin)'
	'global __loopback_gain __n_rec'
	'persistent page_data is_init'
	'switch cmd'
	'	case ''playrec'''
	'		page_data = varargin{1}(:, 1:numel (varargin{4}));'
	'		out = 1;'
	'	case ''getRec'''
	'		__n_rec = __n_rec + 1;'
	'		out = page_data .* __loopback_gain(min (__n_rec, end), 1:columns (page_data));'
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
__write (fullfile (stubs, 'input.m'), {
	'function a = input (prompt, varargin)'
	'global __answers'
	'a = __answers{1};'
	'__answers(1) = [];'});
w = warning ('off', 'all');
addpath (stubs);
unwind_protect
	evalc ('mataa_settings (''reset'');');
	mataa_settings ('audio_PlayRec_InputDeviceName', 'TEST DEVICE');
	mataa_settings ('audio_PlayRec_OutputDeviceName', 'TEST DEVICE');

	fs = 48000;
	x = 0.5 * sin (2*pi*1000*(0:4799)'/fs);

	% one channel of two above full scale (digital) -> error:
	__loopback_gain = [1 1]; __n_rec = 0; __answers = {};
	try
		evalc ('mataa_measure_signal_response ([x 2.5*x], fs, 0.01, 1, [1 2]);');
		ok = false;
	catch err
		ok = ~isempty (strfind (err.message, 'higher than 1.0'));
	end
	__check (ok, 'one over-range channel (digital) is detected');

	% clipping in one channel, other channel fine -> ask once, repeat, then succeed:
	__loopback_gain = [2.5 1 ; 1 1]; __n_rec = 0; __answers = {'Y'};
	evalc ('[y,in,t] = mataa_measure_signal_response ([x x], fs, 0.01, 1, [1 2]);');
	__check (__n_rec == 2 && isempty (__answers), 'repeated measurement after clipping');
	__check (max (abs (y(:,1))) < 0.95, 'data from the repeated measurement returned');

	% signal in volts, channel 2 above the DAC limit -> ask, do not measure:
	cal = mataa_load_calibration ('GENERIC_CHAIN_DIRECT.txt');
	vmax = cal.DAC.sensitivity;
	__loopback_gain = [1 1]; __n_rec = 0; __answers = {'N'};
	try
		evalc ('mataa_measure_signal_response ([0.5*vmax*x/0.5 2*vmax*x/0.5], fs, 0.01, 1, [1 2], {cal cal}, ''V'');');
		ok = false;
	catch err
		ok = ~isempty (strfind (err.message, 'measurement failed'));
	end
	__check (ok && __n_rec == 0, 'channel above the DAC limit stops the measurement');

	% cal data without DAC: five outputs, DUT input unit '???':
	c = rmfield (cal, 'DAC');
	__loopback_gain = [1 1]; __n_rec = 0; __answers = {};
	evalc ('[y,in,t,uout,uin] = mataa_measure_signal_response (x, fs, 0.01, 1, 1, c);');
	__check (strcmp (uin{1}, '???') && ~strcmp (uout{1}, '???'), 'cal without DAC: units');

	% cal data without ADC: DUT output unit '???':
	c = rmfield (cal, 'ADC');
	evalc ('[y,in,t,uout,uin] = mataa_measure_signal_response (x, fs, 0.01, 1, 1, c);');
	__check (strcmp (uout{1}, '???') && ~strcmp (uin{1}, '???'), 'cal without ADC: units');

	% mataa_measure_sine_distortion with T*fs not an integer and no latency padding (#70):
	__loopback_gain = [1 1]; __n_rec = 0; __answers = {};
	evalc ('[L,f,fi,L0] = mataa_measure_sine_distortion (1000, 0.1 + 0.3/fs, fs, 0, [], 0.5);');
	[~,k] = max (L(:,1));
	__check (numel (f) == 2400 && abs (f(k) - 1000) < 1e-6 && L0 > 0, 'sine distortion: non-integer T*fs');

	% mataa_measure_impedance: no sample rate above 2*fHigh gives a clear error (#70):
	try
		evalc ('mataa_measure_impedance (10, 1e6, 10);');
		ok = false;
	catch err
		ok = ~isempty (strfind (err.message, 'no sample rate above'));
	end
	__check (ok, 'impedance: no usable sample rate');
unwind_protect_cleanup
	rmpath (stubs);
	warning (w);
	setenv ('HOME', home0);
	confirm_recursive_rmdir (false, 'local');
	rmdir (stubs, 's');
	rmdir (home, 's');
	clear -global __loopback_gain __answers __n_rec
end

disp ('mataa_test_measure_signal_response: all checks passed.');

function __write (file, lines)
fid = fopen (file, 'wt');
fprintf (fid, '%s\n', lines{:});
fclose (fid);

function __check (cond, msg)
if ~cond
	error (sprintf ('mataa_test_measure_signal_response: %s.', msg));
end
