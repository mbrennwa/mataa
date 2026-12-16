function [h_dut, h_ref, ax] = mataa_plot_multitone (dut, ref, which)

% function [h_dut, h_ref, ax] = mataa_plot_multitone (dut, ref, which)
%
% DESCRIPTION:
% Plot a multitone result from mataa_measure_multitone. The device is blue on the left axis. ref is optional; when given and not empty, it is red on the right axis and is drawn underneath the device. The highest point of each spectrum is at the same height, and both axes use the same number of decibels per division, so the two channels can be compared by shape; their absolute levels are read on their own axes. Each channel shows two lines:
%   solid line (light blue / light red): spectrum, the level of each FFT bin (bin width fs/N, 1 Hz for the default period of 1 s). With which = 'mean' it is the average of the power spectra of the analysed periods (P_mean); with which = 'coh' it is the power spectrum of the averaged period (P_coh), where noise that is not synchronous with the stimulus drops by the number of analysed periods and distortion stays.
%   thick line along the tops of the tones: the stimulus tones, the levels of the excited bins joined by a line, with a dot at each tone.
% D_mtn_mean and D_mtn_coh summarise distortion and noise over the whole analysis band by power; the result fields band_P_mean and band_P_coh hold the power summed over each 1/6-octave band.
% Levels are RMS levels in the dB unit that belongs to the unit of the data (see mataa_lin_to_dB): dB-V (0 dB-V = 1 V RMS), dB-SPL (20 uPa RMS), dB-FS for uncalibrated data (AES17: a full-scale sine is at 0 dB-FS).
% The plot replaces the content of the current figure (a figure is opened if there is none). For a separate window, call figure before (e.g. figure (10)).
%
% INPUT:
% dut: device result struct.
% ref (optional): reference result struct. Omit it, or pass [], to draw the device only.
% which (optional): 'mean' (default) plots P_mean, 'coh' plots P_coh.
%
% OUTPUT:
% h_dut, h_ref: structs of line handles with fields spectrum and peaks. h_ref is a struct without fields when no reference is drawn.
% ax: handles to the axes, ax = [device reference] (only the device axes if no reference is drawn).
%
% EXAMPLE:
%   [h_dut, h_ref, ax] = mataa_plot_multitone (dut, ref);
% The device and the reference are drawn on two axes on top of each other. To zoom both together (xlim, zoom tool), link their x axes:
%   linkaxes (ax, 'x');
%   xlim (ax(1), [1000 20000]);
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

if nargin < 1 || ~isstruct(dut) || ~isfield(dut, 'f')
	error('mataa_plot_multitone: dut must be a result struct.');
end
if nargin < 2
	ref = [];
end
if nargin < 3 || isempty(which)
	which = 'mean';
end

[f_d, L_d, fp_d, Lp_d] = __curves(dut, which);
have_ref = isstruct(ref) && isfield(ref, 'f') && ~isempty(ref.f);

% Fixed axes positions with room for the tick labels and the axis labels on both sides (the two axes of a reference plot lie on top of each other, so automatic placement of the labels can overlap the tick labels):
clf;
style = mataa_plot_style(gcf);
h_ref = struct();
ax_ref = [];
if have_ref
	[f_r, L_r, fp_r, Lp_r] = __curves(ref, which);
	[span, pad, Lmax, Rmax] = __span(L_d, L_r);
	f_lim = __flim([f_d ; f_r]);
	pos = [0.13 0.12 0.74 0.82];
	% frame: the reference axes draw the right and top sides (x axis without ticks), the device axes the left and bottom sides. 'Box' 'on' would repeat the y ticks of one axis on the side of the other:
	ax_ref = axes('Position', pos, 'YAxisLocation', 'right', 'XAxisLocation', 'top', 'XScale', 'log', 'Box', 'off', 'XGrid', 'off', 'YGrid', 'off'); % only the grid of the device axis
	hold(ax_ref, 'on');
	h_ref = __draw(ax_ref, f_r, L_r, fp_r, Lp_r, 'r', style.lineWidth);
	xlim(ax_ref, f_lim);
	ylim(ax_ref, [Rmax - span, Rmax + pad]);
	set(ax_ref, 'XTick', []);
	ylabel(ax_ref, __ylab('Reference', ref.unit));
	ax_dut = axes('Position', pos, 'Color', 'none', 'XScale', 'log', 'YAxisLocation', 'left', 'Box', 'off');
	dut_name = 'Device';
