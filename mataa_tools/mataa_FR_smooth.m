function [mag,phase,f] = mataa_FR_smooth (mag,phase,f,smooth_interval, Ndownsample)

% function [mag,phase,f] = mataa_FR_smooth (mag,phase,f,smooth_interval,Ndownsample);
%
% DESCRIPTION:
% Smooth frequency response in octave bands. The data are averaged within a
% band of width smooth_interval (octaves) around each output frequency (the
% magnitude in dB, the unwrapped phase). The output is returned on a
% log-spaced frequency grid with 8 points per smoothing interval, so the
% number of output points does not depend on the number of input points.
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

	% log-spaced output frequencies, with a fixed number of points per smoothing interval:
	pts_per_interval = 8;
	No = log2 (f(end)/f(1)); % number of octaves covered by the data
	NL = max (2, ceil (No/smooth_interval*pts_per_interval) + 1);
	f_out = logspace (log10(f(1)),log10(f(end)),NL);

	% average of the data within [fc*2^(-w/2),fc*2^(w/2)] around each output frequency
	% (each sample weighted by 1/f, which corresponds to uniform weighting on a log-f scale):
	flo = max (f_out * 2^(-smooth_interval/2), f(1));
	fhi = min (f_out * 2^( smooth_interval/2), f(end));
	i1 = lookup (f,flo,'lr'); % index of the last f <= flo
	i1 = i1 + (f(i1) < flo); % first sample index >= flo
	i2 = lookup (f,fhi); % last sample index <= fhi
	i2 = max (i2,1);
	w  = 1 ./ f;
	cw = [ 0 cumsum(w) ];
	bad = ~isfinite (mag) | ~isfinite (phase); % NaN or -Inf (zero magnitude) would spread to all sums above (#145): left out here, see below
	u = w.*mag;   u(bad) = 0; cm = [ 0 cumsum(u) ];
	u = w.*phase; u(bad) = 0; cp = [ 0 cumsum(u) ];
	cb = [ 0 cumsum(bad) ];
	ok = i2 >= i1; % bands that contain samples
	W  = cw(i2+1) - cw(i1);
	magS   = interp1 (f,mag,f_out,'linear','extrap'); % fallback if band contains no samples
	phaseS = interp1 (f,phase,f_out,'linear','extrap');
	magS(ok)   = (cm(i2(ok)+1) - cm(i1(ok))) ./ W(ok); % average in dB
	phaseS(ok) = (cp(i2(ok)+1) - cp(i1(ok))) ./ W(ok); % average of unwrapped phase
	for k = find (ok & (cb(i2+1) > cb(i1))) % bands with NaN or -Inf: average as usual, so only these bands are affected
		j = i1(k):i2(k);
		magS(k)   = sum (w(j).*mag(j)) / W(k);
		phaseS(k) = sum (w(j).*phase(j)) / W(k);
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
