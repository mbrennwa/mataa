function [ax, mag_n, fg, angles] = mataa_plot_polars (mag, f, angles, annote, unit_mag, opts)

% function [ax, mag_n, fg, angles] = mataa_plot_polars (mag, f, angles, annote, unit_mag, opts)
%
% DESCRIPTION:
% Plot the frequency responses of a loudspeaker measured at different angles (polar measurement, for example with a turntable, see mataa_turntable_open). By default, the plot has two panels with a common frequency axis:
%   upper panel: the levels as given (e.g. SPL), one curve per angle, coloured by angle.
%   lower panel: the levels relative to a reference level (see opts.norm_range), as a map over frequency and angle, drawn as filled colour bands, contour lines, or both.
% Either panel can also be plotted alone (opts.panels).
% The plot replaces the content of the current figure (a figure is opened if there is none). For a separate window, call figure before (e.g. figure (10)).
%
% The data are frequency-domain data, i.e. the levels (dB) at each angle. Process the impulse responses before (gating, windowing, smoothing, scaling, for example with mataa_signal_crop, mataa_IR_to_FR and mataa_FR_smooth), because the right choices depend on the measurement. To plot FRD files, read them with mataa_import_FRD first (see EXAMPLES).
%
% At each frequency, the reference level is the mean of the dB levels at the angles within opts.norm_range (default: -10 ... +10 degrees). The map shows the level minus the reference level, so 0 dB is the reference.
% The reference level can be smoothed over frequency (opts.norm_smooth, e.g. 1/3 octave). Without smoothing, the features that the angles within opts.norm_range have in common (e.g. baffle diffraction ripple) cancel, and the map shows only the differences from these angles; but the ripple of the reference then appears, inverted, at all other angles. With smoothing, the fine structure of the reference stays in the map, and the angles within opts.norm_range are no longer exactly at 0 dB.
%
% The contour lines of the map are at the levels opts.map_levels, and the colour bands lie between neighbouring levels. The default, -30:3:6, gives contour lines at 0 dB (the reference), -3, -6, ... dB. Use e.g. -31.5:3:1.5 to make 0 dB the centre of a band, so that no contour line runs along the reference level. The levels need not be evenly spaced.
%
% INPUT:
% mag: levels (dB) at the angles. Either a matrix with one row per angle and one column per frequency (on the frequencies f), or a cell array with one vector per angle. An empty cell means that the angle was not measured; it is skipped.
% f: frequencies (Hz). A vector (with a matrix mag, or with a cell array mag if all angles have the same frequencies), or a cell array with one vector per angle (with a cell array mag). If the angles have different frequencies, the levels are interpolated to a common grid: the frequencies of the angle with the most values within the frequency range covered by all angles.
% angles: angles (degrees), one per row or cell of mag, in any order (they are sorted).
% annote (optional): plot title (string) (default: 'MATAA: polar response')
% unit_mag (optional): dB unit of mag (e.g. 'dB-SPL @ 2.83 Vrms', as returned by mataa_IR_to_FR), shown in the axis label of the upper panel.
% opts (optional): struct with plot options. Fields that are not given have their default values:
%   panels: 'both' (default), 'curves' (upper panel only) or 'map' (lower panel only)
%   f_range: frequency range [fmin fmax] (Hz) of the plot (default: the frequency range covered by the data). The time gate of the impulse responses limits the validity of the data at low frequencies.
%   mirror: if true, the data are mirrored to negative angles, for a loudspeaker that is symmetric about the axis. The angles must not be negative. (default: false)
%   norm_range: range of angles [a1 a2] (degrees) for the reference level of the map (default: [-10 10]). Use [0 0] for the on-axis level, or [30 30] for a design axis at 30 degrees. The mirrored angles (opts.mirror) count as measured angles.
%   norm_smooth: width (octaves) of the running mean over frequency that smooths the reference level, see above (default: 0, no smoothing). The mean is taken over the dB levels, on a log frequency scale. Near the ends of the frequency range, the window is narrowed symmetrically to the available data.
%   curves_angles: angles of the curves in the upper panel (default: all angles). The curves are drawn from the angle farthest from the highlighted angle (or from 0 degrees, without highlighted curve) to the nearest, so that the curves near the axis are on top.
%   curves_highlight: angle (degrees) of a curve that is drawn on top of the others, in black and with twice the line width, e.g. the design axis (default: 0, if 0 degrees was measured). The angle must be one of the measured angles (with opts.mirror, the mirrored angle counts); it is drawn even if it is not in opts.curves_angles. The dark ends of the colour map of the other curves are left out (colours with all RGB components below 0.5), to tell them from the black curve. A black line in the colour bar marks the angle. Use [] for no highlighted curve.
%   curves_colormap: colour map for the curves, coloured by angle: name of a colour map function (e.g. 'viridis') or N x 3 matrix of RGB values (default: 'viridis'). Use [] to draw all curves in the colour of the MATAA setting plotColor.
%   curves_key: key to the angles of the curves: 'colorbar' (default), 'legend' (for a few angles; a legend of many angles does not fit next to the panel) or 'none'
%   map_style: 'both' (default), 'fill' (colour bands only) or 'lines' (contour lines only)
%   map_fill: 'bands' (default): colour bands between the levels opts.map_levels, or 'continuous': continuous colours
%   map_levels: levels (dB) of the contour lines and edges of the colour bands, at least two, see above (default: -30:3:6). The colour scale runs from the lowest to the highest level; levels of the data outside this range have the colour of the nearest end. Example for a range symmetric about 0 dB: -13.5:3:13.5.
%   map_colormap: colour map of the map, from low to high levels: 'rainbow' (default; violet, blue, green, yellow, orange, red), name of another colour map function (e.g. 'jet') or N x 3 matrix of RGB values. With bands, the lowest band has the first colour and the highest band the last colour (with the default levels: the band from 3 to 6 dB is red; with -31.5:3:1.5: the band around 0 dB).
%   map_colorbar: if true (default), a colour bar is shown next to the map.
%   map_ticks: ticks of the colour bar (dB) (default: []: at the levels if 0 dB is one of them, otherwise at the centres of the bands; at most about 7 ticks, including 0 dB if it is one of the levels or band centres)
%   map_linecolor: colour of the contour lines (default: black; with map_style = 'lines': the colours of the levels)
%   map_linewidth: width of the contour lines (points) (default: 0.6)
%
% OUTPUT:
% ax: struct with the axes handles of the panels, ax.curves and ax.map (empty if the panel is not plotted)
% mag_n: levels relative to the reference level, as in the map (matrix: one row per angle, one column per frequency)
% fg: frequencies of mag_n (Hz)
% angles: angles of mag_n (degrees), sorted, without the angles that were not measured, and including the mirrored angles
%
% EXAMPLES:
% (synthetic data: a piston of 10 cm radius in an infinite baffle, 0...90 degrees, mirrored to -90 degrees):
%   f = logspace (2, log10 (20000), 300); a = 0.1; c = 343; angles = 0:10:90;
%   mag = zeros (numel (angles), numel (f));
%   for k = 1:numel (angles)
%      x = 2*pi*f/c*a*sind (angles(k)) + eps;
%      mag(k,:) = 90 + 20*log10 (abs (2 * besselj (1,x) ./ x));
%   end
%   mataa_plot_polars (mag, f, angles, 'piston', 'dB-SPL', struct ('mirror', true));
%
% (FRD files, one per angle; angles that are missing are skipped):
%   angles = -90:10:90; M = F = cell (size (angles));
%   for k = 1:numel (angles)
%      file = sprintf ('spl_%ddeg.frd', angles(k));
%      if exist (file, 'file')
%         [F{k}, M{k}] = mataa_import_FRD (file);
%      end
%   end
%   mataa_plot_polars (M, F, angles, 'horizontal', 'dB-SPL @ 2.83 Vrms', struct ('f_range', [300 20000], 'map_fill', 'continuous'));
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

