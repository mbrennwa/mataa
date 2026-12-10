function mataa_test_plots

% function mataa_test_plots
%
% DESCRIPTION:
% Tests plot helpers (issues #55, #66): dB scale of mataa_plot_ETC_dB, size checks in mataa_plot_one and mataa_plot_two, the x-axis label of a single plot in mataa_plot_two, and that mataa_plot_HD does not change the default axes position of later plots. Plots are drawn into invisible figures. Also (#114): waterfall plots of CSD and TBES data (slices, floor of the plot) and the impedance plot. Also (#122): the common plot style of mataa_plot_style.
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

	% --- common plot style (#122): defaults of the figure, set before plotting; other figures and the root defaults are not changed:
	close all
	root0 = get (0, 'default');
	fig = figure ();
	font = listfonts (){1};
	s = mataa_plot_style (fig, struct ('fontName', font, 'fontSize', 11, 'lineWidth', 2));
	plot (1:3); xlabel ('x');
	l = get (gca, 'children');
	__check (strcmp (get (gca, 'fontname'), font) && strcmp (get (get (gca, 'xlabel'), 'fontname'), font) && get (gca, 'fontsize') == 11 && get (get (gca, 'xlabel'), 'fontsize') == 11, 'plot_style: font and font size');
	__check (get (l, 'linewidth') == 2 && get (gca, 'linewidth') == 1.5 && s.axesLineWidth == 1.5 && strcmp (get (l, 'linejoin'), 'round') && strcmp (get (gca, 'xgrid'), 'on'), 'plot_style: line widths, joins and grid');
	figure ();
	__check (isequal (get (0, 'default'), root0) && strcmp (get (axes (), 'xgrid'), 'off'), 'plot_style: other figures unchanged');
	% font that is not installed: default font, one warning:
	nofont = sprintf ('no such font %d', round (1e9*rand ()));
	lastwarn ('');
	evalc ('s = mataa_plot_style (fig, struct (''fontName'', nofont));');
	[msg,id] = lastwarn ();
	__check (isempty (s.fontName) && strcmp (id, 'mataa:plot_style:font') && ~isempty (strfind (msg, nofont)), 'plot_style: warning for a missing font');
	lastwarn ('');
	mataa_plot_style (fig, struct ('fontName', nofont));
	__check (isempty (lastwarn ()), 'plot_style: warning only once');
	% the plot functions use the style, with the width from the settings:
	close all
	h = mataa_plot_two (1:3, 1:3, 1:3, [], '', '', '', '');
	w = mataa_settings ('plotLineWidth');
	__check (all (arrayfun (@(a) get (get (a, 'children'), 'linewidth') == w && strcmp (get (a, 'xgrid'), 'on'), h)), 'plot_two: common style on both axes');
	close all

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
	% a second plot in the same window replaces the first one (#122):
	mataa_plot_CSDt (spl, f, d, 40);
	__check (numel (findobj (gcf, 'type', 'patch')) == 10, 'plot_CSDt: plotting again replaces the slices');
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
	% impulse and step response plots: unit in the y-axis label (#119), generic label without it:
	close all
	mataa_plot_IR (h, t, '', 'Pa/V');
	__check (strcmp (get (get (gca, 'ylabel'), 'string'), 'Impulse response (Pa/V)'), 'plot_IR: unit in the axis label');
	close all
	mataa_plot_IR (h, t);
	__check (strcmp (get (get (gca, 'ylabel'), 'string'), 'Impulse response'), 'plot_IR: generic label without unit');
	close all
	mataa_plot_SR (mataa_IR_to_SR (h, t), t, '', 'Pa/V');
	__check (strcmp (get (get (gca, 'ylabel'), 'string'), 'Step response (Pa/V)'), 'plot_SR: unit in the axis label');
	close all
	mataa_plot_SR (mataa_IR_to_SR (h, t), t);
	__check (strcmp (get (get (gca, 'ylabel'), 'string'), 'Step response'), 'plot_SR: generic label without unit');
	close all
	[A,tau,ff] = mataa_IR_to_TBES (h, t, logspace (2.5, 4, 10));
	mataa_plot_TBESf (ff, tau, A, 40, 10);
	z = __zdata (findobj (gcf, 'type', 'patch'));
	__check (numel (findobj (gcf, 'type', 'patch')) == 10 && min (z) >= -40 - 1e-9 && max (z) <= 1e-9, 'plot_TBESf: 10 slices within 0 ... -40 dB');

	mataa_plot_TBESf (ff, tau, A, 40, 10);
	__check (numel (findobj (gcf, 'type', 'patch')) == 10, 'plot_TBESf: plotting again replaces the slices');

	% --- multitone plot: spectrum and tone line, no grass line:
	close all
	f = (0:24000)'; tb = round (1000 * 2.^((0:25)/6))';
	P = 1e-17 * ones (size (f)); P(tb+1) = 0.5 * 10^(-50/10);
	r = struct ('f', f, 'P_mean', P, 'P_coh', P, 'excited', tb+1, 'unit', 'FS', 'f_analyse_high', 24000);
	hm = mataa_plot_multitone (r);
	__check (isequal (sort (fieldnames (hm))', {'peaks', 'spectrum'}) && numel (findobj (gcf, 'type', 'line')) == 2, 'plot_multitone: spectrum and tone line only');
	__check (abs (max (get (hm.peaks, 'ydata')) + 50) < 0.01, 'plot_multitone: tone line at the tone level');

	% with a reference, the two axes together draw all four sides of the frame (#122):
	close all
	mataa_plot_multitone (r, r);
	a = findall (gcf, 'type', 'axes');
	__check (isequal (sort (get (a, 'yaxislocation'))', {'left', 'right'}) && isequal (sort (get (a, 'xaxislocation'))', {'bottom', 'top'}), 'plot_multitone: frame on all sides');

	% --- impedance plot: magnitude and phase (#114):
	close all
	f = logspace (1, 4, 50)';
	mataa_plot_impedance (6 + 10 ./ (1 + ((f-50)/10).^2), zeros (size (f)), f, 'test');
	ax = findobj (gcf, 'type', 'axes');
	__check (numel (ax) >= 1 && numel (findobj (gcf, 'type', 'line')) >= 2, 'plot_impedance: magnitude and phase drawn');

	% --- log axes: 10^0 and 10^1 are labelled 1 and 10, also after zooming (#124):
	close all
	f = logspace (-1, 5, 50)';
	h = mataa_plot_two_logX (f, ones (size (f)), ones (size (f)), [], 't', 'f', 'a', 'b');
	__check (isequal (get (h(1), 'xticklabel'), {'10^{-1}'; '1'; '10'; '10^{2}'; '10^{3}'; '10^{4}'; '10^{5}'}), 'plot_two_logX: labels 1 and 10');
	__check (~isnan (h(2)) && strcmp (get (h(2), 'xticklabel'){2}, '1'), 'plot_two_logX: labels 1 and 10 on second axes');
	set (h(1), 'xlim', [1 1000]);
	__check (isequal (get (h(1), 'xticklabel'), {'1'; '10'; '10^{2}'; '10^{3}'}), 'plot_two_logX: labels follow xlim');
	% time axis ending at 0, and all delays 0: no infinite loop (#144; a failure hangs the test):
	mataa_plot_IR (rand (101,1), (-0.1:0.001:0)');
	mataa_plot_SR (rand (101,1), (-0.1:0.001:0)');
	try, mataa_plot_CSDt ([80;70;60], [100;1000;10000], [0;0;0], 30); end % a single slice cannot be drawn, but must not hang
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
