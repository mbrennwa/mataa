function s = mataa_plot_style (fig, style)

% function s = mataa_plot_style (fig, style)
%
% DESCRIPTION:
% Set the common style of the MATAA plots in a figure window: font, font size, line widths, round line joins, ticks, box and grid. All mataa_plot_* functions use this.
%
% The style is set as default values of the figure, so call mataa_plot_style before plotting. It applies to everything plotted into that figure afterwards, and does not affect other figures. Properties given explicitly in plot commands take precedence.
%
% Font name, font size and line width are taken from the MATAA settings plotFontName, plotFontSize and plotLineWidth (see mataa_settings). If plotFontName is empty, Arial is used. If the font is not installed, a warning is shown (once) and the default font of Octave is used. If plotFontSize or plotLineWidth is empty, the default value of Octave is used.
%
% INPUT:
% fig (optional): figure handle (default: current figure)
% style (optional): struct with any of the fields fontName, fontSize and lineWidth, which take precedence over the MATAA settings
%
% OUTPUT:
% s: struct with the fields fontName (empty if the font is not available), fontSize, lineWidth (data lines) and axesLineWidth (axes, ticks and grid), for plot elements that need explicit values
%
% EXAMPLE:
%   fig = figure ();
%   mataa_plot_style (fig);
%   semilogx (logspace (1,4,100), rand (1,100));
%   xlabel ('Frequency (Hz)');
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

persistent warned_font

if ~exist ('fig','var') || isempty (fig)
	fig = gcf ();
end
if ~exist ('style','var')
	style = struct ();
end

s.fontName = __value (style, 'fontName', 'plotFontName');
s.fontSize = __value (style, 'fontSize', 'plotFontSize');
s.lineWidth = __value (style, 'lineWidth', 'plotLineWidth');

% fixed part of the style:
set (fig, ...
	'defaultaxesbox', 'on', ...
	'defaultaxeslabelfontsizemultiplier', 1, ...
	'defaultaxestickdir', 'in', ...
	'defaultaxesticklength', [0.012 0.012], ...
	'defaultaxesxminortick', 'off', ...
	'defaultaxesyminortick', 'off', ...
	'defaultaxeszminortick', 'off', ...
	'defaultaxesxgrid', 'on', ...
	'defaultaxesygrid', 'on', ...
	'defaultaxeszgrid', 'on', ...
	'defaultaxesgridlinestyle', '-', ...
	'defaultaxesminorgridlinestyle', 'none', ...
	'defaultaxesgridcolor', [0.9 0.9 0.9], ...
	'defaultaxesgridalpha', 1, ...
	'defaultlinelinejoin', 'round', ...
	'defaultlinemarkersize', 6);

% font:
if isempty (s.fontName)
	s.fontName = 'Arial';
end
if any (strcmpi (listfonts (), s.fontName))
	set (fig, 'defaultaxesfontname', s.fontName, 'defaulttextfontname', s.fontName);
else
	if ~any (strcmpi (warned_font, s.fontName))
		warning ('mataa:plot_style:font', 'mataa_plot_style: the font ''%s'' is not installed, using the default font instead. Install the font, or choose another one with mataa_settings (''plotFontName'', ...).', s.fontName);
		warned_font{end+1} = s.fontName;
	end
	s.fontName = '';
end

if isempty (s.fontSize)
	s.fontSize = get (0, 'defaultaxesfontsize');
else
	set (fig, 'defaultaxesfontsize', s.fontSize, 'defaulttextfontsize', s.fontSize);
end

if isempty (s.lineWidth)
	s.lineWidth = get (0, 'defaultlinelinewidth');
	s.axesLineWidth = get (0, 'defaultaxeslinewidth');
else
	s.axesLineWidth = 0.75 * s.lineWidth;
	set (fig, 'defaultlinelinewidth', s.lineWidth, 'defaultaxeslinewidth', s.axesLineWidth);
end

function val = __value (style, name, setting)
% value from the style struct, or from the MATAA settings
if isfield (style, name)
	val = style.(name);
else
	val = mataa_settings (setting);
end
