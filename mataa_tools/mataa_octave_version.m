function [version,subversion,subsubversion] = mataa_octave_version

% function [version,subversion,subsubversion] = mataa_octave_version
%
% DESCRIPTION:
% Returns the Octave version.
% 
% INPUT:
% (none)
% 
% OUTPUT:
% version: main version
% subversion: subversion
% subsubversion: subsubversion
%
% EXAMPLE:
% With Octave 2.1.73, the output is:
% version = 2
% subversion = 1
% subsubversion = 73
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

v = OCTAVE_VERSION;
p = strfind(v,'.');
version = str2num(v(1:p(1)-1));
subversion = str2num(v(p(1)+1:p(2)-1));
subsubversion = str2num(v(p(2)+1:end));
    
