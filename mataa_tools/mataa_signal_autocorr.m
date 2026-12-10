function [c,T] = mataa_signal_autocorr (s,t)

% function [c,T] = mataa_signal_autocorr (s,t);
%
% DESCRIPTION:
% Autocorrelation c(T) of signal s(t), for positive delays (T>=0). The mean of s is removed, and c is normalised to c(0) = 1 (autocorrelation coefficient, biased estimate: the sum over all overlapping samples is divided by the same number for all T).
%
% INPUT:
% s: vector containing the samples values of the signal.
% t: time values of the signal samples (vector, in seconds, with evenly spaced values) or sample rate (scalar, in Hz).
%
% OUTPUT:
% c: vector containing the autocorrelation of s (column vector, same length as s).
% T: time lag (column vector, in seconds).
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
% Copyright (C) 2007, 2008 Matthias S. Brennwald.
% Contact: mbrennwa@gmail.com
% Further information: https://mbrennwa.github.io/mataa
% SPDX-License-Identifier: GPL-3.0-or-later

if isscalar(t) % sample rate given instead of time values
	t = [0:1/t:(length(s)-1)/t];
end

if ~any (size (s) == 1)
	error ('mataa_signal_autocorr: s must be a vector.');
end
s = s(:); t = t(:);
if numel (s) ~= numel (t)
	error ('mataa_signal_autocorr: the signal and the time vector must have the same length (%i and %i values).', numel (s), numel (t));
end
N = length (s);

% autocovariance via FFT: remove the mean, zero-pad to avoid circular wrap-around, inverse FFT of the power spectrum:
x = s - mean (s);
X = fft (x, 2^nextpow2 (2*N-1));
r = real (ifft (abs (X).^2));
c = r(1:N); % lags 0 ... N-1
if c(1) == 0
	error ('mataa_signal_autocorr: the signal is constant, its autocorrelation is not defined.');
end
c = c/c(1); % normalise to c(T=0) = 1

T = t-t(1);
