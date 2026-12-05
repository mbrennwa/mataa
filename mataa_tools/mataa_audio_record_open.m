function mataa_audio_record_open (fs, channels)

% function mataa_audio_record_open (fs, channels);
%
% DESCRIPTION:
% Open PlayRec for capture only (play device -1). The first call scans ALSA
% and initialises PortAudio, which is slow. Later calls return immediately
% when PlayRec is already open with the capture device from the settings, at
% this sample rate, with no play device and enough input channels. Call this before asking the user to start playback,
% then call mataa_audio_record, which only queues the capture.
%
% mataa_settings('audio_IO_method') must already be PlayRec. This function
% does not change the setting.
%
% INPUT:
% fs: sample rate (Hz).
% channels (optional): PlayRec input channel list. Default is
%   mataa_settings('channel_DUT').
%
% OUTPUT:
% (none)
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

if nargin < 1
	error('mataa_audio_record_open: need fs.');
end
if ~isscalar(fs) || ~(fs > 0)
	error('mataa_audio_record_open: fs must be a positive sample rate.');
end
if ~exist('channels', 'var') || isempty(channels)
	channels = mataa_settings('channel_DUT');
end
channels = channels(:)';
if isempty(channels) || any(channels < 1)
	error('mataa_audio_record_open: channels must be positive PlayRec input channel numbers.');
end

method = mataa_settings('audio_IO_method');
if ischar(method)
	method_label = method;
else
	method_label = num2str(method);
end
if ~ischar(method) || ~strcmpi(method, 'PlayRec')
	error(sprintf('mataa_audio_record_open: audio_IO_method is ''%s''. Set it to PlayRec before recording. This function does not change the setting.', method_label));
end

if ~exist('playrec', 'file')
	error('mataa_audio_record_open: PlayRec is not available.');
end

[~, devs] = mataa_audio_reserve({mataa_settings('audio_InputDeviceName'), 'input'}); % direct ALSA device: get the sound card from PipeWire first (a device ID can change if PlayRec is reloaded for this; nothing to do if the card is already reserved)
input_id = __input_id(devs{1});

if __capture_already_open(fs, channels, input_id)
	return
end

% Drop a previous full-duplex init. Opening play and capture together can
% hang (seen with PipeWire behind a default device) and never finish.
if playrec('isInitialised')
	playrec('reset');
end
% framesPerBuffer 0 lets PortAudio pick the period. On PipeWire that period
% was 104 frames and the callback then ran at about half the sample rate:
% 5 s of samples took about 10 s of real time. 1024 frames matches a typical
% PipeWire quantum and keeps the capture clock at fs.
mataa_playrec_init(fs, -1, input_id, 1, max(channels), 1024); % playrec ('init', ...), with a hint if a reserved card is in the way
if ~playrec('isInitialised')
	error('mataa_audio_record_open: could not configure PlayRec for capture.');
end
if playrec('getRecMaxChannel') < max(channels)
	error(sprintf('mataa_audio_record_open: capture device does not provide channel %d.', max(channels)));
end

function ready = __capture_already_open (fs, channels, input_id);

ready = false;
if ~playrec('isInitialised')
	return
end
if playrec('getSampleRate') ~= fs
	return
end
if playrec('getRecMaxChannel') < max(channels)
	return
end
% Suggested frames per buffer. 0 is the automatic period that runs slow.
frames = playrec('getFramesPerBuffer');
if isempty(frames) || frames(1) ~= 1024
	return
end
play_id = playrec('getPlayDevice');
% Capture-only init uses play device -1.
if isempty(play_id) || play_id ~= -1
	return
end
% Same capture device (audio_InputDeviceName may have changed since it was opened, #112):
if playrec('getRecDevice') ~= input_id
	return
end
ready = true;

function input_id = __input_id (input_device);

% Capture device from the settings. mataa_audio_find_device prefers the full
% name or the name up to the ": host (hw:...)" suffix, so 'default' does not
% select sysdefault.

if isempty(input_device) || (ischar(input_device) && strcmpi(input_device, 'unknown'))
	error('mataa_audio_record_open: set mataa_settings(''audio_InputDeviceName'') to the PlayRec capture device.');
end

dev = mataa_audio_find_device(input_device, 'input');
if isempty(dev)
	if ~ischar(input_device)
		input_device = num2str(input_device);
	end
	error(sprintf('mataa_audio_record_open: no PlayRec capture device matches <%s>.', input_device));
end
input_id = dev.deviceID;
