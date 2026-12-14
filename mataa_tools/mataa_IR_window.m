function [h,t,t0] = mataa_IR_window (h,t,t_pre,t_len,t_tail,window_shape,t0)

% function [h,t,t0] = mataa_IR_window (h,t,t_pre,t_len,t_tail,window_shape,t0)
%
% DESCRIPTION:
% Gate an impulse response around its start and fade it in and out smoothly. The start of the impulse response t0 is determined with mataa_guess_IR_start, unless it is given as input. The section t0-t_pre ... t0+t_len is cropped out, faded in over t0-t_pre ... t0, and faded out over t0+t_len-t_tail ... t0+t_len. The time values of the section are kept (no shift to t = 0).
%
% The fades are half windows from mataa_signal_window: the fade-out is the second half of the window ('<name>_half'), the fade-in is the same, reversed in time. The window between t0 and t0+t_len-t_tail is 1.
%
% If the section reaches beyond the data (t0-t_pre < t(1) or t0+t_len > t(end)), it is clipped to the data and a warning is printed. The fades keep their nominal position and length, so a clipped fade-in does not start at 0 and a clipped fade-out does not end at 0.
%
% INPUT:
% h: impulse response (vector)
% t: time values of the impulse response samples (vector, in seconds, evenly spaced), or, alternatively, the sampling frequency of h(t) (scalar, in Hz). If the data come with time values, use them: with a sampling rate, the first sample is taken as t = 0.
% t_pre: time before the start of the impulse response that is kept, and length of the fade-in (s, t_pre >= 0; t_pre = 0: no fade-in)
% t_len: time after the start of the impulse response that is kept (s, t_len > 0)
% t_tail: length of the fade-out at the end of the kept section (s, 0 <= t_tail <= t_len; t_tail = 0: no fade-out)
% window_shape (optional): window function of the fades, as for mataa_signal_window (without '_half'). Either a string (same window for fade-in and fade-out), or a cell with two strings (fade-in, fade-out). Window functions that need a parameter ('gauss', 'kaiser') are not supported. Default: window_shape = 'sin' (quarter sine fade-in, quarter cosine fade-out). 'rect' gives a hard gate without fades.
% t0 (optional): start of the impulse response (in seconds, same time base as t). Use this if the start is known, or if mataa_guess_IR_start does not find it reliably (for instance if a reflection is stronger than the direct sound). Default: t0 = [] (determine t0 with mataa_guess_IR_start).
%
% OUTPUT:
% h: windowed section of the impulse response
% t: time values of the section (in seconds, same time base as the input)
% t0: start of the impulse response (in seconds; as given, or as determined by mataa_guess_IR_start)
%
% EXAMPLE:
%   [h,t] = mataa_IR_demo;
%   [hw,tw,t0] = mataa_IR_window (h, t, 0.0002, 0.004, 0.002); % keep 0.2 ms before and 4 ms after the start, fade out over the last 2 ms
%   [hw,tw,t0] = mataa_IR_window (h, t, 0.0002, 0.004, 0.002, {'sin','hann'}); % same, quarter sine fade-in and half-Hann fade-out
%   [hw,tw] = mataa_IR_window (h, t, 0.0002, 0.004, 0.002, [], 0.0003); % as the first example, but with a given start t0 = 0.3 ms
%
% SEE ALSO:
% mataa_guess_IR_start, mataa_signal_crop, mataa_signal_window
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
% Copyright (C) 2026 Matthias S. Brennwald.
% Contact: mbrennwa@gmail.com
% Further information: https://mbrennwa.github.io/mataa
% SPDX-License-Identifier: GPL-3.0-or-later

if nargin < 5
	error ('mataa_IR_window: not enough input arguments (h, t, t_pre, t_len and t_tail are needed).');
end

if ~exist ('window_shape','var') || isempty (window_shape)
	window_shape = 'sin';
end

% window functions of fade-in and fade-out:
if ischar (window_shape)
	shape = {window_shape, window_shape};
elseif iscellstr (window_shape) && numel (window_shape) == 2
	shape = window_shape(:)';
else
	error ('mataa_IR_window: window_shape must be a string or a cell with two strings (fade-in, fade-out).');
end
for k = 1:2
	if any (strcmpi (shape{k}, {'gauss','kaiser'}))
		error ('mataa_IR_window: window function ''%s'' needs a parameter, which is not supported.', shape{k});
	end
end

% times:
if ~isscalar (t_pre) || ~isscalar (t_len) || ~isscalar (t_tail) || t_pre < 0 || t_len <= 0 || t_tail < 0
	error ('mataa_IR_window: t_pre and t_tail must be >= 0, t_len must be > 0.');
end
if t_tail > t_len
	error ('mataa_IR_window: t_tail (%g s) must not be longer than t_len (%g s).', t_tail, t_len);
end

if ~isvector (h)
	error ('mataa_IR_window: h must be a vector.');
end
N = numel (h);
if isscalar (t) % t is the sampling frequency
	t = (0:N-1)' / t;
	if isrow (h)
		t = t';
	end
elseif numel (t) ~= N
	error ('mataa_IR_window: the impulse response and the time vector must have the same length (%i and %i values).', N, numel (t));
end
if N < 2
	error ('mataa_IR_window: the impulse response must have at least two samples.');
end
dt = (t(end)-t(1)) / (N-1); % sampling interval

% start of the impulse response:
if ~exist ('t0','var') || isempty (t0)
	t0 = mataa_guess_IR_start (h, t, [], 0);
elseif ~isscalar (t0) || ~isreal (t0) || ~isfinite (t0)
	error ('mataa_IR_window: t0 must be a finite real scalar (or empty).');
end

% sample grid of the nominal section t0-t_pre ... t0+t_len, extended beyond the data if needed (k = sample index from t(1)):
% (times within tol sampling intervals of a sample are taken to be on that sample, so that rounding errors do not shift the boundaries)
tol = 1e-6;
k = ( ceil ((t0-t_pre-t(1))/dt - tol) : floor ((t0+t_len-t(1))/dt + tol) )';
x = k - (t0-t(1))/dt; % sample positions relative to t0 (in sampling intervals)

% window on the nominal grid:
w = ones (size (k));
i = find (x < -tol); % fade-in
if ~isempty (i)
	w(i) = __half (numel (i), shape{1}, true);
end
i = find (x > (t_len-t_tail)/dt + tol); % fade-out
if ~isempty (i)
	w(i) = __half (numel (i), shape{2}, false);
end

% clip to the data:
inside = (k >= 0) & (k <= N-1);
if ~all (inside)
	if k(1) < 0
		warning ('mataa_IR_window: the section starts before the data (t0-t_pre = %g s, data start at %g s); clipped to the data.', t0-t_pre, t(1));
	end
	if k(end) > N-1
		warning ('mataa_IR_window: the section ends after the data (t0+t_len = %g s, data end at %g s); clipped to the data.', t0+t_len, t(end));
	end
end
k = k(inside);
w = w(inside);

idx = k + 1;
t = t(idx);
h = h(idx);
h = h .* reshape (w, size (h));


function w = __half (n, name, rising)
% half window with n samples: falling from 1 to 0 (fade-out), or rising from 0 to 1 if rising = true (fade-in)
m = max (n, 2); % the half window needs at least two samples
w = mataa_signal_window (ones (m,1), [name '_half']); % falling from 1 to 0
if rising
	w = flipud (w);
	w = w(1:n); % start of the fade-in
else
	w = w(end-n+1:end); % end of the fade-out
end
