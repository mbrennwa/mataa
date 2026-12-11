function [s,t] = mataa_signal_crop (s,t,t_start,t_end, rebase_time = true)

% function [s,t] = mataa_signal_crop (s,t,t_start,t_end, rebase_time = true);
%
% DESCRIPTION:
% This function crops out the part of the signal s(t) in the range t = t_start...t_end
%
% INPUT:
% s: signal samples
% t: time coordinates of impulse response samples (vector, in seconds), or, alternatively, the sampling frequency of s(t) (scalar, in Hz). If the data come with time values, use them: with a sampling rate, the first sample is taken as t = 0.
% t_start, t_end: start and end time of the cropped part (s)
% rebase_time (optional): if true, the time values of the cropped signal start at zero (default: rebase_time = true)
%
% OUTPUT:
% s: signal samples of cropped signal
% t: time coordinates of cropped signal (in seconds)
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
% Copyright (C) 2006, 2007 Matthias S. Brennwald.
% Contact: mbrennwa@gmail.com
% Further information: https://mbrennwa.github.io/mataa
% SPDX-License-Identifier: GPL-3.0-or-later

if isscalar(t) % t is the sampling frequency
	t = [0 : 1/t : (length(s)-1)/t];
end

% crop the signal:
if numel (s) ~= numel (t)
	error ('mataa_signal_crop: the signal and the time vector must have the same length (%i and %i values).', numel (s), numel (t));
end
i=find((t>=t_start) & (t<=t_end));
t=t(i);
if rebase_time
	t = t-min(t);
end
s=s(i);
