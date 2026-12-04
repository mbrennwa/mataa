function [A,f,unit] = mataa_spectrum_analyser (chan_in,fs,N_len,N_avg,cal,T)

% function [A,f,unit] = mataa_spectrum_analyser (chan_in,fs,N_len,N_avg,cal,T)
%
% DESCRIPTION:
% Real-time spectrum analyser for audio input via PlayRec (PlayRec only). Records blocks of N_len samples from the input channels and shows the last block (top) and the amplitude spectrum of the last two blocks (bottom) in a figure that updates continuously. The spectrum is calculated with a Hann window and shows RMS levels in dB, corrected for the coherent gain of the window (a sine at an FFT frequency shows its RMS value). Without cal data, the levels are in dB-FS (AES17: 0 dB-FS = RMS value of a full-scale sine, so a full-scale sine shows 0 dB-FS). With cal data, the spectrum is calibrated (sensitivities and transfer functions of the ADC and SENSOR, magnitude only) and shown in dB-V (0 dB-V = 1 V RMS) or dB-SPL (0 dB-SPL = 20 uPa RMS), depending on the unit of the cal data (other units: dB re 1 unit RMS). The analyser runs until the figure window is closed, or for the measuring time T (if given; the figure then stays open and shows the final spectrum). Use T to get a spectrum that is not disturbed by closing the window (e.g. the mouse click picked up by a microphone). The first spectrum is calculated once 2*N_len samples are recorded, so the averages contain no partly empty buffers. PlayRec is initialised for audio input only (input device from mataa_settings, see mataa_audio_record_open). If the input device delivers no samples, the analyser stops with an error.
%
% INPUT:
% chan_in: row vector of the PlayRec input channels to analyse
% fs: sampling frequency (Hz)
% N_len (optional): number of samples per recorded block, rounded to the nearest power of 2 (default: N_len = 4096). The spectrum is calculated from the last 2*N_len samples.
% N_avg (optional): number of spectra to average (power average of the last N_avg spectra; default: N_avg = 1)
% cal (optional): calibration data (struct or name of calibration file, see mataa_load_calibration), used for all channels, or a cell array with one cal struct per channel. Only the ADC and SENSOR data are used. Default: no calibration.
% T (optional): measuring time (seconds of recorded audio data). The analyser stops after the first block that completes T. Spectra are calculated every N_len/fs seconds (50% overlap), so an average of N_avg spectra needs T >= (N_avg+1)*N_len/fs. Default: T = [], i.e. run until the figure window is closed.
%
% OUTPUT:
% A: last spectrum shown (RMS amplitudes, one column per channel, in the unit given by 'unit'; not in dB)
% f: frequency values of A (Hz)
% unit: unit of A (string, 'FS' without cal data, e.g. 'V' or 'Pa' with cal data)
%
% EXAMPLE:
% ** show the spectrum of input channel 1 at 48 kHz, average of 5 spectra:
%   mataa_spectrum_analyser (1, 48000, 4096, 5)
%
% ** same, calibrated for a microphone (in dB-SPL):
%   mataa_spectrum_analyser (1, 48000, 4096, 5, 'GENERIC_CHAIN_ACOUSTIC.txt')
%
% ** average of 100 spectra, stop after 10 seconds and return the final spectrum (no cal data):
%   [A,f,unit] = mataa_spectrum_analyser (1, 48000, 4096, 100, [], 10);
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
% Copyright (C) 2020, 2026 Matthias S. Brennwald.
% Contact: mbrennwa@gmail.com
% Further information: https://mbrennwa.github.io/mataa
% SPDX-License-Identifier: GPL-3.0-or-later

if ~exist ('N_len','var') || isempty (N_len)
	N_len = 4096;
end
if ~exist ('N_avg','var') || isempty (N_avg)
	N_avg = 1;
end
if ~exist ('cal','var')
	cal = [];
end
if ~exist ('T','var')
	T = [];
end
if ~isempty (T) && ~(isscalar (T) && T > 0)
	error ('mataa_spectrum_analyser: T must be a positive number (seconds) or empty.');
