function ax = mataa_plot_CSDt (spl,f,t,spl_range,annote,opts,unit_spl)

% function ax = mataa_plot_CSDt (spl,f,t,spl_range,annote,opts,unit_spl);
%
% DESCRIPTION:
% Plot cumulative spectral decay (CSD) data from mataa_IR_to_CSD(...) in a 3D diagram using slices of constant time t ('waterfall plot').
% The plot replaces the content of the current figure (a figure is opened if there is none). For a separate window, call figure before (e.g. figure (10)).
%
% INPUT:
% spl,f,t: see description of output of mataa_IR_to_CSD
% spl_range: the range covered on the y axis of the waterfall diagram (in dB)
% annote (optional): plot title (string) (default: 'MATAA: Cumulative spectral decay')
% opts: plot opts (string or cell string containing multiple opts, optional). Currently, the following opts are available:
%     opts = 'contours' : plot contours of waterfall diagram below the waterfall
%     opts = 'contours2': plot contours (lines) only in a 2-D plot
%     opts = 'shaded2': similar to 'contours2', but fills the areas in between the contours with a solid colour)
%   Without opts, the data are drawn as a waterfall of slices with the OpenGL graphics toolkits (qt, fltk), or as a mesh with gnuplot (which cannot hide the slices behind each other).
% unit_spl (optional): dB unit of spl (fourth output of mataa_IR_to_CSD), shown in the axis label.
%
% OUTPUT:
% ax: handle to the axes of the plot.
%
% EXAMPLE:
%   [h,t,unit] = mataa_IR_demo ('12PR320'); % woofer, in Pa/V
%   t_start = mataa_guess_IR_start (h,t); % start of the impulse
%   [h,t] = mataa_signal_crop (h,t,t_start,t(end)); % remove the flight time
%   T = [0:1E-4:4E-3];
%   [spl,f,t,u] = mataa_IR_to_CSD (h,t,T,1/24,unit);
%   mataa_plot_CSDt (spl,f,t,50,'','',u);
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

if ~exist('annote')
	annote = '';
end

if ~exist('opts')
	opts = '';
end

if ~exist('unit_spl','var')
	unit_spl = '';
end


color = mataa_settings('plotColor');
clf; % the slices are drawn with patch, which would add them to an earlier plot (patch ignores hold)
style = mataa_plot_style (gcf);

% make sure we've got column vectors:
f = f(:);
spl = spl(:);
t = t(:);

