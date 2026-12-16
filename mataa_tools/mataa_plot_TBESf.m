function ax = mataa_plot_TBESf (f,tau,A,ARange,tauRange,annote)

% function ax = mataa_plot_TBESf (f,tau,A,ARange,tauRange,annote);
%
% DESCRIPTION:
% Plot tone burst energy storage data (as obtained from mataa_IR_to_TBES(...) in a 3D diagram using slices of constant frequency t.
% The plot replaces the content of the current figure (a figure is opened if there is none). For a separate window, call figure before (e.g. figure (10)).
%
% INPUT:
% f,tau,A: see description of output of mataa_IR_to_TBES
% ARange: range of A axis
% tauRange: range of the tau axis (data with tau > tauRange are not plotted)
% annote (optional): plot title (string) (default: 'MATAA: tone burst energy decay')
%
% OUTPUT:
% ax: handle to the axes of the plot.
%
% EXAMPLE:
%   [h,t] = mataa_IR_demo ('12PR320');
%   t_start = mataa_guess_IR_start (h,t); % start of the impulse
%   [h,t] = mataa_signal_crop (h,t,t_start,t(end)); % remove the flight time
%   f = logspace (2,4,50);
%   [A,tau,f] = mataa_IR_to_TBES (h,t,f);
%   mataa_plot_TBESf (f,tau,A,40,8,'12PR320');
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
% Copyright (C) 2015 Matthias S. Brennwald.
% Contact: mbrennwa@gmail.com
% Further information: https://mbrennwa.github.io/mataa
% SPDX-License-Identifier: GPL-3.0-or-later

color = mataa_settings('plotColor');
clf; % the slices are drawn with patch, which would add them to an earlier plot (patch ignores hold)
style = mataa_plot_style (gcf);

if ~exist('annote')
	annote = '';
end


% make sure we've got column vectors:
f = f(:);
tau = tau(:);
A = A(:);

ARange = abs(ARange);
A_floor = max(A) - ARange; % floor of the plot


if strcmp (tolower(graphics_toolkit),'gnuplot')
	error ('mataa_plot_TBESf: the gnuplot graphics toolkit cannot draw waterfall plots. Use an OpenGL graphics toolkit, e.g. graphics_toolkit (''qt'').')
end

% waterfall of slices (OpenGL graphics toolkits qt and fltk):
ff = unique (f);
for n = 1:length(ff) % loop to plot each slice
	i = find(f==ff(n));
	xi = f(i);
	yi = tau(i);
	zi = A(i);

	k = find (yi <= tauRange);
	if numel (k) > 400 % at most 400 points per slice: enough for the plot, and print (hidden-line sorting with gl2ps) gets very slow with many points
		k = k(unique (round (linspace (1,numel(k),400))));
	end
	xi = xi(k);
	yi = yi(k);
	zi = zi(k);

	% clamp to the floor of the plot (as in mataa_plot_CSDt): the slices must not reach outside the axes, otherwise print (gl2ps) has to clip them, which takes very long
	zi = max (zi, A_floor);

	% append values make closed patch / path
	xi = [ xi(1) ; xi(:) ; xi(end) ];
	yi = [ yi(1) ; yi(:) ; yi(end) ];
	zi = [ A_floor ; zi(:) ; A_floor ];

	% construct vertices matrix (list of vertices; x/y/z coordinates):
	V = [ xi(:) yi(:) zi(:) ];

	% construct faces matrix (list of vertices defining triangles that make up the patch, values in list correspond to line in V matrix):
	F = [ 1:length(xi) ];

	% plot slice
	p = patch ('Vertices',V, 'Faces',F, 'Edgecolor','k', 'Facecolor',[1 1 1] , 'Linestyle','-' ); hold on; % fill slice

end % plotting slices

hold off
set(gca,'XScale','log');
set(gca,'YDir','reverse')
grid on
set(gca,'Box','off'); % should be off anyway, but...
view(12,30)

r = [ min(f) max(f) 0 tauRange max(A)-ARange max(A) ];
r(1) = r(1) * (r(2)/r(1))^(-0.01); % start the axis slightly below the first slice: the frame lines at the back would otherwise be in the plane of the first slice, and the renderer (in particular print with the qt toolkit) cannot tell which is in front
axis ( r );

% plot 'frame in the back':
l=line([r(1) r(2)], [r(3) r(3)], [r(6) r(6)]); set(l,'Color','k','LineWidth',style.axesLineWidth);
l=line([r(1) r(1)], [r(3) r(4)], [r(6) r(6)]); set(l,'Color','k','LineWidth',style.axesLineWidth);
l=line([r(1) r(1)], [r(3) r(4)], [r(5) r(5)]); set(l,'Color','k','LineWidth',style.axesLineWidth);
l=line([r(1) r(1)], [r(3) r(3)], [r(5) r(6)]); set(l,'Color','k','LineWidth',style.axesLineWidth);
l=line([r(2) r(2)], [r(3) r(3)], [r(5) r(6)]); set(l,'Color','k','LineWidth',style.axesLineWidth);


ax = gca;

if isempty (annote) % title: the annotation, or the default title without it
	annote = 'MATAA: tone burst energy decay';
end
title(annote);
xlabel('Frequency (Hz)');
ylabel('Cycles');
zlabel('Level (dB re max.)'); % A is relative to its maximum (mataa_IR_to_TBES)