end
if (ndims(chan_in) ~= 2) || (size(chan_in,1) ~= 1)
	error ('mataa_spectrum_analyser: chan_in must be a row vector.');
end
N_chan = length (chan_in);
N_len = 2^(round(log2(N_len)));
N_avg = max (1, round (N_avg));
fftSize = 2*N_len;
pageBufCount = 5; % number of PlayRec pages of buffering
timeout = (pageBufCount+1) * N_len/fs + 2; % max. waiting time for a recorded page (s)

% frequencies and window:
f = (1:fftSize/2)' * fs/fftSize; % without f = 0
w = mataa_signal_window (ones(fftSize,1),'hann');

% calibration (factor to convert the digital amplitude spectrum to the DUT signal):
if isempty (cal)
	cal_factor = ones (fftSize/2,N_chan);
	sens_factor = ones (1,N_chan);
	unit = 'FS';
else
	if ~iscell (cal)
		cal = repmat ({cal},1,N_chan);
	elseif numel (cal) < N_chan
		error ('mataa_spectrum_analyser: need one cal struct for each channel in chan_in.');
	end
	cal_factor = [];
	sens_factor = [];
	for k = 1:N_chan
		[cal_factor(:,k),sens_factor(k),u{k}] = __cal_factor (cal{k},f);
	end
	unit = u{1};
	if ~all (strcmp (u,unit))
		warning ('mataa_spectrum_analyser: the cal data give different units for the channels. Using the unit of the first channel in the plot.');
	end
end

