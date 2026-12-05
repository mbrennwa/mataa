function success = mataa_audio_init (fs, output_device, input_device, num_output_chan, num_input_chan)

% function success = mataa_audio_init (fs, output_device, input_device, num_output_chan, num_input_chan);
%
% DESCRIPTION:
% Check if PlayRec is initialised with the given sample rate and audio input / output devices, and reset/init PlayRec accordingly if needed.
%
% INPUT:
% fs: sample rate (samples per second)
% output_device, input_device: device identifiers for PlayRec audio output and input, either a (partial) device name or a PlayRec device ID (string or integer, see mataa_audio_list_devices). A name selects the device with this full name, or with this name followed by ':'; if there is none, the first device whose name contains the string. Use -1 for no output (or input) device.
% num_output_chan, num_input_chan: number of channels needed for audio output and input (0 if not needed)
%
% OUTPUT:
% success: flag indicating if PlayRec is initialised properly according to the INPUTs (bool)
%
% EXAMPLE:
%   mataa_audio_init (44100, 'RTX6001', 'RTX6001', 2, 2)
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
% Copyright (C) 2020 Matthias S. Brennwald.
% Contact: mbrennwa@gmail.com
% Further information: https://mbrennwa.github.io/mataa
% SPDX-License-Identifier: GPL-3.0-or-later

success = true;

if ~exist('playrec')
	success = false;
	error ('mataa_audio_init: PlayRec is not available. Please see the MATAA manual for instructions on how to install PlayRec.')
end

% direct ALSA devices: get the sound card from PipeWire first (while PipeWire uses the card, PortAudio lists its devices without the channels in use, or leaves them out; see mataa_audio_reserve):
% (device IDs can change if PlayRec is reloaded for this, so take the updated ones):
[~, devs] = mataa_audio_reserve ({output_device, 'output'}, {input_device, 'input'}); % with the kinds: the cards of the devices opened below (#120)
[output_device, input_device] = devs{:};

if ischar(output_device)
	dev = mataa_audio_find_device (output_device, 'output');
	if isempty(dev)
		error(sprintf('mataa_audio_init: found no PlayRec device that matches the <%s> string.',output_device))
	end
	output_device = dev.deviceID;
end

if ischar(input_device)
	dev = mataa_audio_find_device (input_device, 'input');
	if isempty(dev)
		error(sprintf('mataa_audio_init: found no PlayRec device that matches the <%s> string.',input_device))
	end
	input_device = dev.deviceID;
end

% Test if current PlayRec initialisation is ok
if(playrec('isInitialised'))
	if playrec('getSampleRate') ~= fs
		playrec('reset');
	elseif playrec('getPlayDevice') ~= output_device
		playrec('reset');
	elseif playrec('getRecDevice') ~= input_device
		playrec('reset');
	elseif num_output_chan > 0 && playrec('getPlayMaxChannel') < num_output_chan
		playrec('reset');
	elseif num_input_chan > 0 && playrec('getRecMaxChannel') < num_input_chan
		playrec('reset');
	end
end

% Initialise if necessary
if ~playrec('isInitialised')
	mataa_playrec_init (fs, output_device, input_device); % playrec ('init', ...), with a hint if a reserved card is in the way
end

if ~playrec('isInitialised')
	warning ('mataa_audio_init: unable to initialise playrec correctly');
	success = false;
elseif num_output_chan > 0 && playrec('getPlayMaxChannel') < num_output_chan % no output channels needed: the output device may be -1 (none), with getPlayMaxChannel = -1
	warning ('mataa_audio_init: selected output device does not support %d channels\n', num_output_chan);
	success = false;
elseif num_input_chan > 0 && playrec('getRecMaxChannel') < num_input_chan
	warning ('mataa_audio_init: selected input device does not support %d channels\n', num_input_chan);
	success = false;
end

%Clear all previous pages
if playrec('isInitialised')
	playrec('delPage');
end

% Check if sample rate was one of the "conventional" values, and show a warning if necessary.
% WARNING NOTE: PortAudio / PlayRec may happily accept any "in-between" sample rate, which will involve undesired re-sampling or using the closest sample-rate value
fs_std = ([ 44100 48000 ]' * [ 0.5 1 2 4 8])(:);
if ~any(fs_std == fs)
	warning (sprintf('mataa_audio_init: the requested sample rate %g per second is not one of the conventional audio sample rate values. Be careful!',fs))
end
