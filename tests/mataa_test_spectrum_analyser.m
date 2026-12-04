function mataa_test_spectrum_analyser

% function mataa_test_spectrum_analyser
%
% DESCRIPTION:
% Tests mataa_spectrum_analyser without audio hardware (issue #57). PlayRec and its initialisation are replaced by test functions: the "audio interface" delivers a continuous sine in two input channels and closes the figure after a number of blocks. Checks the RMS amplitude of the sine in the returned spectrum, the plotted levels and the axis labels (dB-FS, dB-V, dB-SPL), with and without cal data (sensitivities and a transfer function), and with averaging; that the analyser stops by itself after the measuring time T; that PlayRec is initialised for input only (through mataa_audio_record_open, with 1024 frames per buffer, #112) and that an empty input device setting gives an error; and that the analyser stops with an error (instead of hanging) if the input delivers no samples. The test uses a temporary HOME directory, so the user's settings file is not touched (Linux and macOS only). Plots are drawn into invisible figures.
%
% EXAMPLE:
%   addpath /path/to/mataa/tests
%   mataa_test_spectrum_analyser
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
	disp ('mataa_test_spectrum_analyser: skipped on Windows.');
	return
end

global __sine __n_rec __n_stop __finished __init_args __plot
fs = 48000; N_len = 1024; fftSize = 2*N_len;
f0 = 100 * fs/fftSize; % on an FFT frequency
__sine = [fs, f0, 0.5, 0.25]; % fs, frequency, amplitudes in the two channels

home0 = getenv ('HOME');
home = tempname ();
mkdir (home);
setenv ('HOME', home);
stubs = tempname ();
mkdir (stubs);
__write (fullfile (stubs, 'playrec.m'), {
	'function out = playrec (cmd, varargin)'
	'global __sine __n_rec __n_stop __finished __plot __init_args'
	'persistent n_samples page'
	'out = 0;'
	'switch cmd'
	'	case ''getDevices'''
	'		out = struct (''deviceID'', {0, 1}, ''name'', {''TEST OUT'', ''TEST IN''}, ''hostAPI'', ''ALSA'', ''defaultSampleRate'', 48000, ''inputChans'', {0, 2}, ''outputChans'', {2, 0});'
	'	case ''init'''
	'		__init_args = varargin;'
	'	case ''isInitialised'''
	'		out = ~isempty (__init_args);'
	'	case ''reset'''
	'		__init_args = {};'
	'	case ''getSampleRate'''
	'		out = __init_args{1};'
	'	case ''getPlayDevice'''
	'		out = __init_args{2};'
	'	case ''getRecDevice'''
	'		out = __init_args{3};'
	'	case ''getRecMaxChannel'''
	'		out = __init_args{5};'
	'	case ''getFramesPerBuffer'''
	'		out = __init_args{6};'
	'	case ''rec'''
	'		if isempty (page), page = 0; end'
	'		page = page + 1; out = page;'
	'		n_samples = varargin{1};'
	'	case ''isFinished'''
	'		out = __finished;'
	'	case ''getRec'''
	'		n0 = __n_rec * n_samples;'
	'		t = (n0 + (0:n_samples-1))'' / __sine(1);'
	'		out = sin (2*pi*__sine(2)*t) * __sine(3:4);'
	'		__n_rec = __n_rec + 1;'
	'		if __n_rec >= __n_stop'
	'			ax = findobj (gcf, ''type'', ''axes'', ''xscale'', ''log'');'
	'			__plot = {get(get(ax,''ylabel''),''string''), get(flipud(findobj(ax,''type'',''line'')),''YData'')};'
	'			close all'
	'		end'
	'end'});
w = warning ('off', 'all');
vis = get (0, 'defaultfigurevisible');
set (0, 'defaultfigurevisible', 'off');
addpath (stubs);
unwind_protect
	evalc ('mataa_settings (''reset'');');
	mataa_settings ('audio_IO_method', 'PlayRec');
	mataa_settings ('audio_InputDeviceName', 'TEST IN');
	__init_args = {};

	% without cal data:
	__n_rec = 0; __n_stop = 4; __finished = true;
	evalc ('[A,f,unit] = mataa_spectrum_analyser ([1 2], fs, N_len);');
	% through mataa_audio_record_open (#112): input only (play device -1) on the input device from the settings, 1024 frames per buffer (with PipeWire, 0 runs at about half the sample rate):
	__check (isequal (__init_args{2}, -1) && __init_args{3} == 1 && __init_args{5} == 2 && __init_args{6} == 1024, sprintf ('PlayRec initialised for input only, 1024 frames per buffer (got %s)', mat2str (cell2mat (__init_args))));
	[~,k] = min (abs (f - f0));
	__check (strcmp (unit, 'FS') && isequal (size (A), [fftSize/2 2]), 'output size and unit without cal');
	__check (max (abs (A(k,:) - [0.5 0.25]/sqrt(2))) < 1e-3, sprintf ('RMS amplitudes without cal (got %s)', mat2str (A(k,:), 4)));
	[~,kmax] = max (A);
	__check (all (kmax == k), 'peak at the sine frequency');
	% plot (shows the previous block, buffer already full): AES17 dB-FS, a sine with amplitude a FS shows 20*log10(a) dB-FS:
	L = [__plot{2}{1}(k) __plot{2}{2}(k)];
	__check (strcmp (__plot{1}, 'Level (dB-FS)'), sprintf ('axis label without cal (got <%s>)', __plot{1}));
	__check (max (abs (L - 20*log10 ([0.5 0.25]))) < 0.01, sprintf ('levels in dB-FS (got %s)', mat2str (L, 4)));

	% with cal data (direct connection): ADC 0.7/V, wire 1 V/V -> 1 V RMS gives 0 dB-V:
	cv.ADC.name = 'test ADC'; cv.ADC.sensitivity = 0.7; cv.ADC.sensitivity_unit = '1/V';
	cv.SENSOR.name = 'wire'; cv.SENSOR.sensitivity = 1; cv.SENSOR.sensitivity_unit = 'V/V';
	__n_rec = 0; __n_stop = 4;
	evalc ('[A,f,unit] = mataa_spectrum_analyser ([1 2], fs, N_len, 1, cv);');
	L = [__plot{2}{1}(k) __plot{2}{2}(k)];
	__check (strcmp (unit, 'V') && strcmp (__plot{1}, 'Level (dB-V)'), sprintf ('unit and axis label with cal in V (got %s, <%s>)', unit, __plot{1}));
	__check (max (abs (L - 20*log10 ([0.5 0.25]/0.7/sqrt(2)))) < 0.01, sprintf ('levels in dB-V (got %s)', mat2str (L, 4)));

	% with cal data: ADC 2/V, microphone 0.01 V/Pa with +6.02 dB transfer gain (factor 2) -> amplitude / (2 * 0.01 * 2) in Pa:
	c.ADC.name = 'test ADC'; c.ADC.sensitivity = 2; c.ADC.sensitivity_unit = '1/V';
	c.SENSOR.name = 'test mic'; c.SENSOR.sensitivity = 0.01; c.SENSOR.sensitivity_unit = 'V/Pa';
	c.SENSOR.transfer.f = [10 ; 20000]; c.SENSOR.transfer.gain = 20*log10 (2) * [1 ; 1];
	__n_rec = 0; __n_stop = 4;
	evalc ('[A,f,unit] = mataa_spectrum_analyser ([1 2], fs, N_len, 3, c);');
	__check (strcmp (unit, 'Pa') && strcmp (__plot{1}, 'Level (dB-SPL)'), sprintf ('unit and axis label with cal in Pa (got %s, <%s>)', unit, __plot{1}));
	__check (max (abs (A(k,:) ./ ([0.5 0.25] / 0.04 / sqrt(2)) - 1)) < 1e-3, sprintf ('RMS amplitudes with cal and averaging (got %s Pa)', mat2str (A(k,:), 4)));

	% measuring time T: stops by itself after 6 blocks, figure stays open; the average of many spectra contains no spectrum from the partly empty first buffer:
	__n_rec = 0; __n_stop = Inf;
	evalc ('[A,f,unit] = mataa_spectrum_analyser ([1 2], fs, N_len, 100, [], 5.5*N_len/fs);');
	__check (__n_rec == 6, sprintf ('stop after the measuring time T (got %d blocks)', __n_rec));
	__check (~isempty (get (0, 'children')), 'figure stays open after the measuring time T');
	__check (max (abs (A(k,:) - [0.5 0.25]/sqrt(2))) < 1e-3, sprintf ('RMS amplitudes with T and averaging (got %s)', mat2str (A(k,:), 4)));
	close all

	% input delivers no samples: error after a timeout, no hang:
	__n_rec = 0; __n_stop = 4; __finished = false;
	t0 = tic;
	try
		evalc ('mataa_spectrum_analyser (1, fs, N_len);');
		err = '';
	catch e
		err = e.message;
	end
	__check (~isempty (strfind (err, 'no audio data')), sprintf ('error if the input delivers no samples (got <%s>)', err));
	__check (toc (t0) < 10, 'timeout if the input delivers no samples');

	% no input device set: error (it was device 0, #112):
	mataa_settings ('audio_InputDeviceName', '');
	try
		evalc ('mataa_spectrum_analyser (1, fs, N_len);');
		err = '';
	catch e
		err = e.message;
	end
	__check (~isempty (strfind (err, 'audio_InputDeviceName')), sprintf ('error without input device (got <%s>)', err));
unwind_protect_cleanup
	rmpath (stubs);
	warning (w);
	close all
	set (0, 'defaultfigurevisible', vis);
	setenv ('HOME', home0);
	confirm_recursive_rmdir (false, 'local');
	rmdir (stubs, 's');
	rmdir (home, 's');
	clear -global __sine __n_rec __n_stop __finished __init_args __plot
end

disp ('mataa_test_spectrum_analyser: all checks passed.');

function __write (file, lines)
fid = fopen (file, 'wt');
fprintf (fid, '%s\n', lines{:});
fclose (fid);

function __check (cond, msg)
if ~cond
	error (sprintf ('mataa_test_spectrum_analyser: %s.', msg));
end