% init PlayRec for audio input only (same input device setting as mataa_measure_signal_response). No output device is needed, and opening it can hang PlayRec (e.g. the ALSA 'default' device with PipeWire).
% mataa_audio_record_open uses 1024 frames per buffer: with PipeWire and the automatic buffer size (0), capture-only runs at about half the sample rate (#112). It also stops with an error if no input device is set:
mataa_audio_record_open (fs, chan_in);
playrec ('delPage'); % clear all previous pages

% init plots:
fig = figure;
timeAxes = subplot (2,1,1);
set (timeAxes, 'box', 'on', 'xlim', [0 (N_len-1)/fs*1000]);
if isempty (cal)
	set (timeAxes, 'ylim', [-1 1]);
end
xlabel (timeAxes, 'Time (ms)');
ylabel (timeAxes, sprintf ('Signal (%s)',unit));
fftAxes = subplot (2,1,2);
set (fftAxes, 'box', 'on', 'xscale', 'log', 'xlim', [max(10,f(1)) fs/2], 'ylim', [-160 20]);
xlabel (fftAxes, 'Frequency (Hz)');
% dB reference (RMS) and label, same units as mataa_IR_to_FR:
switch unit
	case 'FS'
		A_ref = 1/sqrt(2); % AES17: 0 dB-FS = RMS value of a full-scale sine
		dB_unit = 'dB-FS';
	case 'V'
		A_ref = 1;
		dB_unit = 'dB-V';
	case 'Pa'
		A_ref = 20E-6;
		dB_unit = 'dB-SPL';
	otherwise
		A_ref = 1;
		dB_unit = sprintf ('dB re 1 %s RMS',unit);
end
ylabel (fftAxes, sprintf ('Level (%s)',dB_unit));
grid (fftAxes, 'on');
for i = 1:N_chan
	timeLine(i) = line (timeAxes, 'XData', (0:N_len-1)/fs*1000, 'YData', zeros(1,N_len));
	fftLine(i)  = line (fftAxes, 'XData', f, 'YData', repmat(-200,size(f)));
end
drawnow;

recSampleBuffer = zeros (fftSize,N_chan);
P_hist = zeros (fftSize/2,N_chan,0); % power spectra for averaging
pageNumList = repmat (-1,[1 pageBufCount]); % FIFO for page numbers
firstTimeThrough = true;
A = repmat (NaN,fftSize/2,N_chan);
N_recorded = 0; % number of samples recorded so far (per channel)

if isempty (T)
	disp ('SPECTRUM ANALYSER IS RUNNING -- CLOSE PLOT WINDOW TO STOP!')
else
	printf ('SPECTRUM ANALYSER IS RUNNING FOR %g SECONDS -- CLOSE PLOT WINDOW TO STOP EARLIER!\n', T)
end

unwind_protect
	while ishandle (fig) && (isempty (T) || N_recorded < T*fs)
		pageNumList = [pageNumList playrec('rec', N_len, chan_in)];

		if firstTimeThrough
			% this is the first time through, so reset the skipped sample count
			playrec ('resetSkippedSampleCount');
			firstTimeThrough = false;
		elseif playrec ('getSkippedSampleCount')
			fprintf ('%d samples skipped!\n', playrec ('getSkippedSampleCount'));
			firstTimeThrough = true; % let the code recover, then reset the count
		end

		lastRecording = [];
		if pageNumList(1) >= 0 % the first pageBufCount entries are placeholders
			% wait for the page (not playrec('block'), which waits forever if the input delivers no samples, and does not let the figure close):
			t0 = tic;
			while ~playrec ('isFinished', pageNumList(1)) && ishandle (fig)
				if toc (t0) > timeout
					error ('mataa_spectrum_analyser: no audio data from the input device within %g seconds. Check the input device (audio_InputDeviceName in mataa_settings) and that it delivers samples at %g Hz.', timeout, fs);
				end
				pause (0.01);
			end
			if ishandle (fig)
				lastRecording = playrec ('getRec', pageNumList(1));
			end
			playrec ('delPage', pageNumList(1));
		end
		pageNumList = pageNumList(2:end); % pop page number from FIFO

		if ~isempty (lastRecording)
			% rolling buffer with the last fftSize samples:
			recSampleBuffer = [recSampleBuffer(rows(lastRecording)+1:end,:) ; lastRecording];
			N_recorded = N_recorded + rows (lastRecording);
		end

		if ~isempty (lastRecording) && N_recorded >= fftSize % no spectra from a partly empty buffer
			% RMS amplitude spectrum of a windowed copy of the buffer:
			x = detrend (recSampleBuffer) .* w;
			X = fft (x);
			Ak = abs (X(2:fftSize/2+1,:)) * sqrt(2) / sum(w) ./ cal_factor; % zero-to-peak = 2*|X|/sum(w), RMS = peak/sqrt(2)

			% average the power of the last N_avg spectra:
			P_hist = cat (3,P_hist,Ak.^2);
			if size (P_hist,3) > N_avg
				P_hist = P_hist(:,:,end-N_avg+1:end);
			end
			A = sqrt (mean (P_hist,3));

			if ishandle (fig)
				for i = 1:N_chan
					set (timeLine(i), 'YData', lastRecording(:,i) / sens_factor(i)); % sensitivities only, no transfer function
					set (fftLine(i), 'YData', 20*log10 (A(:,i)/A_ref + eps));
				end
			end
		end

		drawnow;
	end
unwind_protect_cleanup
	playrec ('delPage'); % delete all pages now loop has finished
end

function [c,s,unit] = __cal_factor (cal,f)
% c: factor to convert the digital amplitude spectrum to the signal at the sensor input: digital = signal * SENSOR sensitivity * SENSOR transfer * ADC sensitivity * ADC transfer
% s: the same with the sensitivities only (for the time signal)
if ischar (cal)
	cal = mataa_load_calibration (cal);
end
cal = mataa_cal_autoscale (cal);
c = ones (size (f));
s = 1;
unit = 'V';
for dev = {'ADC','SENSOR'}
	if isfield (cal,dev{1})
		d = cal.(dev{1});
		if isfield (d,'sensitivity')
			c = c * d.sensitivity;
			s = s * d.sensitivity;
			if strcmp (dev{1},'SENSOR')
				u = strsplit (d.sensitivity_unit,'/');
				if numel (u) == 2
					unit = u{2};
				end
			end
		end
		if isfield (d,'transfer')
			fc = d.transfer.f(:);
			g = interp1 (fc, d.transfer.gain(:), min (max (f,fc(1)),fc(end)));
			c = c .* 10.^(g/20);
		end
	elseif strcmp (dev{1},'ADC')
		unit = 'FS';
	end
end
