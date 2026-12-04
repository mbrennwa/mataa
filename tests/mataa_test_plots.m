function mataa_test_plots

% function mataa_test_plots
%
% DESCRIPTION:
% Tests plot helpers (issues #55, #66): dB scale of mataa_plot_ETC_dB, size checks in mataa_plot_one and mataa_plot_two, the x-axis label of a single plot in mataa_plot_two, that mataa_plot_save asks for EPS output, and that mataa_plot_HD does not change the default axes position of later plots. Plots are drawn into invisible figures. Also (#114): waterfall plots of CSD and TBES data (slices, floor of the plot) and the impedance plot.
%
% EXAMPLE:
%   addpath /path/to/mataa/tests
%   mataa_test_plots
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

	% --- EPS output (#66): mataa_plot_save must ask print for EPS (-depsc), not PostScript (-dpsc). print is replaced by a test function that records its arguments (the content of the file written by print depends on the installed Ghostscript version).
	global __print_args
	stubs = tempname ();
	mkdir (stubs);
	fid = fopen (fullfile (stubs, 'print.m'), 'wt');
	fprintf (fid, 'function print (varargin)\nglobal __print_args\n__print_args = varargin;\n');
	fclose (fid);
	addpath (stubs);
	w = warning ('off', 'Octave:shadowed-function');
	unwind_protect
		mataa_plot_save (fullfile (tempdir (), 'mataa_test_plot'));
	unwind_protect_cleanup
		rmpath (stubs);
		warning (w);
		confirm_recursive_rmdir (false, 'local');
		rmdir (stubs, 's');
	end
	__check (any (strcmp (__print_args, '-depsc')), 'plot_save: EPS device (-depsc)');
	__check (any (cellfun (@(x) ~isempty (regexp (x, '\.eps$', 'once')), __print_args)), 'plot_save: .eps extension');
	clear -global __print_args

	% --- plot_HD leaves the root default axes position unchanged (#66):
	p0 = get (0, 'defaultaxesposition');
	mataa_plot_HD ([1 0.01 0.001]);
	__check (isequal (get (0, 'defaultaxesposition'), p0), 'plot_HD: default axes position unchanged');
	__check (__fails (@() mataa_plot_HD (1), 'at least the fundamental'), 'plot_HD: clear error for kn without harmonics');

	% --- waterfall plots (#59, #94, #114): one slice per time value (CSD) or frequency (TBES), clamped to the floor of the plot:
	[h,t] = mataa_IR_demo ('FE108');
	% (the whole FE108 impulse response, 317 samples)
	close all
	[spl,f,d] = mataa_IR_to_CSD (h, t, linspace (0, 0.003, 10), 1/12);
	mataa_plot_CSDt (spl, f, d, 40);
	z = __zdata (findobj (gcf, 'type', 'patch'));
	__check (numel (findobj (gcf, 'type', 'patch')) == 10 && min (z) >= -40 - 1e-9 && max (z) <= 1e-9, 'plot_CSDt: 10 slices within 0 ... -40 dB');
	% CSD units: default FS (dB-FS); with the unit of the impulse response (Pa): dB-SPL, levels shifted by the difference of the references, unit in the axis label:
	[spl0,~,~,u0] = mataa_IR_to_CSD (h, t, linspace (0, 0.003, 10), 1/12);
	[spl1,~,~,u1] = mataa_IR_to_CSD (h, t, linspace (0, 0.003, 10), 1/12, 'Pa');
	__check (strcmp (u0, 'dB-FS') && strcmp (u1, 'dB-SPL') && max (abs (spl1 - spl0 - 20*log10 (sqrt(0.5)/20E-6))) < 1e-9, sprintf ('IR_to_CSD: units dB-FS and dB-SPL (got %s, %s)', u0, u1));
	close all
	mataa_plot_CSDt (spl1, f, d, 40, '', '', u1);
	__check (strcmp (get (get (gca, 'zlabel'), 'string'), 'Level (dB-SPL)'), 'plot_CSDt: dB unit in the axis label');
	% frequency response plot: dB unit in the axis label, generic label without it:
	close all
	[mag,phase,ff,um] = mataa_IR_to_FR (h, t, [], 'Pa');
	mataa_plot_FR (mag, phase, ff, '', [], 0, um);
	labs = arrayfun (@(a) get (get (a, 'ylabel'), 'string'), findobj (gcf, 'type', 'axes'), 'UniformOutput', false);
	__check (any (strcmp (labs, 'Magnitude (dB-SPL)')), 'plot_FR: dB unit in the axis label');
	close all
	mataa_plot_FR (mag, phase, ff);
	labs = arrayfun (@(a) get (get (a, 'ylabel'), 'string'), findobj (gcf, 'type', 'axes'), 'UniformOutput', false);
	__check (any (strcmp (labs, 'Magnitude (dB)')), 'plot_FR: generic label without unit');
	close all
	[A,tau,ff] = mataa_IR_to_TBES (h, t, logspace (2.5, 4, 10));
	mataa_plot_TBESf (ff, tau, A, 40, 10);
	z = __zdata (findobj (gcf, 'type', 'patch'));
	__check (numel (findobj (gcf, 'type', 'patch')) == 10 && min (z) >= -40 - 1e-9 && max (z) <= 1e-9, 'plot_TBESf: 10 slices within 0 ... -40 dB');

	% --- multitone plot: the grass line follows the tops of the grass, without the skirts of the tones. Noise at -170 dB-FS per bin (tops near -163), tones at -50 dB-FS with skirts from -100 dB-FS down by 4 dB per bin:
	close all
	rand ('seed', 1);
	f = (0:24000)'; tb = round (1000 * 2.^((0:25)/6))';
	P = 0.5 * 10^(-170/10) * (-log (rand (size (f))));
	for d = 1:20
		P([tb+1+d ; tb+1-d]) += 0.5 * 10^((-100 - 4*d)/10);
	end
	P(tb+1) = 0.5 * 10^(-50/10);
	k = -60:20; fc = 1000 * 2.^(k/6); fc = fc(fc*2^(-1/12) <= 24000 & fc*2^(1/12) > 1)(:);
	r = struct ('f', f, 'P_mean', P, 'P_coh', P, 'excited', tb+1, 'unit', 'FS', 'f_analyse_high', 24000, 'band_f', fc);
	hm = mataa_plot_multitone (r);
	xg = get (hm.grass, 'xdata'); yg = get (hm.grass, 'ydata');
	i = xg > 1100 & xg < 17000;
	__check (max (yg(i)) < -155 && min (yg(i)) > -175, sprintf ('plot_multitone: grass line at the tops of the grass, not on the skirts of the tones (%.1f ... %.1f dB-FS)', min (yg(i)), max (yg(i))));

	% --- impedance plot: magnitude and phase (#114):
	close all
	f = logspace (1, 4, 50)';
	mataa_plot_impedance (6 + 10 ./ (1 + ((f-50)/10).^2), zeros (size (f)), f, 'test');
	ax = findobj (gcf, 'type', 'axes');
	__check (numel (ax) >= 1 && numel (findobj (gcf, 'type', 'line')) >= 2, 'plot_impedance: magnitude and phase drawn');
unwind_protect_cleanup
	close all
	set (0, 'defaultfigurevisible', vis);
end

disp ('mataa_test_plots: all checks passed.');

function z = __zdata (h)
% z values of all graphics objects in h
z = [];
for k = 1:numel (h)
	z = [ z ; get(h(k),'zdata')(:) ];
end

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
