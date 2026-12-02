function mataa_plot_save (fileName)

% function mataa_plot_save (fileName);
%
% DESCRIPTION:
% Saves the last plot to an EPS (encapsulated PostScript) file.
%
% INPUT:
% fileName: name (and path) of the file (string). If it does not include a path, the file is saved to the current directory (type 'pwd' to see the current directory). The extension '.eps' is added if it is missing.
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

if length(fileName) < 4
    fileName = [ fileName '.eps' ];
elseif ~strcmp(fileName(end-3:end),'.eps')
    fileName = [fileName '.eps'];
end

if exist('print','file')
    or = orient;
    orient('landscape');
    print('-dpsc',fileName);
    orient(or);
else
    error('mataa_plot_save: print function is missing. If you are using Octave, you may need to upgrade to a more current version of Octave (3.0 or loater is recommended).')
end
