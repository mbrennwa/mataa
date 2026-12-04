function [h_dut, h_ref] = mataa_plot_multitone (dut, ref, which)

% function [h_dut, h_ref] = mataa_plot_multitone (dut, ref, which)
%
% DESCRIPTION:
% Plot a multitone result from mataa_measure_multitone. The device is blue on the left axis. ref is optional; when given and not empty, it is red on the right axis and is drawn underneath the device. The highest point of each spectrum is at the same height, and both axes use the same number of decibels per division, so the two channels can be compared by shape; their absolute levels are read on their own axes. Each channel shows three lines:
%   thin solid line (light blue / light red): spectrum, the level of each FFT bin (bin width fs/N, 1 Hz for the default period of 1 s). With which = 'mean' it is the average of the power spectra of the analysed periods (P_mean); with which = 'coh' it is the power spectrum of the averaged period (P_coh), where noise that is not synchronous with the stimulus drops by the number of analysed periods and distortion stays.
%   thick line along the tops of the tones: the stimulus tones, the levels of the excited bins joined by a line.
%   thick line along the tops of the grass: distortion and noise. The bins between the tones, without the skirts of the tones (the bins next to the tones whose median level over all tones lies more than 3 dB above the grass), give an upper envelope: the level that 98% of these bins within +/-1/24 octave stay below (the top of the dense grass rather than its tallest single blade; the maximum where there are fewer than 50 bins). The envelope is averaged over +/-1/48 octave, so the line follows the tops of the grass between neighbouring tones. The lower this line relative to the tones, the cleaner the channel. D_mtn_mean and D_mtn_coh summarise distortion and noise over the whole analysis band by power; the result fields band_P_mean and band_P_coh hold the power summed over each 1/6-octave band.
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
% grass: line along the tops of the grass (the bins between the tones). On a log-frequency grid (48 points per octave), the upper envelope is the 98th percentile of the levels (dB) of these bins within +/-1/24 octave of each grid point (the maximum if there are fewer than 50 bins); the envelope is then averaged (in dB) over +/-1/48 octave (about 1/8 octave in total, finer than the 1/6-octave tone spacing):
ff = r.f(:);
unexc = ff > 0 & keep & P(:) > 0;
unexc(r.excited) = false;
unexc(__skirts(P(:), r.excited)) = false; % the skirts of the tones belong to the tone peaks, not to the grass
fu = ff(unexc);
Lu = __db(P(unexc), r.unit);
if isempty(fu)
	fg = []; Lg = [];
else
	n_oct = 48; % grid points per octave
	fg = (min(fu) * 2.^((0:ceil(n_oct * log2(max(fu) / min(fu))))' / n_oct));
	Le = NaN(size(fg));
	for k = 1:length(fg)
		sel = fu >= fg(k) * 2^(-1/24) & fu <= fg(k) * 2^(1/24);
		if any(sel)
			v = sort(Lu(sel));
			Le(k) = v(ceil(0.98 * length(v))); % 98th percentile: the top of the dense grass, not its tallest single blade (with fewer than 50 bins this is the maximum)
		end
	end
	Lg = NaN(size(fg));
	m = round(n_oct / 48); % +/-1/48 octave
	for k = 1:length(fg)
		e = Le(max(1, k-m):min(end, k+m));
		e = e(isfinite(e));
		if ~isempty(e) && isfinite(Le(k))
			Lg(k) = mean(e);
		end
	end
end
ok = isfinite(Lg);
fg = fg(ok);
Lg = Lg(ok);

function idx = __skirts(P, ex)
% Bins next to the tones that belong to the tone peaks (skirts: leakage, phase noise). The width is taken from the data: the median level (dB, over all tones and both sides) at a distance of d bins from the tones drops with d; the skirt ends at the first d where it is within 3 dB of the grass, the median level halfway between the tones.
idx = [];
ex = sort(ex(:));
N = length(P);
if length(ex) < 2
	return
end
M = floor(min(diff(ex)) / 2); % farthest distance that is still closer to its own tone
if M < 2
	return
end
L = NaN(size(P));
L(P > 0) = 10 * log10(P(P > 0));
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
w = find(prof <= floor_L + 3, 1) - 1; % skirt: distances 1 ... w
if isempty(w) || w < 1
	return
end
d = (-w:w)';
d = d(d ~= 0);
idx = ex + d'; % one row per tone
idx = idx(:);
idx = idx(idx >= 1 & idx <= N);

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
h.peaks = line(ax, fp, Lp, 'Color', color, 'LineStyle', '-', 'LineWidth', 1.5);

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
