function audioInfo = mataa_audio_info (refresh)

% function audioInfo = mataa_audio_info (refresh)
%
% DESCRIPTION:
% This function returns a struct (audioInfo) containing information on the audio devices for input and output, depending on the audio I/O method in the MATAA settings (audio_IO_method).
%
% With PlayRec (the default method), the devices are those selected in the MATAA settings by audio_InputDeviceName and audio_OutputDeviceName (see mataa_audio_list_devices). Name, host API and number of channels are taken from PlayRec. The supported sample rates are tested on the devices: PlayRec is opened at each of the rates 8000, 9600, 11025, 12000, 16000, 22050, 24000, 32000, 44100, 48000, 88200, 96000, 176400, 192000, 352800 and 384000 Hz with both devices together (full duplex), and the rates that work are returned. If PlayRec was initialised before, it is initialised again with the same settings after the test, but any audio pages that were queued are lost. The test results are kept for the rest of the Octave session and reused as long as the same devices are selected (use the refresh input to test again, e.g. after changing the audio interface settings). If a device setting matches no PlayRec device, or PlayRec is not available, the corresponding device is returned as '(UNKNOWN)' and a warning is shown.
%
% With TestTone, the default devices of the operating system are checked with the TestDevices program. This checks for full and half duplex operation (i.e. if the input and output devices are the same), and returns the list of supported sample rates depending on full or half duplex operation (they may be different, e.g. if a high sampling rate is only available with half duplex due to limits in the data transfer rates).
%
% Note: the list of supported sample rates reflects the 'standard' rates that are tested. This is not necessarily identical to the rates supported by the hardware itself, as the operating system may provide other rates, e.g. by (automatic) sample-rate conversion (such as in the case of Mac OS X / CoreAudio or the ALSA 'default' and 'pipewire' devices). It may therefore be possible to use other sample rates than those returned from this function (check the description of your audio hardware if you need to know the rates supported by the hardware).
%
% NOTE: some audio interfaces react in unwanted ways to the sample-rate test. For instance, the RTX-6001 goes through a nasty cycle of relays clicking, which causes clicks in its audio output and may lead to excessive wear of the relays. To avoid such effects, the test can be skipped by changing the value of the 'audioinfo_skipcheck' field in the MATAA settings to a non-zero value. With PlayRec, mataa_audio_info then returns the device names, host APIs and channel numbers from PlayRec (this does not open the devices) and the standard sample rates 44100, 48000, 88200, 96000, 176400 and 192000 Hz without testing them. With TestTone, mataa_audio_info returns audioInfo corresponding to a "typical" generic audio interface.
%
% INPUT:
% refresh (optional): if refresh is 'refresh', the sample rates of the PlayRec devices are tested again instead of using the results of an earlier test (default: use earlier results)
%
% OUTPUT:
% audioInfo: struct with the fields 'input' and 'output', one for each device. Each contains:
% name: name of the device (string)
% channels: number of channels
% sampleRates: supported sample rates (Hz, vector)
% API: audio API used by the device (string, for example 'ALSA' or 'Core Audio')
%
% EXAMPLES:
% (get some information on the audio hardware):
%   info = mataa_audio_info;
%   info.input      % shows information about the input device
%   info.output     % shows information about the output device
%
% (test the sample rates again after changing the audio interface settings):
%   info = mataa_audio_info ('refresh');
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
% Copyright (C) 2006, 2007, 2008, 2026 Matthias S. Brennwald.
% Contact: mbrennwa@gmail.com
% Further information: https://mbrennwa.github.io/mataa
% SPDX-License-Identifier: GPL-3.0-or-later

if nargin < 1
	refresh = false;
elseif ischar (refresh) && strcmpi (refresh, 'refresh')
	refresh = true;
else
	error ('mataa_audio_info: the only valid input is ''refresh''.')
end

% prepare device info (with empty/unknown entries):
audioInfo.input.name = '(UNKNOWN)';
audioInfo.input.channels = [];
audioInfo.input.sampleRates = [];
audioInfo.input.API = 'UNKNOWN';
audioInfo.output = audioInfo.input;

% determine computer OS platform:
plat = mataa_computer;

% check if the sample-rate test should be avoided:
u = mataa_settings ('audioinfo_skipcheck');
if isempty(u) % settings don't have the skipcheck field
	mataa_settings ('audioinfo_skipcheck',0); % set and store default
	u = 0;
