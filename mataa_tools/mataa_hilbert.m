function y = mataa_hilbert (x)

% function y = mataa_hilbert (x)
%
% DESCRIPTION:
% Calculates the Hilbert transform of x.
%
% This code was modelled after the Hilbert transform function 'hilbert.m' available from Octave-Forge
%
% INPUT:
% x: input signal (vector, or matrix with one channel per column). If x contains complex values, only the real part of these values will be used.
%
% OUTPUT:
% y: hilbert transform of x (same size as x)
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
% Copyright (C) 2006, 2007, 2008 Matthias S. Brennwald.
% Contact: mbrennwa@gmail.com
% Further information: https://mbrennwa.github.io/mataa
% SPDX-License-Identifier: GPL-3.0-or-later

if any(imag(x))
	warning('mataa_hilbert: complex components of input will be ignored!')
end

x = real(x); % discard any complex components from input

transpose = size(x,1)==1;
if transpose
	x = x';
end

% analytic signal by the FFT method on the full length of x (one column per channel), as hilbert of the Octave signal package (no zero padding, so the transform is circular on the N samples of x):
N = rows (x);
w = zeros (N,1); % weights of the spectrum: 1 at DC (and Nyquist for even N), 2 for positive, 0 for negative frequencies
if N > 0
	w(1) = 1;
	if mod (N,2) == 0
		w(2:N/2) = 2;
		w(N/2+1) = 1;
	else
		w(2:(N+1)/2) = 2;
	end
end
y = imag (ifft (fft (x) .* w));

if transpose
	y = y';
end
