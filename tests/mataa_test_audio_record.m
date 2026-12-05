function mataa_test_audio_record

% function mataa_test_audio_record
%
% DESCRIPTION:
% Tests mataa_audio_record_open, mataa_audio_record and mataa_measure_signal_response_external without audio hardware (issues #112, #114). PlayRec and the user prompt (input) are replaced by test functions: the PlayRec stub has one output device and two input devices, logs each initialisation, and records from a signal that stands for an external player. Checks:
% - mataa_audio_record_open: PlayRec opened for capture only (play device -1) on the input device from the settings, with 1024 frames per buffer (with PipeWire, 0 runs at about half the sample rate); no new initialisation if PlayRec is already open like this; a new initialisation after a change of the sample rate or of audio_InputDeviceName (it kept recording from the old device, #112); errors for audio_IO_method other than PlayRec, for no input device and for an unknown input device; a hint to mataa_audio_reserve ('release') if PlayRec cannot open the device while MATAA has reserved a sound card (mataa_audio_reserve is replaced by a test function).
% - mataa_audio_record: samples of the source, as double, one column per channel, with the time vector; an error (no hang) if the input delivers no samples.
% - mataa_measure_signal_response_external: the recording of a stimulus file played with a delay is aligned with the stimulus, DUT input = file stimulus, DUT output = recorded signal, units 'FS', X0_RMS; the clipping prompt.
% The test uses a temporary HOME directory, so the user's settings file is not touched (Linux and macOS only).
%
% EXAMPLE:
%   addpath /path/to/mataa/tests
%   mataa_test_audio_record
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
	disp ('mataa_test_audio_record: skipped on Windows.');
	return
end

global __init __n_init __src __finished __answers __init_fail __reserved
home0 = getenv ('HOME');
home = tempname ();
mkdir (home);
setenv ('HOME', home);
stubs = tempname ();
mkdir (stubs);
__write (fullfile (stubs, 'playrec.m'), {
	'function out = playrec (cmd, varargin)'
	'global __init __n_init __src __finished __init_fail'
	'persistent rec'
	'out = [];'
	'switch cmd'
	'	case ''getDevices'''
	'		out = struct (''deviceID'', {0, 1, 2}, ''name'', {''TEST OUT'', ''TEST IN A'', ''TEST IN B''}, ''hostAPI'', ''ALSA'', ''defaultSampleRate'', 48000, ''inputChans'', {0, 2, 2}, ''outputChans'', {2, 0, 0});'
	'	case ''init'''
	'		if ~isempty (__init_fail) && __init_fail, error (''playrec: Init failed to open PortAudio stream''); end'
	'		__init = varargin; __n_init = __n_init + 1;'
	'	case ''isInitialised'''
	'		out = ~isempty (__init);'
	'	case ''reset'''
	'		__init = {};'
	'	case ''getSampleRate'''
	'		out = __init{1};'
	'	case ''getPlayDevice'''
	'		out = __init{2};'
	'	case ''getRecDevice'''
	'		out = __init{3};'
	'	case ''getRecMaxChannel'''
	'		out = __init{5};'
	'	case ''getFramesPerBuffer'''
	'		out = __init{6};'
	'	case ''rec'' % record n samples of the channels from the source (the external player starts with the recording)'
	'		n = varargin{1}; ch = varargin{2};'
	'		x = [__src ; zeros(max (0, n - rows (__src)), columns (__src))];'
	'		rec = single (x(1:n, ch));'
	'		out = 1;'
	'	case ''isFinished'''
	'		out = __finished;'
	'	case ''getRec'''
	'		out = rec;'
	'end'});
__write (fullfile (stubs, 'input.m'), {
	'function a = input (prompt, varargin)'
	'global __answers'
	'if isempty (__answers), a = ''''; return, end % ENTER'
	'a = __answers{1};'
	'__answers(1) = [];'});
__write (fullfile (stubs, 'mataa_audio_reserve.m'), {
	'function [reserved, devs] = mataa_audio_reserve (varargin)'
	'global __reserved'
	'reserved = __reserved;'
	'global __reserve_args'
	'__reserve_args = varargin;'
	'devs = varargin;'
	'for k = 1:numel (devs), if iscell (devs{k}), devs{k} = devs{k}{1}; end, end % {dev, kind} (#120)'});
__reserved = zeros (1,0);
w = warning ('off', 'all');
addpath (stubs);
wav = [tempname() '.wav'];
unwind_protect
	evalc ('mataa_settings (''reset'');');
	mataa_settings ('audio_IO_method', 'PlayRec');
	mataa_settings ('audio_InputDeviceName', 'TEST IN A');
	mataa_settings ('channel_DUT', 1);
	fs = 48000;
	__init = {}; __n_init = 0; __finished = true; __answers = {};

	% mataa_audio_record_open: capture only, input device from the settings, 1024 frames per buffer:
	mataa_audio_record_open (fs, [1 2]);
	__check (__n_init == 1 && isequal (cell2mat (__init), [fs -1 1 1 2 1024]), sprintf ('record_open: init (got %s)', mat2str (cell2mat (__init))));
	% already open like this: no new initialisation (also with fewer channels):
	mataa_audio_record_open (fs, [1 2]);
	mataa_audio_record_open (fs, 1);
	__check (__n_init == 1, 'record_open: no new initialisation if already open');
	% other sample rate:
	mataa_audio_record_open (96000, 1);
	__check (__n_init == 2 && __init{1} == 96000, 'record_open: new initialisation for another sample rate');
	% other input device (#112):
	mataa_settings ('audio_InputDeviceName', 'TEST IN B');
	mataa_audio_record_open (96000, 1);
	__check (__n_init == 3 && __init{3} == 2, sprintf ('record_open: new initialisation after a change of audio_InputDeviceName (rec device %i)', __init{3}));
	% numeric device ID:
	mataa_settings ('audio_InputDeviceName', 1);
	mataa_audio_record_open (96000, 1);
	__check (__n_init == 4 && __init{3} == 1, 'record_open: numeric input device ID');
	% errors:
	mataa_settings ('audio_InputDeviceName', 'NO SUCH DEVICE');
	__check (__error_contains ('mataa_audio_record_open (48000, 1);', 'no PlayRec capture device matches'), 'record_open: unknown input device');
	mataa_settings ('audio_InputDeviceName', '');
	__check (__error_contains ('mataa_audio_record_open (48000, 1);', 'audio_InputDeviceName'), 'record_open: no input device');
	mataa_settings ('audio_InputDeviceName', 'TEST OUT');
	__check (__error_contains ('mataa_audio_record_open (48000, 1);', 'no PlayRec capture device matches'), 'record_open: output-only device is not a capture device');
	mataa_settings ('audio_InputDeviceName', 'TEST IN A');
	mataa_settings ('audio_IO_method', 'TestTone');
	__check (__error_contains ('mataa_audio_record_open (48000, 1);', 'audio_IO_method'), 'record_open: audio_IO_method other than PlayRec');
	mataa_settings ('audio_IO_method', 'PlayRec');
	% PlayRec cannot open the device while MATAA has reserved a sound card: the error says so (hardware test session #118: a PipeWire device on the reserved card); without reserved cards, the PlayRec error as it is:
	playrec ('reset'); __init_fail = true; __reserved = 1;
	__check (__error_contains ('mataa_audio_record_open (48000, 1);', 'mataa_audio_reserve (''release'')'), 'record_open: hint for a reserved card if PlayRec cannot open the device');
	__reserved = zeros (1,0);
	__check (__error_contains ('mataa_audio_record_open (48000, 1);', 'Init failed') && ~__error_contains ('mataa_audio_record_open (48000, 1);', 'reserve'), 'record_open: PlayRec error without reserved cards');
	__init_fail = false;

	% mataa_audio_record: samples of the source as double, one column per channel:
	__src = [(1:4800)' -(1:4800)'] / 8192;
	[y, t] = mataa_audio_record (fs, 0.05, [2 1]);
	__check (isa (y, 'double') && isequal (size (y), [2400 2]) && isequal (y, [__src(1:2400,2) __src(1:2400,1)]), 'audio_record: samples, channels and class');
	__check (numel (t) == 2400 && t(1) == 0 && abs (t(end) - 2399/fs) < 1e-12, 'audio_record: time vector');
	% no samples from the input: error after the timeout (T + 5 s), no hang:
	__finished = false;
	t0 = tic;
	__check (__error_contains ('mataa_audio_record (48000, 0.01, 1);', 'no audio data'), 'audio_record: error if the input delivers no samples');
	__check (toc (t0) < 10, 'audio_record: timeout if the input delivers no samples');
	__finished = true;

	% mataa_measure_signal_response_external: sweep in a file with lead-in 0.05 s and trail 0.02 s, played 1000 samples after the start of the recording, with gain 0.5:
	x = 0.5 * mataa_signal_generator ('sweep', fs, 0.2, [50 20000]); x = x(:);
	mataa_stimulus_wav_write (x, fs, wav, 0.05, 0.02);
	s = mataa_stimulus_wav_read (wav);
	D = 1000;
	__src = [zeros(D,1) ; 0.5*s ; zeros(fs,1)];
	evalc ('[dut_out, dut_in, t, uout, uin, X0_RMS] = mataa_measure_signal_response_external (wav, 0.1);');
	__check (strcmp (uout{1}, 'FS') && strcmp (uin{1}, 'FS') && numel (t) == numel (dut_out) && numel (dut_in) == numel (dut_out) && numel (dut_in) == numel (s), 'external: units and lengths');
	% the aligner starts the window at the beginning of the impulse (a few ms before the peak, see mataa_signal_align_stimulus), so the DUT output is delayed by a few samples relative to the DUT input:
	e = arrayfun (@(L) max (abs (dut_out(L+1:end) - 0.5*dut_in(1:end-L))), 0:100);
	[e_min, L] = min (e); L = L - 1;
	__check (e_min < 1e-4, sprintf ('external: DUT output = 0.5 * DUT input, delayed by %i samples (max. deviation %g)', L, e_min));
	__check (abs (X0_RMS - sqrt (mean (x.^2))) < 1e-3, sprintf ('external: X0_RMS %g, expected %g', X0_RMS, sqrt (mean (x.^2))));
	% clipping: ask whether to repeat; 'N' keeps the recording:
	__src = [zeros(D,1) ; 2*s ; zeros(fs,1)];
	__answers = {'', 'N'}; % ENTER to start, then N
	out = evalc ('dut_out = mataa_measure_signal_response_external (wav, 0.1);');
	__check (~isempty (strfind (out, 'may be clipped')) && isempty (__answers), 'external: clipping is reported and the user is asked');
unwind_protect_cleanup
	rmpath (stubs);
	warning (w);
	setenv ('HOME', home0);
	confirm_recursive_rmdir (false, 'local');
	rmdir (stubs, 's');
	rmdir (home, 's');
	if exist (wav, 'file')
		delete (wav);
	end
	clear -global __init __n_init __src __finished __answers __init_fail __reserved
end

disp ('mataa_test_audio_record: all checks passed.');

function ok = __error_contains (cmd, txt)
% true if evaluating cmd gives an error whose message contains txt (cmd is evaluated here: no variables of the caller)
try
	evalc (cmd);
	ok = false;
catch err
	ok = ~isempty (strfind (err.message, txt));
end

function __write (file, lines)
fid = fopen (file, 'wt');
fprintf (fid, '%s\n', lines{:});
fclose (fid);

function __check (cond, msg)
if ~cond
	error (sprintf ('mataa_test_audio_record: %s.', msg));
end
