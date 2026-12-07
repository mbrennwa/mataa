function [reserved, devs] = mataa_audio_reserve (varargin)

% function [reserved, devs] = mataa_audio_reserve (dev1, dev2, ...)
% function mataa_audio_reserve ('release')
% function mataa_audio_reserve ('release', cards)
%
% DESCRIPTION:
% Reserve the sound cards of direct ALSA devices from PipeWire, so that PlayRec can open them. On Linux with PipeWire, PipeWire uses the sound cards, and PlayRec cannot open their direct ALSA devices (names with '(hw:N,M)', e.g. 'sof-hda-dsp: - (hw:0,0)'). The devices that go through PipeWire ('default', 'pipewire', 'sysdefault') can be opened, but playing and recording at the same time may hang there, and the signals are resampled and mixed. mataa_audio_reserve asks PipeWire to release the card with pw-reserve (device reservation, org.freedesktop.ReserveDevice1), like a professional audio program does. The card stays reserved until Octave exits (also if Octave crashes) or until mataa_audio_reserve ('release') is called; then PipeWire uses it again. While the card is reserved, other programs cannot play or record sound with it, and this function is locked in memory (mlock), so that 'clear all' does not make it forget the reservation.
%
% MATAA calls this function before it opens the audio devices with PlayRec (mataa_audio_init, mataa_audio_info, mataa_audio_record_open), so there is usually no need to call it directly. It does nothing for devices that are not direct ALSA devices, if PipeWire is not running, if pw-reserve is not installed, and on systems other than Linux.
%
% INPUT:
% dev1, dev2, ...: PlayRec device IDs (integer, -1 is ignored) or (partial) device names as in the MATAA settings (strings, see mataa_audio_list_devices). A device can also be given with its kind as {dev, 'input'} or {dev, 'output'}: a partial name then selects the first matching device with channels of this kind, as in mataa_audio_init (e.g. 'HDA Intel PCH' matches an output-only HDMI device and the analog input). If no device with channels of this kind matches (while PipeWire uses the card, PortAudio may list its devices without the channels in use), the first matching device is used (#120).
% 'release': release all sound cards reserved by mataa_audio_reserve, after resetting PlayRec
% mataa_audio_reserve ('release', cards): release only the given sound cards (numbers, see output 'reserved')
% mataa_audio_reserve (): no reservation, only return the cards that are reserved
%
% OUTPUT:
% reserved: numbers of the sound cards that are reserved by mataa_audio_reserve (vector)
% devs: the devices dev1, dev2, ... (cell array, without the kinds), with the PlayRec device IDs updated if PlayRec was reloaded. After a new reservation, PlayRec is reloaded to read the device list again. PortAudio reads the list when PlayRec is loaded: it lists a device without the channels that are in use by another program (e.g. PipeWire recording from the card), and leaves out a device that has no free channels at all. So the device IDs can change when PlayRec is reloaded. Use devs instead of numeric device IDs that were obtained before the call.
%
% NUMERIC DEVICE IDS: a numeric ID (e.g. in the MATAA settings) refers to the device list from before the reservation. When PlayRec is reloaded for a reservation, mataa_audio_reserve remembers the name of the device with this ID, and maps the same ID to the same device in all later calls (until Octave exits, or mataa_audio_reserve ('release')). Device names (see mataa_audio_list_devices) do not have this problem and are recommended in the settings.
%
% EXAMPLE:
% * Reserve the card of the device with PlayRec ID 0, and get its ID after the reservation:
%   [~, devs] = mataa_audio_reserve (0); id = devs{1};
%
% * Reserve the cards of the output and input devices from the settings, with their kinds (as mataa_audio_init does):
%   mataa_audio_reserve ({mataa_settings('audio_OutputDeviceName'), 'output'}, {mataa_settings('audio_InputDeviceName'), 'input'});
%
% * Give the card back to PipeWire, e.g. to listen to music between measurements:
%   mataa_audio_reserve ('release')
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

persistent cards pids id_map % reserved card numbers, the process IDs of their pw-reserve processes, and the numeric device IDs from before a PlayRec reload with their device names
if isempty (cards)
	cards = zeros (1,0);
	pids  = zeros (1,0);
end
if isempty (id_map)
	id_map = struct ('id', {}, 'name', {});
end

% forget reservations whose pw-reserve process is gone:
alive = arrayfun (@(p) system (sprintf ('kill -0 %d 2>/dev/null', p)) == 0, pids);
cards = cards(alive);
pids  = pids(alive);

if nargin >= 1 && ischar (varargin{1}) && strcmpi (varargin{1}, 'release')
	rel = true (size (cards)); % all cards, or only the given ones:
	if nargin >= 2
		rel = ismember (cards, varargin{2});
	end
	if any (rel)
		if exist ('playrec') == 3 && playrec ('isInitialised')
			playrec ('reset'); % close the devices before PipeWire takes the cards back
		end
		for p = pids(rel)
			system (sprintf ('kill %d 2>/dev/null', p));
		end
		printf ('mataa_audio_reserve: sound card(s) %s released to PipeWire.\n', num2str (cards(rel)));
	end
	cards = cards(~rel);
	pids  = pids(~rel);
	if isempty (cards)
		id_map = struct ('id', {}, 'name', {}); % no reservation left: numeric IDs refer to the current device list again
		munlock (); % nothing to remember any more
	end
	reserved = cards;
	devs = {};
	return
end

reserved = cards;
% devices given with their kind, {dev, 'input'} or {dev, 'output'}:
kinds = repmat ({''}, size (varargin));
for k = 1:numel (varargin)
	if iscell (varargin{k})
		if numel (varargin{k}) ~= 2 || ~any (strcmp (varargin{k}{2}, {'input', 'output'}))
			error ('mataa_audio_reserve: a device with its kind must be given as {dev, ''input''} or {dev, ''output''}.');
		end
		kinds{k} = varargin{k}{2};
		varargin{k} = varargin{k}{1};
	end
end
devs = varargin;
names = cell (size (varargin)); % full names of the devices given by numeric ID
mapped = false (size (varargin)); % numeric ID from before an earlier reload (in id_map)
if ~isunix () || ismac () || isempty (varargin)
	return
end

% card numbers of the direct ALSA devices:
need = zeros (1,0);
d = [];
for k = 1:numel (varargin)
	dev = varargin{k};
	if isnumeric (dev)
		if isempty (dev) || dev < 0
			continue
		end
		m = find ([id_map.id] == dev, 1);
		if ~isempty (m) % ID from before an earlier reload: the same device as then
			dev = id_map(m).name;
			mapped(k) = true;
		else
			if isempty (d)
				if exist ('playrec') ~= 3
					return
				end
				d = playrec ('getDevices');
			end
			i = find ([d.deviceID] == dev, 1);
			if isempty (i)
				continue
			end
			dev = undo_string_escapes (d(i).name);
		end
		names{k} = dev;
	end
	if ~ischar (dev) || isempty (dev) || strcmpi (dev, 'unknown')
		continue
	end
	t = regexp (dev, '\(hw:(\d+),\d+\)', 'tokens', 'once');
	if isempty (t) % (partial) name as in the MATAA settings, e.g. 'RTX6001': name of the matching device, with channels of the given kind if possible (the same device as mataa_audio_init opens, #120). The callers warn about multiple matches themselves:
		wm = warning ('off', 'mataa:audio_find_device:multiple');
		ds = mataa_audio_find_device (dev, kinds{k});
		if isempty (ds) && ~isempty (kinds{k})
			ds = mataa_audio_find_device (dev);
		end
		warning (wm);
		if ~isempty (ds)
			t = regexp (ds.name, '\(hw:(\d+),\d+\)', 'tokens', 'once');
		end
	end
	if ~isempty (t)
		need(end+1) = str2double (t{1});
	end
end
need = setdiff (unique (need), cards);
need = need(:)'; % row (setdiff can return a 0x1 array, and "for" runs once over an empty column)
reloaded = false;
% only with PipeWire and pw-reserve:
if ~isempty (need) && (system ('pgrep -x pipewire >/dev/null 2>&1') ~= 0 || system ('command -v pw-reserve >/dev/null 2>&1') ~= 0)
	need = zeros (1,0);
end

for card = need
	tmp = tempname ();
	logfile = [tmp '.pw-reserve.log'];
	pidfile = [tmp '.pw-reserve.pid'];
	% pw-reserve holds the reservation as long as it runs. The shell around it stops it when Octave exits (also if Octave crashes).
	% All output goes to files, so that system() returns at once:
	cmd = sprintf (['sh -c ''pw-reserve -n Audio%d -a MATAA -r > "%s" 2>&1 & r=$!; echo $r > "%s"; ' ...
	                'while kill -0 %d 2>/dev/null && kill -0 $r 2>/dev/null; do sleep 1; done; kill $r 2>/dev/null'' ' ...
	                '< /dev/null > /dev/null 2>&1 &'], card, logfile, pidfile, getpid ());
	system (cmd);
	% wait until the card is reserved:
	t0 = tic;
	ok = false;
	pid = NaN;
	while toc (t0) < 5
		if isnan (pid) && exist (pidfile, 'file')
			pid = str2double (strtrim (fileread (pidfile)));
		end
		if exist (logfile, 'file') && ~isempty (strfind (fileread (logfile), 'acquired'))
			ok = true;
			break
		end
		pause (0.05);
	end
	if exist (pidfile, 'file')
		if isnan (pid)
			pid = str2double (strtrim (fileread (pidfile)));
		end
		delete (pidfile);
	end
	ok = ok && isfinite (pid);
	if ok
		cards(end+1) = card;
		pids(end+1)  = pid;
		mlock (); % 'clear all' must not forget the reservation: a second pw-reserve for the same card fails ("busy")
		% PlayRec reads the device list only once (when it is loaded); while PipeWire uses the card, the devices of the card are listed without the channels in use, or left out. Unload PlayRec, so that it reads the list again:
		if exist ('playrec') == 3
			if playrec ('isInitialised')
				playrec ('reset');
			end
			clear ('-f', 'playrec');
			reloaded = true;
		end
		printf ('mataa_audio_reserve: sound card %d reserved from PipeWire (until Octave exits, or mataa_audio_reserve (''release'')).\n', card);
	else
		msg = '';
		if exist (logfile, 'file')
			msg = strtrim (fileread (logfile));
		end
		if isfinite (pid)
			system (sprintf ('kill %d 2>/dev/null', pid));
		end
		warning ('mataa_audio_reserve: could not reserve sound card %d from PipeWire (pw-reserve: %s). PlayRec may not be able to open its devices.', card, msg);
	end
	if exist (logfile, 'file')
		delete (logfile);
	end
end
reserved = cards;

% numeric device IDs: remember the device names of the IDs from before the reload, so that later calls select the same devices (#112):
if reloaded
	for k = find (~cellfun (@isempty, names) & ~mapped)
		if ~any ([id_map.id] == varargin{k})
			id_map(end+1) = struct ('id', varargin{k}, 'name', names{k});
		end
	end
end

% device IDs in the current device list (new after a reload, or from an earlier reload):
k_map = find (~cellfun (@isempty, names) & (reloaded | mapped));
if ~isempty (k_map) && exist ('playrec') == 3
	d = playrec ('getDevices');
	dn = cellfun (@undo_string_escapes, {d.name}, 'UniformOutput', false);
	for k = k_map
		i = find (strcmp (dn, names{k}), 1);
		if isempty (i)
			warning ('mataa_audio_reserve: the device <%s> is missing from the PlayRec device list after reserving its sound card.', names{k});
		else
			devs{k} = d(i).deviceID;
		end
	end
end
