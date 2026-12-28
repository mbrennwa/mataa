function mataa_test_plots

% function mataa_test_plots
%
% DESCRIPTION:
% Tests plot helpers (issues #55, #66): dB scale of mataa_plot_ETC_dB, size checks in mataa_plot_one and mataa_plot_two, the x-axis label of a single plot in mataa_plot_two, and that mataa_plot_HD does not change the default axes position of later plots. Plots are drawn into invisible figures. Also (#114): waterfall plots of CSD and TBES data (slices, floor of the plot) and the impedance plot. Also (#122): the common plot style of mataa_plot_style. Also (#153): the plots go into the current figure (a subplot of the user, hold on), no other figures are opened, and the returned axes handles.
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
	% title: the annotation, or the default title without it:
	tits = arrayfun (@(a) get (get (a, 'title'), 'string'), findobj (gcf, 'type', 'axes'), 'UniformOutput', false);
	__check (any (strcmp (tits, 'MATAA: frequency response')), 'plot_FR: default title');
	close all
	mataa_plot_FR (mag, phase, ff, 'my speaker');
	tits = arrayfun (@(a) get (get (a, 'title'), 'string'), findobj (gcf, 'type', 'axes'), 'UniformOutput', false);
	__check (any (strcmp (tits, 'my speaker')) && ~any (strncmp (tits, 'MATAA', 5)), 'plot_FR: annotation is the title');
	close all
	mataa_plot_HD ([1 0.01 0.001], 'my amp');
	__check (strcmp (get (get (gca, 'title'), 'string'), 'my amp'), 'plot_HD: annotation is the title');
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

	% --- polar plots (#148):
	close all
	f = logspace (2, 4, 50);
	ang = [30 0 20 10]; % not sorted
	Lp = 90 - ang(:)/10 * ones (1, 50); % level falls by 1 dB per 10 degrees, at all frequencies
	[ax, mn, fg, A] = mataa_plot_polars (Lp, f, ang);
	__check (isequal (A, [0 10 20 30]) && isequal (fg, f), 'plot_polars: angles sorted, frequencies kept');
	__check (max (abs (mn(:,1)' - (-[0 10 20 30]/10 + 0.5))) < 1e-9, 'plot_polars: reference = mean dB level within +/-10 degrees (0 and 10)');
	__check (~isempty (ax.curves) && ~isempty (ax.map) && numel (findobj (ax.curves, 'type', 'line')) == 4, 'plot_polars: two panels, one curve per angle');
	ch = get (ax.curves, 'children'); % (newest first)
	__check (isequal (get (ch(1), 'color'), [0 0 0]) && abs (get (ch(1), 'linewidth') - 2 * get (ch(2), 'linewidth')) < 1e-9 && max (abs (get (ch(1), 'ydata') - Lp(2,:))) < 1e-9 && ~any (arrayfun (@(c) isequal (get (c, 'color'), [0 0 0]), ch(2:end))), 'plot_polars: 0 degree curve highlighted on top, black, twice the line width');
	__check (isequal (cellfun (@(y) y(1), get (ch(2:end), 'ydata'))', [89 88 87]), 'plot_polars: curves drawn from the farthest angle to the nearest');
	cbl = findobj (findobj (gcf (), 'tag', 'colorbar'), 'type', 'line');
	__check (numel (cbl) == 1 && isequal (get (cbl, 'ydata'), [0 0]), 'plot_polars: highlighted angle marked in the colour bar');
	ax = mataa_plot_polars (Lp, f, ang, '', '', struct ('curves_highlight', []));
	__check (~any (arrayfun (@(c) isequal (get (c, 'color'), [0 0 0]), get (ax.curves, 'children'))), 'plot_polars: no highlighted curve');
	__check (__fails (@() mataa_plot_polars (Lp, f, ang, '', '', struct ('curves_highlight', 5)), 'not in the data'), 'plot_polars: highlighted angle not measured');
	pc = get (ax.curves, 'position'); pm = get (ax.map, 'position');
	__check (abs (pc(1) - pm(1)) < 1e-9 && abs (pc(3) - pm(3)) < 1e-9 && isequal (get (ax.curves, 'xlim'), get (ax.map, 'xlim')), 'plot_polars: frequency axes of both panels aligned');
	% ticks: frequencies at 1, 2, 3, 5 times powers of 10 (also after zooming), angles at multiples of 45 degrees:
	__check (isequal (get (ax.map, 'xtick'), [100 200 300 500 1000 2000 3000 5000 10000]) && isequal (get (ax.map, 'xticklabel')', {'100', '200', '300', '500', '1k', '2k', '3k', '5k', '10k'}), 'plot_polars: frequency ticks');
	set (ax.map, 'xlim', [250 4000]);
	__check (isequal (get (ax.map, 'xtick'), [300 500 1000 2000 3000]) && isequal (get (ax.curves, 'xtick'), [300 500 1000 2000 3000]), 'plot_polars: frequency ticks after zooming, both panels');
	[ax, ~, ~, A] = mataa_plot_polars (Lp, f, [0 30 60 90], '', '', struct ('mirror', true));
	cb = findall (gcf, 'type', 'axes', 'tag', 'colorbar');
	__check (isequal (get (ax.map, 'ytick'), [-90 -45 0 45 90]) && isequal (get (ax.map, 'yticklabel')(:)', {'-90°', '-45°', '0°', '45°', '90°'}) && strcmp (get (get (ax.map, 'ylabel'), 'string'), 'Angle') && any (cellfun (@(t) isequal (t, [0 45 90]), get (cb, 'ytick'))), 'plot_polars: angle ticks at multiples of 45 degrees');
	% transposed matrix, mirrored data, on-axis reference:
	[~, mn, ~, A] = mataa_plot_polars (Lp', f, ang, '', '', struct ('mirror', true, 'norm_range', [0 0]));
	__check (isequal (A, [-30 -20 -10 0 10 20 30]) && max (abs (mn(:,1)' + abs (A)/10)) < 1e-9, 'plot_polars: mirrored angles, on-axis reference');
	% cells with different frequency grids: the grid with the most values in the common range; empty cell skipped:
	F = {100:10:1000, [], logspace(log10(200), 4, 400)};
	M = {zeros(1,91), [], ones(1,400)};
	[~, mn, fg, A] = mataa_plot_polars (M, F, [0 10 20], '', '', struct ('panels', 'map', 'norm_range', [0 0]));
	g = F{3}(F{3} >= 200 & F{3} <= 1000);
	__check (isequal (A, [0 20]) && isequal (fg, g) && max (abs (mn(2,:) - 1)) < 1e-9, 'plot_polars: common frequency grid, empty cell skipped');
	% band edges at odd multiples of map_step/2, no contour line at the reference (0 dB), band containing 0 dB is red (top of the rainbow map), colour bar ticks at the band centres:
	close all
	Lp = 90 - ang(:) * ones (1, 50); % 10 dB per 10 degrees
	ax = mataa_plot_polars (Lp, f, ang, '', '', struct ('panels', 'map', 'norm_range', [0 0]));
	lev = [];
	for h = findobj (ax.map, 'type', 'hggroup')'
		if strcmp (get (h, 'fill'), 'off')
			lev = [lev get(h, 'levellist')];
		end
	end
	__check (~isempty (lev) && ~any (abs (lev) < 1e-9) && any (abs (lev - 1.5) < 1e-9) && any (abs (lev + 1.5) < 1e-9), 'plot_polars: contour lines at +/-1.5 dB, not at 0 dB');
	red = false;
	for p = findobj (ax.map, 'type', 'patch')'
		if abs (get (p, 'cdata')(1) + 1.5) < 1e-9
			red = isequal (get (p, 'facecolor'), [1 0 0]);
		end
	end
	__check (red, 'plot_polars: 0 dB band is red');
	cb = findall (gcf, 'type', 'axes', 'tag', 'colorbar');
	__check (numel (cb) == 1 && all (abs (mod (get (cb, 'ytick'), 3)) < 1e-9) && any (get (cb, 'ytick') == 0) && isequal (get (cb, 'ylim'), [-31.5 1.5]), 'plot_polars: colour bar from -31.5 to 1.5 dB, ticks at band centres');
	ax = mataa_plot_polars (Lp, f, ang, '', '', struct ('panels', 'curves'));
	__check (isempty (ax.map) && ~isempty (ax.curves), 'plot_polars: upper panel only');
	% errors:
	__check (__fails (@() mataa_plot_polars (Lp, f, [0 0 10 20]), 'only once'), 'plot_polars: duplicate angles');
	__check (__fails (@() mataa_plot_polars (Lp, f, [-10 0 10 20], '', '', struct ('mirror', true)), 'not negative'), 'plot_polars: mirror with negative angles');
	__check (__fails (@() mataa_plot_polars (Lp, f, ang, '', '', struct ('norm_range', [40 50])), 'no angles within'), 'plot_polars: no angle for the reference');
	__check (__fails (@() mataa_plot_polars (Lp, f, ang, '', '', struct ('map_steps', 2)), 'unknown option'), 'plot_polars: unknown option');
	__check (__fails (@() mataa_plot_polars ({1:3, 1:3}, {1:3, 5:7}, [0 10]), 'do not overlap'), 'plot_polars: frequency ranges without overlap');

	% --- plots into the current figure, returned axes handles (#153):
	close all
	[h,t] = mataa_IR_demo ('FE108');
	[mag,phase,f] = mataa_IR_to_FR (h, t, 1/12, 'FS');
	fig = figure (10);
	ax = mataa_plot_FR (mag, phase, f);
	__check (isequal (get (0, 'children'), fig) && numel (ax) == 2 && all (ishghandle (ax)) && all (cell2mat (get (ax, 'parent')) == fig), 'current figure: plot_FR in figure 10, returns [magnitude phase] axes');
	ax = mataa_plot_FR (mag, [], f);
	__check (ishghandle (ax(1)) && isnan (ax(2)) && numel (findobj (fig, 'type', 'axes')) == 1, 'current figure: plot_FR without phase, ax(2) = NaN');
	% subplot of the user, other subplot kept:
	clf;
	a1 = subplot (2,1,1); plot (1:3);
	a2 = subplot (2,1,2);
	ax = mataa_plot_IR (h, t);
	__check (ax == a2 && ishghandle (a1) && numel (get (a1, 'children')) == 1, 'current figure: plot_IR into a subplot of the user');
	ax = mataa_plot_SR (h, t);
	__check (ax == a2 && ishghandle (a1), 'current figure: plot_SR into a subplot of the user');
	ax = mataa_plot_ETC_lin (abs (h), t);
	__check (ax == a2 && ishghandle (a1), 'current figure: plot_ETC_lin into a subplot of the user');
	ax = mataa_plot_ETC_dB (abs (h) + eps, t);
	__check (ax == a2 && ishghandle (a1), 'current figure: plot_ETC_dB into a subplot of the user');
	% hold on: two frequency responses in one plot:
	clf;
	ax = mataa_plot_FR (mag, phase, f);
	hold on
	ax2 = mataa_plot_FR (mag-6, phase, f);
	hold off
	__check (isequal (ax, ax2) && numel (findobj (ax(1), 'type', 'line')) == 2 && numel (findobj (ax(2), 'type', 'line')) == 2, 'current figure: hold on overlays two plot_FR curves');
	ax = mataa_plot_FR (mag, phase, f);
	__check (numel (findobj (ax(1), 'type', 'line')) == 1 && numel (findobj (ax(2), 'type', 'line')) == 1, 'current figure: after hold off, plot_FR replaces the curves in both panels');
	% plots that replace the content of the current figure, no new figures:
	ax = mataa_plot_impedance (mag, phase, f);
	__check (numel (ax) == 2 && all (ishghandle (ax)), 'current figure: plot_impedance returns two axes');
	ax = mataa_plot_HD ([1 0.01 0.001]);
	__check (numel (ax) == 2 && all (ishghandle (ax)) && numel (findall (fig, 'type', 'axes')) == 2, 'current figure: plot_HD returns its two axes, replaces the content');
	[spl,fc,d] = mataa_IR_to_CSD (h, t, linspace (0, 0.003, 5), 1/6, 'FS');
	ax = mataa_plot_CSDt (spl, fc, d, 40);
	__check (ishghandle (ax) && get (ax, 'parent') == fig && numel (findall (fig, 'type', 'axes')) == 1, 'current figure: plot_CSDt returns its axes');
	[A,tau,ft] = mataa_IR_to_TBES (h, t, logspace (3, 4, 5));
	ax = mataa_plot_TBESf (ft, tau, A, 40, 8);
	__check (ishghandle (ax) && get (ax, 'parent') == fig && numel (findall (fig, 'type', 'axes')) == 1, 'current figure: plot_TBESf returns its axes');
	ax = mataa_plot_polars ([mag(:)' ; mag(:)'-3], f, [0 30]);
	__check (get (ax.curves, 'parent') == fig, 'current figure: plot_polars');
	fm = (0:1000)'; tb = [100 200 400]'; P = 1e-12 * ones (size (fm)); P(tb+1) = 0.1;
	r = struct ('f', fm, 'P_mean', P, 'P_coh', P, 'excited', tb+1, 'unit', 'FS', 'f_analyse_high', 1000);
	[~, ~, ax] = mataa_plot_multitone (r);
	__check (numel (ax) == 1 && get (ax, 'parent') == fig && numel (findall (fig, 'type', 'axes')) == 1, 'current figure: plot_multitone (device only)');
	[~, ~, ax] = mataa_plot_multitone (r, r);
	__check (numel (ax) == 2 && all (cell2mat (get (ax, 'parent')) == fig) && numel (findall (fig, 'type', 'axes')) == 2, 'current figure: plot_multitone (device and reference) replaces the previous plot');
	__check (isequal (get (0, 'children'), fig), 'current figure: no other figures opened');

	% --- log axes: plain number labels with k for thousands, decades only above 4 decades, 1, 2, 3, 5 times a power of ten after zooming (#124):
	close all
	f = logspace (-1, 5, 50)';
	h = mataa_plot_two_logX (f, ones (size (f)), ones (size (f)), [], 't', 'f', 'a', 'b');
	__check (isequal (get (h(1), 'xticklabel'), {'0.1'; '1'; '10'; '100'; '1k'; '10k'; '100k'}), 'plot_two_logX: decade labels as plain numbers, k for thousands');
	__check (~isnan (h(2)) && strcmp (get (h(2), 'xticklabel'){2}, '1'), 'plot_two_logX: labels 1 and 10 on second axes');
	set (h(1), 'xlim', [1 1000]);
	__check (isequal (get (h(1), 'xticklabel'), {'1'; '2'; '3'; '5'; '10'; '20'; '30'; '50'; '100'; '200'; '300'; '500'; '1k'}), 'plot_two_logX: ticks at 1, 2, 3, 5 times a power of ten after zooming to 3 decades');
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
