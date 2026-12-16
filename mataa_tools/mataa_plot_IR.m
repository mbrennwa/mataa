function ax = mataa_plot_IR (h,t,annote,unit)

% function ax = mataa_plot_IR (h,t,annote,unit);
%
% DESCRIPTION:
% This function plots the impulse response h(t).
% The plot is drawn into the current axes of the current figure, like plot (a figure is opened if there is none), and follows hold (e.g. hold on to add curves). For a separate window, call figure before (e.g. figure (10)). This also works in a subplot.
%
% INPUT:
% h: impulse response samples
% t: time coordinates of impulse response samples (vector, in seconds), or, alternatively, the sampling frequency of h(t) (scalar, in Hz). If the data come with time values, use them: with a sampling rate, the first sample is taken as t = 0.
% annote (optional): plot title (string) (default: 'MATAA: Impulse response')
% unit (optional): unit of h, shown in the label of the y-axis (e.g. 'Pa/V', as returned by mataa_measure_IR or mataa_IR_demo). If no unit is given, the label has no unit.
%
% OUTPUT:
% ax: handle to the axes of the plot (e.g. to change the axis limits: xlim (ax, [0 0.01]))
%
% EXAMPLE:
%   [h,t,unit] = mataa_IR_demo;
%   mataa_plot_IR(h,t,'demo impulse response',unit);
% (two impulse responses in separate windows, and in one plot):
%   [h1,t1] = mataa_IR_demo ('CAFMEH'); [h2,t2] = mataa_IR_demo ('12PR320');
%   figure (1); mataa_plot_IR (h1,t1,'CAFMEH');
%   figure (2); mataa_plot_IR (h2,t2,'12PR320');
%   figure (3); mataa_plot_IR (h1,t1); hold on; mataa_plot_IR (h2,t2,'both'); hold off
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

if ~exist('annote','var')
	annote = '';
end


if isempty (annote) % title: the annotation, or the default title without it
	annote = 'MATAA: Impulse response';
end

if ~exist('unit','var') || isempty (unit)
	ytit = 'Impulse response';
else
	ytit = sprintf ('Impulse response (%s)',unit);
end

ax = mataa_plot_time_signal (h,t,annote,ytit,[]);
