function min_phase = mataa_minimum_phase (mag,f,fs)

% function min_phase = mataa_minimum_phase (mag,f,fs);
%
% DESCRIPTION:
% Calculates the minimum phase from the magnitude of a frequency response using the cepstral method (the discrete form of the Hilbert-transform relation between log magnitude and phase, see https://en.wikipedia.org/wiki/Minimum_phase#Relationship_of_magnitude_response_to_phase_response).
%
% The minimum phase at a given frequency depends on the magnitude at all frequencies up to the Nyquist frequency. mag must therefore be given on the DFT frequency grid f = k*fs/N, with k = 0...floor(N/2) or k = 1...floor(N/2), as returned by mataa_IR_to_FR or mataa_realFT. If f does not include f = 0, the magnitude at f = 0 is assumed equal to mag(1). Magnitude values more than 200 dB below the maximum are raised to that level.
%
% INPUT:
% mag: magnitude of frequency response (in dB)
% f: frequency coordinates of mag (in Hz), evenly spaced DFT frequencies (see DESCRIPTION)
% fs (optional): sampling rate (in Hz). Default: fs = 2*f(end), i.e. f(end) is the Nyquist frequency (DFT of even length). fs is required for an odd DFT length, where f(end) is slightly below fs/2.
%
% OUTPUT:
% min_phase: minimum phase at frequencies f (unwrapped, in degrees)
%
% EXAMPLE:
% (minimum phase of a measured frequency response; fs given explicitly so this works for any length of h):
%   [h,t,unit] = mataa_IR_demo ('12PR320'); % load impulse response
%   [mag,phase,f] = mataa_IR_to_FR (h,t,[],unit); % convert to frequency domain
%   min_phase = mataa_minimum_phase (mag,f,1/(t(2)-t(1)));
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

if nargin < 2
	error ('mataa_minimum_phase: frequency values f are required.')
end
if numel (mag) ~= numel (f) || numel (f) < 2
	error ('mataa_minimum_phase: mag and f must have the same length (at least 2 values).')
end

row = size (mag,1) == 1; % return the result in the shape of mag
mag = mag(:); f = f(:);

% check the frequency grid: f = k*df with k = 0...M or k = 1...M:
has_DC = f(1) == 0;
if has_DC
	df = f(2);
else
	df = f(1);
end
k = f / df;
if df <= 0 || any (abs (k - round (k)) > 1E-6) || any (diff (round (k)) ~= 1)
	error ('mataa_minimum_phase: f must be evenly spaced DFT frequencies k*df (k = 0,1,2,... or k = 1,2,3,...).')
end
M = round (k(end));

% number of DFT points:
if ~exist ('fs', 'var') || isempty (fs)
	fs = 2*f(end); % f(end) is the Nyquist frequency
end
N = round (fs/df);
if abs (N*df - fs) > 1E-6*df || floor (N/2) ~= M
	error ('mataa_minimum_phase: f must extend to the Nyquist frequency of the DFT with sampling rate fs.')
end

% log magnitude (natural log) at k = 0...M (hold the first value at DC if f does not include DC):
u = mag/20*log(10);
if ~has_DC
	u = [ u(1) ; u ];
end
u = max (u, max (u) - 200/20*log(10)); % floor at -200 dB re. maximum to avoid log(0) = -Inf

% cepstral method (Oppenheim & Schafer, Discrete-Time Signal Processing, chapter "Minimum-phase systems"):
U = [ u ; flipud(u(2:ceil(N/2))) ]; % two-sided (even) log magnitude spectrum
c = real (ifft (U)); % real cepstrum
w = zeros (N,1); % fold the cepstrum to make it causal
w(1) = 1;
w(2:ceil(N/2)) = 2;
if ~mod (N,2)
	w(N/2+1) = 1;
end
phi = imag (fft (w.*c));
phi = unwrap (phi(1:M+1));
if ~has_DC
	phi = phi(2:end);
end

min_phase = phi/pi*180;
if row
	min_phase = min_phase';
end
