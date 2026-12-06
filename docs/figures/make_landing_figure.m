% make_landing_figure.m
%
% DESCRIPTION:
% Builds the figure on the landing page of the manual: four panels (impulse
% response, SPL curves, impedance, directivity) from measurements of the CAFMEH
% loudspeaker project (see data/README.txt). The figure is drawn twice, in the
% colours of the light and the dark theme of the manual, and written to
% docs/images/landing_light.png and docs/images/landing_dark.png. Needs rsvg-convert
% (Debian: librsvg2-bin) and the Arial font (ttf-mscorefonts-installer).
%
% EXAMPLE:
% Run this script with Octave from any directory:
% $ octave docs/figures/make_landing_figure.m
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
% SPDX-License-Identifier: GPL-3.0-or-later

1; % this is a script file, not a function file

function c = hex2rgb (h)
c = [hex2dec(h(2:3)) hex2dec(h(4:5)) hex2dec(h(6:7))] / 255;
end

function T = theme (name)
% colours of the Furo theme used by the manual
switch name
	case 'light'
		T.bg = '#ffffff'; T.fg = '#000000'; T.fg2 = '#5a5c63'; T.border = '#eeebee'; T.brand = '#0a4bff'; T.red = '#b30000'; T.green = '#00873c'; T.pink = '#d6336c';
	case 'dark'
		T.bg = '#131416'; T.fg = '#cfd0d0'; T.fg2 = '#9ca0a5'; T.border = '#303335'; T.brand = '#3d94ff'; T.red = '#ee5151'; T.green = '#4cc38a'; T.pink = '#f06595';
end
T.name = name;
T.font = 'Arial'; % needs the Arial font (Debian: ttf-mscorefonts-installer); the figures are not written otherwise
T.size = 13;
end

function style_axes (ax, T)
% full frame; grid below the data
set (ax, 'box', 'on', 'color', hex2rgb (T.bg), 'xcolor', hex2rgb (T.fg), 'ycolor', hex2rgb (T.fg), ...
	'fontname', T.font, 'fontsize', T.size, 'linewidth', 1.2, 'tickdir', 'in', 'ticklength', [0.012 0.012], ...
	'gridcolor', hex2rgb (T.border), 'gridalpha', 1, 'minorgridlinestyle', 'none', 'gridlinestyle', '-', 'layer', 'bottom', ...
	'xminortick', 'off', 'yminortick', 'off');
grid (ax, 'on');
end

function label (ax, T, xl, yl)
h = xlabel (ax, xl); set (h, 'color', hex2rgb (T.fg), 'fontname', T.font, 'fontsize', T.size);
h = ylabel (ax, yl); set (h, 'color', hex2rgb (T.fg), 'fontname', T.font, 'fontsize', T.size);
end

function freq_ticks (ax, f)
names = containers.Map ({100, 200, 500, 1000, 2000, 5000, 10000, 20000}, {'100', '200', '500', '1k', '2k', '5k', '10k', '20k'});
set (ax, 'xtick', f, 'xticklabel', cellfun (@(x) names(x), num2cell (f), 'uniformoutput', false));
end

function [f, mag] = polar_spl (datadir, angle)
% SPL at 2.83 V rms from the impulse response measured at 'angle'. All angles come from
% the same files in datadir (impulse responses in Pa, measured with a 0.1414 V rms test
% signal, see README.txt). They are processed as in CAFMEH (PROTOTYPE-2/measurements/polars/
% polarplots.m): 3.6 ms gate, divided by the drive level of the measurement (Pa/V),
% multiplied by 2.83 V rms, 1/12 octave smoothing. Zero padding to 100 ms gives a fine
% frequency grid, so the smoothed curve has no straight segments.
U0 = sqrt (2) / 10;   % drive level (V rms) of the measurements
[t, h] = mataa_import_TMD (fullfile (datadir, sprintf ('spl_%ddeg.tmd', angle)), 10);
[h, t] = mataa_signal_crop (h, t, 0, 3.6e-3);
h = h / U0;   % impulse response in Pa/V (independent of the drive level)
h = h * 2.83; % sound pressure at 2.83 V rms, in Pa
[h, t] = mataa_signal_pad_Zeros (h, t, 0.1);
[mag, ph, f] = mataa_IR_to_FR (h, t, 0, 'Pa');
[mag, ~, f] = mataa_FR_smooth (mag, ph, f, 1/12);
fi = logspace (log10 (300), log10 (20000), 600);   % 1/100 octave, enough for a smooth line
mag = interp1 (f, mag, fi); f = fi;
end

