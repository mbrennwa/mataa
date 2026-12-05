function ok = mataa_install (varargin)

% function ok = mataa_install (varargin)
%
% DESCRIPTION:
% Install and set up MATAA in Octave: check the Octave packages, get and compile PlayRec, add MATAA and PlayRec to the Octave search path in ~/.octaverc, select the audio devices, and run the self-test. This is the Octave part of the MATAA installer; the system part (Octave, Octave packages, git, build dependencies) is done by install.sh. mataa_install also runs on its own, e.g. if Octave and the packages are already installed:
%
%    octave --eval "addpath ('/path/to/mataa'); mataa_install"
%
% or, in Octave, in the MATAA folder: mataa_install
%
% mataa_install can be run again on an existing installation: it updates PlayRec (git pull), recompiles it if needed (new Octave version, new PlayRec version, or PlayRec does not work), and updates its own block in ~/.octaverc. It does not change other parts of ~/.octaverc, and it makes a backup copy before changing the file.
%
% The steps are:
%   'packages': check the Octave packages (signal is needed, instrument-control is optional)
%   'playrec':  get PlayRec (git clone, or git pull if it is there), and compile it if needed (Linux only; the PortAudio source is downloaded to playrec/lib/ if it is not there). A PlayRec that was compiled without the installer is kept if it works; if git pull brings new PlayRec commits, interactive mode asks whether to compile it again (non-interactive mode keeps it).
%   'octaverc': add the MATAA folders and PlayRec to the Octave search path in ~/.octaverc (in a block between the lines '## MATAA installer begin' and '## MATAA installer end', which is replaced if it is already there). Lines outside the block that add MATAA or PlayRec folders are shown; interactive mode offers to comment them out.
%   'devices':  select the audio input and output devices (mataa_settings audio_InputDeviceName and audio_OutputDeviceName). The direct ALSA devices (hw:) are listed first; with PipeWire, their sound cards are reserved for the listing (see mataa_audio_reserve).
%   'selftest': run mataa_selftest (needs a loopback cable from the audio output to the audio input)
%
% Interactive mode (default) asks for the PlayRec folder, before changing ~/.octaverc, for the audio devices, and whether to run the self-test. Non-interactive mode ('noninteractive') asks nothing and uses the defaults or the given options; it does not run the self-test unless 'selftest' is in the steps option.
%
% INPUT (all optional):
% 'noninteractive': don't ask questions (must be the first argument)
% Options as name/value pairs:
%   'playrec_path':  PlayRec folder (default: the folder of the PlayRec that is on the search path, otherwise ~/playrec)
%   'octaverc_file': Octave startup file (default: ~/.octaverc)
%   'update':        1: update PlayRec (git pull) and download PortAudio if needed (default); 0: no network access
%   'steps':         cell string with the steps to run (default: all steps; non-interactive: all steps except 'selftest')
%   'input_device':  audio input device (name or PlayRec device ID; non-interactive mode, default: keep the current setting)
%   'output_device': audio output device (as input_device)
%
% OUTPUT:
% ok: 1 if all steps were successful, 0 otherwise. If called without an output argument, an error is raised if a step failed (so that octave --eval exits with a non-zero status).
%
% EXAMPLES:
% * Interactive installation, from the shell:
%   octave --eval "addpath ('~/mataa'); mataa_install"
%
% * Non-interactive installation with the RTX6001 audio interface:
%   mataa_install ('noninteractive', 'input_device', 'RTX6001', 'output_device', 'RTX6001')
%
% * Select the audio devices again:
%   mataa_install ('steps', {'devices'})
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

more ('off');

all_steps = {'packages', 'playrec', 'octaverc', 'devices', 'selftest'};

% parse arguments:
interactive = true;
args = varargin;
if ~isempty (args) && ischar (args{1}) && strcmpi (args{1}, 'noninteractive')
	interactive = false;
	args(1) = [];
end
if mod (numel (args), 2) ~= 0
	error ('mataa_install: options must be given as name/value pairs.')