if nargin < 3
	error ('mataa_plot_polars: mag, f and angles are needed.');
end
if ~exist ('annote', 'var') || isempty (annote)
	annote = 'MATAA: polar response'; % title: the annotation, or the default title without it
end
if ~exist ('unit_mag', 'var')
	unit_mag = '';
end
if ~exist ('opts', 'var') || isempty (opts)
	opts = struct ();
end
if ~isstruct (opts)
	error ('mataa_plot_polars: opts must be a struct.');
end
[opts, hl_given] = __options (opts);

% data on a common frequency grid (rows: angles, columns: frequencies):
[L, fg, angles] = __common_grid (mag, f, angles);
[angles, i] = sort (angles);
L = L(i,:);
if any (diff (angles) == 0)
	error ('mataa_plot_polars: each angle must be given only once.');
end

% frequency range:
if isempty (opts.f_range)
	opts.f_range = [min(fg) max(fg)];
end
if numel (opts.f_range) ~= 2 || ~(opts.f_range(2) > opts.f_range(1))
	error ('mataa_plot_polars: opts.f_range must be [fmin fmax] with fmin < fmax.');
end
keep = fg >= opts.f_range(1) & fg <= opts.f_range(2);
if sum (keep) < 2
	error ('mataa_plot_polars: there are less than two frequencies within opts.f_range.');