function draw (T, outfile, datadir)
bg = hex2rgb (T.bg); brand = hex2rgb (T.brand);
% same size on screen and on paper, otherwise the text is rendered for one shape and stretched to the other
sz = [10 6.6];
fig = figure ('visible', 'off', 'color', bg, 'inverthardcopy', 'off', 'units', 'inches', 'position', [0 0 sz], ...
	'paperunits', 'inches', 'papersize', sz, 'paperposition', [0 0 sz]);
W = 0.40; H = 0.355; X = [0.08 0.58]; Y = [0.595 0.105];
set (groot, 'defaultlinelinewidth', 1.6, 'defaultlinelinejoin', 'round');

% --- (1) impulse response ---------------------------------------------
ax = axes ('position', [X(1) Y(1) W H]);
[t, h] = mataa_import_TMD (fullfile (datadir, 'impulse_response.tmd'), 10);
t_start = mataa_guess_IR_start (h, t, [], 0);
t0 = t_start - 0.1e-3;
plot ((t - t0) * 1e3, h, 'color', hex2rgb (T.green));
axis ([0 1.5 -0.25 0.4]);
set (ax, 'xtick', 0:0.5:1.5, 'ytick', -0.2:0.2:0.4);
style_axes (ax, T); label (ax, T, 'Time (ms)', 'Impulse Response (Pa/V)');

% --- (2) SPL curves -------------------------------------------------------
ax = axes ('position', [X(2) Y(1) W H]);
angles = [0 60]; colours = {brand, hex2rgb(T.red)};
for k = 1:numel (angles)
	[f, mag] = polar_spl (datadir, angles(k));
	col = colours{k};
	semilogx (f, mag, 'color', col); hold on
	if angles(k) == 0  % label above the curve at 12 kHz
		fl = 12000; yl = interp1 (f, mag, fl) + 3; va = 'bottom';
	else               % label below the curve near 8 kHz
		fl = 8000; yl = min (mag(f > 6500 & f < 9500)) - 1.5; va = 'top';
	end
	text (fl, yl, sprintf ('%d°', angles(k)), 'color', col, 'fontname', T.font, ...
		'fontsize', T.size, 'horizontalalignment', 'center', 'verticalalignment', va);
end
hold off
axis ([500 16000 80 120]);
style_axes (ax, T); freq_ticks (ax, [500 1000 2000 5000 10000]); set (ax, 'ytick', 80:10:120);
label (ax, T, 'Frequency (Hz)', 'SPL (dB-SPL)');

% --- (3) impedance ----------------------------------------------------
ax = axes ('position', [X(1) Y(2) W H]);
[f, mag] = mataa_import_FRD (fullfile (datadir, 'impedance.frd'));
semilogx (f, mag, 'color', hex2rgb (T.pink));
axis ([100 20000 0 45]);
style_axes (ax, T); freq_ticks (ax, [100 200 500 1000 2000 5000 10000 20000]);
set (ax, 'ytick', 0:10:40);
label (ax, T, 'Frequency (Hz)', 'Impedance (Ω)');

% --- (4) directivity ----------------------------------------------------
ax = axes ('position', [X(2) Y(2) W H]);
deg = 0:10:90; fmin = 0; fmax = Inf;
for k = 1:numel (deg)
	[f, mag] = polar_spl (datadir, deg(k));
	F{k} = f; M{k} = mag; fmin = max (fmin, min (f)); fmax = min (fmax, max (f));
