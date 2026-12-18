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

function freq_ticks (ax, f)
names = containers.Map ({100, 200, 500, 1000, 2000, 5000, 10000, 20000}, {'100', '200', '500', '1k', '2k', '5k', '10k', '20k'});
% log scale set here, as in mataa_plot_two_logX (semilogx would add minor ticks)
set (ax, 'xscale', 'log', 'xtick', f, 'xticklabel', cellfun (@(x) names(x), num2cell (f), 'uniformoutput', false));
end

function [f, mag] = polar_spl (datadir, angle)
% SPL at 2.83 V rms from the impulse response measured at 'angle'. All angles come from
% the same polar measurement in datadir/polars.mat (t, h(:,k) for angles(k), setup;
% 1 V rms test signal, so the impulse responses are in Pa/V, see README.txt). Processing
% as in the plot_polars.m script of the measurement: gate from 0.3 ms before the direct
% pulse (peak of |h| within -0.5 ... +1.5 ms of the expected arrival time) to 1/365 s
% after it, hard start, quarter-cosine fade-out over 15 % of the gate, zero padding to
% 50 Hz frequency spacing, 1/24 octave smoothing. The SPL is multiplied by 2.83 V rms.
persistent P
if isempty (P)
	P = load (fullfile (datadir, 'polars.mat'));
end
c_sound = 343; t_win = [-0.5 1.5]*1e-3;
t_pre = 0.3e-3; T_gate = 1/365; fade_frac = 0.15; df_FR = 50; res = 1/24;
k = find (P.angles == angle);
if isempty (k)
	error ('make_landing_figure: no polar data at %g degrees.', angle);
end
t = P.t; h = P.h(:,k);
t_arr = P.setup.mic_dist / c_sound;
iw = find (t >= t_arr + t_win(1) & t <= t_arr + t_win(2));
[~, ip] = max (abs (h(iw)));
preproc = struct ('t_pre', t_pre, 't_len', T_gate, 't_tail', fade_frac * (t_pre + T_gate), ...
	'window_shape', {{'rect', 'sin'}}, 't0', t(iw(ip)), 'df', df_FR);
[mag, ~, f] = mataa_IR_to_FR (h * 2.83, t, res, 'Pa', preproc); % sound pressure at 2.83 V rms
fi = logspace (log10 (400), log10 (20000), 600);   % 1/100 octave, enough for a smooth line
mag = interp1 (f, mag, fi); f = fi;
end

function draw (T, outfile, datadir)
bg = hex2rgb (T.bg); brand = hex2rgb (T.brand);
% same size on screen and on paper, otherwise the text is rendered for one shape and stretched to the other
sz = [10 6.6];
fig = figure ('visible', 'off', 'color', bg, 'inverthardcopy', 'off', 'units', 'inches', 'position', [0 0 sz], ...
	'paperunits', 'inches', 'papersize', sz, 'paperposition', [0 0 sz]);
W = 0.40; H = 0.355; X = [0.08 0.58]; Y = [0.595 0.105];
% colours of the theme, on top of the common style of the MATAA plots
mataa_plot_style (fig, struct ('fontName', T.font, 'fontSize', T.size, 'lineWidth', 1.6));
set (fig, 'defaultaxescolor', hex2rgb (T.bg), 'defaultaxesxcolor', hex2rgb (T.fg), 'defaultaxesycolor', hex2rgb (T.fg), ...
	'defaultaxesgridcolor', hex2rgb (T.border), 'defaulttextcolor', hex2rgb (T.fg));

% --- (1) impulse response ---------------------------------------------
ax = axes ('position', [X(1) Y(1) W H]);
[t, h] = mataa_import_TMD (fullfile (datadir, 'impulse_response.tmd'), 10);
t_start = mataa_guess_IR_start (h, t, [], 0);
t0 = t_start - 0.1e-3;
plot ((t - t0) * 1e3, h, 'color', hex2rgb (T.green));
axis ([0 1.5 -0.25 0.4]);
set (ax, 'xtick', 0:0.5:1.5, 'ytick', -0.2:0.2:0.4);
xlabel ('Time (ms)'); ylabel ('Impulse Response (Pa/V)');

% --- (2) SPL curves -------------------------------------------------------
ax = axes ('position', [X(2) Y(1) W H]);
angles = [0 60]; colours = {brand, hex2rgb(T.red)};
for k = 1:numel (angles)
	[f, mag] = polar_spl (datadir, angles(k));
	col = colours{k};
	plot (f, mag, 'color', col); hold on
	if angles(k) == 0  % label above the curve at 12 kHz
		fl = 12000; yl = interp1 (f, mag, fl) + 3; va = 'bottom';
	else               % label below the curve near 8 kHz
		fl = 8000; yl = min (mag(f > 6500 & f < 9500)) - 1.5; va = 'top';
	end
	text (fl, yl, sprintf ('%d°', angles(k)), 'color', col, 'horizontalalignment', 'center', 'verticalalignment', va);
end
hold off
axis ([500 20000 70 120]);
freq_ticks (ax, [500 1000 2000 5000 10000 20000]); set (ax, 'ytick', 70:10:120);
xlabel ('Frequency (Hz)'); ylabel ('SPL (dB-SPL)');

% --- (3) impedance ----------------------------------------------------
ax = axes ('position', [X(1) Y(2) W H]);
[f, mag] = mataa_import_FRD (fullfile (datadir, 'impedance.frd'));
plot (f, mag, 'color', hex2rgb (T.pink));
axis ([100 20000 0 45]);
freq_ticks (ax, [100 200 500 1000 2000 5000 10000 20000]);
set (ax, 'ytick', 0:10:40);
xlabel ('Frequency (Hz)'); ylabel ('Impedance (Ω)');

% --- (4) directivity ----------------------------------------------------
ax = axes ('position', [X(2) Y(2) W H]);
A = -90:2:90;
fg = logspace (log10 (500), log10 (20000), 200);
D = zeros (numel (A), numel (fg));
for k = 1:numel (A)
	[f, mag] = polar_spl (datadir, A(k));
	D(k,:) = interp1 (f, mag, fg);
end
D = D - mean (D(abs (A) <= 10,:), 1);         % dB re the mean within +/-10 degrees
D = max (D, -31.4);                           % below the lowest band: fill with the lowest colour (left white otherwise)
levels = -31.5:3:1.5;                         % 3 dB bands centred on 0, -3, -6, ... dB
colormap (ax, jet (numel (levels) - 1));
contourf (fg, A, D, levels, 'linestyle', 'none'); hold on
contour (fg, A, D, levels(1:end-1), 'linecolor', [0 0 0], 'linewidth', 0.6); hold off
caxis ([levels(1) levels(end)]);
axis ([min(fg) max(fg) -90 90]);
grid (ax, 'off'); freq_ticks (ax, [500 1000 2000 5000 10000 20000]);
set (ax, 'ytick', -90:45:90, 'yticklabel', arrayfun (@(a) sprintf ('%d°', a), -90:45:90, 'uniformoutput', false), 'layer', 'top');
xlabel ('Frequency (Hz)'); ylabel ('Angle');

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
