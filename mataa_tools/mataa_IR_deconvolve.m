function h = mataa_IR_deconvolve (dut, ref, rms)

% function h = mataa_IR_deconvolve (dut, ref, rms);
%
% DESCRIPTION:
% Deconvolve dut by ref using the same end-ramp, frequency-domain division,
% DC removal, and real-part cleanup as mataa_measure_IR, then multiply by rms.
% The result is the ratio dut/ref (discrete-time impulse response, see mataa_measure_IR), so its unit is the unit of dut divided by the unit of ref. Callers that need no extra scaling pass rms = 1.
% There is no loopback branch. mataa_deConvolve is not used: it has no end-ramp.
% mataa_measure_IR is left unchanged and does not call this function.
%
% INPUT:
% dut: recorded signal (vector), same length as ref.
% ref: reference signal (vector), same length as dut.
% rms: scale factor applied after deconvolution (scalar). Use 1 to get the plain
%      ratio dut/ref (e.g. Pa/FS for a calibrated recording and a digital stimulus).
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

% Same ramp, division, DC removal, and real-part cleanup as mataa_measure_IR.
l = length(dut);
uu = flipud([1:l]' / l);
dut = [ dut ; uu * dut(end) ];
ref = [ ref ; uu * ref(end) ];
H = fft(dut) ./ fft(ref);
H(1) = 0;
dummy = ifft(H);
dummy = dummy(1:l);
h = abs(dummy) .* sign(real(dummy));
h = h * rms;
