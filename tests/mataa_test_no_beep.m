function mataa_test_no_beep

% function mataa_test_no_beep
%
% DESCRIPTION:
% Checks that no MATAA code makes a sound by itself: no call of beep, no bell character (\a, \007, char(7)) and no sound output functions (sound, soundsc, audioplayer). A beep (the terminal bell) may be routed to the sound output device, which may be connected to the DUT, so MATAA must never beep, not even before a prompt. Comment lines are not checked. The self-test (mataa_selftest) plays a test tone on purpose, using the normal audio I/O functions.
%
% EXAMPLE:
%   addpath /path/to/mataa/tests
%   mataa_test_no_beep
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

script_dir = fileparts (mfilename ('fullpath'));
if isempty (script_dir)
	script_dir = pwd;
end
root = fileparts (script_dir);

% patterns are built from parts, so that this file does not match itself:
pat_call = ['(^|[^A-Za-z0-9_.])(' 'bee' 'p)([^A-Za-z0-9_]|$)|(^|[^A-Za-z0-9_.])(sound|soundsc|audioplayer)\s*\('];
pat_bell = '\\a|\\007|\\x07|char\s*\(\s*7\s*\)'; % bell character, checked in the text with strings

files = __mfiles (root);
bad = {};
for k = 1:numel (files)
	if strcmp (files{k}, [mfilename('fullpath') '.m']) % this file contains the patterns
		continue
	end
	lines = strsplit (fileread (files{k}), "\n");
	for i = 1:numel (lines)
		l = strtrim (lines{i});
		if isempty (l) || l(1) == '%' || l(1) == '#'
			continue
		end
		% bell characters (in strings) are checked on the whole line; calls only in the code (strings and trailing comments removed; rough: a transpose may be taken for a quote)
		code = regexprep (regexprep (l, '"[^"]*"', '""'), '''[^'']*''', '''''');
		code = regexprep (code, '[%#].*$', '');
		if ~isempty (regexp (code, pat_call, 'once')) || ~isempty (regexp (l, pat_bell, 'once'))
			bad{end+1} = sprintf ('%s:%i: %s', strrep (files{k}, [root filesep], ''), i, l);
		end
	end
end
if ~isempty (bad)
	error ('mataa_test_no_beep: MATAA code must never make a sound by itself (the sound may reach the DUT):\n  %s', strjoin (bad, "\n  "));
end
printf ('mataa_test_no_beep: all checks passed (%i files).\n', numel (files));

function files = __mfiles (d)
files = {};
e = dir (d);
for k = 1:numel (e)
	n = e(k).name;
	if any (strcmp (n, {'.', '..', '.git', '_build', 'TestTone'}))
		continue
	end
	p = fullfile (d, n);
	if e(k).isdir
		files = [files, __mfiles(p)];
	elseif numel (n) > 2 && strcmp (n(end-1:end), '.m')
		files{end+1} = p;
	end
end
