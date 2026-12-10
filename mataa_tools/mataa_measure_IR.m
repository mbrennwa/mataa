function [h,t,unit] = mataa_measure_IR (test_signal,fs,N,latency,loopback,cal,unit,reg)

% function [h,t,unit] = mataa_measure_IR (test_signal,fs,N,latency,loopback,cal,unit,reg);
%
% DESCRIPTION:
% This function measures the impulse response h(t) of a system using sample rate fs. The sampling rate must be supported by the audio device (see mataa_audio_info). See also mataa_measure_signal_response. h(t) is determined from the deconvolution of the DUT's response and the original input signal (if no loopback is used) or the REF channel (with loopback). The allocation of the DUT (and REF) channel is determined using mataa_settings ('channel_DUT') (and mataa_settings ('channel_REF')).
% The deconvolution result h is the ratio of the DUT output signal to the DUT input signal (or REF signal with loopback), so the unit of h is the ratio of the two units (e.g. Pa/V for a loudspeaker, V/V for an electronic device). The result does not depend on the level of the test signal (for a linear system). h is the discrete-time impulse response (the response to one input sample of unit size, h[k] = h(k/fs)/fs for a continuous impulse response h(t)): the output is the plain sum y[n] = sum_k h[k] x[n-k] with no sampling interval, so the unit of h has no seconds (see the theory page 'The impulse response and convolution' of the manual). To obtain the DUT output for a given input signal level U (in V RMS), multiply h by U. For example, the SPL of a loudspeaker at 2.83 V RMS is obtained from h * 2.83 (unit Pa). The deconvolution (mataa_IR_deconvolve) is a regularised division in the frequency domain, so frequencies where the test signal has almost no energy (e.g. outside the frequency range of a sweep with fades) do not boost the noise (#130). Use the result within the frequency range of the test signal.
%
% INPUT:
% test_signal: test signal, vector of signal samples (can be a chirp, MLS, pink noise, Dirac, etc.).
% fs: sampling rate (Hz)
% N (optional): the impulse response is measured N times and the mean response is calculated from these measurements. N = 1 is used by default.
% latency (optional): see mataa_measure_signal_response (default: latency = [])
% loopback (optional): flag to control the behaviour of deconvolution of the DUT and REF channels. If loopback = 0, the DUT signal is not deconvolved from the REF signal (no loopback calibration). Otherwise, the DUT signal is deconvolved from the REF channel. The allocation of the DUT and REF channels is taken from mataa_settings('channel_DUT') and mataa_settings('channel_REF'). Default value (if not specified or empty) is loopback = 0.
% cal (optional): calibration data (struct or (cell-)string, see mataa_load_calibration, mataa_signal_calibrate_DUTin and mataa_signal_calibrate_DUTout). With loopback, a cell array with the cal data of the DUT and REF channels; a single cal (not a cell array, or a cell array with one element) is used for both channels.
% unit (optional): unit of test_signal (see mataa_measure_signal_response). Note that this controls the amplitude of the analogue signal at the DUT input. The amplitude does not change the result (h and its unit).
% reg (optional): regularisation of the deconvolution, see mataa_IR_deconvolve (default: reg = [], i.e. 1e-12 = -120 dB re the peak of the spectrum of the test signal; reg = 0: plain division).
%
% OUTPUT:
% h: impulse response
% t: time (s). With loopback, t starts at -10 ms: the impulse is close to t = 0, and the part before it (ringing of the band-limited impulse) is needed for the correct level (#146). Note that mataa_IR_to_FR refers the phase to the first sample of h, so with loopback the phase includes these 10 ms. To refer it to t = 0:
%   [mag,phase,f] = mataa_IR_to_FR (h,t,[],unit); phase = mataa_phase_remove_delay (phase,f,-t(1));
% unit: unit of data in h, the ratio of the unit of the DUT output to the unit of the DUT input ('Pa/V' for a loudspeaker with microphone, 'V/V' for an electronic device, 'FS/FS' without calibration data).
%
% EXAMPLE:
%
% Measure impulse response of a loudspeaker using a sweep test signal (with the calibration data of GENERIC_ACOUSTIC_CHAIN.txt):
%   % measure impulse response using chirp test signal, allowing for 0.1 s latency of sound in/out
%   fs = 44100; s = mataa_signal_generator ('sweep',fs,1,[50 20000]); % test signal
%   [h,t,unit] = mataa_measure_IR (s,fs,1,0.1,0,'GENERIC_ACOUSTIC_CHAIN.txt');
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

if ~exist ('N','var') || isempty (N)
	N=1;
elseif ~isscalar (N) || N < 1 || N ~= fix (N)
	error(sprintf('mataa_measure_IR: number of replicates must be an integer, 1 or more: N = %g', N))
end
if ~exist ('latency','var')
	latency = []; % default, see mataa_measure_signal_response
end

if ~exist ('loopback','var') || isempty (loopback) % [] = default (~[] is empty, which would be treated as true, #134)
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
			[out,in,t,out_unit,in_unit] = mataa_measure_signal_response (test_signal,fs,latency,1,channels,cal,unit);
		else
			[out,in,t,out_unit,in_unit] = mataa_measure_signal_response (test_signal,fs,latency,1,channels,cal);
		end
	else
		[out,in,t,out_unit,in_unit] = mataa_measure_signal_response (test_signal,fs,latency,1,channels);
	end

	% deconvolve in and out signals to yield h:
	more ('off');

	if ~loopback % no loopback calibration
		disp ('Deconvolving data using raw test signal as reference (no loopback data available)...')
		dut = out(:,1); dut_unit = out_unit{1};
		ref = in; 	ref_unit = in_unit{1};

	else % use loopback / REF data
		disp ('Deconvolving data using loopback signal as reference...')
		dut = out(:,1); dut_unit = out_unit{1};
		ref = out(:,2);	ref_unit = out_unit{2};

	end

	if ~exist ('reg','var')
		reg = [];
	end
	n_pre = 0;
	if loopback % DUT and REF have the same latency, the impulse is close to t = 0: keep 10 ms before it (#146)
		n_pre = min (round (0.01*fs), floor (numel (dut)/2));
	end
	dummy = mataa_IR_deconvolve (dut, ref(:,1), 1, reg, n_pre); % ratio dut/ref (end ramp, regularised division in the frequency domain, DC removed), #130

	disp ('...deconvolution done.');

	if i == 1
		h = dummy / N;
	else
		h = h + dummy / N;
	end
end

t = t - n_pre/fs; % h(n_pre+1) is at t = 0

% h is the ratio of the DUT output to the DUT input (or REF) signal, in units of dut_unit/ref_unit (e.g. Pa/V, V/V, FS/FS). It does not depend on the level of the test signal.
unit = sprintf ('%s/%s',dut_unit,ref_unit);
