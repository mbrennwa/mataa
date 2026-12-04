function [h,t,unit] = mataa_measure_IR (test_signal,fs,N,latency,loopback,cal,unit)

% function [h,t,unit] = mataa_measure_IR (test_signal,fs,N,latency,loopback,cal,unit);
%
% DESCRIPTION:
% This function measures the impulse response h(t) of a system using sample rate fs. The sampling rate must be supported by the audio device (see mataa_audio_info). See also mataa_measure_signal_response. h(t) is determined from the deconvolution of the DUT's response and the original input signal (if no loopback is used) or the REF channel (with loopback). The allocation of the DUT (and REF) channel is determined using mataa_settings ('channel_DUT') (and mataa_settings ('channel_REF')).
% Note that the deconvolution result is normalised to the level of signal at the DUT input / DAC(+BUFFER) output. In order to remove this normalisation of the impulse response (h), the function multiplies the deconvolution result by the RMS signal level of the signal at the DUT input (if the DUT input signal level is available from the calibration process).
%
% INPUT:
% test_signal: test signal, vector of signal samples (can be a chirp, MLS, pink noise, Dirac, etc.).
% fs: sampling rate (Hz)
% N (optional): the impulse response is measured N times and the mean response is calculated from these measurements. N = 1 is used by default.
% latency: see mataa_measure_signal_response
% loopback (optional): flag to control the behaviour of deconvolution of the DUT and REF channels. If loopback = 0, the DUT signal is not deconvolved from the REF signal (no loopback calibration). Otherwise, the DUT signal is deconvolved from the REF channel. The allocation of the DUT and REF channels is taken from mataa_settings('channel_DUT') and mataa_settings('channel_REF'). Default value (if not specified) is loopback = 0.
% cal (optional): calibration data (struct or (cell-)string, see mataa_load_calibration, mataa_signal_calibrate_DUTin and mataa_signal_calibrate_DUTout). With loopback, a cell array with the cal data of the DUT and REF channels; a single cal (not a cell array, or a cell array with one element) is used for both channels.
% unit (optional): unit of test_signal (see mataa_measure_signal_response). Note that this controls the amplitude of the analogue signal at the DUT input.
%
% OUTPUT:
% h: impulse response
% t: time
% unit: unit of data in h ('FS' without calibration: h is then the response in digital full scale to the digital test signal)
%
% EXAMPLE:
%
% Measure impulse response of a loudspeaker using a sweep test signal (without any data calibration):
%   % measure impulse response using chirp test signal, allowing for 0.1 s latency of sound in/out
%   fs = 44100; s = mataa_signal_generator ('sweep',fs,1,[50 20000]); % test signal
%   [h,t,unit] = mataa_measure_IR (s,fs,1,0.1,0,'GENERIC_CHAIN_ACOUSTIC.txt');
%   plot (t,h); xlabel ('Time (s)'); ylabel (sprintf('Amplitude (%s)',unit)); % plot result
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
% Copyright (C) 2006, 2007, 2008,2015 Matthias S. Brennwald.
% Contact: mbrennwa@gmail.com
% Further information: https://mbrennwa.github.io/mataa
% SPDX-License-Identifier: GPL-3.0-or-later

if ~exist ('N','var')
	N=1;
elseif N < 1
	error(sprintf('mataa_measure_IR: number of replicates must be 1 or more: N = %g', N))
end

if ~exist ('loopback','var')
	loopback = 0;
end

if ~loopback
	channels = mataa_settings ('channel_DUT'); % use DUT channel only
else
	channels = [ mataa_settings('channel_DUT') mataa_settings('channel_REF') ]; % use DUT and REF channel
end

if length (channels) == 2
	% dual channel output to DAC:
	test_signal = [ test_signal(:) test_signal(:) ];
	% the same cal data for the DUT and REF channels if only one is given (file name, struct, or cell array with one element):
	if exist ('cal','var') && ~isempty (cal)
		if ~iscell (cal)
			cal = {cal cal};
		elseif numel (cal) == 1
			cal = {cal{1} cal{1}};
		end
	end
end

for i = 1:N

	% do the sound I/O
	if exist ('cal','var')
		if exist ('unit','var')
			[out,in,t,out_unit,in_unit,X0_RMS] = mataa_measure_signal_response (test_signal,fs,latency,1,channels,cal,unit);
		else
			[out,in,t,out_unit,in_unit,X0_RMS] = mataa_measure_signal_response (test_signal,fs,latency,1,channels,cal);
		end
	else
		[out,in,t,out_unit,in_unit,X0_RMS] = mataa_measure_signal_response (test_signal,fs,latency,1,channels);
	end

	% deconvolve in and out signals to yield h:
	more ('off');

	l = length (in);
	uu = flipud ([1:l]'/l);

	if ~loopback % no loopback calibration
		disp ('Deconvolving data using raw test signal as reference (no loopback data available)...')
		dut = out(:,1); dut_unit = out_unit{1};
		ref = in; 	ref_unit = in_unit{1};

	else % use loopback / REF data
		disp ('Deconvolving data using loopback signal as reference...')
		dut = out(:,1); dut_unit = out_unit{1};
		ref = out(:,2);	ref_unit = out_unit{2};

	end

	dut = [ dut ; uu*dut(end) ];
	ref = [ ref ; uu*ref(end) ];
	H = fft(dut) ./ fft(ref) ; % normalise by 'ref' signal

	H(1) = 0; % remove DC

	dummy = ifft (H);
	dummy = dummy(1:l); % the other half is redundant since the signal is real
	dummy = abs (dummy) .* sign (real(dummy)); % turn it back to the real-axis (complex part is much smaller than real part, so this works fine)

	disp ('...deconvolution done.');

	if i == 1
		h = dummy / N;
	else
		h = h + dummy / N;
	end
end

if any (isna (X0_RMS)) % X0_RMS has one value per DAC channel (two with loopback)
	warning ('mataa_measure_IR: DUT input voltage level is unknown, IR result is relative to DUT input signal level!')
	unit = sprintf ('%s/%s',dut_unit,ref_unit);
else
	% remove normalisation to amplitude of DUT input signal due to deconvolution:
	h = h * mean(X0_RMS);
	unit = dut_unit; % 'FS' without calibration
end
