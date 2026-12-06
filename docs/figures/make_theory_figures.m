% make_theory_figures.m
%
% DESCRIPTION:
% Builds the figures of the theory page 'From impulse response to SPL curve'
% (docs/theory/ir_to_spl.rst). The data come from the example script
% mataa_scripts/mataa_example_IR_to_SPL.m, so the figures show exactly what the
% commands on the page compute. Each figure is drawn in the colours of the light
% and the dark theme of the manual and written to docs/images/ir_to_spl_*_light.png
% and ..._dark.png. Needs rsvg-convert (Debian: librsvg2-bin) and the Arial font
% (ttf-mscorefonts-installer). Run it with the qt graphics toolkit for the best
% result.
%
% EXAMPLE:
% Run this script with Octave from any directory:
% $ octave docs/figures/make_theory_figures.m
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
% colours of the Furo theme used by the manual (same as make_landing_figure.m)
switch name
	case 'light'
		T.bg = '#ffffff'; T.fg = '#000000'; T.fg2 = '#5a5c63'; T.light = '#b8bac0'; T.border = '#eeebee'; T.brand = '#0a4bff'; T.red = '#b30000';
	case 'dark'
		T.bg = '#131416'; T.fg = '#cfd0d0'; T.fg2 = '#9ca0a5'; T.light = '#5d6066'; T.border = '#303335'; T.brand = '#3d94ff'; T.red = '#ee5151';
end
T.font = 'Arial';
T.size = 13;
end

function style_axes (ax, T)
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

function note (ax, T, x, y, txt, col, align)
text (ax, x, y, txt, 'color', col, 'fontname', T.font, 'fontsize', T.size, 'horizontalalignment', align);
end

function freq_axis (ax)
f = [30 100 300 1000 3000 10000];
names = {'30', '100', '300', '1k', '3k', '10k'};
set (ax, 'xscale', 'log', 'xtick', f, 'xticklabel', names);
end

function [fig, ax] = new_figure (T, sz)
% same size on screen and on paper, otherwise the text is rendered for one shape and stretched to the other
fig = figure ('visible', 'off', 'color', hex2rgb (T.bg), 'inverthardcopy', 'off', 'units', 'inches', 'position', [0 0 sz], ...
	'paperunits', 'inches', 'papersize', sz, 'paperposition', [0 0 sz]);
ax = axes ('position', [0.12 0.22 0.84 0.72]);
set (groot, 'defaultlinelinewidth', 1.6, 'defaultlinelinejoin', 'round');
end

function save_figure (fig, T, outfile)
% Octave's PNG output draws thick lines in pieces; write SVG and render it with rsvg-convert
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
[st, msg] = system (sprintf ('rsvg-convert -w 1400 -b "%s" -o "%s" "%s"', T.bg, outfile, svg));
delete (svg);
if st
	error ('make_theory_figures: rsvg-convert failed (install librsvg2-bin): %s', msg);
end
printf ('wrote %s\n', outfile);
end

function [x, y] = stairs_xy (f, mag)
% bins of width df centred on the frequency values
df = f(2) - f(1);
x = reshape ([f(:)' - df/2 ; f(:)' + df/2], 1, []);
y = reshape ([mag(:)' ; mag(:)'], 1, []);
end

% ---------------------------------------------------------------------------

here = fileparts (mfilename ('fullpath'));
root = fullfile (here, '..', '..');
addpath (fullfile (root, 'mataa_tools'));
addpath (fullfile (root, 'mataa_scripts'));
imgdir = fullfile (root, 'docs', 'images');

set (0, 'defaultfigurevisible', 'off');
mataa_example_IR_to_SPL;   % computes h0, t0, t_start, T, h, t, mag, f, hw, mag_p, f_p, mag_ref, f_ref
close all

