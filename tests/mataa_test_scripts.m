function mataa_test_scripts

% function mataa_test_scripts
%
% DESCRIPTION:
% Runs the processing scripts mataa_acoustic_process and mataa_impedance_process with synthetic measurement data (issue #56). The file dialogs (uigetfile, uiputfile) and the user prompts (input) are replaced by test functions. Checks that the exported files are written to the chosen folder, that the step-response file contains the step response, and that the exported impulse response keeps the time values of the measurement. Plots are drawn into invisible figures.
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

function __write (file, lines)
fid = fopen (file, 'wt');
fprintf (fid, '%s\n', lines{:});
fclose (fid);

function __check (cond, msg)
if ~cond
	error (sprintf ('mataa_test_scripts: %s.', msg));
end
