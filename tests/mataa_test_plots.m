function mataa_test_plots

% function mataa_test_plots
%
% DESCRIPTION:
% Tests plot helpers (issues #55, #66): dB scale of mataa_plot_ETC_dB, size checks in mataa_plot_one and mataa_plot_two, the x-axis label of a single plot in mataa_plot_two, the EPS output of mataa_plot_save, and that mataa_plot_HD does not change the default axes position of later plots. Plots are drawn into invisible figures.
%
% EXAMPLE:
% > addpath /path/to/mataa/tests
% > mataa_test_plots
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
vis = get (0, 'defaultfigurevisible');
set (0, 'defaultfigurevisible', 'off');
unwind_protect
	% --- ETC in dB (#55):
	etc = [1 ; 0.1 ; 0.01];
	mataa_plot_ETC_dB (etc, [0 1 2]/1000);
	y = get (get (gca, 'children'), 'ydata');
	__check (max (abs (y(:) - [0 ; -20 ; -40])) < 1e-9, 'plot_ETC_dB: 20*log10');

	% --- size checks (#66):
	__check (__fails (@() mataa_plot_one (1:3, 1:4, [], '', '', ''), 'does not agree'), 'plot_one: size check');
	__check (__fails (@() mataa_plot_two (1:3, 1:3, 1:4, [], '', '', '', ''), 'does not agree'), 'plot_two: size check y2');
	__check (__fails (@() mataa_plot_two (1:3, 1:4, 1:3, [], '', '', '', ''), 'does not agree'), 'plot_two: size check y1');

	% --- single plot keeps its x label (#66):
	h = mataa_plot_two (1:3, 1:3, [], [], 'title', 'x label', 'y label', '');
	__check (strcmp (get (get (h(1), 'xlabel'), 'string'), 'x label'), 'plot_two: x label of a single plot');

	% --- EPS output (#66):
	file = [tempname() '.eps'];
	evalc ('mataa_plot_save (file);');
	__check (exist (file, 'file') == 2, 'plot_save: file written');
	fid = fopen (file, 'r'); head = fread (fid, 1024, 'uchar=>char')'; fclose (fid);
	delete (file);
	% EPS: 'EPSF' in the PostScript header (which may follow a binary preview header); plain PostScript (-dpsc) has no 'EPSF':
	head_txt = head; head_txt(head_txt < 32 | head_txt > 126) = '.';
	__check (~isempty (strfind (head, 'EPSF')), sprintf ('plot_save: EPS file (file starts with: %s)', head_txt(1:min(80,end))));

	% --- plot_HD leaves the root default axes position unchanged (#66):
	p0 = get (0, 'defaultaxesposition');
	mataa_plot_HD ([1 0.01 0.001]);
	__check (isequal (get (0, 'defaultaxesposition'), p0), 'plot_HD: default axes position unchanged');
	__check (__fails (@() mataa_plot_HD (1), 'at least the fundamental'), 'plot_HD: clear error for kn without harmonics');
unwind_protect_cleanup
	close all
	set (0, 'defaultfigurevisible', vis);
end

disp ('mataa_test_plots: all checks passed.');

function failed = __fails (fun, msg)
% true if fun fails with an error message that contains msg
try
	fun ();
	failed = false;
catch err
	failed = ~isempty (strfind (err.message, msg));
end

function __check (cond, msg)
if ~cond
	error (sprintf ('mataa_test_plots: %s.', msg));
end
