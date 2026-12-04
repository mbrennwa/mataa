function mataa_test_scripts

% function mataa_test_scripts
%
% DESCRIPTION:
% Runs the processing scripts mataa_acoustic_process and mataa_impedance_process with synthetic measurement data (issue #56). The file dialogs (uigetfile, uiputfile) and the user prompts (input) are replaced by test functions. Checks that the exported files are written to the chosen folder, that the step-response file contains the step response, and that the exported impulse response keeps the time values of the measurement. Plots are drawn into invisible figures. Also (#110): the measurement scripts mataa_acoustic_measure, mataa_electronic_measure and mataa_impedance_measure with recording test functions for the measurement functions (calibration prompts and defaults, DUT/REF order with loopback, defaults, plot colour).
%
% EXAMPLE:
%   addpath /path/to/mataa/tests
%   mataa_test_scripts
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
root = fileparts (script_dir);
addpath (fullfile (root, 'mataa_tools'));
addpath (fullfile (root, 'mataa_scripts'));
more ('off');

global __answers __dir
tmp = tempname ();
mkdir (tmp);
__dir = fullfile (tmp, 'chosen folder');
mkdir (__dir);
stubs = fullfile (tmp, 'stubs');
mkdir (stubs);
__write (fullfile (stubs, 'input.m'), {
	'function a = input (prompt, varargin)'
	'global __answers'
	'a = __answers{1};'
	'__answers(1) = [];'});
__write (fullfile (stubs, 'uigetfile.m'), {
	'function [fn,fp] = uigetfile (varargin)'
	'global __dir'
	'fn = ''data.mat''; fp = [__dir filesep];'});
__write (fullfile (stubs, 'uiputfile.m'), {
	'function [fn,fp] = uiputfile (pattern, varargin)'
	'global __dir'
	'persistent n'
	'if isempty (n), n = 0; end'
	'n = n + 1;'
	'fn = sprintf (''out%i%s'', n, pattern(2:end)); fp = [__dir filesep];'});
addpath (stubs);
vis = get (0, 'defaultfigurevisible');
set (0, 'defaultfigurevisible', 'off');
w = warning ('off', 'all');
cwd = pwd;
cd (tmp); % files written to the current folder by mistake would end up here
unwind_protect
	% --- mataa_acoustic_process:
	fs = 48000;
	t = (0:4799)'/fs;
	h = zeros (size (t));
	h(481:end) = exp (-(0:4319)'/50) .* cos (2*pi*2000*(0:4319)'/fs);
	unit = 'Pa'; U0rms = 1; sig = 'sweep'; Nrepeat = 1;
	save ('-V7', fullfile (__dir, 'data.mat'), 'h', 't', 'fs', 'unit', 'U0rms', 'sig', 'Nrepeat');
	__answers = {[], [], [], 'r', '', 'Y', 'impulse', 'Y', 'step', 'Y', 'spl'};
	evalc ('mataa_acoustic_process');
	__check (isempty (__answers), 'acoustic_process: all prompts answered');
	files = {'out1.TMD', 'out2.TMD', 'out3.FRD'}; % impulse response, step response, SPL
	__check (all (cellfun (@(x) exist (fullfile (__dir, x), 'file') == 2, files)), 'acoustic_process: files written to the chosen folder');
	__check (~any (cellfun (@(x) exist (fullfile (tmp, x), 'file'), files)), 'acoustic_process: no files in the current folder');
	[ti,hi] = mataa_import_TMD (fullfile (__dir, 'out1.TMD'));
	k = find (abs (t - ti(1)) < 1e-9);
	__check (numel (k) == 1 && ti(1) < t(481) && max (abs (hi - detrend (h(k:end)))) < 1e-6, 'acoustic_process: impulse response with the time values of the measurement');
	[ts,s] = mataa_import_TMD (fullfile (__dir, 'out2.TMD'));
	s_ref = mataa_IR_to_SR (hi, ti);
	__check (numel (s) == numel (s_ref) && max (abs (s - s_ref(:))) < 1e-4 && max (abs (s - hi)) > 0.1, 'acoustic_process: step-response file contains the step response');

	% --- mataa_impedance_process:
	f = logspace (1, 4, 200)';
	Zmag = 6 + 10 ./ (1 + ((f-50)/10).^2); Zphase = zeros (size (f));
	save ('-V7', fullfile (__dir, 'data.mat'), 'f', 'Zmag', 'Zphase');
	__answers = {[], [], [], [], 'r', '', 'Y', 'impedance'};
	evalc ('mataa_impedance_process');
	__check (exist (fullfile (__dir, 'out4.FRD'), 'file') == 2 && ~exist (fullfile (tmp, 'out4.FRD'), 'file'), 'impedance_process: file written to the chosen folder');
	% f1, f2 between grid points, interpolation to n points (#110: NA at both ends):
	__answers = {20, 5000, [], 50, 'r', '', 'Y', 'impedance'};
	evalc ('mataa_impedance_process');
	[fi,magi,phasei] = mataa_import_FRD (fullfile (__dir, 'out5.FRD'));
	__check (numel (fi) == 50 && ~any (isna (magi) | isnan (magi)) && ~any (isna (phasei) | isnan (phasei)) && fi(1) >= 20 && fi(end) <= 5000, 'impedance_process: no NA with f1, f2 and n given');

	% --- measurement scripts (#110): calibration file prompts with generic defaults, DUT/REF order with loopback, defaults for empty answers, plot colour. The measurement functions and mataa_settings are replaced by test functions that record their arguments. Each script runs in its own workspace (__run), so no variables are preset.
	global __calls __chan
	stubs2 = fullfile (tmp, 'stubs2');
	mkdir (stubs2);
	__write (fullfile (stubs2, 'mataa_measure_IR.m'), {
		'function [h,t,unit] = mataa_measure_IR (s0, fs, N, latency, loopback, cal, unit_in)'
		'global __calls'
		'__calls{end+1} = struct (''fun'', ''IR'', ''n'', numel (s0), ''fs'', fs, ''loopback'', loopback, ''cal'', {cal}, ''unit'', unit_in);'
		't = (0:4799)''/fs; h = zeros (size (t)); h(481:end) = exp (-(0:4319)''/50) .* cos (2*pi*2000*(0:4319)''/fs); unit = ''Pa'';'});
	__write (fullfile (stubs2, 'mataa_measure_impedance.m'), {
		'function [Zmag,Zphase,f] = mataa_measure_impedance (fL, fH, R0, fs, res, cal, amplitude, unit)'
		'global __calls'
		'__calls{end+1} = struct (''fun'', ''Z'', ''fs'', fs, ''R0'', R0, ''cal'', {cal}, ''amplitude'', amplitude, ''unit'', unit);'
		'f = logspace (log10 (fL), log10 (fH), 50)''; Zmag = 6 + 0*f; Zphase = 0*f;'});
	__write (fullfile (stubs2, 'mataa_settings.m'), {
		'function v = mataa_settings (field, varargin)'
		'global __chan'
		'switch field'
		'	case ''channel_DUT'''
		'		v = __chan(1);'
		'	case ''channel_REF'''
		'		v = __chan(2);'
		'	otherwise'
		'		v = [];'
		'end'});
	addpath (stubs2);
	unwind_protect
		% acoustic, sweep, loopback, DUT on channel 2 and REF on channel 1, default cal files, colour 'R':
		__chan = [2 1]; __calls = {};
		__answers = {[], 'S', [], 100, 10000, 0.5, [], 'Y', '', '', [], [], 'R', '', 'N'};
		v = __run ('mataa_acoustic_measure');
		c = __calls{1};
		__check (isempty (__answers) && numel (__calls) == 1 && c.loopback == 1 && isequal (c.cal, {'GENERIC_CHAIN_ACOUSTIC.txt', 'GENERIC_CHAIN_DIRECT.txt'}), 'acoustic_measure: loopback, cal files in the order DUT, REF (generic defaults)');
		__check (c.fs == 44100 && c.n == 44100 && strcmp (c.unit, 'V') && strcmp (v.col, 'r'), 'acoustic_measure: default fs and T = 1 s, colour R -> r');

		% electronic, MLS with the default order, no loopback, cal file typed in, invalid colour:
		__chan = [1 2]; __calls = {};
		__answers = {[], 'M', [], 0.5, [], 'n', 'MY_CHAIN.txt', [], 'q', '', 'N'};
		v = __run ('mataa_electronic_measure');
		c = __calls{1};
		__check (isempty (__answers) && c.loopback == 0 && strcmp (c.cal, 'MY_CHAIN.txt') && c.n == 2^16-1 && strcmp (v.col, 'r'), 'electronic_measure: MLS default n = 16, cal file typed in, invalid colour -> r');

		% impedance, default cal file:
		__calls = {};
		__answers = {[], 20, 1000, 0.5, 8, [], 'g', '', '', 'N'};
		v = __run ('mataa_impedance_measure');
		c = __calls{1};
		__check (isempty (__answers) && strcmp (c.cal, 'GENERIC_CHAIN_DIRECT.txt') && abs (c.amplitude - 0.5*sqrt(2)) < 1e-12 && strcmp (c.unit, 'V') && c.R0 == 8 && strcmp (v.col, 'g'), 'impedance_measure: default cal file, amplitude, colour');
	unwind_protect_cleanup
		rmpath (stubs2);
		clear -global __calls __chan
	end
unwind_protect_cleanup
	cd (cwd);
	rmpath (stubs);
	warning (w);
	close all
	set (0, 'defaultfigurevisible', vis);
	confirm_recursive_rmdir (false, 'local');
	rmdir (tmp, 's');
	clear -global __answers __dir
end

disp ('mataa_test_scripts: all checks passed.');

function v = __run (script)
% run a script in a clean workspace (no preset variables); returns its variables as a struct
evalc (script);
clear script
v = struct ();
for n = who ()'
	if ~strcmp (n{1}, 'v')
		v.(n{1}) = eval (n{1}); % names from who (), not data
	end
end

function __write (file, lines)
fid = fopen (file, 'wt');
fprintf (fid, '%s\n', lines{:});
fclose (fid);

function __check (cond, msg)
if ~cond
	error (sprintf ('mataa_test_scripts: %s.', msg));
end
