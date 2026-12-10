function [h,t] = mataa_IR_remove_echo (h,t,t_echo_start,t_echo_end)

% function [h,t] = mataa_IR_remove_echo (h,t,t_echo_start,t_echo_end);
%
% DESCRIPTION:
% This function removes echos from an impulse response. The echos are replaced by data calculated by linear interpolation. If the echo range reaches the end (or the start) of the signal, there are no data to interpolate to, and the impulse response is assumed to be zero at the last (first) sample.
%
% INPUT:
% h: values impulse response (vector)
% t: time values of samples in h (vector)
% t_echo_start: start time of echo
% t_echo_end: end time of echo
%
% OUTPUT:
% h: values impulse response with echo removed
% t: time values of samples in h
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

ii = find (t < t_echo_start | t > t_echo_end);


if isempty (ii)
	error ('mataa_IR_remove_echo: the echo range covers the whole signal.')
end
tt = t(ii)(:); hh = h(ii)(:);
if ii(1) > 1 % no data before the echo: interpolate from 0 at the start of the signal
	tt = [ t(1) ; tt ]; hh = [ 0 ; hh ];
end
if ii(end) < numel (t) % no data after the echo: interpolate to 0 at the end of the signal (#145)
	tt = [ tt ; t(end) ]; hh = [ hh ; 0 ];
end
h  = interp1 (tt,hh,t);
