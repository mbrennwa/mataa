function mataa_test_settings

% function mataa_test_settings
%
% DESCRIPTION:
% Tests mataa_settings and the settings handling in mataa_audio_info: reading, writing and resetting settings in a settings directory whose path contains a space, and that mataa_audio_info with the PlayRec method leaves audioinfo_skipcheck unchanged (issues #60, #67); 'reset' with a value and a setting name that is not a string are errors (#112); settings missing in the file have their default values (#122). The test uses a temporary HOME directory, so the user's settings file is not touched. Linux and macOS only (on Windows the settings are stored in userpath).
%
% EXAMPLE:
%   addpath /path/to/mataa/tests
%   mataa_test_settings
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
addpath (fullfile (fileparts (script_dir), 'mataa_tools'));
more ('off');

if strcmp (mataa_computer, 'PCWIN')
	disp ('mataa_test_settings: skipped on Windows.');
	return
end

home0 = getenv ('HOME');
home = [tempname() ' with space'];
mkdir (home);
setenv ('HOME', home);
w0 = warning (); % the whole warning state, restored at the end (#114)
unwind_protect
	file = fullfile (home, '.mataa_settings.mat');

	% the first call creates the settings file with the defaults:
	evalc ('s = mataa_settings ();');
	__check (exist (file, 'file') == 2, 'settings file created in a path with a space');
	__check (strcmp (s.audio_IO_method, 'PlayRec'), 'default audio_IO_method');

	% write and read back a value:
	mataa_settings ('plotColor', 'r');
	__check (strcmp (mataa_settings ('plotColor'), 'r'), 'value written and read back');
	__check (strcmp (load (file).mataa_settings.plotColor, 'r'), 'value saved in the file');

	% unknown field:
	warning ('off', 'all'); % restored in unwind_protect_cleanup (warning ('off', 'all', 'local') switched all warnings on afterwards, also those that are off by default)
	__check (isempty (mataa_settings ('no_such_field')), 'unknown field gives []');

	% reset:
	evalc ('mataa_settings (''reset'');');
	__check (strcmp (mataa_settings ('plotColor'), 'b'), 'reset to the defaults');
	% 'reset' with a value is an error and keeps the settings (it reset them and stored a setting 'reset', #112); a setting name that is not a string is an error:
	mataa_settings ('plotColor', 'g');
	try, mataa_settings ('reset', 1); ok = false; catch, ok = true; end
	__check (ok && strcmp (mataa_settings ('plotColor'), 'g') && ~isfield (mataa_settings (), 'reset'), 'reset with a value');
	try, mataa_settings (3, 1); ok = false; catch, ok = true; end
	__check (ok, 'setting name that is not a string');
	evalc ('mataa_settings (''reset'');');

	% settings missing in the file (older MATAA versions) have their default values (#122):
	__save_old (file, struct ('plotColor', 'm'));
	__check (strcmp (mataa_settings ('plotColor'), 'm') && mataa_settings ('plotLineWidth') == 1.6 && isfield (mataa_settings (), 'plotFontName'), 'defaults for missing settings');
	evalc ('mataa_settings (''reset'');');

	% mataa_audio_info with PlayRec must not change audioinfo_skipcheck (#60):
	mataa_settings ('audio_IO_method', 'PlayRec');
	mataa_settings ('audioinfo_skipcheck', 0);
	info = mataa_audio_info ();
	__check (mataa_settings ('audioinfo_skipcheck') == 0, 'audioinfo_skipcheck unchanged by mataa_audio_info');
	% new setting names are allowed; a warning only if the name looks like a misspelt MATAA setting (#145):
	warning ('on', 'all');
	msg = evalc ('mataa_settings (''chanel_DUT'', 2);');
	__check (~isempty (strfind (msg, 'Did you mean ''channel_DUT''')), 'misspelt setting: warning');
	msg = evalc ('mataa_settings (''BirthdayOfMyGrandmother'', ''1st of April 1925''); mataa_settings (''channel_DUT'', 1);');
	warning ('off', 'all');
	__check (isempty (strfind (msg, 'Did you mean')) && strcmp (mataa_settings ('BirthdayOfMyGrandmother'), '1st of April 1925'), 'other new settings: stored without a warning');
unwind_protect_cleanup
	warning (w0);
	setenv ('HOME', home0);
	confirm_recursive_rmdir (false, 'local');
	rmdir (home, 's');
end

disp ('mataa_test_settings: all checks passed.');

function __save_old (file, mataa_settings)
% write a settings file with the given settings only (the variable in the file is called mataa_settings)
save ('-mat', file, 'mataa_settings');

function __check (cond, msg)
if ~cond
	error (sprintf ('mataa_test_settings: %s.', msg));
end
