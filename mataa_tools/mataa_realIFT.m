function [s,t] = mataa_realIFT (S,f,L)

% function [s,t] = mataa_realIFT (S,f,L);
%
% DESCRIPTION:
% Same as mataa_realIFT0, but without f=0.
%
% INPUT:
% S: complex fourier spectrum of the signal ('positive' half, see also DESCRIPTION).
% f: frequency values (vector)
% L (optional): number of samples of the signal (see mataa_realIFT0)
%
% OUTPUT:
% s: signal samples (real-valued samples)
% t: time values of the signal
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
% Copyright (C) 2008 Matthias S. Brennwald.
% Contact: mbrennwa@gmail.com
% Further information: https://mbrennwa.github.io/mataa
% SPDX-License-Identifier: GPL-3.0-or-later

S = S(:); f = f(:);
if f(1) ~= 0 % add f = 0 (mataa_realIFT0 would warn about the missing f = 0)
	f = [0 ; f];
	S = [0 ; S];
end

if ~exist ('L','var')
	L = [];
end
[s,t] = mataa_realIFT0 (S,f,L);
