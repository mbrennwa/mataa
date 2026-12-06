function [spl,f,d,unit_spl] = mataa_IR_to_CSD (h,t,T,smooth_interval,unit)

% function [spl,f,d,unit_spl] = mataa_IR_to_CSD (h,t,T,smooth_interval,unit);
%
% DESCRIPTION:
% This function calculates cumulative spectral decay (CSD) data (SPL-responses spl at frequencies f and delay times d).
%
% INPUT:
% h: values impulse response (vector)
% t: time values of samples in h (vector, in seconds) or sampling rate of h (scalar, in Hz)
% T: desired delay times (should be evenly spaced)
% smooth_interval (optional): if supplied (and not empty), the SPL curves are smoothed over this octave interval (see mataa_IR_to_FR)
% unit (optional): unit of h, e.g. 'Pa', 'Pa/V', 'V', 'V/V' or 'FS' (see mataa_IR_to_FR). Default: 'FS'.
%
% OUTPUT:
% spl: CSD data (RMS levels in dB, in the dB unit unit_spl that belongs to the unit of h, see mataa_lin_to_dB)
% f: frequency (Hz)
% d: delay of CSD data (seconds)
% unit_spl: dB unit of spl (e.g. 'dB-SPL @ 1 Vrms', 'dB-SPL', 'dB-V', 'dB-V/V', 'dB-FS')
%
% EXAMPLE:
%   [h,t,unit] = mataa_IR_demo ('12PR320'); % woofer, in Pa/V
%   t_start = mataa_guess_IR_start (h,t); % start of the impulse
%   [h,t] = mataa_signal_crop (h,t,t_start,t(end)); % remove the flight time
%   T = [0:1E-4:4E-3];
%   [spl,f,t,u] = mataa_IR_to_CSD (h,t,T,1/24,unit);
%   mataa_plot_CSDt (spl,f,t,50,'','',u);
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

if isscalar(t)
	t = [0:1/t:(length(h)-1)/t];
end

% make sure we've got column vectors:
h = h(:);
t = t(:);
T = T(:);

fs=(length(t)-1)/(max(t)-min(t));

t = t-t(1); % shift impulse response to zero-based time

if ~exist('smooth_interval','var')
	smooth_interval = [];
end
if ~exist('unit','var') || isempty(unit)
	unit = 'FS';
end
[~, unit_spl] = mataa_lin_to_dB (1, unit); % also if no delay lies inside the impulse response

spl=[]; f=[]; d=[];
dT=T(2)-T(1);

for n=1:length(T)
	% construct a time window to (smoothly) cut off the beginning of the impulse response:
	window = repmat(NaN,length(h),1);
	window(t<T(n)-dT/2) = 0;
	window(t>T(n)+dT/2) = 1;
	i = find(isnan(window));
	window(i)=0.5+0.5*sin(pi*(t(i)-T(n))/dT); % smooth transition from 0 to 1
	h = window.*h;

	if T(n) <= max(t)
		[splI,phase,fI,unit_spl] = mataa_IR_to_FR(h,t,smooth_interval,unit);

		clear phase;

		% throw away data with f < fMin THIS IS TOO RESTRICTIVE!!!
		% fMin = 1/(max(t)-(T(n)))
		% i = find( fI >= fMin );
		% fI = fI(i); splI = splI(i);

		% make sure we've got column vectors:
		splI = splI(:);
		fI = fI(:);

		% add the data to the output:
		f   = [ f   ; fI ];
		spl = [ spl ; splI ];
		d   = [ d   ; repmat(T(n),size(fI)) ];
	end
	%	else
	%		T(n) = NaN;
	%	end
end