end
opt = struct ('playrec_path', '', 'octaverc_file', '~/.octaverc', 'update', 1, 'steps', [], 'input_device', [], 'output_device', []);
for k = 1:2:numel (args)
	name = args{k};
	if ~ischar (name) || ~isfield (opt, lower (name))
		error ('mataa_install: unknown option <%s> (known: %s).', num2str (name), strjoin (fieldnames (opt)', ', '))
	end
	opt.(lower (name)) = args{k+1};
end
if isempty (opt.steps)
	if interactive
		opt.steps = all_steps;
	else
		opt.steps = all_steps(~strcmp (all_steps, 'selftest'));
	end
end
if ischar (opt.steps)
	opt.steps = {opt.steps};
end
bad = setdiff (opt.steps, all_steps);
if ~isempty (bad)
	error ('mataa_install: unknown step <%s> (known: %s).', bad{1}, strjoin (all_steps, ', '))
end
steps = all_steps(ismember (all_steps, opt.steps)); % run in the standard order

mataa_root = fileparts (make_absolute_filename (mfilename ('fullpath')));
mataa_dirs = cellfun (@(d) fullfile (mataa_root, d), {'mataa_tools', 'mataa_scripts', 'calibration'}, 'UniformOutput', false);
for k = 1:numel (mataa_dirs)
	if ~exist (mataa_dirs{k}, 'dir')
		error ('mataa_install: %s does not exist. mataa_install.m must be in the MATAA main folder.', mataa_dirs{k})
	end
end

% MATAA folders on the path for this session (needed by the devices and selftest steps):
addpath (mataa_dirs{end:-1:1}); % mataa_tools ends up first

printf ('\nMATAA installer (MATAA folder: %s)\n', mataa_root);
printf ('Steps: %s\n', strjoin (steps, ', '));

% PlayRec folder:
playrec_path = __default_playrec_path (opt.playrec_path);
if interactive && any (ismember ({'playrec', 'octaverc'}, steps))
	playrec_path = __ask_string ('PlayRec folder', playrec_path);
end
playrec_path = make_absolute_filename (tilde_expand (playrec_path));
while numel (playrec_path) > 1 && any (playrec_path(end) == '/\')
	playrec_path(end) = []; % no trailing file separator
end

failed = {};
selftest_ran = false;
playrec_failed = false;
for k = 1:numel (steps)
	step = steps{k};
	printf ('\n=== Step %d/%d: %s ===\n', k, numel (steps), step);
	try
		switch step
			case 'packages'
				__step_packages ();
			case 'playrec'
				playrec_failed = true;
				__step_playrec (playrec_path, opt.update, interactive);
				playrec_failed = false;
			case 'octaverc'
				__step_octaverc (tilde_expand (opt.octaverc_file), mataa_dirs, playrec_path, interactive);
			case 'devices'
				if playrec_failed || exist ('playrec') ~= 3
					error ('PlayRec is not available, so the audio devices cannot be selected.');
				end
				__step_devices (interactive, opt.input_device, opt.output_device);
			case 'selftest'
				if playrec_failed || exist ('playrec') ~= 3
					error ('PlayRec is not available, so the self-test cannot test the audio input and output.');
				end
				selftest_ran = __step_selftest (interactive);
		end
		printf ('--- %s: done.\n', step);
	catch err
		failed{end+1} = step;
		printf ('--- %s: FAILED: %s\n', step, err.message);
		printf ('    See %s\n', __doc_section (step));
	end
end

printf ('\n');
ok = isempty (failed);
if ok
	printf ('MATAA installer: all steps done.\n');
	if ismember ('octaverc', steps)
		printf ('Restart Octave to use the new search path.\n');
	end
	if ~selftest_ran
		printf ('To check the audio input and output, connect a loopback cable, start Octave and run: mataa_selftest\n');
	end
else
	msg = sprintf ('MATAA installer: these steps failed: %s. The manual installation steps are described at https://mataa.readthedocs.io/en/latest/manual/installation.html', strjoin (failed, ', '));
	if nargout == 0
		error ('%s', msg);
	end
	printf ('%s\n', msg);
end
if nargout == 0
	clear ok
end



%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Steps

function __step_packages ()
% check the Octave packages

if isempty (pkg ('list', 'signal'))
	error ('the Octave package <signal> is not installed. Install it with the system package manager (Debian/Ubuntu: sudo apt install octave-signal) or in Octave with: pkg install -forge signal');
end
printf ('signal: installed.\n');
if isempty (pkg ('list', 'instrument-control'))
	printf ('instrument-control: not installed. It is only needed for turntables (Debian/Ubuntu: sudo apt install octave-instrument-control, or in Octave: pkg install -forge instrument-control).\n');
else
	printf ('instrument-control: installed.\n');
end


function __step_playrec (pr, update, interactive)
% get, update and compile PlayRec

playrec_url = 'https://github.com/mbrennwa/playrec';
pa_file     = 'pa_stable_v190700_20210406.tgz';
pa_url      = ['https://files.portaudio.com/archives/' pa_file];
pa_sha256   = '47efbf42c77c19a05d22e627d42873e991ec0c1357219c0d74ce6a2948cb2def';

% get or update PlayRec:
head_before = __git_head (pr);
if ~exist (pr, 'dir')
	if ~update
		error ('PlayRec folder %s does not exist (and update is off, so it is not cloned).', pr);
	end
	__need_git ();
	printf ('Cloning PlayRec to %s...\n', pr);
	__system (sprintf ('git clone %s %s', playrec_url, __sq (pr)), 'git clone of PlayRec failed');
elseif exist (fullfile (pr, '.git'), 'dir')
	if update
		__need_git ();
		printf ('Updating PlayRec in %s (git pull)...\n', pr);
		[s, out] = system (sprintf ('git -C %s pull --ff-only', __sq (pr)));
		printf ('%s', out);
		if s ~= 0
			warning ('mataa_install: git pull of PlayRec failed (local changes?). Continuing with the PlayRec version that is there.');
		end
	end
else
	printf ('PlayRec folder %s is not a git clone, it is used as it is.\n', pr);
end

compile_script = fullfile (pr, 'compile_playrec_octave_linux_mataa.m');
linux = isunix () && ~ismac ();

% check, and compile if needed:
addpath (pr);
stamp_file = fullfile (pr, 'playrec.mex.mataa_build'); % matches *.mex* in PlayRec's .gitignore
stamp = sprintf ('octave=%s\nplayrec=%s\n', OCTAVE_VERSION, __git_head (pr));
reason = '';
if ~exist (fullfile (pr, 'playrec.mex'), 'file')
	reason = 'PlayRec is not compiled yet';
elseif ~exist (stamp_file, 'file') % compiled without the installer: keep it if it works
	if ~__playrec_works (pr)
		reason = 'PlayRec does not work (compiled for another Octave version?)';
	elseif ~isempty (head_before) && ~strcmp (head_before, __git_head (pr))
		% git pull brought new commits, but the PlayRec in use was compiled from the old source:
		printf (['PlayRec was compiled without the installer, and git pull just brought new PlayRec commits. ' ...
		         'The compiled PlayRec still works, but it does not contain these changes (e.g. bug fixes) until it is compiled again. ' ...
		         'The installer compiles it with debug and verbose output off, and then recompiles it automatically after future PlayRec or Octave updates.\n']);
		if interactive && __ask_yes_no ('Compile PlayRec now', true)
			reason = 'new PlayRec commits since the last build';
		else
			printf ('Keeping the compiled PlayRec. To compile it later, delete %s and run: mataa_install (''steps'', {''playrec''})\n', fullfile (pr, 'playrec.mex'));
		end
	end
elseif ~strcmp (__read_file (stamp_file), stamp)
	reason = 'the Octave or PlayRec version is different from the last build';
elseif ~__playrec_works (pr)
	reason = 'PlayRec does not work';
end

if isempty (reason)
	printf ('PlayRec is compiled and works (%s).\n', fullfile (pr, 'playrec.mex'));
	return
end

if ~linux
	error ('%s. On this platform, PlayRec must be compiled manually.', reason);
end
if isempty (strfind (__read_file (compile_script), 'noninteractive'))
	if exist (fullfile (pr, '.git'), 'dir')
		how = 'Update it (git pull; the installer does this unless update is off), or choose another PlayRec folder';
	else
		how = 'It is not a git clone, so the installer cannot update it. Choose another PlayRec folder (e.g. ~/playrec, where the installer gets a current PlayRec), or rename or remove this folder';
	end
	error ('%s, but the PlayRec version in %s is too old to be compiled by the installer. %s, and run the installer again.', reason, pr, how);
end

% PortAudio source (needed for compiling only):
lib = fullfile (pr, 'lib');
if ~exist (fullfile (lib, 'portaudio', 'src', 'common'), 'dir')
	if ~update
		error ('the PortAudio source is not in %s (and update is off, so it is not downloaded).', fullfile (lib, 'portaudio'));
	end
	tgz = fullfile (lib, pa_file);
	printf ('Downloading the PortAudio source (%s)...\n', pa_url);
	[~, success, msg] = urlwrite (pa_url, tgz);
	if ~success
		error ('download of %s failed: %s', pa_url, msg);
	end
	if ~strcmpi (__sha256 (tgz), pa_sha256)
		delete (tgz);
		error ('the checksum of the downloaded %s is wrong (file deleted).', pa_file);
	end
	printf ('Extracting %s to %s...\n', pa_file, lib);
	% system tar (this step runs on Linux only), without restoring the file owners of the archive (Octave's untar does that when run as root, and fails where it cannot):
	__system (sprintf ('tar -xzf %s --no-same-owner -C %s', __sq (tgz), __sq (lib)), sprintf ('extracting %s failed', pa_file));
	delete (tgz);
end

printf ('Compiling PlayRec (%s)...\n', reason);
clear ('-f', 'playrec'); % unload an old PlayRec
% The compiler prints many (harmless) PortAudio warnings, on stderr, which Octave cannot capture with system() or evalc.
% So compile in a separate Octave process of this Octave installation (same version), keep its output in a log file, and show the output only if the build fails:
log_file = fullfile (pr, 'playrec.mex.mataa_build.log'); % matches *.mex* in PlayRec's .gitignore
code = sprintf ('addpath (%s); compile_playrec_octave_linux_mataa (''noninteractive'');', __sq_octave (pr));
[s, compile_log] = system (sprintf ('%s --no-init-file --quiet --eval %s 2>&1', __sq (__octave_cli ()), __sq (code)));
fid = fopen (log_file, 'w');
if fid >= 0
	fputs (fid, compile_log);
	fclose (fid);
end
if s ~= 0
	lines = strsplit (strtrim (compile_log), "\n");
	printf ('Compiler output (last lines; all in %s):\n%s\n', log_file, strjoin (lines(max (1, end-29):end), "\n"));
	error ('compiling PlayRec failed. Check that the build dependencies are installed (Debian/Ubuntu: sudo apt install octave-dev libasound2-dev).');
end
rehash (); % playrec.mex was made by another process: update the load path cache
printf ('PlayRec compiled (%d compiler warnings, harmless; compiler output in %s).\n', numel (regexp (compile_log, 'warning:', 'start')), log_file);
if ~__playrec_works (pr)
	error ('PlayRec was compiled, but playrec(''about'') does not work.');
end
fid = fopen (stamp_file, 'w');
fputs (fid, stamp);
fclose (fid);
printf ('PlayRec compiled and works.\n');


function __step_octaverc (rc, mataa_dirs, pr, interactive)
% add the MATAA folders and PlayRec to the search path in the Octave startup file

mark_begin = '## MATAA installer begin (this block is updated by mataa_install, changes inside it will be lost)';
mark_end   = '## MATAA installer end';

dirs = mataa_dirs;
if exist (pr, 'dir')
	dirs{end+1} = pr;
else
	printf ('PlayRec folder %s does not exist, it is not added to the search path.\n', pr);
end
block = {mark_begin};
for k = 1:numel (dirs)
	block{end+1} = sprintf ('addpath (%s);', __sq_octave (dirs{k}));
end
block{end+1} = mark_end;

% read the startup file and replace or append the block:
old = __read_file (rc);
lines = strsplit (old, "\n", 'CollapseDelimiters', false); % keep empty lines
if ~isempty (lines) && isempty (lines{end})
	lines(end) = []; % trailing newline
end
i1 = find (strncmp (lines, '## MATAA installer begin', 24));
i2 = find (strcmp (lines, mark_end));
if numel (i1) > 1 || numel (i2) > 1 || numel (i1) ~= numel (i2) || (~isempty (i1) && i2 < i1)
	error ('%s contains an incomplete or repeated MATAA installer block. Please fix or remove the lines starting with ''## MATAA installer'' and run the installer again.', rc);
end
% lines outside the block that add a MATAA or PlayRec folder to the path (not commented out):
outside = 1:numel (lines);
if ~isempty (i1)
	outside = [1:i1-1, i2+1:numel(lines)];
end
pattern = '^[^%#]*(mataa_tools|mataa_scripts|mataa[^''"]*[/\\]calibration|playrec)';
foreign = outside(~cellfun (@isempty, regexp (lines(outside), pattern, 'once')));
if ~isempty (foreign)
	printf ('%s also contains these lines outside the installer block. They may add another MATAA or PlayRec to the path, before or instead of the folders in the block:\n', rc);
	printf ('    %s\n', lines{foreign});
	if interactive && __ask_yes_no ('Disable these lines (comment them out)', true)
		for k = foreign
			lines{k} = ['% disabled by mataa_install: ' lines{k}];
		end
	else
		printf ('Lines kept. Remove them yourself if they point to another MATAA or PlayRec.\n');
	end
end

if isempty (i1)
	if isempty (lines)
		new_lines = block;
	else
		new_lines = [lines, {''}, block];
	end
else
	new_lines = [lines(1:i1-1), block, lines(i2+1:end)];
end
new = [strjoin(new_lines, "\n") "\n"];

% the session uses the new path from now on:
addpath (dirs{end:-1:1});

if strcmp (new, old)
	printf ('%s is up to date.\n', rc);
	return
end
printf ('MATAA installer block for %s:\n', rc);
printf ('    %s\n', block{:});
if interactive && ~__ask_yes_no (sprintf ('Write this block to %s', rc), true)
	printf ('%s not changed. Add the folders to the search path yourself (see the MATAA manual).\n', rc);
	return
end
if exist (rc, 'file')
	backup0 = [rc '.bak-' strftime('%Y%m%d-%H%M%S', localtime (time ()))];
	backup = backup0;
	n = 1;
	while exist (backup, 'file') % never overwrite an earlier backup
		backup = sprintf ('%s-%d', backup0, n);
		n = n + 1;
	end
	[s, msg] = copyfile (rc, backup);
	if ~s
		error ('could not make a backup copy of %s: %s', rc, msg);
	end
	printf ('Backup: %s\n', backup);
end
tmp = [rc '.mataa_install.tmp'];
fid = fopen (tmp, 'w');
if fid < 0
	error ('could not write %s.', tmp);
end
fputs (fid, new);
fclose (fid);
[s, msg] = movefile (tmp, rc, 'f');
if ~s
	error ('could not write %s: %s', rc, msg);
end
printf ('%s updated.\n', rc);


function __step_devices (interactive, input_device, output_device)
% select the audio input and output devices

evalc ('mataa_settings ();'); % creates the settings file with the defaults if needed (quietly)

method = mataa_settings ('audio_IO_method');
if ~strcmpi (method, 'PlayRec')
	if interactive && __ask_yes_no (sprintf ('The audio I/O method is %s. Use PlayRec', method), true)
		mataa_settings ('audio_IO_method', 'PlayRec');
	else
		printf ('The audio I/O method is %s; the devices are only used with PlayRec.\n', method);
	end
end

d = __devices ();
if isempty (d)
	error ('PlayRec finds no audio devices. Devices in use by another program (e.g. the sound server) may be missing.');
end
% direct ALSA devices (hw:) are listed without the channels in use, or left out, while PipeWire uses their sound card (see mataa_audio_reserve): reserve the cards (released at the end of this step).
% All cards only if the user picks from the list; otherwise only the cards of the given or current devices (e.g. not the built-in card if an external interface is used):
hw = ~cellfun (@isempty, regexp ({d.name}, '\(hw:\d+,\d+\)', 'once'));
if interactive && (isempty (input_device) || isempty (output_device))
	want = {d(hw).name};
else
	want = {input_device, output_device};
	cur = {mataa_settings('audio_InputDeviceName'), mataa_settings('audio_OutputDeviceName')};
	want(cellfun (@isempty, want)) = cur(cellfun (@isempty, want));
	want = {{want{1}, 'input'}, {want{2}, 'output'}}; % with the kinds: the cards of the devices that MATAA opens (#120)
end
before = mataa_audio_reserve ();
if any (hw) && ~isempty (want)
	new = setdiff (mataa_audio_reserve (want{:}), before);
	if ~isempty (new)
		d = __devices ();
		hw = ~cellfun (@isempty, regexp ({d.name}, '\(hw:\d+,\d+\)', 'once'));
		release = onCleanup (@() evalc (sprintf ('mataa_audio_reserve (''release'', [%s]);', num2str (new)))); % only the cards reserved here
	end
end
d = [d(hw) d(~hw)]; % direct ALSA devices first
hw = [true(1, sum (hw)) false(1, sum (~hw))];
server = __sound_server ();
if strcmp (server, 'PipeWire') && any (hw)
	printf ('Direct ALSA devices (hw:) bypass PipeWire: MATAA takes the sound card from PipeWire when it opens the devices, until Octave exits (other programs cannot use the card then). The other devices go through PipeWire: playing and recording at the same time may hang there, and the signals are resampled and mixed.\n');
elseif strcmp (server, 'PulseAudio') && any (hw)
	printf ('Direct ALSA devices (hw:) bypass PulseAudio, but PulseAudio must release the sound card: start Octave with ''pasuspender octave''. The other devices go through PulseAudio: the signals are resampled and mixed.\n');
end

kinds  = {'input', 'output'};
fields = {'audio_InputDeviceName', 'audio_OutputDeviceName'};
given  = {input_device, output_device};
for j = 1:2
	if strcmp (kinds{j}, 'input')
		sel = [d.inputChans] > 0;
		c = d(sel);
		nch = [c.inputChans];
	else
		sel = [d.outputChans] > 0;
		c = d(sel);
		nch = [c.outputChans];
	end
	chw = hw(sel);
	if isempty (c)
		error ('PlayRec finds no audio %s devices.', kinds{j});
	end
	current = mataa_settings (fields{j});
	ic = __match_device (c, current);
	if ~isempty (given{j})
		i = __match_device (c, given{j});
		if isempty (i)
			error ('no audio %s device matches <%s>. The %s devices are: %s', kinds{j}, num2str (given{j}), kinds{j}, strjoin ({c.name}, ', '));
		end
	elseif interactive
		printf ('Audio %s devices:\n', kinds{j});
		for k = 1:numel (c)
			mark = ' ';
			if k == ic
				mark = '*';
			end
			note = '';
			if ~chw(k)
				if ~isempty (server) && any (strcmp (c(k).name, {'default', 'sysdefault', 'pipewire', 'pulse'}))
					note = sprintf (' -- through %s', server);
				else
					note = ' -- ALSA plugin, not a direct device';
				end
			end
			printf (' %s %2d: %s (%s, %d channels)%s\n', mark, k, c(k).name, c(k).hostAPI, nch(k), note);
		end
		if isempty (ic)
			prompt = sprintf ('Number of the %s device (Enter: none)', kinds{j});
			def = '';
		else
			prompt = sprintf ('Number of the %s device (Enter: keep the current device, marked with *)', kinds{j});
			def = num2str (ic);
		end
		i = [];
		while true
			a = __ask_string (prompt, def);
			if isempty (a)
				break
			end
			i = str2double (a);
			if isfinite (i) && i == round (i) && i >= 1 && i <= numel (c)
				break
			end
			printf ('Please enter a number from 1 to %d.\n', numel (c));
		end
	else
		i = ic;
	end
	if isempty (i)
		printf ('No audio %s device selected. Select it later with mataa_install (''steps'', {''devices''}) or mataa_settings (''%s'', ...).\n', kinds{j}, fields{j});
		continue
	end
	name = __device_setting (d, c(i).name);
	if ~isequal (name, current)
		mataa_settings (fields{j}, name);
	end
	printf ('Audio %s device: %s (setting %s = ''%s'')\n', kinds{j}, c(i).name, fields{j}, name);
	if ~chw(i) && any (hw)
		printf ('Note: this is not a direct ALSA device. If measurements hang or are unreliable, select a direct device (hw:).\n');
	end
end


function d = __devices ()
% PlayRec devices, with the names without string escapes
d = playrec ('getDevices');
for k = 1:numel (d)
	d(k).name = undo_string_escapes (d(k).name);
end


function s = __sound_server ()
% name of the sound server that is running ('' if none)
s = '';
if ~isunix () || ismac ()
	return
end
if system ('pgrep -x pipewire >/dev/null 2>&1') == 0
	s = 'PipeWire';
elseif system ('pgrep -x pulseaudio >/dev/null 2>&1') == 0
	s = 'PulseAudio';
end


function ran = __step_selftest (interactive)
% run mataa_selftest and check the audio part (ran: whether the self-test was run)

ran = false;
if interactive
	printf ('The self-test plays a short sine signal and records it. Connect the audio output to the audio input with a cable (loopback) first.\n');
	if ~__ask_yes_no ('Run the self-test now', false)
		printf ('Self-test not run. Run it later with: mataa_selftest\n');
		return
	end
end
out = __run_selftest ();
ran = true;
printf ('%s', out);
if isempty (strfind (out, 'testing of sound input/output completed'))
	if isempty (strfind (out, '** ERROR'))
		error ('the audio input/output test did not complete (the self-test output ends early, see above). %s', __sound_server_hint ());
	else
		error ('the audio input/output test failed (see the ** ERROR lines above). %s', __sound_server_hint ());
	end
end
amp_all = cellfun (@(t) str2double (t{1}), regexp (out, 'amplitude of the input signal in channel \d+ is (\d+)%', 'tokens'));
if ~isempty (amp_all) && all (amp_all < 1)
	warning ('mataa_install: the self-test recorded no signal (input amplitude below 1%%). Check the loopback cable, the selected devices and the input/output levels. %s', __sound_server_hint ());
elseif ~isempty (strfind (out, 'is clipped'))
	warning ('mataa_install: the self-test input signal is clipped (see the ** WARNING lines above). The audio input/output works; reduce the output level or increase the input range before measuring.');
end



%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Helpers

function out = __run_selftest ()
% run the self-test script in its own workspace
out = evalc ('mataa_selftest');


function pr = __default_playrec_path (pr)
% PlayRec folder: given, or the one on the search path, or ~/playrec
if isempty (pr)
	w = file_in_loadpath ('playrec.mex'); % not which: it fails if the mex file cannot be loaded
	if ~isempty (w)
		pr = fileparts (w);
	else
		pr = '~/playrec';
	end
end


function ok = __playrec_works (pr)
% check that the PlayRec in folder pr is the one on the path and that it works
ok = false;
clear ('-f', 'playrec');
w = file_in_loadpath ('playrec.mex'); % not which: it fails if the mex file cannot be loaded
if isempty (w) || ~strcmp (canonicalize_file_name (fileparts (w)), canonicalize_file_name (pr))
	return
end
try
	s = playrec ('about');
	ok = ischar (s) && ~isempty (s);
catch
	ok = false;
end


function i = __match_device (c, device)
% index of the device in c that matches the device setting (same rules as mataa_audio_find_device), empty if none
i = [];
if isempty (device) || (ischar (device) && strcmpi (device, 'unknown'))
	return
end
if ischar (device)
	v = find (strcmp ({c.name}, device) | strncmp ({c.name}, [device ':'], length (device) + 1));
	if isempty (v)
		v = find (~cellfun (@isempty, strfind ({c.name}, device)));
	end
else
	v = find ([c.deviceID] == device);
end
if ~isempty (v)
	i = v(1);
end


function name = __device_setting (d, full_name)
% setting for a device: the name up to ':' (e.g. 'RTX6001' for 'RTX6001: USB Audio (hw:1,0)', which does not depend on the card number) if this selects only this device among all devices d, otherwise the full name
name = full_name;
k = strfind (full_name, ':');
if isempty (k)
	return
end
short = full_name(1:k(1)-1);
n = sum (strcmp ({d.name}, short) | strncmp ({d.name}, [short ':'], length (short) + 1));
if n == 1
	name = short;
end


function direct = __direct_devices_selected ()
% true if the input and output device settings select direct ALSA devices (hw:)
% The settings may be short names without the hw: part (e.g. 'RTX6001', see __device_setting), so look up the full device names first.
names = {mataa_settings('audio_InputDeviceName'), mataa_settings('audio_OutputDeviceName')};
if exist ('playrec') == 3
	try
		d = __devices ();
		for k = 1:2
			i = __match_device (d, names{k});
			if ~isempty (i)
				names{k} = d(i).name;
			end
		end
	catch
		% keep the settings as they are
	end
end
direct = all (~cellfun (@isempty, regexp (cellfun (@num2str, names, 'UniformOutput', false), '\(hw:\d+,\d+\)', 'once')));


function hint = __sound_server_hint ()
% advice for the sound server that is running
% (from the running processes; pactl is not always installed)
direct = __direct_devices_selected ();
switch __sound_server ()
	case 'PipeWire'
		if direct % direct ALSA devices are selected already
			hint = 'Many built-in sound cards support 48000 Hz only, and their headset jacks may need a TRRS adapter for a loopback cable.';
			return
		end
		hint = 'PipeWire is running: select direct ALSA devices (hw:, mataa_install (''steps'', {''devices''})); MATAA takes their sound card from PipeWire. Playing and recording at the same time through the PipeWire devices (''default'', ''pipewire'') may hang. Also check that the sample rate is supported (many built-in sound cards support 48000 Hz only).';
	case 'PulseAudio'
		hint = 'PulseAudio is running and may block the sound card: start Octave with ''pasuspender octave'' and try again.';
	otherwise
		hint = '';
end


function url = __doc_section (step)
% manual section for a step
base = 'https://mataa.readthedocs.io/en/latest/manual/installation.html';
switch step
	case 'packages'
		url = [base '#octave-packages'];
	case 'playrec'
		url = [base '#using-playrec'];
	case 'octaverc'
		url = [base '#octave-path'];
	case 'devices'
		url = [base '#using-playrec'];
	case 'selftest'
		url = [base '#testing-the-installation'];
	otherwise
		url = base;
end


function h = __git_head (pr)
% git commit of the PlayRec folder (empty if it is not a git clone)
h = '';
if exist (fullfile (pr, '.git'), 'dir')
	[s, out] = system (sprintf ('git -C %s rev-parse HEAD 2>/dev/null', __sq (pr)));
	if s == 0
		h = strtrim (out);
	end
end


function f = __octave_cli ()
% command-line Octave of the running Octave installation
f = fullfile (OCTAVE_HOME, 'bin', 'octave-cli');
if ~exist (f, 'file')
	f = fullfile (OCTAVE_HOME, 'bin', 'octave-cli.exe');
end
if ~exist (f, 'file')
	error ('octave-cli not found in %s.', fullfile (OCTAVE_HOME, 'bin'));
end


function __need_git ()
[s, ~] = system ('git --version');
if s ~= 0
	error ('git is not installed (Debian/Ubuntu: sudo apt install git).');
end


function __system (cmd, msg)
% run a shell command, error if it fails
[s, out] = system (cmd);
printf ('%s', out);
if s ~= 0
	error ('%s.', msg);
end


function h = __sha256 (file)
fid = fopen (file, 'r');
b = fread (fid, Inf, 'uint8=>char')';
fclose (fid);
h = hash ('sha256', b);


function s = __read_file (file)
% file content as a string (empty if the file does not exist)
s = '';
if exist (file, 'file')
	s = fileread (file);
end


function q = __sq (s)
% quote a string for the shell
q = ['''' strrep(s, '''', '''\''''') ''''];


function q = __sq_octave (s)
% quote a string for Octave (single quotes, no escape sequences)
q = ['''' strrep(s, '''', '''''') ''''];


function s = __ask_string (msg, default)
s = input (sprintf ('%s [%s]: ', msg, default), 's');
if isempty (s)
	s = default;
end


function y = __ask_yes_no (msg, default)
if default
	d = 'Y/n';
else
	d = 'y/N';
end
while true
	a = strtrim (input (sprintf ('%s? [%s]: ', msg, d), 's'));
	if isempty (a)
		y = default;
		return
	elseif any (strcmpi (a, {'y', 'yes'}))
		y = true;
		return
	elseif any (strcmpi (a, {'n', 'no'}))
		y = false;
		return
	end
end