end
fg = fg(keep);
L = L(:,keep);

% curves (before mirroring, the mirrored curves are the same):
a_curves = angles;
L_curves = L;
if ~isempty (opts.curves_angles)
	sel = false (size (angles));
	for a = opts.curves_angles(:)'
		sel = sel | abs (angles - a) < 1e-9;
	end
	if ~any (sel)
		error ('mataa_plot_polars: none of the angles in opts.curves_angles is in the data.');
	end
	a_curves = angles(sel);
	L_curves = L(sel,:);
end

% highlighted curve (from the measured angles, before mirroring):
a_hl = []; L_hl = [];
if ~isempty (opts.curves_highlight)
	a = opts.curves_highlight;
	if opts.mirror
		a = abs (a);
	end
	j = find (abs (angles - a) < 1e-9);
	if ~isempty (j)
		a_hl = angles(j);
		L_hl = L(j,:);
		keep = abs (a_curves - a_hl) >= 1e-9;
		a_curves = a_curves(keep);
		L_curves = L_curves(keep,:);
	elseif hl_given
		error ('mataa_plot_polars: the angle opts.curves_highlight = %g is not in the data.', opts.curves_highlight);
	end
end

% mirror:
if opts.mirror
	if any (angles < 0)
		error ('mataa_plot_polars: opts.mirror needs angles that are not negative.');
	end
	m = angles > 0;
	angles = [ -fliplr(angles(m)) angles ];
	L = [ flipud(L(m,:)) ; L ];
end

