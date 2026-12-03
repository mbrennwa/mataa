function dev = mataa_audio_playrec_find_device (device)

% function dev = mataa_audio_playrec_find_device (device)
%
% DESCRIPTION:
% Private helper for mataa_audio_info and mataa_audio_playrec_init. It is not on the user path. Find a PlayRec audio device from a device setting, such as the values of audio_PlayRec_InputDeviceName and audio_PlayRec_OutputDeviceName in the MATAA settings. A string selects the devices whose name contains the string. If more than one device matches, the first one is used and a warning is shown. A number selects the device with this PlayRec ID.
%
% INPUT:
% device: (partial) device name (string) or PlayRec device ID (integer)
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

d = playrec ('getDevices');

if ischar (device)
	v = [];
	for k = 1:numel (d)
		if ~isempty (strfind (undo_string_escapes (d(k).name), device))
			v = [v k];
		end
	end
	if numel (v) > 1
		warning (sprintf ('mataa_audio_playrec_find_device: found multiple PlayRec devices that match <%s> string. Using the first one...', device))
	end
else
	v = find ([d.deviceID] == device);
end

if ~isempty (v)
	dev = d(v(1));
	dev.name = undo_string_escapes (dev.name);
end
