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
      T.bg = '#ffffff'; T.fg = '#000000'; T.fg2 = '#5a5c63'; T.border = '#eeebee'; T.brand = '#0a4bff'; T.red = '#b30000';
    case 'dark'
      T.bg = '#131416'; T.fg = '#cfd0d0'; T.fg2 = '#9ca0a5'; T.border = '#303335'; T.brand = '#3d94ff'; T.red = '#ee5151';
  end
  T.name = name;
  T.font = 'Arial'; % Liberation Sans is used where Arial is not installed
  T.size = 12;
end

function style_axes (ax, T)
  % full frame; grid below the data
  set (ax, 'box', 'on', 'color', hex2rgb (T.bg), 'xcolor', hex2rgb (T.fg2), 'ycolor', hex2rgb (T.fg2), ...
       'fontname', T.font, 'fontsize', T.size, 'linewidth', 1, 'tickdir', 'in', 'ticklength', [0.012 0.012], ...
       'gridcolor', hex2rgb (T.border), 'gridalpha', 1, 'minorgridlinestyle', 'none', 'gridlinestyle', '-', 'layer', 'bottom', ...
       'xminortick', 'off', 'yminortick', 'off');
  grid (ax, 'on');
end

function label (ax, T, xl, yl)
  h = xlabel (ax, xl); set (h, 'color', hex2rgb (T.fg2), 'fontname', T.font, 'fontsize', T.size);
  h = ylabel (ax, yl); set (h, 'color', hex2rgb (T.fg2), 'fontname', T.font, 'fontsize', T.size);
end

function panel_title (ax, T, str, boxed)
  % title inside the panel (top right), same font as the axes; boxed = true puts it on the background colour
  h = text (ax, 0.975, 0.95, str, 'units', 'normalized', 'fontname', T.font, 'fontsize', T.size, ...
            'color', hex2rgb (T.fg2), 'horizontalalignment', 'right', 'verticalalignment', 'top');
  if nargin > 3 && boxed
    set (h, 'backgroundcolor', hex2rgb (T.bg), 'margin', 3);
  end
end

function freq_ticks (ax, f)
  names = containers.Map ({100, 200, 500, 1000, 2000, 5000, 10000, 20000}, {'100', '200', '500', '1k', '2k', '5k', '10k', '20k'});
  set (ax, 'xtick', f, 'xticklabel', cellfun (@(x) names(x), num2cell (f), 'uniformoutput', false));
end

function draw (T, outfile, datadir)
  bg = hex2rgb (T.bg); brand = hex2rgb (T.brand);
  fig = figure ('visible', 'off', 'color', bg, 'inverthardcopy', 'off', ...
                'paperunits', 'inches', 'papersize', [10 6.6], 'paperposition', [0 0 10 6.6]);
  W = 0.405; H = 0.37; X = [0.075 0.575]; Y = [0.57 0.095];
  set (groot, 'defaultlinelinewidth', 1.6);

  % --- (1) impulse response ---------------------------------------------
  ax = axes ('position', [X(1) Y(1) W H]);
  [t, h] = mataa_import_TMD (fullfile (datadir, 'impulse_response.tmd'), 10);
  t_start = mataa_guess_IR_start (h, t, [], 0);
  t0 = t_start - 0.1e-3;
  plot ((t - t0) * 1e3, h, 'color', brand);
  axis ([0 1.5 -0.25 0.4]);
  set (ax, 'xtick', 0:0.5:1.5, 'ytick', -0.2:0.2:0.4);
  style_axes (ax, T); label (ax, T, 'Time (ms)', 'Pressure (Pa)'); panel_title (ax, T, 'Impulse response');

  % --- (2) SPL curves -------------------------------------------------------
  ax = axes ('position', [X(2) Y(1) W H]);
  angles = [0 60]; colours = {brand, hex2rgb(T.red)};
  for k = 1:numel (angles)
    [f, mag] = mataa_import_FRD (fullfile (datadir, sprintf ('spl_%ddeg.frd', angles(k))));
    col = colours{k};
    semilogx (f, mag, 'color', col); hold on
    text (12000, interp1 (f, mag, 12000) + 3, sprintf ('%d°', angles(k)), 'color', col, 'fontname', T.font, ...
          'fontsize', T.size, 'horizontalalignment', 'center', 'verticalalignment', 'bottom');
  end
  hold off
  axis ([500 16000 80 120]);
  style_axes (ax, T); freq_ticks (ax, [500 1000 2000 5000 10000]); set (ax, 'ytick', 80:10:120);
  label (ax, T, 'Frequency (Hz)', 'SPL (dB-SPL)'); panel_title (ax, T, 'SPL');

  % --- (3) impedance ----------------------------------------------------
  ax = axes ('position', [X(1) Y(2) W H]);
  [f, mag] = mataa_import_FRD (fullfile (datadir, 'impedance.frd'));
  semilogx (f, mag, 'color', brand);
  axis ([100 20000 0 45]);
  style_axes (ax, T); freq_ticks (ax, [100 200 500 1000 2000 5000 10000 20000]);
  set (ax, 'ytick', 0:10:40);
  label (ax, T, 'Frequency (Hz)', 'Impedance (Ω)'); panel_title (ax, T, 'Impedance');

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
  levels = -31.5:3:1.5;                         % 3 dB bands centred on 0, -3, -6, ... dB
  colormap (ax, jet (numel (levels) - 1));
  contourf (fg, A, D, levels, 'linestyle', 'none'); hold on
  contour (fg, A, D, levels(1:end-1), 'linecolor', [0 0 0], 'linewidth', 0.6); hold off
  set (ax, 'xscale', 'log'); caxis ([levels(1) levels(end)]);
  axis ([min(fg) max(fg) -90 90]);
  style_axes (ax, T); grid (ax, 'off'); freq_ticks (ax, [500 1000 2000 5000 10000]);
  set (ax, 'ytick', -90:45:90, 'layer', 'top');
  label (ax, T, 'Frequency (Hz)', 'Angle (degrees)'); panel_title (ax, T, 'Directivity', true);

  print (fig, outfile, '-dpng', '-r200');
  close (fig);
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