end

audio_IO_method = mataa_settings ('audio_IO_method');
if isempty (audio_IO_method)
	audio_IO_method = 'PlayRec';
end

if strcmp(upper(audio_IO_method),'PLAYREC')

	audioInfo = __playrec_info (audioInfo, u, refresh);

elseif u
	% Skip the TestDevices run, return generic info for a typical audio interface instead

	API = '???';
	switch plat
		case 'MAC'
			API = 'Core Audio';
		case 'PCWIN'
			API = 'ASIO';
		case {'LINUX_X86-32','LINUX_X86-64','LINUX_PPC','LINUX_ARM_GNUEABIHF','LINUX_ARM_AARCH64'}
			API = 'ALSA';
	end

	audioInfo.input.name = '***GENERIC-UNTESTED***';
	audioInfo.input.channels = 2;
	audioInfo.input.sampleRates = [ 44100 48000 88200 96000 176400 192000 ];
	audioInfo.input.API = API;
	audioInfo.output = audioInfo.input;

elseif strcmp(upper(audio_IO_method),'TESTTONE')

	switch plat
		case {'MAC','PCWIN','LINUX_X86-32','LINUX_X86-64','LINUX_PPC','LINUX_ARM_GNUEABIHF'}
			if strcmp(plat,'PCWIN')
				extension = '.exe';
			else
				extension = '';
			end

			TestDevices = sprintf('%s%s%s',mataa_path('TestTone'),'TestDevicesPA19',extension);

			infoFile = mataa_tempfile;

			if strcmp(plat,'PCWIN')
				system(sprintf('"%s" > "%s"',TestDevices,infoFile)); % quoted: the paths may contain spaces
			else
				system(sprintf('"%s" > "%s" 2>/dev/null',TestDevices,infoFile)); % quoted: the paths may contain spaces
			end

			fid=fopen(infoFile,'rt');
			audioInfo = mataa_TestDevices_parse(fid, audioInfo);
			fclose(fid);
			delete(infoFile);

		otherwise
			error(sprintf('mataa_audio_info: Sorry, this computer platform %s is not (yet) supported by the TestDevices program.',plat));
	end % switch

else
	error (sprintf('mataa_audio_info: unknown audio I/O method <%s>.',audio_IO_method))

end


function audioInfo = __playrec_info (audioInfo, skipcheck, refresh)
% device info from PlayRec for the devices in the MATAA settings, with tested (or, with skipcheck, standard) sample rates

persistent cache % results of the last sample-rate test

if ~exist ('playrec')
	warning ('mataa_audio_info: PlayRec is not available. Please see the MATAA manual for instructions on how to install PlayRec.')
	return
end

