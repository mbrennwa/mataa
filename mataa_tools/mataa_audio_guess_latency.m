function latency = mataa_audio_guess_latency (fs,maxLatency)

% function latency = mataa_audio_guess_latency (fs,maxLatency);
%
% DESCRIPTION:
% This function measures the latency of the audio hardware at sampling frequency fs, including the connected DUT.
%
% The latency is defined as follows:
% t1: the time needed by the audio output device to process the signal
% t2: the time needed by the signal to travel from the audio output to the audio input of the computer (this will be determined by the analytical setup. In case of loudspeaker analysis, t2 will be determined mainly by the distance between microphone and loudspeaker).
% t3: the time needed by the audio input device to process the signal
%
% Then: latency = t1 + t2 + t3
%
% INPUT:
% fs: sampling frequency to be used for audio I/O (in Hz)
% maxLatency (optional): the expected maximum of the latency (in seconds). If not specified, the user will be asked to supply a value. The test signal is played on the outputs and recorded on the input given by mataa_settings ('channel_DUT') (see mataa_measure_signal_response).
%
% OUTPUT:
% latency: the latency of the system, as defined above (in seconds). This is the start of the recorded impulse as found by mataa_guess_IR_start, which is a few samples before the peak (an estimate on the safe side for the zero padding of measurements).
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
% Copyright (C) 2006, 2007, 2008 Matthias S. Brennwald.
% Contact: mbrennwa@gmail.com
% Further information: https://mbrennwa.github.io/mataa
% SPDX-License-Identifier: GPL-3.0-or-later

if ~exist('maxLatency','var')
	maxLatency = input('Enter maximum expected latency (in ms):');
	maxLatency=maxLatency/1000;
end

% test signal: impulse at the first sample, followed by zeros. mataa_measure_signal_response pads maxLatency of zeros before and after the signal, so the recorded impulse is found as long as the latency is less than maxLatency (plus the length of the test signal):
out = zeros (round(0.01*fs), 1);
out(1) = 1;
nz = round (maxLatency*fs); % zero samples before the impulse

[in,~,t] = mataa_measure_signal_response (out, fs, maxLatency, 0, mataa_settings ('channel_DUT'));

latency = mataa_guess_IR_start (in(:,1), t, [], 0) - t(nz+1);
