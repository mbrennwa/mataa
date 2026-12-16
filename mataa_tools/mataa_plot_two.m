function h = mataa_plot_two (x,y1,y2,figNum,plottit,xtit,y1tit,y2tit)

% function h = mataa_plot_two (x,y1,y2,figNum,plottit,xtit,y1tit,y2tit);
%
% DESCRIPTION:
% Plots y1 and y2 vs. x.
% With y2, the figure gets two panels (subplot). hold on / hold off of the current axes applies to both panels (with hold on, the curves are added to both).
%
% INPUT:
% x: x values
% y1, y2: y values to be plotted vs. x. y2 may be empty (y2 = []), which will result in a single plot of y1 vs x.
% figNum: number (handle) of the figure window to be used for the plot. Use figNum = [] if the default window is to be used (e.g. the current plot window)
% plottit: plot title.
% xtit: x-axis label
% y1tit, y2tit: y-axis label of the y1 and y2 data
%
% OUTPUT:
% h: a 2-vector containing the handles to the axes of the two plots. If the second plot is omitted h(2) will be set to NaN,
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
% Copyright (C) 2007, 2008 Matthias S. Brennwald.
% Contact: mbrennwa@gmail.com
% Further information: https://mbrennwa.github.io/mataa
% SPDX-License-Identifier: GPL-3.0-or-later

h = repmat (NaN,2,1);

x = x(:);
y1 = y1(:);
y2 = y2(:);

if numel (x) ~= numel (y1)
	error ('mataa_plot_two: size of x and y1 data does not agree.')
end

if ~isempty (y2) && numel (x) ~= numel (y2)
	error ('mataa_plot_two: size of x and y2 data does not agree.')
end

color = mataa_settings ('plotColor');
if ~isempty(figNum)
	figure (figNum);
end
mataa_plot_style (gcf);

% hold state of the current axes (hold on / hold off), applied to both panels: hold only acts on the current axes, which is the lower panel after an earlier plot (#153):
if ~isempty (get (gcf, 'currentaxes')) && ishold ()
	held = 'on';
else
	held = 'off';
end

if length (y2) > 0
	subplot(2,1,1);
	% no xlabel on upper subplot
else
	subplot(1,1,1) % make sure there's only one (sub)plot, e.g. if there was as previous figure with more than one subplots
end
hold (gca, held);

plot (x,y1,color)
title (plottit);
ylabel (y1tit);
if isempty (y2)
	xlabel (xtit); % after plot, which resets the axes labels
end

h(1) = gca;

if length (y2) > 0
	subplot (2,1,2)
	hold (gca, held);
	plot (x,y2,color);
	ylabel (y2tit);
	xlabel (xtit);
	h(2) = gca;
end
