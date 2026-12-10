function [t,s,comments] = mataa_import_TMD (file,timefix)

% function [t,s,comments] = mataa_import_TMD (file,timefix)
%
% DESCRIPTION:
% Import time-domain data from a TMD file (see also mataa_export_TMD).
%
% INPUT:
% file: string containing the name of the file containing the data to be imported. The string may contain a complete path. If no path is given, the file is assumed to be located in the current working directory.
% timefix (optional): flag indicating if (and how) mataa_import_TMD should try to make time values evenly spaced. If timefix > 1, the sample rate is rounded to a multiple of timefix, fs = timefix * round (1/mean(diff(t))/timefix), and t is recalculated from t(1) with this sample rate.
%
% OUTPUT:
% t: time values (s)
% s: signal samples
% comments: cell string containing the comments in the data file (if any)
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
%
% EXAMPLE:
%
%   [t,h,comments] = mataa_import_TMD ('scanspeaker_0deg_no_filter_tweeter.tmd',10);

if nargin == 0
	file = '';
end

if length (file) == 0
	error ('mataa_import_TMD: the file name must not be empty.');
end

t = [];
s = [];
comments = cellstr ('');
nc = 0;

[fid,msg] = fopen (file,'rt');

if fid == -1
	error (sprintf ('mataa_import_TMD: %s (file: %s).',msg,file))
end

% read the header (comment lines start with '*'; blank lines are skipped):
unwind_protect
	while true
		pos = ftell (fid);
		l = fgetl (fid);
		if ~ischar (l) % end of file
			break
		end
		l = strtrim (l);
		if isempty (l)
			continue
		end
		if l(1) == '*'
			nc = nc+1;
			comments{nc} = strtrim (l(2:end));
		else
			fseek (fid, pos, SEEK_SET); % go back to the beginning of the first data line
			break
		end
	end
	pos = ftell (fid); % start of the data
	x = fscanf (fid, '%f', Inf);
	rest = fgetl (fid); % fscanf stops at the first text that is not a number
	if ischar (rest) && ~isempty (strtrim (rest))
		error ('mataa_import_TMD: cannot read the line ''%s'' in %s (comment lines must start with ''*'').', strtrim (rest), file);
	end
	fseek (fid, pos, SEEK_SET); % check the number of columns in each line (#141): the number of values alone can fit by chance
	txt = fread (fid, Inf, 'char=>char')';
	sp = isspace (txt);
	k = find (~sp & [true sp(1:end-1)]); % first character of each value
	line_no = cumsum (txt == "\n") + 1;
	n_val = accumarray (line_no(k)(:), 1); % values in each line
	if any (n_val > 0 & n_val ~= 2)
		error ('mataa_import_TMD: the data in %s must have two columns (time, signal).', file);
	end
unwind_protect_cleanup
	fclose (fid);
end

if isempty (x)
	error ('mataa_import_TMD: no data in %s.', file);
end

if mod (numel (x), 2)
	error (sprintf ('mataa_import_TMD: the data in %s must have two columns (time, signal).', file));
end
x = reshape (x,2,length(x)/2)';
t = x(:,1);
s = x(:,2);

if exist ('timefix','var')
	if timefix > 1
		fs = timefix * round (1/mean(diff(t))/timefix);
		t  = t(1) + [ 0 : 1/fs : (length(s)-1)/fs ]';
	end
end

if max(diff(t)) - min(diff(t)) > 1e-6 * mean(diff(t)) % relative to the time step (text files have limited precision)
	warning ('mataa_import_TMD: time values are not evenly spaced. Be careful!')
end
