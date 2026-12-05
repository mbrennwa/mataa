function [h_dut, h_ref] = mataa_plot_multitone (dut, ref, which)

% function [h_dut, h_ref] = mataa_plot_multitone (dut, ref, which)
%
% DESCRIPTION:
% Plot a multitone result from mataa_measure_multitone. The device is blue on the left axis. ref is optional; when given and not empty, it is red on the right axis and is drawn underneath the device. The highest point of each spectrum is at the same height, and both axes use the same number of decibels per division, so the two channels can be compared by shape; their absolute levels are read on their own axes. Each channel shows three lines:
%   thin solid line (light blue / light red): spectrum, the level of each FFT bin (bin width fs/N, 1 Hz for the default period of 1 s). With which = 'mean' it is the average of the power spectra of the analysed periods (P_mean); with which = 'coh' it is the power spectrum of the averaged period (P_coh), where noise that is not synchronous with the stimulus drops by the number of analysed periods and distortion stays.
%   thick line along the tops of the tones: the stimulus tones, the levels of the excited bins joined by a line, with a dot at each tone.
%   thick line along the tops of the grass: distortion and noise. A running maximum along the bins between the tones, over the width of the tone peaks including their tails. This width is the frequency resolution of the measurement and may change with frequency; it is taken from the data: for each tone and its neighbours, the median level at each distance (in bins) from the tones is followed down until it stays within 1 dB of the grass (the median level halfway between the tones), and a power law of frequency is fitted through these widths. The tone bins and their tails are not part of the grass. The lower this line relative to the tones, the cleaner the channel. D_mtn_mean and D_mtn_coh summarise distortion and noise over the whole analysis band by power; the result fields band_P_mean and band_P_coh hold the power summed over each 1/6-octave band.
% Levels are RMS levels in the dB unit that belongs to the unit of the data (see mataa_lin_to_dB): dB-V (0 dB-V = 1 V RMS), dB-SPL (20 uPa RMS), or dB-FS for uncalibrated data (AES17: a full-scale sine is at 0 dB-FS).
%
% INPUT:
% dut: device result struct.
% ref (optional): reference result struct. Omit it, or pass [], to draw the device only.
% which (optional): 'mean' (default) plots P_mean, 'coh' plots P_coh.
%
% OUTPUT:
% h_dut, h_ref: structs of line handles with fields spectrum, peaks, and grass. h_ref is a struct without fields when no reference is drawn.
%
% EXAMPLE:
%   [h_dut, h_ref] = mataa_plot_multitone (dut, ref);
% The device and the reference are drawn on two axes on top of each other. To zoom both together (xlim, zoom tool), link their x axes:
%   linkaxes (findall (gcf, 'type', 'axes'), 'x');
%   xlim ([1000 20000]);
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

[f_d, L_d, fp_d, Lp_d, fg_d, Lg_d] = __curves(dut, which);
have_ref = isstruct(ref) && isfield(ref, 'f') && ~isempty(ref.f);

% Fixed axes positions with room for the tick labels and the axis labels on both sides (the two axes of a reference plot lie on top of each other, so automatic placement of the labels can overlap the tick labels):
figure;
h_ref = struct();
if have_ref
	[f_r, L_r, fp_r, Lp_r, fg_r, Lg_r] = __curves(ref, which);
	[span, pad, Lmax, Rmax] = __span(L_d, L_r);
	f_lim = __flim([f_d ; f_r]);
	pos = [0.13 0.12 0.74 0.82];
	ax_ref = axes('Position', pos, 'YAxisLocation', 'right', 'XScale', 'log', 'Box', 'off');
	hold(ax_ref, 'on');
	h_ref = __draw(ax_ref, f_r, L_r, fp_r, Lp_r, fg_r, Lg_r, 'r');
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
h_dut = __draw(ax_dut, f_d, L_d, fp_d, Lp_d, fg_d, Lg_d, 'b');
xlim(ax_dut, f_lim);
ylim(ax_dut, [Lmax - span, Lmax + pad]);
grid(ax_dut, 'on');
xlabel(ax_dut, 'Frequency (Hz)');
ylabel(ax_dut, __ylab(dut_name, dut.unit));

function lim = __flim(f)
f = f(isfinite(f) & f > 0);
lim = [min(f) max(f)];
if ~(lim(2) > lim(1))
	lim = lim .* [0.9 1.1];
end

function [f, L, fp, Lp, fg, Lg] = __curves(r, which)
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
% grass: running maximum along the bins between the tones. The width of the running maximum is the width of the tone peaks including their tails, i.e. the frequency resolution of the measurement, as a function of frequency (half-width w(f) in bins, see __peak_halfwidth_f). The tone bins and their tails are not part of the grass:
ff = r.f(:);
N = length(ff);
L_all = NaN(size(ff));
pos = P(:) > 0;
L_all(pos) = __db(P(pos), r.unit);
ex = sort(r.excited(:));
wfun = __peak_halfwidth_f(L_all, ex, ff);
grass = ff > 0 & keep & pos;
for k = 1:length(ex)
	wk = wfun(ff(ex(k)));
	kk = ex(k) + (-wk:wk);
	grass(kk(kk >= 1 & kk <= N)) = false;
