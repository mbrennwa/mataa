function [mag,phase,f] = mataa_FR_smooth (mag,phase,f,smooth_interval, Ndownsample)

% function [mag,phase,f] = mataa_FR_smooth (mag,phase,f,smooth_interval,Ndownsample);
%
% DESCRIPTION:
% Smooth frequency response in octave bands. The data are first resampled
% (linear interpolation) to a log-spaced frequency grid with 16 points per
% smoothing interval. On this grid, the data (magnitude in dB, unwrapped
% phase) are averaged within a window of fixed width smooth_interval (octaves).
% The output is returned on this log-spaced grid, so the number of output points
% does not depend on the number of input points, and the smoothed curve is also
% smooth where the data are sparser than the smoothing interval.
%
% INPUT:
% mag: magnitude data
% phase: phase data
% f: frequency
% smooth_interval: width of octave band used for smoothing
% Ndownsample (optional): sample interval to use for the output (default: Ndownsample = 1 --> use every output point)
%
% OUTPUT:
% mag: smoothed frequency response (magnitude)
% phase: smoothed frequency response (phase)
% f: frequency values of smoothed frequency response data (log-spaced, from the first to the last input frequency > 0)
% (mag, phase and f have the same orientation as the input f: column or row vectors)
%
% EXAMPLE:
%   [h,t] = mataa_IR_demo;
%   [mag,phase,f] = mataa_IR_to_FR(h,t); % calculates magnitude(f) and phase(f)
%   [magS,phaseS,fS] = mataa_FR_smooth(mag,phase,f,1/4); % smooth to 1/4 octave resolution
%   semilogx ( f,mag , fS,magS ); % plot raw and smoothed data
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
% Copyright (C) 2015 Matthias S. Brennwald.
% Contact: mbrennwa@gmail.com
% Further information: https://mbrennwa.github.io/mataa
% SPDX-License-Identifier: GPL-3.0-or-later

is_col = iscolumn (f); % output with the same orientation as the input
idx = f > 0; % non-positive frequencies cannot be shown on a log scale
f = f(idx); mag = mag(idx); phase = phase(idx);
f = f(:)'; mag = mag(:)'; phase = phase(:)'; % row vectors for the code below

% fractional octave between last and second-last data point (finest resolution of the data):
Nf = log2 (f(end)/f(end-1));

% smooth only if the smoothing interval is wider than the finest data resolution:
if smooth_interval > Nf

	% fine log-spaced grid, with a fixed number of points per smoothing interval:
	pts_per_interval = 16;
	No = log2 (f(end)/f(1)); % number of octaves covered by the data
	NL = max (2, ceil (No/smooth_interval*pts_per_interval) + 1);
	f_out = logspace (log10(f(1)),log10(f(end)),NL);
	f_out([1 end]) = f([1 end]); % avoid round-off outside the data range (interp1 would return NaN)

	% resample the data to the log-f grid (linear interpolation between neighbouring data points):
	magS   = interp1 (f,mag,f_out,'linear');
	phaseS = interp1 (f,phase,f_out,'linear');

	% moving average over a fixed width of smooth_interval (octaves) = pts_per_interval grid points
	% (uniform weighting on the log-f grid, window truncated at the ends of the data):
	hw = round (pts_per_interval/2); % half width of window (grid points)
	idx = 1:NL;
	i1 = max (idx-hw,1);
	i2 = min (idx+hw,NL);
	n  = i2 - i1 + 1;
	bad = ~isfinite (magS) | ~isfinite (phaseS); % NaN or -Inf (zero magnitude) would spread to all sums above (#145): left out here, see below
	u = magS;   u(bad) = 0; cm = [ 0 cumsum(u) ];
	u = phaseS; u(bad) = 0; cp = [ 0 cumsum(u) ];
	cb = [ 0 cumsum(bad) ];
	mag_in = magS; phase_in = phaseS;
	magS   = (cm(i2+1) - cm(i1)) ./ n;
	phaseS = (cp(i2+1) - cp(i1)) ./ n;
	for k = find (cb(i2+1) > cb(i1)) % windows with NaN or -Inf: average as usual, so only these windows are affected
		j = i1(k):i2(k);
		magS(k)   = sum (mag_in(j)) / n(k);
		phaseS(k) = sum (phase_in(j)) / n(k);
	end

	f = f_out; mag = magS; phase = phaseS;
end

if exist('Ndownsample', 'var')
	if Ndownsample > 1
		idx = 1:Ndownsample:numel(f);
		f = f(idx);
		mag = mag(idx);
		phase = phase(idx);
	end
end

if is_col
	f = f(:); mag = mag(:); phase = phase(:);
end