else
	Lmax = max(L_d(isfinite(L_d)));
	span = Lmax - min(L_d(isfinite(L_d)));
	if ~(span > 0)
		span = 1;
	end
	pad = 0.03 * span;
	f_lim = __flim(f_d);
	ax_dut = axes('Position', [0.13 0.12 0.82 0.82], 'XScale', 'log');
	dut_name = 'Level';
end

hold(ax_dut, 'on');
h_dut = __draw(ax_dut, f_d, L_d, fp_d, Lp_d, 'b', style.lineWidth);
xlim(ax_dut, f_lim);
ylim(ax_dut, [Lmax - span, Lmax + pad]);
grid(ax_dut, 'on');
xlabel(ax_dut, 'Frequency (Hz)');
ylabel(ax_dut, __ylab(dut_name, dut.unit));
ax = [ax_dut ax_ref];

function lim = __flim(f)
f = f(isfinite(f) & f > 0);
lim = [min(f) max(f)];
if ~(lim(2) > lim(1))
	lim = lim .* [0.9 1.1];
end

function [f, L, fp, Lp] = __curves(r, which)
switch lower(which)
	case 'mean'
		P = r.P_mean;
	case 'coh'
		P = r.P_coh;
	otherwise
		error('mataa_plot_multitone: which must be ''mean'' or ''coh''.');
end
f = r.f(:);
keep = f > 0;
if isfield(r, 'f_analyse_high') && ~isempty(r.f_analyse_high)
	keep = keep & f <= r.f_analyse_high;
end
f = f(keep);
L = __db(P(keep), r.unit);
ex = r.excited(:);
ex = ex(ex >= 1 & ex <= length(r.f));
ex = ex(keep(ex));
fp = r.f(ex);
Lp = __db(P(ex), r.unit);
[fp, ix] = sort(fp);
Lp = Lp(ix);

function L = __db(P, unit)
% mean squares to dB, with the dB reference of the unit (mataa_lin_to_dB); no data (P <= 0) gives NaN, not -Inf, so the line has a gap:
P = P(:);
L = NaN(size(P));
ok = P > 0;
L(ok) = mataa_lin_to_dB(P(ok), unit, 'power');

function lab = __ylab(name, unit)
[~, dB_unit] = mataa_lin_to_dB(1, unit);
lab = sprintf('%s (%s)', name, dB_unit);

function h = __draw(ax, f, L, fp, Lp, color, lw)
% spectrum in a light shade of the channel colour, so the tone line on top of it stays visible:
rgb = struct('b', [0 0 1], 'r', [1 0 0]).(color);
h.spectrum = line(ax, f, L, 'Color', 0.55 + 0.45 * rgb, 'LineStyle', '-', 'LineWidth', 0.625 * lw);
h.peaks = line(ax, fp, Lp, 'Color', color, 'LineStyle', '-', 'LineWidth', lw, 'Marker', '.', 'MarkerSize', 7.5 * lw); % a '.' marker is drawn much smaller than MarkerSize: this gives a dot slightly wider than the line

function [span, pad, Lmax, Rmax] = __span(L_d, L_r)
Ld = L_d(isfinite(L_d));
Lr = L_r(isfinite(L_r));
Lmax = max(Ld);
Rmax = max(Lr);
dL = Lmax - min(Ld);
dR = Rmax - min(Lr);
span = max(dL, dR);
if ~(span > 0)
	span = 1;
end
pad = 0.03 * span;