% time units: s, ms, µs, ns,... ?
scale = 0;
tmax = max (abs (t(:))); % abs: the time axis may end at (or before) t = 0 (#144)
while tmax > 0 && scale > ceil(log10(tmax))
	scale = scale-3;
end

% format spl values
spl = spl-max(spl); % normalise spl: max(spl) = 0dB
spl(find(spl < -spl_range)) = -spl_range; % remove values lower than the 'floor' of the plot


if ~any (strcmp (opts,{'contours','contours2','shaded2'})) && ~strcmp (tolower(graphics_toolkit),'gnuplot')
	% waterfall of slices (OpenGL graphics toolkits qt and fltk; gnuplot cannot hide the slices behind each other)
	T = unique (t);
	for n = 1:length(T) % loop to plot each slice
		i = find(t==T(n));
		xi = f(i);
		yi = repmat(T(n)/10^scale,length(xi),1);
		zi = spl(i);

		% append values make closed patch / path
		xi = [ xi(1) ; xi(:) ; xi(end) ];
		yi = [ yi(1) ; yi(:) ; yi(end) ];
		zi = [ -spl_range ; zi(:) ; -spl_range ];

		% construct vertices matrix (list of vertices; x/y/z coordinates):
		V = [ xi(:) yi(:) zi(:) ];

		% construct faces matrix (list of vertices defining triangles that make up the patch, values in list correspond to line in V matrix):
		F = [ 1:length(xi) ];

		% plot slice
		p = patch ('Vertices',V, 'Faces',F, 'Edgecolor','k', 'Facecolor',[1 1 1] , 'Linestyle','-' ); hold on; % fill slice

	end % plotting slices

	hold off
	set(gca,'Box','off'); % should be off anyway, but...
	set(gca,'XScale','log');
	set(gca,'YDir','reverse')
	grid on
	view(12,30)
	set(gca,'Position',[0.12 0.11 0.75 0.815]); % leave room for the delay label on the right

	% axis limits:
	f1 = min(f); f2 = max(f);
	T1 = min(T)/10^scale; T2 = max(T)/10^scale; T1 = T1-(T2-T1)/1E2; % start the axis slightly behind the first slice: the frame lines at the back would otherwise be in the plane of the first slice, and the renderer (on screen and in print output) cannot tell which is in front
	SPL1 = max(spl)-spl_range; SPL2 = max(spl);
	r = [ f1 f2 T1 T2 SPL1 SPL2 ];
	axis(r);
	mataa_log_ticklabels (gca,'x');

	% plot 'frame in the back':
	l=line([r(1) r(2)], [r(3) r(3)], [r(6) r(6)]); set(l,'Color','k','LineWidth',style.axesLineWidth);
	l=line([r(1) r(1)], [r(3) r(4)], [r(6) r(6)]); set(l,'Color','k','LineWidth',style.axesLineWidth);
	l=line([r(1) r(1)], [r(3) r(4)], [r(5) r(5)]); set(l,'Color','k','LineWidth',style.axesLineWidth);
	l=line([r(1) r(1)], [r(3) r(3)], [r(5) r(6)]); set(l,'Color','k','LineWidth',style.axesLineWidth);
	l=line([r(2) r(2)], [r(3) r(3)], [r(5) r(6)]); set(l,'Color','k','LineWidth',style.axesLineWidth);

else
	% mesh / contour plots (opts given, or gnuplot graphics toolkit):
	if isempty (opts)
		warning ('mataa_plot_CSDt: the gnuplot graphics toolkit cannot draw waterfall plots, plotting a mesh instead. Use graphics_toolkit (''qt'') for the waterfall.')
	end
	F = union(f,f); % find 'unique' set of all frequency values in the data set
	T = union(t,t); % vector of unique values in t
	Z = repmat(NaN,length(T),length(F));

	for n = 1:length(T);
		i = find(t==T(n));
		Z(n,:) = interp1(f(i),spl(i),F,'linear','extrap');
		Z(n, F < min(f(i)) ) = -spl_range;
	end

	[X,Y] = meshgrid(F,T/10^scale);

	if any(strcmp(opts,'contours'))
		meshc(X,Y,Z);
	elseif any(strcmp(opts,'contours2'))
		contour(X,Y,Z);
	elseif any(strcmp(opts,'shaded2'))
		contourf(X,Y,Z);
	else
		mesh(X,Y,Z);
	end

	view(20,25);

	r = axis;
	r([1,2]) = [ min(F) , max(F) ];
	r([3,4]) = [ 0 , max(max(Y)) ];
	axis(r);

	set(gca,'ydir','reverse');
	set(gca,'xscale','log');
	mataa_log_ticklabels (gca,'x');
	set(gca,'box','off');

end % Octave plotting


ax = gca;

if isempty (annote) % title: the annotation, or the default title without it
	annote = 'MATAA: Cumulative spectral decay';
end
title(annote);
xlabel('Frequency (Hz)');
switch scale
	case  0
		unit = 's';
	case -3
		unit = 'ms';
	case -6
		unit = 'us';
	case -9
		unit = 'ns';
	otherwise
		unit = sprintf('10^{%i} s',scale);
end
ylabel(['delay (' unit ')']);
if isempty(unit_spl)
	zlabel('Level (dB)');
else
	zlabel(sprintf('Level (%s)',unit_spl));
end
