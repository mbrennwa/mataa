function mataa_test_audio_info_playrec

% function mataa_test_audio_info_playrec
%
% DESCRIPTION:
% Tests mataa_audio_info with the PlayRec audio I/O method (issue #97). PlayRec is replaced by a test function with three devices that accepts only some sample rates, so no sound device is opened. Checks: device selection by (partial) name and by PlayRec ID; name, host API and channel numbers of the selected devices; the sample-rate test (full duplex with both devices, or one device only if the other setting matches no device), which must return only the accepted rates; reuse of the test results and the 'refresh' input; stderr messages of the sample-rate test are not shown (Linux and macOS); restoring a PlayRec initialisation from before the test; audioinfo_skipcheck (no sample-rate test); devices that match no setting or have no channels in the needed direction; a partial name that matches an output-only device first selects the device with input channels as input, as in mataa_audio_init (#112), and mataa_audio_info and mataa_audio_init pass the kinds of the devices to mataa_audio_reserve; the real mataa_audio_reserve (with pw-reserve and pgrep replaced by scripts, Linux only) reserves the card of the first matching device with channels of the given kind, falls back to the first match, and returns the devices without their kinds (#120), and keeps the reservation when the function is cleared; mataa_audio_init with a device name, that a full device name is preferred over a partial match ('default', not 'sysdefault'), and for input only (no output device). The test uses a temporary HOME directory, so the user's settings file is not touched (Linux and macOS only).
%
% EXAMPLE:
%   addpath /path/to/mataa/tests
%   mataa_test_audio_info_playrec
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
	disp ('mataa_test_audio_info_playrec: skipped on Windows.');
	return
end

global __pr __reserve_args
__pr.devs = struct ( ...
	'deviceID', {0, 1, 2, 3, 4}, ...
	'name', {'Built-in Audio (hw:0,0)', 'USB Interface (hw:1,0)', 'HDMI (hw:0,3)', 'sysdefault', 'default'}, ...
	'hostAPI', {'ALSA', 'ALSA', 'ALSA', 'ALSA', 'ALSA'}, ...
	'defaultSampleRate', {48000, 44100, 44100, 48000, 48000}, ...
	'inputChans', {2, 8, 0, 128, 64}, ...
	'outputChans', {2, 4, 8, 128, 64});
__pr.rates = [44100 48000 96000]; % rates accepted by playrec ('init', ...)
__pr.init = false;
__pr.state = {};
__pr.n_init = 0;
__pr.last_init = {};
__pr.noisy = false; % write a message to stderr in playrec ('init', ...)

home0 = getenv ('HOME');
home = tempname ();
mkdir (home);
setenv ('HOME', home);
stubs = tempname ();
mkdir (stubs);
__write (fullfile (stubs, 'playrec.m'), {
	'function out = playrec (cmd, varargin)'
	'global __pr'
	'out = [];'
	'switch cmd'
	'	case ''getDevices'''
	'		out = __pr.devs;'
	'	case ''isInitialised'''
	'		out = __pr.init;'
	'	case ''init'''
	'		if __pr.init, error (''playrec: already initialised''); end'
	'		__pr.n_init = __pr.n_init + 1;'
	'		__pr.last_init = varargin;'
	'		if __pr.noisy, system (''echo PORTAUDIO_NOISE >&2''); end % like the messages of the PortAudio C library'
	'		if ~any (varargin{1} == __pr.rates), error (''playrec: invalid sample rate''); end'
	'		__pr.init = true;'
	'		__pr.state = varargin;'
	'	case ''reset'''
	'		__pr.init = false;'
	'	case ''getSampleRate'''
	'		out = __pr.state{1};'
	'	case ''getPlayDevice'''
	'		out = __pr.state{2};'
	'	case ''getRecDevice'''
	'		out = __pr.state{3};'
	'	case ''getPlayMaxChannel'''
	'		if __pr.state{2} < 0, out = -1; elseif numel (__pr.state) >= 4, out = __pr.state{4}; else out = 8; end'
	'	case ''getRecMaxChannel'''
	'		if __pr.state{3} < 0, out = -1; elseif numel (__pr.state) >= 5, out = __pr.state{5}; else out = 8; end'
	'	case ''getFramesPerBuffer'''
	'		if numel (__pr.state) >= 6, out = __pr.state{6}; else out = 0; end'
	'end'});
% the test devices have direct ALSA names (hw:N,M): without this stub, mataa_audio_reserve would take the real sound cards of the computer from PipeWire (#112):
reserve_stub = {
	'function [reserved, devs] = mataa_audio_reserve (varargin)'
	'reserved = zeros (1,0);'
	'global __reserve_args'
	'__reserve_args{end+1} = varargin; % all calls'
	'devs = varargin;'
	'for k = 1:numel (devs), if iscell (devs{k}), devs{k} = devs{k}{1}; end, end % {dev, kind} (#120)'};
__write (fullfile (stubs, 'mataa_audio_reserve.m'), reserve_stub);
w = warning ('off', 'all');
addpath (stubs);
unwind_protect
	evalc ('mataa_settings (''reset'');');

	% devices by name, full duplex:
	mataa_settings ('audio_InputDeviceName', 'USB');
	mataa_settings ('audio_OutputDeviceName', 'USB');
	info = mataa_audio_info ('refresh');
	__check (strcmp (info.input.name, 'USB Interface (hw:1,0)') && strcmp (info.output.name, 'USB Interface (hw:1,0)'), 'device names');
	__check (strcmp (info.input.API, 'ALSA') && strcmp (info.output.API, 'ALSA'), 'host APIs');
	__check (info.input.channels == 8 && info.output.channels == 4, 'channel numbers');
	__check (isequal (info.input.sampleRates, [44100 48000 96000]) && isequal (info.output.sampleRates, [44100 48000 96000]), sprintf ('tested sample rates (got %s)', mat2str (info.input.sampleRates)));
	__check (isequal (__pr.last_init(2:3), {1, 1}), 'full-duplex test with both devices');
	__check (~__pr.init, 'PlayRec not left initialised after the test');
	__check (mataa_settings ('audioinfo_skipcheck') == 0, 'audioinfo_skipcheck unchanged');

	% test results are reused, 'refresh' tests again:
	n = __pr.n_init;
	info = mataa_audio_info ();
	__check (__pr.n_init == n, 'no new test for the same devices');
	__pr.rates = [48000 192000];
	info = mataa_audio_info ('refresh');
	__check (__pr.n_init > n && isequal (info.input.sampleRates, [48000 192000]), 'refresh tests again');

	% messages written to stderr during the sample-rate test are not shown, and stderr works again afterwards (stderr is sent to a file for this check):
	if isunix ()
		log_file = fullfile (home, 'stderr.log');
		log_id = fopen (log_file, 'w');
		saved = fopen ('/dev/null', 'w');
		dup2 (stderr, saved);
		dup2 (log_id, stderr);
		unwind_protect
			__pr.noisy = true;
			info = mataa_audio_info ('refresh');
			__pr.noisy = false;
			system ('echo AFTER_TEST >&2');
		unwind_protect_cleanup
			dup2 (saved, stderr);
			fclose (saved);
			fclose (log_id);
		end
		txt = fileread (log_file);
		__check (isempty (strfind (txt, 'PORTAUDIO_NOISE')), 'no stderr messages from the sample-rate test');
		__check (~isempty (strfind (txt, 'AFTER_TEST')), 'stderr restored after the sample-rate test');
		delete (log_file);
	end

	% a PlayRec initialisation from before the test is restored:
	__pr.rates = [44100 48000 96000];
	state = {44100, 0, 0, 2, 2, 256};
	__pr.init = true; __pr.state = state;
	info = mataa_audio_info ('refresh');
	__check (__pr.init && isequal (__pr.state, state), 'PlayRec initialisation restored');
	__pr.init = false;

	% devices by PlayRec ID, different input and output devices:
	mataa_settings ('audio_InputDeviceName', 0);
	mataa_settings ('audio_OutputDeviceName', 2);
	info = mataa_audio_info ();
	__check (strcmp (info.input.name, 'Built-in Audio (hw:0,0)') && strcmp (info.output.name, 'HDMI (hw:0,3)'), 'devices by ID');
	__check (info.input.channels == 2 && info.output.channels == 8, 'channel numbers by ID');
	__check (isequal (__pr.last_init(2:3), {2, 0}), 'test with output and input device');

	% output setting matches no device -> output unknown, input tested alone:
	mataa_settings ('audio_OutputDeviceName', 'no such device');
	info = mataa_audio_info ();
	__check (strcmp (info.output.name, '(UNKNOWN)') && isempty (info.output.channels), 'unmatched output device is unknown');
	__check (strcmp (info.input.name, 'Built-in Audio (hw:0,0)') && isequal (info.input.sampleRates, [44100 48000 96000]), 'input device without output device');
	__check (isequal (__pr.last_init(2:3), {-1, 0}), 'input device tested alone');

	% device without input channels selected as input -> input unknown:
	mataa_settings ('audio_InputDeviceName', 'HDMI');
	mataa_settings ('audio_OutputDeviceName', 'HDMI');
	info = mataa_audio_info ();
	__check (strcmp (info.input.name, '(UNKNOWN)') && strcmp (info.output.name, 'HDMI (hw:0,3)'), 'device without input channels');

	% partial name that matches an output-only device first and then a device with inputs (#112, e.g. 'HDA Intel PCH' for an HDMI output and the analog input): audio_info describes the devices that mataa_audio_init opens:
	devs0 = __pr.devs;
	__pr.devs = __pr.devs([3 1 2 4 5]); % HDMI (hw:0,3) before Built-in Audio (hw:0,0)
	mataa_settings ('audio_InputDeviceName', 'hw:0,');
	mataa_settings ('audio_OutputDeviceName', 'hw:0,');
	__reserve_args = {};
	info = mataa_audio_info ();
	__check (any (cellfun (@(a) isequal (a, {{'hw:0,', 'output'}, {'hw:0,', 'input'}}), __reserve_args)), 'partial name: mataa_audio_info reserves the devices with their kinds (#120)');
	__check (strcmp (info.input.name, 'Built-in Audio (hw:0,0)') && info.input.channels == 2 && strcmp (info.output.name, 'HDMI (hw:0,3)'), sprintf ('partial name: input device with input channels (got <%s>, <%s>)', info.input.name, info.output.name));
	__reserve_args = {};
	__check (mataa_audio_init (48000, 'hw:0,', 'hw:0,', 2, 2) && isequal (__pr.state(2:3), {2, 0}), 'partial name: mataa_audio_init opens the same devices');
	__check (isequal (__reserve_args, {{{'hw:0,', 'output'}, {'hw:0,', 'input'}}}), 'partial name: mataa_audio_init reserves the devices with their kinds (#120)');

	% the real mataa_audio_reserve: a partial name that matches an output-only device on card 0 first ('HDMI (hw:0,3)') and a device with inputs on card 1 ('USB Interface (hw:1,0)') reserves card 1 for the input and card 0 for the output (#120). pw-reserve and pgrep are replaced by scripts, so no sound card of the computer is reserved (Linux only):
	if isunix () && ~ismac ()
		playrec ('reset');
		__pr.devs = devs0([3 2 1 4 5]); % HDMI (hw:0,3), USB Interface (hw:1,0), Built-in Audio (hw:0,0), ...
		bin = tempname ();
		mkdir (bin);
		__write (fullfile (bin, 'pgrep'), {'#!/bin/sh', 'exit 0'});
		__write (fullfile (bin, 'pw-reserve'), {'#!/bin/sh', 'echo acquired', 'exec sleep 600'});
		system (sprintf ('chmod +x "%s"/*', bin));
		path0 = getenv ('PATH');
		setenv ('PATH', [bin ':' path0]);
		delete (fullfile (stubs, 'mataa_audio_reserve.m')); % use the real function
		clear mataa_audio_reserve
		rehash ();
		unwind_protect
			r = __reserved_cards ({'I', 'input'});
			__check (isequal (r, 1), sprintf ('reserve: input device by partial name reserves the card of the device with inputs (got %s)', mat2str (r)));
			r = __reserved_cards ({'I', 'output'});
			__check (isequal (r, 0), sprintf ('reserve: output device by partial name reserves the card of the first match (got %s)', mat2str (r)));
			r = __reserved_cards ({'I', 'output'}, {'I', 'input'});
			__check (isequal (sort (r), [0 1]), sprintf ('reserve: output and input on different cards (got %s)', mat2str (r)));
			r = __reserved_cards ({'HDMI', 'input'});
			__check (isequal (r, 0), sprintf ('reserve: no device with inputs matches, the first match is used (got %s)', mat2str (r)));
			r = __reserved_cards ('I');
			__check (isequal (r, 0), sprintf ('reserve: without kind, the first match is used (got %s)', mat2str (r)));
			[~, devs] = mataa_audio_reserve ({'I', 'input'}, {2, 'output'});
			__check (isequal (devs, {'I', 2}), 'reserve: devices are returned without their kinds');
			evalc ('mataa_audio_reserve (''release'');');
			evalc ('r = mataa_audio_reserve (''USB Interface (hw:1,0)'');');
			clear mataa_audio_reserve % as 'clear all', which would also clear the variables of this test
			__check (~isempty (r) && isequal (mataa_audio_reserve (), r), 'reserve: the reservation is remembered after clearing the function');
			evalc ('mataa_audio_reserve (''release'');');
			__check (~mislocked ('mataa_audio_reserve'), 'reserve: not locked in memory after release');
		unwind_protect_cleanup
			evalc ('mataa_audio_reserve (''release'');');
			setenv ('PATH', path0);
			confirm_recursive_rmdir (false, 'local');
			rmdir (bin, 's');
			__write (fullfile (stubs, 'mataa_audio_reserve.m'), reserve_stub);
			clear mataa_audio_reserve
			rehash ();
		end
	end
	playrec ('reset');
	__pr.devs = devs0;

	% default settings ('unknown') -> both unknown, no test:
	evalc ('mataa_settings (''reset'');');
	n = __pr.n_init;
	info = mataa_audio_info ('refresh');
	__check (strcmp (info.input.name, '(UNKNOWN)') && strcmp (info.output.name, '(UNKNOWN)') && __pr.n_init == n, 'no devices selected');

	% audioinfo_skipcheck: device info from PlayRec, standard rates, no test:
	mataa_settings ('audio_InputDeviceName', 'USB');
	mataa_settings ('audio_OutputDeviceName', 'USB');
	mataa_settings ('audioinfo_skipcheck', 1);
	n = __pr.n_init;
	info = mataa_audio_info ('refresh');
	__check (__pr.n_init == n, 'no sample-rate test with audioinfo_skipcheck');
	__check (strcmp (info.input.name, 'USB Interface (hw:1,0)') && info.input.channels == 8 && info.output.channels == 4, 'device info with audioinfo_skipcheck');
	__check (isequal (info.input.sampleRates, [44100 48000 88200 96000 176400 192000]), 'standard rates with audioinfo_skipcheck');
	mataa_settings ('audioinfo_skipcheck', 0);

	% invalid input:
	try
		mataa_audio_info ('nonsense');
		ok = false;
	catch
		ok = true;
	end
	__check (ok, 'invalid input is an error');

	% mataa_audio_init finds the devices by name:
	__pr.init = false;
	__check (mataa_audio_init (48000, 'HDMI', 'Built-in', 2, 2), 'mataa_audio_init with device names');
	__check (isequal (__pr.state(1:3), {48000, 2, 0}), 'mataa_audio_init uses the matching device IDs');
	__pr.init = false;
	try
		mataa_audio_init (48000, 'no such device', 'Built-in', 2, 2);
		ok = false;
	catch err
		ok = ~isempty (strfind (err.message, 'found no PlayRec device'));
	end
	__check (ok, 'mataa_audio_init with an unknown device name');
	__pr.init = false;
	__check (mataa_audio_init (48000, 'default', 'default', 2, 2) && isequal (__pr.state(1:3), {48000, 4, 4}), 'full device name is preferred over a partial match (default, not sysdefault)');
	__pr.init = false;

	% input only (no output device, getPlayMaxChannel = -1):
	__check (mataa_audio_init (48000, -1, 'default', 0, 2), 'mataa_audio_init for input only');
	__check (isequal (__pr.state(1:3), {48000, -1, 4}), 'input-only device IDs');
	n_init = __pr.n_init;
	__check (mataa_audio_init (48000, -1, 'default', 0, 2) && __pr.n_init == n_init, 'input-only initialisation reused');
	__pr.init = false;
unwind_protect_cleanup
	rmpath (stubs);
	warning (w);
	setenv ('HOME', home0);
	confirm_recursive_rmdir (false, 'local');
	rmdir (stubs, 's');
	rmdir (home, 's');
	clear -global __pr __reserve_args
	clear mataa_audio_info % forget the test results for the test devices
end

disp ('mataa_test_audio_info_playrec: all checks passed.');

function __write (file, lines)
fid = fopen (file, 'wt');
fprintf (fid, '%s\n', lines{:});
fclose (fid);

function r = __reserved_cards (varargin)
% cards reserved by the real mataa_audio_reserve for the given devices (released again)
evalc ('r = mataa_audio_reserve (varargin{:});');
evalc ('mataa_audio_reserve (''release'');');

function __check (cond, msg)
if ~cond
	error (sprintf ('mataa_test_audio_info_playrec: %s.', msg));
end
