function z = mataa_convolve(x,y)

% function z = mataa_convolve(x,y);
%
% DESCRIPTION:
% This function convolves two data series x and y. The convolution is done using the fourier-transform method, so it is circular: the end of the result wraps around to the beginning. x and y must have the same length; pad them with zeros to length(x)+length(y)-1 to get the linear convolution. The result of the convolution (z) will also be of the same length as x and y.
%
% see also https://web.archive.org/web/20080404083610/http://rkb.home.cern.ch/rkb/AN16pp/node38.html
%
% INPUT:
% x, y: data series to be convolved (vectors of the same length)
%
% OUTPUT:
% z: convolution of x and y (column vector, same length as x and y)
%
% EXAMPLE:
%   T = 1; fs = 44100; f0 = 10;
%   t = [1/fs:1/fs:T];
%   x = sin(2*pi*f0*t);
%   y = zeros (size(x));
%   y(1000) = -1.5;
%   z = mataa_convolve (x,y);
%   plot (t,x,'r',t,y,'k',t,z,'b')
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

if length(x) ~= length(y)
	error ('mataa_convolve: arguments x and y must be same length!')
end

% circular convolution with the full FFT (keeps the length of x and y, also for odd lengths):
z = real (ifft (fft (x(:)) .* fft (y(:))));
