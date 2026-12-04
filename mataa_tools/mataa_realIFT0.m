function [s,t] = mataa_realIFT0 (S,f,L)

% function [s,t] = mataa_realIFT0 (S,f,L);
%
% DESCRIPTION:
% Calculates the inverse Fourier transform of a spectrum S(f) of a signal with real-valued samples. Only the 'positive' half of the spectrum is used, i.e. only positive frequencies (including f=0) must be given as input. See also mataa_realFT0.
%
% INPUT:
% S: complex fourier spectrum of the signal ('positive' half, see also DESCRIPTION).
% f: frequency values (vector)
% L (optional): number of samples of the signal. With N frequency values (including f=0), L can be 2*(N-1) or 2*(N-1)+1. If L is not given, it is guessed from S: L is odd only if the imaginary part of S at the highest frequency is not zero. This guess is wrong for an odd L if S is real at the highest frequency (e.g., a band-limited signal), so give L if it is known.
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

if ~any (size (S) == 1)
	error ('mataa_realIFT0: the spectrum S must be of dimension 1xN or Nx1 !')
end

S = S(:); f = f(:); % make sure these are column vectors

if f(1) ~= 0
	f = [0 ; f];
	S = [0 ; S];
	warning ('mataa_realIFT0: first frequency value was not zero; padded sample for f=0.');
end

N = length(f); % number of positive frequency values, including f=0
f0 = min (f (find(f~=0)));

% number of samples:
if ~exist ('L','var') || isempty (L)
	if abs (imag (S(end))) <= sqrt (eps) * max (abs (S))   % S can be expressed by a signal with an even number of samples (the imaginary part at the highest frequency is zero, up to rounding errors)
		L = 2 * (N-1);
	else % an additional sample is needed, giving a signal with an odd number of samples
		L = 2 * (N-1) + 1;
	end
elseif ~isscalar (L) || ~any (L == [2*(N-1), 2*(N-1)+1])
	error ('mataa_realIFT0: L must be %i or %i for a spectrum with %i frequency values.', 2*(N-1), 2*(N-1)+1, N)
end

% construct full complex spectrum with negative frequencies:
if mod (L,2) == 0 % even number of samples: the highest frequency is the Nyquist frequency
	S = [ S ; flipud(conj(S(2:end-1))) ];
else % odd number of samples
	S = [ S ; flipud(conj(S(2:end))) ];
end

s = ifft (S); s = real(s);
t = ([0 : (L-1)] / f0 / L)';