end
Lx = L_all;
Lx(~grass) = -Inf;
ig = find(grass);
Lg = NaN(size(ig));
wg = wfun(ff(ig));
for n = 1:length(ig) % running maximum over +/-w(f) bins
	Lg(n) = max(Lx(max(1, ig(n)-wg(n)):min(N, ig(n)+wg(n))));
end
fg = ff(ig);
ok = isfinite(Lg);
fg = fg(ok);
Lg = Lg(ok);

function wfun = __peak_halfwidth_f(L, ex, f)
% Half-width of the tone peaks including their tails, in bins, as a function of frequency: wfun(f) gives w (integer, >= 0). For each tone, w is determined from the tone and its neighbours (up to two on each side, see __peak_halfwidth); a power law, w + 1 = c * f^a (0 <= a <= 1.5; a = 0: constant width in bins, a = 1: constant relative width), is fitted through these values (log-log least squares) and gives w at any frequency. With fewer than three tones of known width, w is the same at all frequencies (from all tones together).
nt = length(ex);
wk = NaN(nt, 1);
for k = 1:nt
	g = ex(max(1, k-2):min(nt, k+2));
	[w, ok] = __peak_halfwidth(L, g);
	if ok
		wk(k) = w;
	end
end
fk = f(ex);
use = isfinite(wk) & fk > 0;
if sum(use) >= 3
	X = [ones(sum(use), 1) log(fk(use))];
	c = X \ log(wk(use) + 1);
	a = min(max(c(2), 0), 1.5);
	lc = mean(log(wk(use) + 1) - a * log(fk(use))); % refit the constant with a clamped to its range
	wfun = @(fq) max(0, round(exp(lc) * max(fq, eps).^a - 1));
else
	w0 = __peak_halfwidth(L, ex);
	wfun = @(fq) repmat(w0, size(fq));
end

function [w, ok] = __peak_halfwidth(L, ex)
% Half-width w (bins) of the tone peaks including their tails, from the data: the median level (dB, over all tones and both sides) at a distance of d bins from the tones drops with d. The peak ends at the first d from which this median stays within 1 dB of the grass (the median level halfway between the tones) for three distances in a row. w = 0 if it cannot be determined (fewer than two tones, or tones too close).
w = 0;
ok = false;
ex = sort(ex(:));
N = length(L);
if length(ex) < 2
	return
end
M = floor(min(diff(ex)) / 2); % farthest distance that is still closer to its own tone
if M < 4
	return
end
prof = NaN(M, 1);
for d = 1:M
	k = [ex - d ; ex + d];
	k = k(k >= 1 & k <= N);
	v = L(k);
	v = v(isfinite(v));
	if ~isempty(v)
		prof(d) = median(v);
	end
end
far = prof(max(1, ceil(M/2)):M);
floor_L = median(far(isfinite(far)));
low = prof <= floor_L + 1;
for d = 1:M-2
	if all(low(d:d+2))
		w = d - 1; % distances 1 ... d-1 belong to the peak
		ok = true;
		return
	end
end
w = ceil(M/2) - 1; % the peak reaches the grass only halfway between the tones (or not at all)

function L = __db(P, unit)
% mean squares to dB, with the dB reference of the unit (mataa_lin_to_dB); no data (P <= 0) gives NaN, not -Inf, so the line has a gap:
P = P(:);
L = NaN(size(P));
ok = P > 0;
L(ok) = mataa_lin_to_dB(P(ok), unit, 'power');

function lab = __ylab(name, unit)
[~, dB_unit] = mataa_lin_to_dB(1, unit);
lab = sprintf('%s (%s)', name, dB_unit);

function h = __draw(ax, f, L, fp, Lp, fg, Lg, color)
% spectrum in a light shade of the channel colour, so the grass and tone lines on top of it stay visible:
rgb = struct('b', [0 0 1], 'r', [1 0 0]).(color);
h.spectrum = line(ax, f, L, 'Color', 0.55 + 0.45 * rgb, 'LineStyle', '-');
h.grass = line(ax, fg, Lg, 'Color', color, 'LineStyle', '-', 'LineWidth', 2); % solid: dashes could hide narrow features
h.peaks = line(ax, fp, Lp, 'Color', color, 'LineStyle', '-', 'LineWidth', 1.5, 'Marker', '.', 'MarkerSize', 12); % a '.' marker is drawn much smaller than MarkerSize: this gives a dot slightly wider than the line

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
