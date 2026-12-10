function [s,t] = mataa_signal_pad_Zeros (s0,t0,T)

% function [s,t] = mataa_signal_pad_Zeros (s0,t0,T);
%
% DESCRIPTION:
% This function pads a signal s0(t0) with zeroes, i.e. replaces signal s0(t0) with s(t), where...
% ...s(t=t0) = s0(t0)
% ...s(t>max(t0) and t<=t0(1)+T) = 0
%
% The new signal s(t) therefore has length T (from t0(1) to t0(1)+T)
%
% If s0 is already longer than T, a warning is shown and s0(t0) is returned unchanged.
%
% INPUT:
% s0: signal samples (vector)
% t0: time values of s0 (s, vector)
% T: length of the padded signal (s)
%
% OUTPUT:
% s: padded signal (column vector)
% t: time values of s (s, column vector)
%
% SEE ALSO:
% Theory page 'From impulse response to SPL curve' of the manual: https://mataa.readthedocs.io/en/latest/theory/ir_to_spl.html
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

if numel (s0) ~= numel (t0)
	error ('mataa_signal_pad_Zeros: the signal and the time vector must have the same length (%i and %i values).', numel (s0), numel (t0));
end
if (max(t0)-min(t0)) > T
	warning('mataa_signal_pad_Zeros: signal is longer than desired length after zero padding. No zero padding applied.')
	s = s0;
	t = t0;
else
	dt = t0(2)-t0(1);

	% make sure we've got column vectors:
	t0 = t0(:);
	s0 = s0(:);

	% pad zeros up to t0(1) + T (T is a duration, also if t0 does not start at 0, #109):
	n = round (T/dt) + 1; % number of samples from t0(1) to t0(1)+T
	npad = max (0, n - length(t0));
	t = [ t0 ; t0(end) + [1:npad]'*dt ];
	s = [ s0 ; zeros(npad,1) ];
end
