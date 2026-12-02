function [y] = mataa_deConvolve(z,x)

% function [y] = mataa_deConvolve(z,x);
%
% DESCRIPTION:
% This function deconvolves z from x. In other words: if z = x*y ('z is the convolution of x and y'), then this function calculates y from z and x. The deconvolution is done using the fourier-transform method. z and x should have the same length (pad zeroes, if necessary).
%
% see also https://web.archive.org/web/20080404083610/http://rkb.home.cern.ch/rkb/AN16pp/node38.html
%
% INPUT:
% z: convolution of x and y, for example the measured response of a DUT to the test signal x (vector)
% x: known data series, for example the test signal sent to the DUT (vector, same length as z)
%
% OUTPUT:
% y: deconvolved data series, for example the impulse response of the DUT (column vector)
%
% NOTE:
% Calculating the impulse response of a loudspeaker or other DUT: x is the input signal sent to the speaker (known, length Lx), y is the impulse response of the speaker (not known, length Ly), and z is the measured response of the speaker to x (known, length Lz). Then z = x*y and Lz = Lx + Ly - 1.
%
% In the frequency domain, Z = XY (where the uppercase letters denote the complex Fourier transforms of x, y and z), or fft(z) = fft(x) fft(y), where x and y are padded with zeros to length Lz. Hence fft(y) = fft(z) / fft(x), or y = ifft( fft(z) / fft(x) ).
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
% 
% You should have received a copy of the GNU General Public License
% along with MATAA; if not, write to the Free Software
% Foundation, Inc., 51 Franklin St, Fifth Floor, Boston, MA  02110-1301  USA
% 
% Copyright (C) 2006, 2007, 2008 Matthias S. Brennwald.
% Contact: mbrennwa@gmail.com
% Further information: https://mbrennwa.github.io/mataa

x=x(:); z= z(:);

y=ifft(fft(z)./fft(x));

% get rid of the complex 'noise':
y=real(y);