% normalisation to the mean dB level within norm_range:
nr = sort (opts.norm_range(:)');
if numel (nr) ~= 2
	error ('mataa_plot_polars: opts.norm_range must be [a1 a2].');
end
in = angles >= nr(1) - 1e-9 & angles <= nr(2) + 1e-9;
if ~any (in)
	error ('mataa_plot_polars: there are no angles within opts.norm_range = [%g %g] degrees.', nr);
end
R = mean (L(in,:), 1); % reference level
if opts.norm_smooth > 0
	R = __smooth_oct (R, fg, opts.norm_smooth);
end
mag_n = L - R;

% plot:
fig = gcf ();
clf (fig);
style = mataa_plot_style (fig);
do_curves = any (strcmp (opts.panels, {'both', 'curves'}));
do_map = any (strcmp (opts.panels, {'both', 'map'}));
ax = struct ('curves', [], 'map', []);
% fixed positions, so that the frequency axes of both panels are aligned (with or without colour bar or legend):
x0 = 0.11; w = 0.70; xc = 0.86; wc = 0.025;
if do_curves && do_map
	pos_curves = [x0 0.575 w 0.345];
	pos_map = [x0 0.12 w 0.345];
else
	pos_curves = pos_map = [x0 0.12 w 0.80];
end
tit = annote;

if do_curves
	ax.curves = axes ('parent', fig, 'position', pos_curves);
	key = __curves (ax.curves, fg, L_curves, a_curves, L_hl, a_hl, opts, style);
	if isempty (unit_mag)
		ylabel (ax.curves, 'Level (dB)');
	else
		ylabel (ax.curves, sprintf ('Level (%s)', unit_mag));
	end
	title (ax.curves, tit);
	if ~do_map
		xlabel (ax.curves, 'Frequency (Hz)');
	end
	% (set the positions last: the colour bar and the legend change the position of the axes)
	set (ax.curves, 'position', pos_curves);
	__place_key (key, [x0+w+0.02 pos_curves(2) wc pos_curves(4)], [xc pos_curves(2) wc pos_curves(4)]);
end

if do_map
	ax.map = axes ('parent', fig, 'position', pos_map);
	cb = __map (ax.map, fg, angles, mag_n, opts, __norm_text (nr, opts.norm_smooth));
	xlabel (ax.map, 'Frequency (Hz)');
	ylabel (ax.map, 'Angle');
	t = __angle_ticks ([min(angles) max(angles)]);
	set (ax.map, 'ytick', t, 'yticklabel', __deg_labels (t));
	if ~do_curves
		title (ax.map, tit);
	end
	set (ax.map, 'position', pos_map);
	__place_key (cb, [], [xc pos_map(2) wc pos_map(4)]);
end

for a = [ax.curves ax.map]
	set (a, 'xscale', 'log', 'xlim', opts.f_range);
	__freq_ticks (a);
	addlistener (a, 'xlim', @(h, varargin) __freq_ticks (h)); % also after zooming
end
if do_curves && do_map
	linkaxes ([ax.curves ax.map], 'x');
end


function [opts, hl_given] = __options (opts)
% default values of the options (hl_given: opts.curves_highlight is given, i.e. its angle must be in the data)
def = struct ('panels', 'both', 'f_range', [], 'mirror', false, 'norm_range', [-10 10], 'norm_smooth', 0, ...
	'curves_angles', [], 'curves_highlight', 0, 'curves_colormap', 'viridis', 'curves_key', 'colorbar', ...
	'map_style', 'both', 'map_fill', 'bands', 'map_levels', -30:3:6, ...
	'map_colormap', 'rainbow', 'map_colorbar', true, 'map_ticks', [], 'map_linecolor', [], 'map_linewidth', 0.6);
for name = fieldnames (opts)'
	if ~isfield (def, name{1})
		error ('mataa_plot_polars: unknown option opts.%s.', name{1});
	end
end
hl_given = isfield (opts, 'curves_highlight');
for name = fieldnames (def)'
	if ~isfield (opts, name{1})
		opts.(name{1}) = def.(name{1});
	end
end
__choice (opts.panels, {'both', 'curves', 'map'}, 'panels');
__choice (opts.curves_key, {'colorbar', 'legend', 'none'}, 'curves_key');
__choice (opts.map_style, {'both', 'fill', 'lines'}, 'map_style');
__choice (opts.map_fill, {'bands', 'continuous'}, 'map_fill');
if ~isempty (opts.curves_highlight) && ~(isnumeric (opts.curves_highlight) && isscalar (opts.curves_highlight))
	error ('mataa_plot_polars: opts.curves_highlight must be an angle (degrees) or [].');
end
if ~isnumeric (opts.norm_smooth) || ~isscalar (opts.norm_smooth) || ~(opts.norm_smooth >= 0) || ~isfinite (opts.norm_smooth)
	error ('mataa_plot_polars: opts.norm_smooth must be a width in octaves (0: no smoothing).');
end
if ~isnumeric (opts.map_levels) || numel (opts.map_levels) < 2 || ~all (isfinite (opts.map_levels(:)))
	error ('mataa_plot_polars: opts.map_levels must be a vector of at least two levels (dB).');
end
opts.map_levels = sort (opts.map_levels(:)');
if any (diff (opts.map_levels) == 0)
	error ('mataa_plot_polars: each level in opts.map_levels must be given only once.');
end
if ~isnumeric (opts.map_ticks) || ~all (isfinite (opts.map_ticks(:)))
	error ('mataa_plot_polars: opts.map_ticks must be a vector of levels (dB) or [].');
end
if isempty (opts.map_linecolor)
	if strcmp (opts.map_style, 'lines')
		opts.map_linecolor = 'levels';
	else
		opts.map_linecolor = [0 0 0];
	end
end


function t = __angle_ticks (lim)
% angle ticks at multiples of 45 degrees (15 degrees if that gives less than two ticks)
for step = [45 15]
	t = step * (ceil (lim(1)/step - 1e-9):floor (lim(2)/step + 1e-9));
	t(t == 0) = 0; % no '-0' label
	if numel (t) >= 2
		return
	end
end


function L = __deg_labels (t)
% tick labels with degree signs
L = arrayfun (@(x) sprintf ('%g°', x), t, 'UniformOutput', false);


function __freq_ticks (ax)
% frequency ticks at 1, 2, 3 and 5 times powers of 10, labelled 100, 200, ..., 1k, 2k, ...
lim = get (ax, 'xlim');
d = floor (log10 (lim(1))):ceil (log10 (lim(2)));
t = [1 2 3 5]' * 10.^d;
t = t(:)';
t = t(t >= lim(1) * (1 - 1e-9) & t <= lim(2) * (1 + 1e-9));
L = cell (size (t));
for k = 1:numel (t)
	if t(k) >= 1000
		L{k} = sprintf ('%gk', t(k)/1000);
	else
		L{k} = sprintf ('%g', t(k));
	end
end
set (ax, 'xtick', t, 'xticklabel', L);


function __choice (val, choices, name)
if ~ischar (val) || ~any (strcmp (val, choices))
	error ('mataa_plot_polars: opts.%s must be one of: %s.', name, strjoin (choices, ', '));
end


function [L, fg, angles] = __common_grid (mag, f, angles)
% levels of all measured angles on a common frequency grid
angles = angles(:)';
if iscell (mag)
	if numel (mag) ~= numel (angles)
		error ('mataa_plot_polars: mag must have one cell per angle.');
	end
	if ~iscell (f)
		f = repmat ({f}, size (mag));
	elseif numel (f) ~= numel (mag)
		error ('mataa_plot_polars: f must have one cell per angle (or be a vector).');
	end
	done = ~cellfun (@isempty, mag(:)');
	mag = mag(done); f = f(done); angles = angles(done);
	if isempty (angles)
		error ('mataa_plot_polars: there are no data (all cells are empty).');
	end
	for k = 1:numel (mag)
		mag{k} = mag{k}(:)'; f{k} = f{k}(:)';
		if numel (mag{k}) ~= numel (f{k})
			error ('mataa_plot_polars: the levels and frequencies at angle %g have different lengths.', angles(k));
		end
		ok = f{k} > 0; % no DC on a log axis
		[f{k}, i] = sort (f{k}(ok));
		mag{k} = mag{k}(ok)(i);
	end
	lo = max (cellfun (@(x) x(1), f));
	hi = min (cellfun (@(x) x(end), f));
	if ~(hi > lo)
		error ('mataa_plot_polars: the frequency ranges of the angles do not overlap.');
	end
	% grid: the frequencies of the angle with the most values within lo...hi:
	n = cellfun (@(x) sum (x >= lo & x <= hi), f);
	[~, kg] = max (n);
	fg = f{kg}(f{kg} >= lo & f{kg} <= hi);
	L = zeros (numel (mag), numel (fg));
	for k = 1:numel (mag)
		if isequal (f{k}, f{kg})
			L(k,:) = mag{k}(f{kg} >= lo & f{kg} <= hi);
		else
			L(k,:) = interp1 (f{k}, mag{k}, fg, 'linear');
		end
	end
else
	fg = f(:)';
	if size (mag, 1) ~= numel (angles) && size (mag, 2) == numel (angles)
		mag = mag.';
	end
	if size (mag, 1) ~= numel (angles) || size (mag, 2) ~= numel (fg)
		error ('mataa_plot_polars: mag must have one row per angle and one column per frequency.');
	end
	ok = fg > 0;
	[fg, i] = sort (fg(ok));
	L = mag(:,ok)(:,i);
end


function txt = __norm_text (nr, w)
% description of the reference level (angles nr, smoothing over w octaves)
if abs (nr(1) - nr(2)) < 1e-9
	txt = sprintf ('rel. %g°', nr(1));
elseif abs (nr(1) + nr(2)) < 1e-9
	txt = sprintf ('rel. mean ±%g°', nr(2));
else
	txt = sprintf ('rel. mean %g° ... %g°', nr);
end
if w > 0
	if abs (1/w - round (1/w)) < 1e-9
		txt = sprintf ('%s, 1/%d oct.', txt, round (1/w));
	else
		txt = sprintf ('%s, %g oct.', txt, w);
	end
end


function R = __smooth_oct (R, f, w)
% running mean of the levels R (dB) at the frequencies f over a window of w octaves, centred on each frequency. Near the ends of the frequency range, the window is narrowed symmetrically to the data that are available (no smoothing at the first and last frequency).
x = log2 (f);
dx = w / 40; % fine grid, evenly spaced in log frequency
n = max (ceil ((x(end) - x(1)) / dx), 1) + 1;
xi = linspace (x(1), x(end), n);
dx = xi(2) - xi(1);
Ri = interp1 (x, R, xi);
m = round (w / 2 / dx); % half width of the window (grid points)
i = 1:n;
m = min ([repmat(m, 1, n) ; i-1 ; n-i], [], 1);
c = [0 cumsum(Ri)];
Rs = (c(i+m+1) - c(i-m)) ./ (2*m + 1);
R = interp1 (xi, Rs, x);


function C = __colormap (spec, n)
% colour map with n colours, from low to high values
if ischar (spec)
	if strcmp (spec, 'rainbow')
		C = [0.667 0 1 ; 0 0 1 ; 0 1 0 ; 1 1 0 ; 1 0.5 0 ; 1 0 0]; % violet ... red
	else
		try
			C = feval (spec, 256);
		catch
			error ('mataa_plot_polars: unknown colour map ''%s''.', spec);
		end
	end
else
	C = spec;
end
if ~isnumeric (C) || size (C, 2) ~= 3 || isempty (C)
	error ('mataa_plot_polars: a colour map must be the name of a colour map or an N x 3 matrix.');
end
if size (C, 1) == 1
	C = repmat (C, n, 1);
else
	C = interp1 (linspace (0, 1, size (C, 1)), C, linspace (0, 1, n));
end


function __place_key (h, pos_legend, pos_colorbar)
% position of a legend (top left at the top left of pos_legend) or colour bar
if isempty (h)
	return
end
if strcmp (get (h, 'tag'), 'legend') % (Octave: legends and colour bars are axes)
	set (h, 'location', 'northeastoutside'); % again, next to the axes at their final position
else
	set (h, 'position', pos_colorbar);
end


function C = __trim_dark (C)
% colour map without the dark entries at its ends (all RGB components below 0.5), to tell its colours from black
light = max (C, [], 2) >= 0.5;
i1 = find (light, 1, 'first');
i2 = find (light, 1, 'last');
if ~isempty (i1) && i2 > i1 % (unchanged if fewer than two colours are left)
	C = C(i1:i2,:);
end


function key = __curves (ax, fg, L, a, L_hl, a_hl, opts, style)
% upper panel: one curve per angle (a, L), and the highlighted curve (a_hl, L_hl; empty if none) on top
hold (ax, 'on');
alim = [min([a a_hl]) max([a a_hl])];
if alim(2) == alim(1)
	alim = alim + [-1 1];
end
if isempty (opts.curves_colormap)
	col = repmat (mataa_settings ('plotColor'), numel (a), 1);
	use_map = false;
else
	C = __colormap (opts.curves_colormap, 256);
	if ~isempty (a_hl)
		C = __trim_dark (C);
	end
	col = interp1 (linspace (alim(1), alim(2), size (C, 1)), C, a);
	use_map = true;
end
% from the farthest to the nearest angle (to the highlighted angle, or to 0 degrees):
if isempty (a_hl)
	a0 = 0;
else
	a0 = a_hl;
end
[~, order] = sort (abs (a - a0), 'descend');
h = zeros (size (a));
for k = order
	h(k) = plot (ax, fg, L(k,:), 'color', col(k,:), 'linewidth', style.lineWidth);
end
if ~isempty (a_hl)
	h_hl = plot (ax, fg, L_hl, 'color', [0 0 0], 'linewidth', 2 * style.lineWidth);
	[a, i] = sort ([a a_hl]); % (for the legend)
	h = [h h_hl](i);
end
hold (ax, 'off');
grid (ax, 'on');
key = [];
switch opts.curves_key
	case 'colorbar'
		if use_map
			colormap (ax, C);
			caxis (ax, alim);
			key = colorbar (ax);
			t = __angle_ticks (alim);
			set (key, 'xgrid', 'off', 'ygrid', 'off', 'ytick', t, 'yticklabel', __deg_labels (t));
			ylabel (key, 'Angle');
			if ~isempty (a_hl) % (Octave: the colour bar is an axes)
				line (get (key, 'xlim'), [a_hl a_hl], 'parent', key, 'color', [0 0 0], 'linewidth', 2 * style.lineWidth);
			end
		end
	case 'legend'
		key = legend (ax, h, arrayfun (@(x) sprintf ('%g°', x), a, 'UniformOutput', false), 'location', 'northeastoutside');
end


function cb = __map (ax, fg, A, D, opts, norm_txt)
% lower panel: map of the levels relative to the reference
edges = opts.map_levels; % contour lines and band edges (sorted)
lo = edges(1); hi = edges(end);
s = min (diff (edges)); % narrowest band (for tolerances)
cent = (edges(1:end-1) + edges(2:end)) / 2; % band centres; colours from the lowest to the highest centre
C = __colormap (opts.map_colormap, 256);
if numel (cent) > 1
	colour_of = @(v) interp1 (linspace (0, 1, 256), C, min (max ((v - cent(1)) / (cent(end) - cent(1)), 0), 1));
else
	colour_of = @(v) repmat (C(end,:), numel (v), 1);
end
nc = 1024; % entries of the colour map of the axes (colour bar)
v = lo + (hi - lo) * ((1:nc) - 0.5) / nc;
if strcmp (opts.map_fill, 'bands')
	b = sum (v(:) >= edges(2:end-1), 2)' + 1; % band of each entry
	cmap = colour_of (cent(b));
else
	cmap = colour_of (v);
end
colormap (ax, cmap);
caxis (ax, [lo hi]);
hold (ax, 'on');
do_fill = any (strcmp (opts.map_style, {'both', 'fill'}));
if do_fill
	% levels outside the range have the colour of the nearest end:
	Dc = min (max (D, lo + 1e-6*s), hi - 1e-6*s);
	if numel (A) < 2
		error ('mataa_plot_polars: the map needs at least two angles.');
	end
	if strcmp (opts.map_fill, 'bands')
		[~, hc] = contourf (ax, fg, A, Dc, edges, 'linestyle', 'none');
		% colour of each band from its centre (contourf colours a band by its lower edge, which is ambiguous at the edge):
		for p = findobj (hc, 'type', 'patch')'
			e = get (p, 'cdata')(1);
			[~, j] = min (abs (edges(1:end-1) - e));
			set (p, 'facecolor', colour_of (cent(j)));
		end
	else
		pcolor (ax, fg, A, Dc);
		shading (ax, 'interp');
	end
end
if any (strcmp (opts.map_style, {'both', 'lines'}))
	if numel (A) < 2
		error ('mataa_plot_polars: the map needs at least two angles.');
	end
	if strcmp (opts.map_linecolor, 'levels')
		[~, hl] = contour (ax, fg, A, D, edges, 'linewidth', opts.map_linewidth);
		for p = findobj (hl, 'type', 'patch')'
			set (p, 'edgecolor', colour_of (get (p, 'cdata')(1)));
		end
	else
		contour (ax, fg, A, D, edges, 'linecolor', opts.map_linecolor, 'linewidth', opts.map_linewidth);
	end
end
hold (ax, 'off');
axis (ax, [min(fg) max(fg) min(A) max(A)]);
grid (ax, 'off');
set (ax, 'layer', 'top');
cb = [];
if opts.map_colorbar
	cb = colorbar (ax);
	set (cb, 'xgrid', 'off', 'ygrid', 'off');
	if isempty (opts.map_ticks)
		% at the levels if 0 dB is one of them, otherwise at the band centres; at most about 7, including 0 dB:
		if any (abs (edges) < 1e-9*s) || ~any (abs (cent) < 1e-9*s)
			t = edges;
		else
			t = cent;
		end
		n = ceil (numel (t) / 7);
		[~, j0] = min (abs (t));
		t = t(mod ((1:numel (t)) - j0, n) == 0);
	else
		t = sort (opts.map_ticks(:)');
	end
	set (cb, 'ytick', t);
	ylabel (cb, sprintf ('dB %s', norm_txt));
end