% direct ALSA devices: get the sound card from PipeWire first (while PipeWire uses the card, PortAudio lists its devices without the channels in use, or leaves them out; see mataa_audio_reserve):
% (a device ID in the settings can change if PlayRec is reloaded for this, so take the updated one):
[~, devs] = mataa_audio_reserve ({mataa_settings('audio_OutputDeviceName'), 'output'}, {mataa_settings('audio_InputDeviceName'), 'input'}); % with the kinds: the cards of the devices selected below (#120)

dev_in  = __playrec_device ('audio_InputDeviceName', 'input', devs{2});
dev_out = __playrec_device ('audio_OutputDeviceName', 'output', devs{1});

if isempty (dev_in) && isempty (dev_out)
	return
end

if skipcheck
	rates = [ 44100 48000 88200 96000 176400 192000 ];
else
	id_in = -1; name_in = '';
	id_out = -1; name_out = '';
	if ~isempty (dev_in)
		id_in = dev_in.deviceID; name_in = dev_in.name;
	end
	if ~isempty (dev_out)
		id_out = dev_out.deviceID; name_out = dev_out.name;
	end
	key = sprintf ('%d|%s|%d|%s', id_out, name_out, id_in, name_in);
	if ~refresh && ~isempty (cache) && strcmp (cache.key, key)
		rates = cache.rates;
	else
		rates = __playrec_test_rates (id_out, id_in);
		cache.key = key;
		cache.rates = rates;
	end
	if isempty (rates)
		warning ('mataa_audio_info: PlayRec could not open the audio device(s) at any of the tested sample rates. Is the device in use by another program?')
	end
end

if ~isempty (dev_in)
	audioInfo.input.name = dev_in.name;
	audioInfo.input.channels = dev_in.inputChans;
	audioInfo.input.sampleRates = rates;
	audioInfo.input.API = dev_in.hostAPI;
end
if ~isempty (dev_out)
	audioInfo.output.name = dev_out.name;
	audioInfo.output.channels = dev_out.outputChans;
	audioInfo.output.sampleRates = rates;
	audioInfo.output.API = dev_out.hostAPI;
end


function dev = __playrec_device (field, kind, device)
% PlayRec device selected by the MATAA settings field (device: its value; empty with a warning if there is no such device)

% the same lookup as mataa_audio_init and mataa_audio_record_open (with kind), so this describes the device they open. Example: 'HDA Intel PCH' matches an output-only HDMI device and the analog input; without kind, the first match is used for both (#112):
dev = mataa_audio_find_device (device, kind);
if isempty (dev)
	any_dev = mataa_audio_find_device (device); % device without channels of this kind?
	if ~isempty (any_dev)
		warning (sprintf ('mataa_audio_info: the PlayRec device <%s> selected by the %s setting has no %s channels.', any_dev.name, field, kind))
		return
	end
	if ~ischar (device)
		device = num2str (device);
	end
	warning (sprintf ('mataa_audio_info: no PlayRec %s device matches the %s setting <%s>. See mataa_audio_list_devices for the available devices, and use mataa_settings to select one. Note that devices in use by another program may be missing from the list.', kind, field, device))
end


function rates = __playrec_test_rates (id_out, id_in)
% sample rates at which PlayRec can open the devices (full duplex if both are given, the other ID is -1)

fs_test = [ 8000 9600 11025 12000 16000 22050 24000 32000 44100 48000 88200 96000 176400 192000 352800 384000 ];

% remember the current PlayRec state, and free the devices for the test:
was_init = playrec ('isInitialised');
if was_init
	state = { playrec('getSampleRate'), playrec('getPlayDevice'), playrec('getRecDevice'), ...
		playrec('getPlayMaxChannel'), playrec('getRecMaxChannel'), playrec('getFramesPerBuffer') };
	evalc ('playrec (''reset'');');
end

[~, devs] = mataa_audio_reserve (id_out, id_in); % direct ALSA devices: get the sound card from PipeWire (the IDs can change if PlayRec is reloaded for this)
[id_out, id_in] = devs{:};

rates = zeros (1,0);
muted = __mute_stderr (); % PortAudio prints messages for each rate it rejects, directly to stderr (evalc does not catch these)
unwind_protect
	for fs = fs_test
		try
			evalc ('playrec (''init'', fs, id_out, id_in);'); % evalc: keep the PlayRec messages off the screen
			ok = playrec ('isInitialised');
		catch
			ok = false;
		end
		if ok
			rates(end+1) = fs;
		end
		if playrec ('isInitialised')
			evalc ('playrec (''reset'');');
		end
	end
unwind_protect_cleanup
	if playrec ('isInitialised')
		evalc ('playrec (''reset'');');
	end
	__restore_stderr (muted);
	if was_init
		try
			playrec ('init', state{:});
		catch err
			warning (sprintf ('mataa_audio_info: could not initialise PlayRec again with the settings from before the sample-rate test (%s).', err.message))
		end
	end
end


function muted = __mute_stderr ()
% send the stderr output of the process (including that of C libraries) to /dev/null. muted: stream IDs needed by __restore_stderr (empty if stderr was not muted, e.g. on Windows)
muted = [];
if ~isunix ()
	return
end
saved = fopen ('/dev/null', 'w'); % becomes a copy of the original stderr
null = fopen ('/dev/null', 'w');
if saved >= 0 && null >= 0 && dup2 (stderr, saved) >= 0 && dup2 (null, stderr) >= 0
	muted = [saved null];
else
	if saved >= 0, fclose (saved); end
	if null >= 0, fclose (null); end
end


function __restore_stderr (muted)
% undo __mute_stderr
if ~isempty (muted)
	dup2 (muted(1), stderr);
	fclose (muted(1));
	fclose (muted(2));
end
