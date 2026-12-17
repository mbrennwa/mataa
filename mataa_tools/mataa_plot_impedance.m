function ax = mataa_plot_impedance (mag,phase,f,annote)

% function ax = mataa_plot_impedance (mag,phase,f,annote);
%
% DESCRIPTION:
% Plots impedance (magnitude and phase) versus frequency.
% The plot is drawn into the current figure, like plot (a figure is opened if there is none). For a separate window, call figure before (e.g. figure (10)). With phase, the figure gets two panels (subplot), which replace other axes in the figure; with hold on, further curves are added to the panels.
%
% INPUT:
% mag: impedance magnitude (Ohm)
% phase: impedance phase (degrees)
% f: frequency (Hz)
% annote (optional): plot title (string) (default: 'MATAA: impedance')
%
% OUTPUT:
% ax: handles to the axes of the magnitude and phase plots, ax = [magnitude phase].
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

if ~exist ('annote','var')
	annote = '';
end


if isempty (annote) % title: the annotation, or the default title without it
	annote = 'MATAA: impedance';
end

ax = mataa_plot_two_logX (f,mag,mod (phase+180,360)-180,[],annote,'Frequency (Hz)','Magnitude (Ohm)','Phase');

if ~isnan(ax(2))
	r = axis(ax(2)); r([3,4]) = [-180 180]; axis(ax(2),r);
	set (ax(2),'ytick',[-180:90:180]);
	% add degree sign to the tick labels:
	yt = get (ax(2),'ytick');
	ytl = cell (size (yt));
	for k = 1:numel (yt)
		ytl{k} = sprintf ('%g%s',yt(k),char ([194 176]));
	end
	set (ax(2),'yticklabel',ytl);
end
