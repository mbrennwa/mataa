function mataa_plot_IR (h,t,annote,unit)

% function mataa_plot_IR (h,t,annote,unit);
%
% DESCRIPTION:
% This function plots the impulse response h(t).
%
% INPUT:
% h: impulse response samples
% t: time coordinates of impulse response samples (vector, in seconds), or, alternatively, the sampling frequency of h(t) (scalar, in Hz). If the data come with time values, use them: with a sampling rate, the first sample is taken as t = 0.
% annote (optional): plot title (string) (default: 'MATAA: Impulse response')
% unit (optional): unit of h, shown in the label of the y-axis (e.g. 'Pa/V', as returned by mataa_measure_IR or mataa_IR_demo). If no unit is given, the label has no unit.
%
% EXAMPLE:
%   [h,t] = mataa_IR_demo;
%   [h,t,unit] = mataa_IR_demo;
%   mataa_plot_IR(h,t,'demo impulse response',unit);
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

mataa_plot_time_signal (h,t,annote,ytit,mataa_settings ('plotWindow_IR'));
