function [HD,fHD,THD,THDN,L,f,unit] = mataa_measure_HD_noise ( f0,T,fs,N_h,latency,cal,amplitude,unit,window,fLow,fHigh,N_avg,T_settle )

% function [HD,fHD,THD,THDN,L,f,unit] = mataa_measure_HD_noise ( f0,T,fs,N_h,latency,cal,amplitude,unit,window,fLow,fHigh,N_avg,T_settle );
%
% DESCRIPTION:
% Measure harmonic distortion and total harmonic distortion plus noise (THD+N). If necessary, the fundamental frequency (f0) is adjusted to match the centre of the closest FFT bin to avoid smearing of the spectrum.
%
% INPUT:
% f0: fundamental frequency (Hz).
% T: length of sine signal in seconds.
% fs: sampling frequency in Hz
% N_h: number of harmonics to consider (including the fundamental)
% latency (optional): see mataa_measure_signal_response (default: latency = [])
% cal (optional): calibration data for data calibration (see mataa_signal_calibrate_DUTin and mataa_signal_calibrate_DUTout for details).
% amplitude, unit (optional): amplitude and unit of test signal at DUT input (see mataa_measure_signal_response). Note that the 'unit' controls the amplitude of the analogue signal at the DUT input. Default: amplitude = 1, unit = 'FS' (digital full scale; 'digital' is a deprecated alias).
% window (optional): window function to be applied to the DUT response before calculating the spectrum (default: window = 'none'). See also mataa_signal_window(...). If the window function requires additional parameter, then window can be given as a struct with three fields corresponding to the mataa_signal_window(...) arguments as follows:
%	window.name = 'window' input argument of mataa_signal_window(...)
%	window.par  = 'par' input argument of mataa_signal_window(...)
% 	window.len  = 'len' input argument of mataa_signal_window(...)
% fLow,fHigh (optional): frequency bandwidth of analysis (default: fLow = [], fHigh = []):
%	- If fLow is not empty, only spectral data at frequencies larger or equal to fLow are used for the analysis.
%	- If fHIgh is not empty, only spectral data at frequencies lower or equal to fHigh are used for the analysis.
% N_avg (optional): number of averages (integer, default: N_avg = 1). If N_avg > 1, the measurement is repeated N_avg times, and the mean result is returned (power average, see mataa_measure_sine_distortion). This makes the noise floor and THD+N less scattered, but does not lower them.
% T_settle (optional): settling time in seconds before the analysed part of the signal (default: T_settle = 0.5). See mataa_measure_sine_distortion. Without a window (window = 'none'), THD+N needs a T_settle long enough for the DUT and the analyser to settle (e.g. T_settle = 2 for an RTX6001 with AC-coupled input), otherwise it is too high.
%
% OUTPUT:
% HD: amplitudes (zero-to-peak) and phase angles (radians) of the fundamental and harmonics (size(HD) = [2,N_h]). The phases are sine phases relative to the fundamental: harmonic k of the DUT output is HD(1,k)*sin(k*w*t + HD(2,k)) for a fundamental HD(1,1)*sin(w*t). HD(2,1) = 0, the other phases are in the range (-pi, pi].
% fHD: frequency values of the fundamental and harmonics (Hz)
% THD: total harmonic distortion ratio (THD = sqrt(sum(HD(2:end).^2))/HD(1), following the AD convention for normalisation. NA if no harmonic lies within the frequency range of the analysis (e.g. fHigh < 2*f0).
% THDN: THD + noise (THD+N) ratio. THD+N ratio = RMS level of the measured distortion plus noise (with the fundamental removed) divided by the level of the fundamental (following the AD convention).
% L, f: spectrum and its frequency values (see mataa_measure_sine_distortion), limited to the frequency range fLow ... fHigh if these are given
% unit: unit of data in HD and L.
%
% NOTE:
% The THD ratio and the THD+N ratio are normalised to the level of the fundamental (as described in [1,2]). The alternative convention of normalising to the full signal including harmonics or noise (as used by Audio Precision, for example) is discouraged, because it may cause errors and misinterpretation [1,2].
%
% REFERENCES:
% [1] "On the Definition of Total Harmonic Distortion and Its Effect on Measurement Interpretation", Doron Shmilovitz, IEEE TRANSACTIONS ON POWER DELIVERY, VOL. 20, NO. 1, JANUARY 2005, https://doi.org/10.1109/TPWRD.2004.839744
% [2] "Understand SINAD, ENOB, SNR, THD, THD + N, and SFDR so You Don't Get Lost in the Noise Floor", Walt Kester, Analog Devices MT-003, https://www.analog.com/media/en/training-seminars/tutorials/MT-003.pdf
%
% EXAMPLES:
% (harmonic distortion + noise analysis with 1 kHz fundamental, 1 second test signal, 44.1 kHz sampling rate, include 10 peaks in analysis (fundamental + 9 harmonics)):
%   [HD,fHD,THD,THDN,L,fL,unit] = mataa_measure_HD_noise ( 1000,1,44100,10,0.2 );
%   subplot (2,1,1)
%   semilogy (fL,L(:,1)/sqrt(2),'k-' , fHD,HD(1,:)/sqrt(2),'ro' );
%   xlim([0,fHD(end)])
%   ylabel ('Amplitude (RMS uncal.)')
%   subplot (2,1,2)
%   plot ( fHD,HD(2,:)/pi*180,'ro' );
%   xlim([0,fHD(end)])
%   ylabel ('Phase (deg.)')
%   xlabel ('Frequency (Hz)');
%
% (like the first example, but with calibrated 0.3 V test signal amplitude, Hann window, bandwidth-limit 100 to 10500 Hz, 5 averages):
%   [HD,fHD,THD,THDN,L,fL,unit] = mataa_measure_HD_noise ( 1000,1,44100,10,0.2,'GENERIC_ELECTRONIC_CHAIN.txt',0.3,'V','hann',100,10500,5 );
%   semilogy ( fL,L(:,1)/sqrt(2),'k-' , fHD,HD(1,:)/sqrt(2),'ro' )
%   ylabel (sprintf('Amplitude (%s-RMS)',unit))
%   xlabel ('Frequency (Hz)');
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
% Copyright (C) 2018 Matthias S. Brennwald.
% Contact: mbrennwa@gmail.com
% Further information: https://mbrennwa.github.io/mataa
% SPDX-License-Identifier: GPL-3.0-or-later


% check arguments:
if N_h < 2
	error ('mataa_measure_HD_noise: N_h must be 2 or more.')
end

% check optional arguments:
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
if ~exist('window','var')
	window = 'none';
end
if ~exist ('fLow','var')
	fLow = [];
else
	if fLow > f0
		error ('mataa_measure_HD_noise: fLow > f0.')
	end
end
if ~exist ('fHigh','var')
	fHigh = [];
else
	if fHigh < f0
		error ('mataa_measure_HD_noise: fHigh < f0.')
	end
end
if ~exist ('T_settle','var')
	T_settle = [];
end
if ~exist ('N_avg','var')
	N_avg = 1;
end

% init HD:
fHD = repmat (NA,1,N_h);
HD = repmat (NA,2,N_h);

% check if f0 matches with FFT bins, and adjust if necessary:
t = [0:round(T*fs)-1]/fs;
ff = mataa_t_to_f(t(:));
[v,k] = min(abs(ff-f0));
if v > 1E-10
	disp(sprintf('mataa_measure_HD_noise: adjusting fundamental frequency (%.3f Hz) to next FFT bin (%.3f Hz).',f0,ff(k)));
	f0 = ff(k);
end

% measure DUT response to sine signal and determine Fouries spectrum:
[L,f,f0,L0,unit,enbw] = mataa_measure_sine_distortion (f0,T,fs,latency,cal,amplitude,unit,window,N_avg,T_settle);
if ~isempty(fLow)
	k = find (f >= fLow);
	f = f(k);
	L = L(k,:);
end
if ~isempty(fHigh)
	k = find (f <= fHigh);
	f = f(k);
	L = L(k,:);
end

% determine amplitudes and phase angles of harmonics:
i = 1;
while i <= N_h
	if i*f0 <= max(f)
		fHD(i) = i*f0;
		[u,j] = min(abs(f-fHD(i)));
		HD(:,i) = L(j,:);
		i = i+1;
	else
		i = N_h + 1;
	end
end

% determine THD (without noise):
kTHD = find (~isna(HD(1,:))); kTHD(1) = []; % index to the harmonics
if isempty (kTHD)
	warning ('mataa_measure_HD_noise: no harmonic lies within the frequency range of the analysis (f0 < fHigh < 2*f0, or above the Nyquist frequency). THD is not available (NA).');
	THD = NA;
else
	THD = sqrt(sum(HD(1,kTHD).^2))/HD(1,1);
end

% determine THD+N (spectrum without fundamental):

df = 50*(f(2)-f(1));
if df < 1
	df = 1;
elseif df > f0/2
	df = f0/2;
end
kn = find (f<f0-df | f>f0+df ); % index to "harmonics+noise" data (everything that is not close to the fundamental frequency)
THDN = sqrt ( sum(L(kn,1).^2) / enbw ) / HD(1,1); % / enbw: the amplitudes are scaled for sine tones, so a window spreads each tone (and the noise) over enbw bins (#105)
% RMS of L(:,1) without the contribution from the fundamental, normalised to the fundamental
% SEE: "Understand SINAD, ENOB, SNR, THD, THD + N, and SFDR so You Don't Get Lost in the Noise Floor" by Walt Kester)
% NOTE: Audio Precision uses different convention (normalise by total RMS of full spectrum, not the fundamental)


% normalise phase angles to the fundamental: convert from cosine to sine phases, then shift the time origin such that the fundamental phase is zero. This shifts harmonic k by k times the fundamental phase. Wrap to (-pi, pi].
theta = HD(2,:) + pi/2;
k = 1:columns (HD); % harmonic order (fHD(k) = k*f0)
HD(2,:) = angle (exp (1i * (theta - k*theta(1))));
