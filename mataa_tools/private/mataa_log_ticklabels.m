function mataa_log_ticklabels (ax, which, install, mant)

% function mataa_log_ticklabels (ax, which, install, mant)
%
% DESCRIPTION:
% Internal helper (#124): ticks and tick labels of a logarithmic axis (MATAA default: ticks at 1, 2, 3, 5 times a power of ten). The ticks and labels are updated when the limits of the axis change (zoom, pan).
%
% INPUT:
% ax: axes handle
% which: 'x' or 'y' (axis to be labelled)
% install: if true (default), a listener is installed that updates the labels whenever the axis limits change.
% mant: optional vector of mantissas. Ticks are placed at mant*10^n within the axis limits. Default: [1 2 3 5] (the MATAA default for log axes); decades only if the axis spans more than 4 decades. Labels are plain numbers with k for thousands (1k, 2k, 50k).
%
% EXAMPLE:
%   loglog ([0.1 1e5], [1 2]); mataa_log_ticklabels (gca, 'x');
%   mataa_log_ticklabels (gca, 'x', true, [1 2 3 5]); % ticks at 1, 2, 3, 5 and decades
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

if nargin < 3
	install = true;
end
if ~any (strcmp (which, {'x','y'}))
	error ('mataa_log_ticklabels: which must be ''x'' or ''y''.');
end

if nargin < 4 || isempty (mant)
	mant = [1 2 3 5];
end
mant0 = mant; % as requested (the listener starts from this on each update)

if ~strcmp (get (ax, [which 'scale']), 'log')
	return
end

lim = get (ax, [which 'lim']);
if log10 (lim(2)/lim(1)) > 4
	mant = 1; % decades only if the axis spans more than 4 decades
end
t = [];
for e = floor (log10 (lim(1))):ceil (log10 (lim(2)))
	t = [t, mant(:)' * 10^e];
end
t = t(t >= lim(1)*(1-1e-9) & t <= lim(2)*(1+1e-9));
set (ax, [which 'tick'], t);

L = cell (size (t));
for k = 1:numel (t)
	% plain numbers, thousands as k (1k, 2k, 50k, 100k):
	if t(k) >= 1000
		L{k} = sprintf ('%gk', t(k)/1000);
	else
		L{k} = sprintf ('%g', t(k));
	end
end
set (ax, [which 'ticklabel'], L);

if install
	addlistener (ax, [which 'lim'], @(h, varargin) mataa_log_ticklabels (h, which, false, mant0));
end

end
