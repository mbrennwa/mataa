function ax = mataa_plot_ETC_lin (etc,t,annote)

% function ax = mataa_plot_ETC_lin (etc,t,annote);
%
% DESCRIPTION:
% Plots the energy-time-curve (ETC) etc(t), using a linear y-axis scale.
% The plot is drawn into the current axes of the current figure, like plot (a figure is opened if there is none), and follows hold (e.g. hold on to add curves). For a separate window, call figure before (e.g. figure (10)). This also works in a subplot.
%
% INPUT:
% etc: values of the energy-time curve (vector)
% t: time values (vector)
% annote (optional): plot title (string) (default: 'MATAA: energy-time curve')
%
% OUTPUT:
% ax: handle to the axes of the plot.
%
% EXAMPLE:
%   t = [0:100]/1000; h = sin(200*t).*exp(-70*t);
%   etc = mataa_IR_to_ETC(h,t);
%   mataa_plot_ETC_lin (etc,t,'damped sine');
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
	annote = 'MATAA: energy-time curve';
end

ax = mataa_plot_one (t,etc,[],annote,'Time (s)','ETC (linear)');
