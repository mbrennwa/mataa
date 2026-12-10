function h = mataa_IR_deconvolve (dut, ref, rms, reg, n_pre)

% function h = mataa_IR_deconvolve (dut, ref, rms, reg, n_pre);
%
% DESCRIPTION:
% Deconvolve dut by ref using the same end-ramp, frequency-domain division,
% DC removal, and real-part cleanup as mataa_measure_IR, then multiply by rms.
% The result is the ratio dut/ref (discrete-time impulse response, see mataa_measure_IR), so its unit is the unit of dut divided by the unit of ref. Callers that need no extra scaling pass rms = 1.
% There is no loopback branch. mataa_deConvolve is not used: it has no end-ramp.
% Used by mataa_measure_IR and mataa_measure_IR_external (#130).
% The division is regularised (Tikhonov): H = D*conj(R) / (|R|^2 + reg*max|R|^2),
% with D and R the spectra of dut and ref (#130). Where ref has plenty of
% energy this is the plain ratio D/R. Where ref has almost no energy (e.g.
% outside the band of a sweep with fades, or single weak bins of a noise
% signal), a plain division would boost the noise in dut enormously; the
% impulse response is cut to the length of dut, which spreads that noise over
% all frequencies, including the band of the stimulus. With the default
% reg = 1e-12, bins more than about 120 dB below the peak of the stimulus
% spectrum are attenuated instead. A larger value (e.g. 1e-10) lowers the noise
% floor of the impulse response further, but also attenuates weak bins in the
% band of the stimulus (e.g. the random spectrum of pink noise, #146). A silent reference gives h = 0 (with a
% warning).
%
% INPUT:
% dut: recorded signal (vector), same length as ref.
% ref: reference signal (vector), same length as dut.
% rms: scale factor applied after deconvolution (scalar). Use 1 to get the plain
%      ratio dut/ref (e.g. Pa/FS for a calibrated recording and a digital stimulus).
% reg (optional): regularisation, relative to the peak power of the spectrum
%      of ref (default: reg = 1e-12, i.e. -120 dB). reg = 0 gives the plain
%      division (bins where the spectrum of ref is exactly zero give zero).
% n_pre (optional): number of samples of the impulse response to keep before
%      t = 0 (default: 0). h(n_pre+1) is then the sample at t = 0. Needed if the
%      impulse is close to t = 0 (dut and ref recorded with the same latency,
%      e.g. loopback): the impulse of a band-limited stimulus rings before its
%      peak, and cutting this part off gives a level error in the band (#146).
%
% OUTPUT:
% h: impulse response (column), same length as dut.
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
	error('mataa_IR_deconvolve: need dut, ref, and rms.');
end
if ~isvector(dut) || ~isvector(ref) || isempty(dut)
	error('mataa_IR_deconvolve: dut and ref must be non-empty vectors of the same length.');
end
dut = dut(:);
ref = ref(:);
if length(dut) ~= length(ref)
	error('mataa_IR_deconvolve: dut and ref must have the same length.');
end
if ~isscalar(rms) || ~isfinite(rms)
	error('mataa_IR_deconvolve: rms must be a finite scalar.');
end
if ~exist('reg', 'var') || isempty(reg)
	reg = 1e-12;
end
if ~isscalar(reg) || ~(reg >= 0) || ~isfinite(reg)
	error('mataa_IR_deconvolve: reg must be a finite scalar >= 0.');
end

if ~exist('n_pre', 'var') || isempty(n_pre)
	n_pre = 0;
end
if ~isscalar(n_pre) || ~(n_pre >= 0) || n_pre ~= fix(n_pre) || n_pre >= length(dut)
	error('mataa_IR_deconvolve: n_pre must be an integer >= 0, less than the length of dut.');
end

% end ramp, division, DC removal, and real-part cleanup:
l = length(dut);
uu = flipud([1:l]' / l);
dut = [ dut ; uu * dut(end) ];
ref = [ ref ; uu * ref(end) ];
R = fft(ref);
D = fft(dut);
P = abs(R).^2;
den = P + reg * max(P(2:end)); % Tikhonov regularisation (#130); DC is removed below
H = zeros(size(R));
k = (den > 0);
if ~any(k(2:end))
	warning('mataa_IR_deconvolve: the reference signal is zero (e.g. no loopback signal), the impulse response is zero.');
end
H(k) = D(k) .* conj(R(k)) ./ den(k); % with reg = 0: D./R, and bins with R = 0 stay 0
H(1) = 0;
dummy = ifft(H);
dummy = [ dummy(end-n_pre+1:end) ; dummy(1:l-n_pre) ]; % the end of the (circular) result is the part before t = 0
h = abs(dummy) .* sign(real(dummy));
h = h * rms;
