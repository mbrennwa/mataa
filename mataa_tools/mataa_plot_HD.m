function ax = mataa_plot_HD (kn,annote)

% function ax = mataa_plot_HD (kn, annote);
%
% DESCRIPTION:
% This function plots the harmonic distortion spectrum in kn.
% The plot replaces the content of the current figure (a figure is opened if there is none), unless hold is on. For a separate window, call figure before (e.g. figure (10)).
%
% INPUT:
% kn: normalised distortion spectrum, kn = [ k1 k2 k3 ... kn ]. k1 corresponds to the fundamental frequency or first harmonic (k1 = 1, not plotted), k2 the component of second harmonic relative to the fundamental, k3 that of the third harmonic, etc.
% annote (optional): plot title (string) (default: 'MATAA: harmonic distortion spectrum')
%
% OUTPUT:
% ax: handles to the two axes of the plot, ax = [percent dB] (left and right axis).
%
% EXAMPLE:
%   HD = mataa_measure_HD_noise ( 1000,1,44100,10,0.2 ); % measure harmonic distortion spectrum
%   mataa_plot_HD(HD(1,:),'f0: 1kHz'); % plot the distortion spectrum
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


if length(kn) < 2
	error ('mataa_plot_HD: kn must contain at least the fundamental and one harmonic.');
end

holdstate = ~isempty (get (gcf, 'currentaxes')) && ishold ();
if ~holdstate
	clf; % plotyy only replaces the current axes, not other axes (e.g. subplots) in the figure
end
style = mataa_plot_style (gcf);

yp_min = 1E-10;

for i=2:length(kn)
	yp  = kn(i)*100; % convert to percent
	ydB = 20*log10(kn(i)); % convert to dB
	[ax, h1, h2] = plotyy ([i i],[yp_min yp], i,ydB ); hold on
	% plot([i i],[0 y],style1,i,y,style2); hold on

	set (h1,'linestyle','-','color','k','linewidth',2*style.lineWidth) % bars
	set (h2,'linestyle','none','marker','.','markersize',18*style.lineWidth,'color','k') % dots on top of the bars

end

set(ax,'position',[0.13 0.11 0.73 0.77])
set (ax,{'ycolor'},{'k';'k'});
set (ax(1),'yscale','log' );
set (ax(2),'xtick',[],'ygrid','off'); % only the grid of the left axis

r1 = [ 1.5 length(kn)+0.5 0.0001 100 ]; axis(ax(1),r1);
mataa_log_ticklabels (ax(1),'y');
r2 = r1; r2(3:4) = 20*log10(r1(3:4)/100); axis(ax(2),r2);
if isempty (annote) % title: the annotation, or the default title without it
	annote = 'MATAA: harmonic distortion spectrum';
end
title(annote);
ylabel(ax(1),'k_n (%)');
ylabel(ax(2),'k_n (dB)');
xlabel('n');

if ~holdstate
	hold off
end