end
fg = logspace (log10 (max (fmin, 500)), log10 (min (fmax, 16000)), 200);
S = zeros (numel (deg), numel (fg));
for k = 1:numel (deg)
	S(k,:) = interp1 (F{k}, M{k}, fg);
end
S = S - (S(1,:) + 2 * S(2,:)) / 3;            % dB re the mean within +/-10 degrees
A = [-fliplr(deg(2:end)) deg]; D = [flipud(S(2:end,:)); S];
levels = -31.5:3:1.5;                         % 3 dB bands centred on 0, -3, -6, ... dB
colormap (ax, jet (numel (levels) - 1));
contourf (fg, A, D, levels, 'linestyle', 'none'); hold on
contour (fg, A, D, levels(1:end-1), 'linecolor', [0 0 0], 'linewidth', 0.6); hold off
set (ax, 'xscale', 'log'); caxis ([levels(1) levels(end)]);
axis ([min(fg) max(fg) -90 90]);
style_axes (ax, T); grid (ax, 'off'); freq_ticks (ax, [500 1000 2000 5000 10000]);
set (ax, 'ytick', -90:45:90, 'yticklabel', arrayfun (@(a) sprintf ('%d°', a), -90:45:90, 'uniformoutput', false), 'layer', 'top');
label (ax, T, 'Frequency (Hz)', 'Angle');

% frame on top of the data: an empty, transparent axes over each panel
for ax = findobj (fig, 'type', 'axes')'
	fr = axes ('position', get (ax, 'position'), 'color', 'none', 'box', 'on', 'xtick', [], 'ytick', [], ...
		'xcolor', hex2rgb (T.fg), 'ycolor', hex2rgb (T.fg), 'linewidth', get (ax, 'linewidth'));
end

% Octave's PNG output draws thick lines in pieces (square ends, gaps at the
% joints); write SVG and render it with rsvg-convert, which honours round joins
svg = [tempname() '.svg'];
print (fig, svg, '-dsvg');
close (fig);
txt = fileread (svg);
% all text must be set in Arial (otherwise a substitute font was used silently)
fam = regexp (txt, 'font-family="([^"]*)"', 'tokens');
fam = unique (cellfun (@(c) c{1}, fam, 'UniformOutput', false));
if ! isempty (setdiff (fam, {'Arial'}))
	error ('%s: text is not set in Arial (found: %s). Install the Arial font (Debian: ttf-mscorefonts-installer) and set fontname Arial for all text.', mfilename (), strjoin (fam, ', '));
end
[st, out] = system ('fc-list Arial');
if st || isempty (strtrim (out))
	error ('%s: the Arial font is not installed (Debian: ttf-mscorefonts-installer).', mfilename ());
end
txt = regexprep (txt, 'stroke-linecap="[a-z]+"', 'stroke-linecap="round"');
txt = regexprep (txt, 'stroke-linejoin="[a-z]+"', 'stroke-linejoin="round"');
fid = fopen (svg, 'w'); fputs (fid, txt); fclose (fid);
[st, msg] = system (sprintf ('rsvg-convert -w 2000 -b "%s" -o "%s" "%s"', T.bg, outfile, svg));
delete (svg);
if st
	error ('make_landing_figure: rsvg-convert failed (install librsvg2-bin): %s', msg);
end
end

here = fileparts (mfilename ('fullpath'));
root = fullfile (here, '..', '..');
addpath (fullfile (root, 'mataa_tools'));
datadir = fullfile (here, 'data');
imgdir = fullfile (root, 'docs', 'images');
for name = {'light', 'dark'}
	draw (theme (name{1}), fullfile (imgdir, sprintf ('landing_%s.png', name{1})), datadir);
	printf ('wrote %s\n', fullfile (imgdir, sprintf ('landing_%s.png', name{1})));
end
