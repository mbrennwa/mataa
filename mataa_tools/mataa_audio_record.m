function [y, t] = mataa_audio_record (fs, T, channels)

% function [y, t] = mataa_audio_record (fs, T, channels);
%
% DESCRIPTION:
% Record for T seconds with PlayRec. The play device stays closed.
% mataa_audio_record_open does the slow PortAudio startup; call that first
% when a user is about to start an external player. This function opens
% PlayRec itself when it is not already open, then queues the capture.
% It does not prompt, does not calibrate, and does not read a stimulus file.
% playrec('rec') returns as soon as the recording is queued.
%
% mataa_settings('audio_IO_method') must already be PlayRec. TestTone, or
% any other setting, is an error. This function does not change the setting.
% The capture device is mataa_settings('audio_InputDeviceName').
% Do not use mataa_audio_init here: that function always opens a
% play device.
%
% INPUT:
% fs: sample rate (Hz).
% T: recording length (seconds).
% channels (optional): PlayRec input channel list. Default is
%   mataa_settings('channel_DUT').
%
% OUTPUT:
% y: recorded samples (double, one column per channel). PlayRec returns
%    single; this function casts to double.
% t: time vector (seconds), starting at 0.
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

if nargin < 2
	error('mataa_audio_record: need fs and T.');
end
if ~isscalar(fs) || ~(fs > 0)
	error('mataa_audio_record: fs must be a positive sample rate.');
end
if ~isscalar(T) || ~(T > 0)
	error('mataa_audio_record: T must be a positive duration.');
end
if ~exist('channels', 'var') || isempty(channels)
	channels = mataa_settings('channel_DUT');
end
channels = channels(:)';
if isempty(channels) || any(channels < 1)
	error('mataa_audio_record: channels must be positive PlayRec input channel numbers.');
end

mataa_audio_record_open(fs, channels);

n_samples = round(T * fs);
if n_samples < 1
	error('mataa_audio_record: recording length is shorter than one sample.');
end

pageNumber = playrec('rec', n_samples, channels);
unwind_protect
	% wait (not playrec('block'), which waits forever if the input device delivers no samples):
	timeout = T + 5;
	t0 = tic;
	while ~playrec('isFinished', pageNumber)
		if toc(t0) > timeout
			error('mataa_audio_record: no audio data from the input device within %g seconds (recording length: %g seconds). Check the audio_InputDeviceName setting (mataa_audio_info), and that the device is not in use by another program.', timeout, T);
		end
		pause(0.005);
	end
	y = playrec('getRec', pageNumber);
unwind_protect_cleanup
	playrec('delPage', pageNumber);
end

if isempty(y)
	error('mataa_audio_record: PlayRec returned no samples.');
end
y = double(y);
t = (0:size(y,1)-1)' / fs;
