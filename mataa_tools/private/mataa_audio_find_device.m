function dev = mataa_audio_find_device (device, kind)

% function dev = mataa_audio_find_device (device, kind)
%
% DESCRIPTION:
% Private helper for mataa_audio_info, mataa_audio_init and mataa_audio_record_open. It is not on the user path. Find a PlayRec audio device from a device setting, such as the values of audio_InputDeviceName and audio_OutputDeviceName in the MATAA settings. A number selects the device with this PlayRec ID. A string first selects the devices whose full name is the string, or whose name starts with the string followed by ':' (e.g. 'RTX6001' for 'RTX6001: USB Audio (hw:1,0)'). Only if there is no such device, the devices whose name contains the string are selected. This way, 'default' selects the 'default' device and not 'sysdefault'. If more than one device matches, the first one is used and a warning is shown (identifier 'mataa:audio_find_device:multiple') that names it.
%
% INPUT:
% device: (partial) device name (string) or PlayRec device ID (integer)
% kind (optional): 'input' or 'output' to consider only devices with input or output channels (default: all devices)
%
% OUTPUT:
% dev: device struct as returned by playrec('getDevices'), with the fields deviceID, name, hostAPI, inputChans, outputChans and defaultSampleRate (among others). The name is returned without string escapes. dev is empty if no device matches or PlayRec is not available.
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

dev = [];

if ~exist ('playrec') || isempty (device)
	return
end

if nargin < 2
	kind = '';
end

d = playrec ('getDevices');
if isempty (d)
	return
end
for k = 1:numel (d)
	d(k).name = undo_string_escapes (d(k).name);
end
switch kind
	case 'input'
		d = d([d.inputChans] > 0);
	case 'output'
		d = d([d.outputChans] > 0);
	case ''
	otherwise
		error (sprintf ('mataa_audio_find_device: unknown device kind <%s>.', kind))
end
if isempty (d)
	return
end

if ischar (device)
	v = [];
	for k = 1:numel (d) % full name, or name up to the ': ...' suffix
		if strcmp (d(k).name, device) || strncmp (d(k).name, [device ':'], length (device) + 1)
			v = [v k];
		end
	end
	if isempty (v) % fall back to partial names
		for k = 1:numel (d)
			if ~isempty (strfind (d(k).name, device))
				v = [v k];
			end
		end
	end
	if numel (v) > 1
		if isempty (kind)
			warning ('mataa:audio_find_device:multiple', 'mataa_audio_find_device: found multiple PlayRec devices that match <%s>. Using the first one: <%s>.', device, d(v(1)).name)
		else
			warning ('mataa:audio_find_device:multiple', 'mataa_audio_find_device: found multiple PlayRec devices with %s channels that match <%s>. Using the first one: <%s>.', kind, device, d(v(1)).name)
		end
	end
else
	v = find ([d.deviceID] == device);
end

if ~isempty (v)
	dev = d(v(1));
end