for name = {'light', 'dark'}
	T_ = theme (name{1});
	out = @(n) fullfile (imgdir, sprintf ('ir_to_spl_%s_%s.png', n, name{1}));

	% (1) impulse response: flight time, gated part, rest ------------------------
	[fig, ax] = new_figure (T_, [7 3.2]);
	tm = t0 * 1e3; i1 = tm <= t_start*1e3; i2 = tm >= t_start*1e3 & tm <= (t_start+T)*1e3; i3 = tm >= (t_start+T)*1e3 & tm <= 15.5;
	plot (tm(i1), h0(i1)*1e3, 'color', hex2rgb (T_.light), tm(i2), h0(i2)*1e3, 'color', hex2rgb (T_.brand), ...
		tm(i3), h0(i3)*1e3, 'color', hex2rgb (T_.light));
	axis ([0 15.5 -70 120]);
	style_axes (ax, T_); label (ax, T_, 'Time (ms)', 'Amplitude (mPa/V)');
	note (ax, T_, (t_start + T/2)*1e3, 108, 'gate', hex2rgb (T_.brand), 'center');
	save_figure (fig, T_, out ('ir'));

	% (2) SPL of the gated impulse response: data points and bins ---------------
	[fig, ax] = new_figure (T_, [7 3.6]);
	[x, y] = stairs_xy (f, mag);
	plot (x, y, 'color', hex2rgb (T_.light), 'linewidth', 2.4); hold on
	plot (f, mag, '.', 'color', hex2rgb (T_.brand), 'markersize', 9); hold off
	axis ([100 22e3 40 100]); freq_axis (ax);
	style_axes (ax, T_); label (ax, T_, 'Frequency (Hz)', 'SPL (dB-SPL @ 1 Vrms)');
	save_figure (fig, T_, out ('gated'));

	% (3) periodic continuation implied by the Fourier transform -----------------
	[fig, ax] = new_figure (T_, [7 3.0]);
	tg = (t - t(1)) * 1e3; P = tg(end) + (tg(2) - tg(1));
	for k = -2:3
		if k == 0, continue, end
		plot (tg + k*P, h*1e3, 'color', hex2rgb (T_.light)); hold on
	end
	plot (tg, h*1e3, 'color', hex2rgb (T_.brand)); hold off
	axis ([-5 8 -70 120]);
	style_axes (ax, T_); label (ax, T_, 'Time (ms)', 'Amplitude (mPa/V)');
	save_figure (fig, T_, out ('periodic'));

	% (4) window -----------------------------------------------------------------
	[fig, ax] = new_figure (T_, [7 3.2]);
	w = mataa_signal_window (ones (size (h)), 'hann_half', [], 1/3);
	plot (tg, h*1e3, 'color', hex2rgb (T_.light), tg, 100*w, 'color', hex2rgb (T_.red), tg, hw*1e3, 'color', hex2rgb (T_.brand));
	axis ([0 tg(end) -70 120]);
	style_axes (ax, T_); label (ax, T_, 'Time (ms)', 'Amplitude (mPa/V) / window (%)');
	note (ax, T_, 0.55*tg(end), 102, 'window', hex2rgb (T_.red), 'left');
	save_figure (fig, T_, out ('window'));

	% (5) result: reference, gated, windowed and zero-padded ---------------------
	[fig, ax] = new_figure (T_, [7 3.6]);
	fmin = 1/T; k1 = f_p >= fmin; k2 = f_p <= fmin;
	semilogx (f_ref, mag_ref, 'color', hex2rgb (T_.red)); hold on
	plot (f, mag, '.', 'color', hex2rgb (T_.fg2), 'markersize', 7);
	plot (f_p(k1), mag_p(k1), 'color', hex2rgb (T_.brand));
	plot (f_p(k2), mag_p(k2), '--', 'color', hex2rgb (T_.brand)); hold off
	axis ([30 22e3 40 100]); freq_axis (ax);
	style_axes (ax, T_); label (ax, T_, 'Frequency (Hz)', 'SPL (dB-SPL @ 1 Vrms)');
	note (ax, T_, 40, 57, 'reference (15.5 ms)', hex2rgb (T_.red), 'left');
	note (ax, T_, 40, 51, 'gated (3.15 ms)', hex2rgb (T_.fg2), 'left');
	note (ax, T_, 40, 45, 'windowed and zero-padded', hex2rgb (T_.brand), 'left');
	save_figure (fig, T_, out ('result'));
end
