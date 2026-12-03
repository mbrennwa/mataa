function mataa_test_install

% function mataa_test_install
%
% DESCRIPTION:
% Tests the Octave part of the MATAA installer (mataa_install, issue #98) in non-interactive mode: the block in the Octave startup file (written with a backup, user content kept, not changed on a second run, replaced in place if the PlayRec folder changes, works with paths that contain spaces and quotes, error and no change if the block is broken), the option checks, and (if PlayRec is available) the selection of the audio devices. The PlayRec step (git clone, download, compile) is not tested here, as it needs network access. The test uses a temporary HOME directory, so the user's ~/.octaverc and settings file are not touched. Linux and macOS only.
%
% EXAMPLE:
%   addpath /path/to/mataa/tests
%   mataa_test_install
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
mataa_root = fileparts (script_dir);
addpath (mataa_root);
addpath (fullfile (mataa_root, 'mataa_tools'));
more ('off');

if ~isunix ()
	disp ('mataa_test_install: skipped on Windows.');
	return
end

path0 = path ();
home0 = getenv ('HOME');
home = [tempname() ' with space'];
mkdir (home);
setenv ('HOME', home);
unwind_protect
	rc = fullfile (home, '.octaverc');
	user = sprintf ('%% my settings\n\n\npkg load signal\n\nPS1 ("> ");\n');
	__write (rc, user);
	pr1 = fullfile (home, 'play rec''s'); % space and quote
	pr2 = fullfile (home, 'playrec2');
	mkdir (pr1);
	mkdir (pr2);

	% first run: block appended, backup made, user content kept:
	ok = __install ('noninteractive', 'steps', {'octaverc'}, 'playrec_path', pr1);
	__check (ok, 'octaverc step successful');
	s = fileread (rc);
	__check (strncmp (s, user, length (user)), 'user content kept');
	__check (numel (strfind (s, '## MATAA installer begin')) == 1 && numel (strfind (s, '## MATAA installer end')) == 1, 'one installer block');
	__check (~isempty (strfind (s, fullfile (mataa_root, 'mataa_tools'))), 'mataa_tools in the block');
	__check (numel (__backups (home)) == 1, 'one backup made');
	b = __backups (home);
	__check (strcmp (fileread (fullfile (home, b{1})), user), 'backup has the old content');

	% the block is valid Octave code (path with space and quote):
	path (path0);
	source (rc);
	__check (~isempty (strfind (path (), pr1)), 'PlayRec folder with space and quote on the path after sourcing the startup file');
	__check (~isempty (strfind (path (), fullfile (mataa_root, 'mataa_scripts'))), 'mataa_scripts on the path after sourcing the startup file');
	path (path0);
	addpath (mataa_root);
	addpath (fullfile (mataa_root, 'mataa_tools'));

	% second run: nothing changes:
	ok = __install ('noninteractive', 'steps', {'octaverc'}, 'playrec_path', pr1);
	__check (ok && strcmp (fileread (rc), s), 'second run does not change the file');
	__check (numel (__backups (home)) == 1, 'no backup on the second run');

	% other PlayRec folder: block replaced in place:
	__write (rc, [s sprintf('disp ("after");\n')]);
	ok = __install ('noninteractive', 'steps', {'octaverc'}, 'playrec_path', pr2);
	s2 = fileread (rc);
	__check (ok && ~isempty (strfind (s2, pr2)) && isempty (strfind (s2, 'play rec')), 'block updated with the new PlayRec folder');
	__check (numel (strfind (s2, '## MATAA installer begin')) == 1, 'still one installer block');
	__check (~isempty (regexp (s2, 'installer end\ndisp \("after"\);\n$', 'once')), 'lines after the block kept');

	% broken block: error, file not changed:
	broken = strrep (s2, '## MATAA installer end', '');
	__write (rc, broken);
	ok = __install ('noninteractive', 'steps', {'octaverc'}, 'playrec_path', pr2);
	__check (~ok && strcmp (fileread (rc), broken), 'broken block: step fails and the file is not changed');
	__write (rc, s2);

	% option checks:
	__check (__fails ('mataa_install (''noninteractive'', ''no_such_option'', 1)'), 'unknown option is an error');
	__check (__fails ('mataa_install (''noninteractive'', ''steps'', {''no_such_step''})'), 'unknown step is an error');
	__check (__fails ('mataa_install (''noninteractive'', ''steps'')'), 'missing option value is an error');

	% devices (needs PlayRec):
	if exist ('playrec') == 3
		d = playrec ('getDevices');
		d_in  = d([d.inputChans] > 0);
		d_out = d([d.outputChans] > 0);
		if ~isempty (d_in) && ~isempty (d_out)
			name_in  = undo_string_escapes (d_in(1).name);
			name_out = undo_string_escapes (d_out(1).name);
			ok = __install ('noninteractive', 'steps', {'devices'}, 'input_device', name_in, 'output_device', name_out);
			__check (ok, 'devices step successful');
			set_in  = mataa_settings ('audio_InputDeviceName');
			set_out = mataa_settings ('audio_OutputDeviceName');
			__check (strncmp (name_in, set_in, length (set_in)) && strncmp (name_out, set_out, length (set_out)), 'device settings stored');
			ok = __install ('noninteractive', 'steps', {'devices'}, 'output_device', 'no such audio device');
			__check (~ok && strcmp (mataa_settings ('audio_OutputDeviceName'), set_out), 'unknown device: step fails, setting not changed');
		else
			disp ('mataa_test_install: no PlayRec input and output devices, device selection not tested.');
		end
	else
		disp ('mataa_test_install: PlayRec not available, device selection not tested.');
	end
unwind_protect_cleanup
	setenv ('HOME', home0);
	path (path0);
	confirm_recursive_rmdir (false, 'local');
	rmdir (home, 's');
end

disp ('mataa_test_install: all checks passed.');


function ok = __install (varargin)
% run mataa_install quietly
evalc ('ok = mataa_install (varargin{:});');


function f = __fails (cmd)
f = false;
try
	evalc (cmd);
catch
	f = true;
end


function b = __backups (home)
b = dir (fullfile (home, '.octaverc.bak-*'));
b = {b.name};


function __write (file, s)
fid = fopen (file, 'w');
fputs (fid, s);
fclose (fid);


function __check (cond, msg)
if ~cond
	error (sprintf ('mataa_test_install: %s.', msg));
end
