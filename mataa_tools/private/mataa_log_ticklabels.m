function mataa_log_ticklabels (ax, which, install)

% function mataa_log_ticklabels (ax, which, install)
%
% DESCRIPTION:
% Internal helper (#124): tick labels of a logarithmic axis. Octave labels all ticks as powers of ten (10^0, 10^1, ...). This function writes '1' and '10' instead of 10^0 and 10^1; all other ticks are labelled as before. The labels are updated when the limits of the axis change (zoom, pan).
%
% INPUT:
% ax: axes handle
% which: 'x' or 'y' (axis to be labelled)
% install: if true (default), a listener is installed that updates the labels whenever the axis limits change.
%
% EXAMPLE:
%   loglog ([0.1 1e5], [1 2]); mataa_log_ticklabels (gca, 'x');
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

if ~strcmp (get (ax, [which 'scale']), 'log')
	return
end

% back to automatic ticks and labels, to get the current default ticks:
set (ax, [which 'ticklabelmode'], 'auto');
t = get (ax, [which 'tick']);

L = cell (size (t));
for k = 1:numel (t)
	e = log10 (t(k));
	if abs (e - round (e)) < 1e-9
		e = round (e);
		if e == 0
			L{k} = '1';
		elseif e == 1
			L{k} = '10';
		else
			L{k} = sprintf ('10^{%d}', e);
		end
	else
		L{k} = sprintf ('%g', t(k));
	end
end
set (ax, [which 'ticklabel'], L);

if install
	addlistener (ax, [which 'lim'], @(h, varargin) mataa_log_ticklabels (h, which, false));
end

end
