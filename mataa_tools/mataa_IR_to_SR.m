function [s,t] = mataa_IR_to_SR (h,t)

% function [s,t] = mataa_IR_to_SR (h,t);
%
% DESCRIPTION:
% calculates the step response of a system with impulse response h(t)
%
% INPUT:
% h: impulse response (units: Pa/V, V/V, Pa, V, etc.)
% t: time coordinates of samples in h (vector, in seconds) or sampling rate of h (scalar, in Hz). If the data come with time values, use them: with a sampling rate, the first sample is taken as t = 0.
%
% OUTPUT:
% s: step response (same unit as h, i.e.: Pa/V, V/V, Pa, V, etc.)
% t: time (seconds)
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
	t = [0:length(h)-1]'/t;
	if isrow (h)
		t = t';
	end
end

% h is the discrete-time impulse response (response to one input sample of unit size, unit: output/input, e.g. Pa/V). The step response is the running sum of h, without the sampling interval, so that s has the same unit as h (a unit impulse gives a unit step). See the theory page 'The impulse response and convolution' of the manual:
if numel (h) ~= numel (t)
	error ('mataa_IR_to_SR: the signal and the time vector must have the same length (%i and %i values).', numel (h), numel (t));
end
s = cumsum(h);

% --> return s(t)
