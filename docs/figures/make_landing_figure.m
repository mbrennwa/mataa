% make_landing_figure.m
%
% DESCRIPTION:
% Builds the figure on the landing page of the manual: four panels (impulse
% response, SPL curves, impedance, directivity) from measurements of the CAFMEH
% loudspeaker project (see data/README.txt). The figure is drawn twice, in the
% colours of the light and the dark theme of the manual, and written to
% docs/images/landing_light.png and docs/images/landing_dark.png.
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
% the Free Software Foundation; either version 2 of the License, or
% (at your option) any later version.
%
% MATAA is distributed in the hope that it will be useful,
% but WITHOUT ANY WARRANTY; without even the implied warranty of
% MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
% GNU General Public License for more details.

1; % this is a script file, not a function file

function c = hex2rgb (h)
  c = [hex2dec(h(2:3)) hex2dec(h(4:5)) hex2dec(h(6:7))] / 255;
end

function T = theme (name)
  % colours of the Furo theme used by the manual
  switch name
    case 'light'
      T.bg = '#ffffff'; T.fg = '#000000'; T.fg2 = '#5a5c63'; T.border = '#eeebee'; T.brand = '#0a4bff';
    case 'dark'
      T.bg = '#131416'; T.fg = '#cfd0d0'; T.fg2 = '#9ca0a5'; T.border = '#303335'; T.brand = '#3d94ff';
  end
  T.name = name;
  T.font = 'Liberation Sans';
  T.size = 11;
end

function c = fade (colour, bg, w)
  % colour mixed with the background: w = 1 is the colour, w = 0 the background
  c = w * hex2rgb (colour) + (1 - w) * hex2rgb (bg);
end

function style_axes (ax, T)
  set (ax, 'box', 'off', 'color', hex2rgb (T.bg), 'xcolor', hex2rgb (T.fg2), 'ycolor', hex2rgb (T.fg2), ...
       'fontname', T.font, 'fontsize', T.size, 'linewidth', 1, 'tickdir', 'out', 'ticklength', [0.012 0.012], ...
       'gridcolor', hex2rgb (T.border), 'gridalpha', 1, 'minorgridlinestyle', 'none', 'gridlinestyle', '-', 'layer', 'top', ...
       'xminortick', 'off', 'yminortick', 'off');
  grid (ax, 'on');
end

function label (ax, T, xl, yl)
  h = xlabel (ax, xl); set (h, 'color', hex2rgb (T.fg2), 'fontname', T.font, 'fontsize', T.size);
  h = ylabel (ax, yl); set (h, 'color', hex2rgb (T.fg2), 'fontname', T.font, 'fontsize', T.size);
end

function panel_title (ax, T, str)
  text (ax, 0, 1.12, str, 'units', 'normalized', 'fontname', T.font, 'fontsize', T.size + 2, ...
        'fontweight', 'bold', 'color', hex2rgb (T.fg), 'horizontalalignment', 'left');
end

function freq_ticks (ax, f)
  names = containers.Map ({100, 200, 500, 1000, 2000, 5000, 10000, 20000}, {'100', '200', '500', '1k', '2k', '5k', '10k', '20k'});
  set (ax, 'xtick', f, 'xticklabel', cellfun (@(x) names(x), num2cell (f), 'uniformoutput', false));
end

