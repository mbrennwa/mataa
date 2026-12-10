function [h, t, unit] = mataa_measure_IR_external (file, fudge, N, cal, reg)

% function [h, t, unit] = mataa_measure_IR_external (file, fudge, N, cal, reg);
%
% DESCRIPTION:
% Measure an impulse response from a stimulus played outside MATAA.
% Each take calls mataa_measure_signal_response_external (which prompts for
% playback) and deconvolves with mataa_IR_deconvolve. The file alignment
% leaves no flight time, so the recording is delayed by 10 ms relative to
% the file before deconvolution. That keeps the start of the impulse off
% the first sample. N takes are averaged. Before averaging, each take is
% aligned to the first by cross-correlation, to a fraction of a sample: the
% start of each take is found separately, so the takes can be shifted
% against each other, and averaging shifted takes would lose the treble
% (#132). If the crops differ in length, they are truncated to the shortest
% take.
%
% mataa_guess_IR_start and mataa_IR_to_FR stay with the caller, as they do
% for mataa_measure_IR. This function does not drive the playback device and
% does not apply loopback compensation.
%
% INPUT:
% file: WAV copy kept for MATAA. See mataa_stimulus_wav_write.
% fudge: see mataa_measure_signal_response_external.
% N (optional): number of takes to average. Default is 1.
% cal (optional): see mataa_measure_signal_response_external.
% reg (optional): regularisation of the deconvolution, see mataa_IR_deconvolve (default: reg = [], i.e. 1e-10; reg = 0: plain division, #130).
%
% OUTPUT:
% h: impulse response, the ratio of the calibrated recording to the digital stimulus. It does not depend on the playback level, which is not known to MATAA (the voltage at the DUT input is unknown). Multiply h by the stimulus level if it is known.
% t: time vector (seconds).
% unit: unit of h: unit of the calibrated recording divided by FS (digital full scale of the stimulus), i.e. FS/FS when cal is omitted, Pa/FS for a measurement microphone.
%
% EXAMPLE:
%   [s,t] = mataa_signal_generator('sweep',48000,1,[50 20000]);
%   mataa_stimulus_wav_write(s,48000,'stimulus.wav',2,0.5);
%   % Load stimulus.wav into the external player. Keep this copy for MATAA.
%   mataa_settings('audio_IO_method','PlayRec');
%   [h,t,unit] = mataa_measure_IR_external('stimulus.wav',2,1,'GENERIC_ACOUSTIC_CHAIN.txt');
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

if nargin < 2
	error('mataa_measure_IR_external: need file and fudge.');
end
if ~exist('N', 'var') || isempty(N)
	N = 1;
end
if ~isscalar(N) || N < 1 || N ~= fix(N)
	error('mataa_measure_IR_external: N must be an integer >= 1.');
end
if ~exist('cal', 'var')
	cal = [];
end
if ~exist('reg', 'var')
	reg = [];
end

more('off');

takes = {};
times = {};
units = {};
for i = 1:N
	if N > 1
		disp(sprintf('mataa_measure_IR_external: take %d of %d.', i, N));
	end
	if isempty(cal)
		[out, in, t_i, out_unit, in_unit] = mataa_measure_signal_response_external(file, fudge);
	else
		[out, in, t_i, out_unit, in_unit] = mataa_measure_signal_response_external(file, fudge, cal);
	end
	if iscell(in_unit)
		in_unit = in_unit{1};
	end
	if ~strcmp(in_unit, 'FS')
		warning(sprintf('mataa_measure_IR_external: reference unit is %s, expected FS.', in_unit));
	end
	disp('Deconvolving external-stimulus recording...');
	% out = [zeros; out] and in = [in; zeros] delay the recording relative
	% to the file. The impulse then starts after t = 0 instead of on it.
	t_i = t_i(:);
	dt = t_i(2) - t_i(1);
	n_pad = round(0.01 / dt);
	out_d = [ zeros(n_pad, 1) ; out(:, 1) ];
	in_d = [ in(:, 1) ; zeros(n_pad, 1) ];
	takes{i} = mataa_IR_deconvolve(out_d, in_d, 1, reg);
	times{i} = t_i(1) + (0:length(out_d) - 1)' * dt;
	if iscell(out_unit)
		units{i} = out_unit{1};
	else
		units{i} = out_unit;
	end
	disp('...deconvolution done.');
end

nmin = min(cellfun(@length, takes));
if any(cellfun(@length, takes) ~= nmin)
	warning('mataa_measure_IR_external: takes differ in length. Averaging the first shared samples only.');
end
h = takes{1}(1:nmin) / N;
for i = 2:N
	[x, tau] = __align_take(takes{1}(1:nmin), takes{i}(1:nmin));
	if abs(tau) > 0.01
		disp(sprintf('mataa_measure_IR_external: take %d shifted by %.2f samples to match take 1.', i, tau));
	end
	h = h + x / N;
end
t = times{1}(1:nmin);
unit = sprintf('%s/%s', units{1}, in_unit);

function [x, tau] = __align_take(a, b)
% Shift b so that it matches a (#132). The lag is the peak of the circular
% cross-correlation, refined to a fraction of a sample (parabola through the
% peak and its neighbours, then a search on a grid of 1/64 sample). The shift
% is applied in the frequency domain (circular).
n = length(a);
c = real(ifft(fft(a) .* conj(fft(b)))); % c(m+1) = sum a(k+m) b(k): b delayed by m matches a
[~, k] = max(c);
tau = k - 1;
if tau > n/2
	tau = tau - n;
end
y1 = c(mod(k-2, n) + 1);
y2 = c(k);
y3 = c(mod(k, n) + 1);
den = y1 - 2*y2 + y3;
if den < 0
	tau = tau + 0.5 * (y1 - y3) / den;
end
% the parabola is biased by up to some 0.1 samples; refine on a grid of 1/64 sample around it (the cross-correlation at a fractional lag from the cross spectrum):
m = (0:n-1)';
m(m > n/2) = m(m > n/2) - n; % signed frequency index
B = fft(b);
C = fft(a) .* conj(B);
for step = [1/8 1/64]
	tg = tau + (-8:8) * step;
	cg = zeros(size(tg));
	for j = 1:numel(tg)
		cg(j) = real(sum(C .* exp(1i * 2 * pi * m * tg(j) / n)));
	end
	[~, j] = max(cg);
	tau = tg(j);
end
X = B .* exp(-1i * 2 * pi * m * tau / n);
if mod(n, 2) == 0
	X(n/2 + 1) = real(X(n/2 + 1)); % Nyquist bin of a real signal
end
x = real(ifft(X));
