function [L,f,fi,L0,unit,enbw] = mataa_measure_sine_distortion (fi,T,fs,latency,cal,amplitude,unit,window,N_avg,T_settle)

% function [L,f,fi,L0,unit,enbw] = mataa_measure_sine_distortion (fi,T,fs,latency,cal,amplitude,unit,window,N_avg,T_settle);
%
% DESCRIPTION:
% Play sine signals with frequencies fi and return the spectrum of the resulting signal in the DUT channel (e.g., measure harmonic distortion spectrum, or intermodulation distortion spectrum).
%
% INPUT:
% fi: base frequency in Hz (if fi is a scalar), or frequency values of simultaneous sine signals (if fi is a vector; the values are sorted in ascending order and duplicates are removed, see the output fi).
% T: length of sine signal in seconds.
% fs: sampling frequency in Hz
% latency (optional): see mataa_measure_signal_response (default: latency = [])
% cal (optional): calibration data for data calibration (see mataa_signal_calibrate_DUTin and mataa_signal_calibrate_DUTout for details).
% amplitude, unit (optional): amplitude and unit of test signal at DUT input (see mataa_measure_signal_response). Note that the 'unit' controls the amplitude of the analogue signal at the DUT input. Default: amplitude = 1, unit = 'FS' (digital full scale; 'digital' is a deprecated alias)
% window (optional): window function to be applied to the DUT response before calculating the spectrum (default: window = 'none'). See also mataa_signal_window(...). If the window function requires additional parameter, then window can be given as a struct with three fields corresponding to the mataa_signal_window(...) arguments as follows:
%	window.name = 'window' input argument of mataa_signal_window(...)
%	window.par  = 'par' input argument of mataa_signal_window(...)
% 	window.len  = 'len' input argument of mataa_signal_window(...)
% N_avg (optional): number of averages (integer, default: N_avg = 1). If N_avg > 1, the measurement is repeated N_avg times, and the mean result is returned: the power average of the amplitudes (RMS of the amplitudes over the repeats), and the mean direction of the phase angles. This reduces the scatter of the noise floor, but not its mean level. A plain mean of the amplitudes would put the noise floor about 1 dB low (by sqrt(pi/4) for many repeats), and THD+N with it (#105).
% T_settle (optional): settling time in seconds (default: T_settle = 0.5). The sine signal is played for T_settle before the analysed part of length T starts (and for 0.1*T_settle after it), so the analysed part contains no start or end of the signal and no settling of the DUT or the analyser (e.g. an AC-coupled input). This matters most without a window (window = 'none'), where any transient in the analysed part spreads over the whole spectrum and raises the noise floor. Example: an RTX6001 with AC-coupled input needs about T_settle = 2 for window = 'none' (THD+N of a loopback -74 dB with T_settle = 0, -106 dB with T_settle = 2, the same as with 'hann'). T_settle = 0 analyses the full signal.
%
% OUTPUT:
% L: spectrum of DUT output signal at frequency values f. L(:,1) = amplitudes (zero-to-peak, corrected for the coherent gain of the window, so a sine at an FFT frequency gives its amplitude with any window), L(:,2) = phase angles (radian, phase of the cosine at the start of the analysed signal)
% f: frequency values of spectrum (Hz).
% fi: frequency value(s) of fundamental(s), sorted in ascending order, without duplicates. The values are not adjusted to the frequency resolution of the spectrum (use mataa_measure_HD_noise, which adjusts f0, or choose fi as multiples of 1/T, to avoid frequency leakage).
% L0: signal level of fundamental(s) (useful for normalising plots)
% unit: unit of data in L and L0.
% enbw: equivalent noise bandwidth of the window in frequency bins (n*sum(w.^2)/sum(w)^2, 1 without a window). The amplitudes in L are correct for sine tones; to get the RMS of noise or of a sum over many bins (e.g. THD+N), divide the sum of the squared amplitudes by enbw.
%
% EXAMPLES:
% (distortion spectrum from 1000 Hz fundamental, with 1.0 V-pk amplitude test signal):
%   [L,f,fi,L0,unit] = mataa_measure_sine_distortion (1000,1,44100,0.2,'GENERIC_ELECTRONIC_CHAIN.txt',1.0,'V','flattop'); % perform measurement with 1V-pk test signal
%   loglog (f,L); xlabel ('Frequency (Hz)'); ylabel(sprintf('Amplitude (%s)',unit)); % plot result
%
% (IM distortion spectrum from 10000 // 11000 Hz fundamentals):
%   [L,f,fi,L0] = mataa_measure_sine_distortion ([10000 11000],10,44100,0.2); % perform measurement
%   loglog (f,L/L0*100); xlabel('Frequency (Hz)'); ylabel('Amplitude rel. fundamentals (%)'); % plot result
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
% Copyright (C) 2016 Matthias S. Brennwald.
% Contact: mbrennwa@gmail.com
% Further information: https://mbrennwa.github.io/mataa
% SPDX-License-Identifier: GPL-3.0-or-later

fi = unique (fi);

dt = 1/fs;
n = round(T/dt);
t = [0:n-1]*dt; t = t(:);

f = mataa_t_to_f(t);

if ~exist('latency','var')
	latency = []; % use default value (best guess)
end
if ~exist('cal','var')
	cal=[];
end
if ~exist('amplitude','var')
	amplitude = 1; % use default value
end
if ~exist('unit','var')
	unit = 'FS';
end
unit = mataa_unit_FS_alias (unit); % 'digital' is deprecated (#119)
if ~exist('window','var') || isempty (window)
	window = 'none';
end
try % check the window before the measurement, not after it (#145)
	if isstruct (window)
		mataa_signal_window (ones(16,1),window.name,window.par,window.len);
	else
		mataa_signal_window (ones(16,1),window);
	end
catch err
	error ('mataa_measure_sine_distortion: invalid window (%s)', err.message);
end
if ~exist ('N_avg','var') || isempty (N_avg)
	N_avg = 1;
end
if ~isscalar (N_avg) || ~isnumeric (N_avg) || ~(N_avg >= 1) || N_avg ~= fix (N_avg)
	error ('mataa_measure_sine_distortion: N_avg must be an integer, 1 or more.');
end
if ~exist ('T_settle','var') || isempty (T_settle)
	T_settle = 0.5;
end
if T_settle < 0
	error ('mataa_measure_sine_distortion: T_settle must not be negative.')
end
n_settle = round (T_settle*fs); % samples played before the analysed part
n_tail   = round (0.1*n_settle); % samples played after the analysed part (margin for the alignment of the analysed part)
n_tot    = n_settle + n + n_tail; % length of the test signal

for i = 1:length(fi)
	[v,k] = min(abs(f-fi(i)));
	if v > 1E-10
		disp(sprintf('mataa_measure_sine_distortion: note that fi(%i) = %.3f Hz is between FFT frequenicies (nearest FFT frequency would be fi(%i) = %.3f Hz).',i,fi(i),i,f(k)));
		% warning(sprintf('mataa_measure_sine_distortion: adjusted fi(%i) = %g Hz to nearest value resolved (fi(%i) = %g Hz).',i,fi(i),i,f(k)));
		% fi(i) = f(k);
	end
	x = mataa_signal_generator ('sine',fs,n_tot/fs,fi(i));
	if i == 1
		s = x;
	else
		s = s + x;
	end
end
s = s / max(abs(s));

s = s * amplitude;

L = [];
unit0 = unit;

for k = 1:N_avg
	% do sound I/O:
	[y,in,t,unit] = mataa_measure_signal_response(s,fs,latency,1,mataa_settings('channel_DUT'),cal,unit0);

	% remove the zero padding and the settling part, and make the remaining signal length equal to length(t):
	if ~any (y)
		error ('mataa_measure_sine_distortion: the recorded signal is zero (no signal at the audio input?).')
	end
	% find the recorded signal (#133, #139): the stretch of length n_tot with the highest energy. The samples are limited to a typical level of the signal (median of the n_tot largest samples), so a click (e.g. the pop when an audio input opens) does not count more than any other sample. This also works for signals with a beat (several frequencies), whose envelope goes to zero:
	ys = sort (abs (y(:)), 'descend');
	ref = ys(max (1, round (min (n_tot, numel (ys))/2)));
	if ref == 0
		ref = ys(1);
	end
	E = [0 ; cumsum(min (abs (y(:)), ref).^2)];
	if numel (y) > n_tot
		[~,i0] = max (E(n_tot+1:end) - E(1:end-n_tot));
	else
		i0 = 1;
	end
	i1 = i0 + n_settle;
	i1 = max (i1, 1);
	i2 = min (i1+n-1, length(y));
	i1 = max (i2-n+1, 1);
	y = y(i1:i2);

	% window the signal to minimise frequency leakage
	if isstruct (window)
		w = mataa_signal_window (ones(size(y)),window.name,window.par,window.len);
	else
		w = mataa_signal_window (ones(size(y)),window);
	end
	y = y .* w;

	if length(y) < n % pad zeros to maintain frequency resolution
		y = [ y ; zeros(n-length(y),1) ];
	end
	enbw = length (y) * sum (w.^2) / sum (w)^2; % equivalent noise bandwidth of the window (in frequency bins)
	t = [0:length(y)-1]'/fs;

	% calculate signal spectrum (voltages!)
	[LL,f] = mataa_realFT (y,t);

	% zero-to-peak amplitudes: a sine with amplitude A on a frequency bin gives |LL| = A/2 * sum(w), for any window (and with zero padding)
	A = abs (LL(:)) * 2 / sum (w);

	% average the powers (not the amplitudes, which would put the noise about 1 dB low, #105), and the phases as unit phasors (a plain mean of angles fails near +/-pi):
	if k == 1
		A_sum = A.^2;
		P_sum = exp (1i*arg(LL(:)));
	else
		A_sum = A_sum + A.^2;
		P_sum = P_sum + exp (1i*arg(LL(:)));
	end

end
L = [ sqrt(A_sum/N_avg) , angle(P_sum) ];

% find signal level of fundamental(s)
L0 = interp1 (f,L(:,1),fi,'nearest');
L0 = mean (L0);

if iscellstr(unit)
	unit = unit{1};
end