function draw (T, outfile, datadir)
  bg = hex2rgb (T.bg); brand = hex2rgb (T.brand);
  fig = figure ('visible', 'off', 'color', bg, 'inverthardcopy', 'off', ...
                'paperunits', 'inches', 'papersize', [10 6.2], 'paperposition', [0 0 10 6.2]);
  W = 0.40; H = 0.28; X = [0.075 0.575]; Y = [0.60 0.12];
  set (groot, 'defaultlinelinewidth', 1.6);

  % --- (1) impulse response ---------------------------------------------
  ax = axes ('position', [X(1) Y(1) W H]);
  [t, h] = mataa_import_TMD (fullfile (datadir, 'impulse_response.tmd'), 10);
  t_start = mataa_guess_IR_start (h, t, [], 0);
  t0 = t_start - 0.1e-3;
  plot ((t - t0) * 1e3, h, 'color', brand);
  axis ([0 2.5 -0.25 0.4]);
  set (ax, 'xtick', 0:0.5:2.5, 'ytick', -0.2:0.2:0.4);
  style_axes (ax, T); label (ax, T, 'Time (ms)', 'Amplitude'); panel_title (ax, T, 'Impulse response');

  % --- (2) SPL curves -------------------------------------------------------
  ax = axes ('position', [X(2) Y(1) W H]);
  angles = [0 60]; weights = [1 0.45];
  for k = 1:numel (angles)
    [f, mag] = mataa_import_FRD (fullfile (datadir, sprintf ('spl_%ddeg.frd', angles(k))));
    col = fade (T.brand, T.bg, weights(k));
    semilogx (f, mag, 'color', col); hold on
    text (12000, interp1 (f, mag, 12000) + 3, sprintf ('%d°', angles(k)), 'color', col, 'fontname', T.font, ...
          'fontsize', T.size, 'horizontalalignment', 'center', 'verticalalignment', 'bottom');
  end
  hold off
  axis ([500 16000 80 120]);
  style_axes (ax, T); freq_ticks (ax, [500 1000 2000 5000 10000]); set (ax, 'ytick', 80:10:120);
  label (ax, T, 'Frequency (Hz)', 'SPL (dB)'); panel_title (ax, T, 'SPL');

  % --- (3) impedance ----------------------------------------------------
  ax = axes ('position', [X(1) Y(2) W H]);
  [f, mag] = mataa_import_FRD (fullfile (datadir, 'impedance.frd'));
  semilogx (f, mag, 'color', brand);
  axis ([100 20000 0 45]);
  style_axes (ax, T); freq_ticks (ax, [100 1000 10000]);
  set (ax, 'ytick', 0:10:40);
  label (ax, T, 'Frequency (Hz)', 'Impedance (Ohm)'); panel_title (ax, T, 'Impedance');

  % --- (4) directivity ----------------------------------------------------
  ax = axes ('position', [X(2) Y(2) W H]);
  deg = 0:10:90; fmin = 0; fmax = Inf;
  for k = 1:numel (deg)
    [f, mag] = mataa_import_FRD (fullfile (datadir, sprintf ('spl_%ddeg.frd', deg(k))));
    F{k} = f; M{k} = mag; fmin = max (fmin, min (f)); fmax = min (fmax, max (f));
  end
  fg = logspace (log10 (max (fmin, 500)), log10 (min (fmax, 16000)), 200);
  S = zeros (numel (deg), numel (fg));
  for k = 1:numel (deg)
    S(k,:) = interp1 (F{k}, M{k}, fg);
  end
  S = S - (S(1,:) + 2 * S(2,:)) / 3;            % dB re the mean within +/-10 degrees
  A = [-fliplr(deg(2:end)) deg]; D = [flipud(S(2:end,:)); S];
  levels = -30:3:0;
  colormap (ax, fade_map (T, numel (levels) - 1));
  contourf (fg, A, D, levels, 'linestyle', 'none'); hold on
  contour (fg, A, D, [-6 -12 -18], 'linecolor', bg, 'linewidth', 0.8); hold off
  set (ax, 'xscale', 'log'); caxis ([-30 0]);
  axis ([min(fg) max(fg) -90 90]);
  style_axes (ax, T); grid (ax, 'off'); freq_ticks (ax, [500 1000 2000 5000 10000]);
  set (ax, 'ytick', -90:45:90, 'layer', 'top');
  label (ax, T, 'Frequency (Hz)', 'Angle (deg)'); panel_title (ax, T, 'Directivity');

  print (fig, outfile, '-dpng', '-r200');
  close (fig);
end

function m = fade_map (T, n)
  % one-hue colour map from nearly the background colour to the brand colour
  w = linspace (0.12, 1, n)';
  m = w * hex2rgb (T.brand) + (1 - w) * hex2rgb (T.bg);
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
