function [etc,t] = mataa_IR_to_ETC (h,t)

% function [etc,t] = mataa_IR_to_ETC (h,t);
%
% DESCRIPTION:
% This function calculates the energy-time-curve (ETC) from the impulse response h(t).
% The ETC is the envelope (magnitude) of the analytic signal of h (see D'Appolito, J.: Testing Loudspeakers, p. 125)
%
% INPUT:
% h: impulse response (in volts)
% t: time coordinates of samples in h (vector, in seconds) or sampling rate of h (scalar, in Hz). If the data come with time values, use them: with a sampling rate, the first sample is taken as t = 0.
%
% OUTPUT:
% etc: energy-time curve
% t: time coordinates of etc (in seconds)
%
% EXAMPLE:
%   [h,t] = mataa_IR_demo;
%   [etc,t] = mataa_IR_to_ETC(h,t);
%   mataa_plot_ETC_lin(etc,t)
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
		t = t'; % same orientation as h
	end
end

if numel (h) ~= numel (t)
	error ('mataa_IR_to_ETC: the signal and the time vector must have the same length (%i and %i values).', numel (h), numel (t));
end

etc = abs( h + i*mataa_hilbert(h));
