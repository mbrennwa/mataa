function [t,s] = mataa_import_AIFF (file)

% function [t,s] = mataa_import_AIFF (file)
%
% DESCRIPTION:
% Import time-domain data from an AIFF file, using Octave's audioread.
%
% INPUT:
% file: string containing the name of the file containing the data to be imported. The string may contain a complete path. If no path is given, the file is assumed to be located in the current working directory.
%
% OUTPUT:
% t: time values (s)
% s: signal samples, normalised to the digital full scale (-1...+1). One column per channel.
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
% Copyright (C) 2008 Matthias S. Brennwald.
% Contact: mbrennwa@gmail.com
% Further information: https://mbrennwa.github.io/mataa
% SPDX-License-Identifier: GPL-3.0-or-later

if nargin == 0 || isempty (file)
	error ('mataa_import_AIFF: the file name must not be empty.');
end

[s,fs] = audioread (file); % s: one column per channel, normalised to -1...+1
t = [0:size(s,1)-1]' / fs;
