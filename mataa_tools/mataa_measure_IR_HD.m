function hi = mataa_measure_IR_HD (P, T, fs, N, tL, latency, cal, A, unit)

% function hi = mataa_measure_IR_HD (P, T, fs, N, tL, latency, cal, A, unit)
%
% DESCRIPTION:
% Measures the impulse response and the harmonic distortion products using the "Farina method". This uses an exponential sine sweep (chirp) as a test signal. The sweep contains an integer number of octaves P and ends at the Nyquist frequency. Its length is close to T: it is adjusted so that the sweep starts and ends at phase zero and ends exactly at fs/2. The actual length is printed. The impulse responses of the fundamental and harmonic distortion products are determined by convolving the DUT response with the inverse filter corresponding to the chirp signal. The magnitude spectrum ripple in the high-frequency extreme is minimised due to the sweep beginning and ending in phase zero. A Hanning fade-in is applied over the first octave and a Hanning fade-out over the last 1/24 octave. Fundamental and harmonic results are accurate only between these fades, from fs/2^P to (fs/2)*2^(-1/24). For harmonic k the upper limit is that frequency divided by k.
% The REF input channel is not used. The impulse response is scaled to the RMS level of a sine whose peak is A, matching mataa_measure_IR.
% The Farina times fix the spacing of the harmonics. That grid is slid across the impulse response to the position that best matches every harmonic together. Each harmonic is then cut out around its beginning: 4/fLo before it (fLo = fs/2^P), which keeps the ringing before the peak, and tL after it, unless the next harmonic arrives sooner. The part after the earlier harmonic has priority; if less than 4/fLo is left before a harmonic, a warning is shown and that harmonic is less accurate near fLo. A half-sine fade brings both ends of that piece to zero before the spectrum is calculated.
%
% REFERENCES:
% A. Farina, “Simultaneous Measurement of Impulse Response and Distortion with a Swept-Sine Technique”, presented at 108th AES Convention, Paris, France, Feb. 19-22, 2000. Paper 5093.
% Ian H. Chan: "Swept Sine Chirps for Measuring Impulse Response", Technical Note, Stanford Research Systems, Inc, 2010. Available at https://www.thinksrs.com/downloads/PDFs/ApplicationNotes/SR1_SweptSine.pdf
% K. Vetter, S. di Rosario: "ExpoChirpToolbox: a Pure Data implementation of ESS impulse response measurement", Rotterdam/London, July 2011. Available at https://web.archive.org/web/20160412183343/http://www.uni-weimar.de/medien/wiki/PDCON:Conference/Pure_Data_implementation_of_an_ESS-based_impulse_response_acoustic_measurement_tool. ExpoChirpToolbox page: https://www.katjaas.nl/expochirp/expochirp.html.
%
% NOTES:
% (1) The original code was contributed by estearg (github) on 24.12.2017+30.12.2017 and modified to better suit the MATAA way of code.
% (2) This code went through substantial changes and fixes (Aug 2019), because it was hard to use and gave wrong results. After substantial testing and comparison with discrete distortion testing, the distortion results now seem to be consistent with those obtained from conventional (discrete frequency) methods.
%
% INPUT:
% P: integer number of octaves in the sweep
% T: desired sweep duration (seconds). The actual duration is slightly different (see DESCRIPTION).
% fs: sampling frequency
% N: number of harmonics included in the analysis
% tL: length kept after the beginning of each harmonic, including the fundamental (seconds). This is the arrival of the first reflection, counted from that beginning.
% latency (optional): see mataa_measure_signal_response
% cal (optional): see mataa_measure_signal_response
% A, unit (optional): amplitude and unit of test signal at DUT input (see mataa_measure_signal_response). Note that the 'unit' controls the amplitude of the analogue signal at the DUT input. Default: amplitude = 1, unit = 'digital'
%
% OUTPUT:
% hi: vector of structs with measured data. hi(1) corresponds to the fundamental, h(k) to the k-th harmonic, with k = 2...N.
%	hi(k).mag: magnitude data
%	hi(k).phase: phase data
%	hi(k).mag_unit: unit of mag
%	hi(k).percent: percentage of harmonic amplitude relative to fundamental
%	hi(k).f: frequency values for mag, phase and percent
%	hi(k).h: impulse response data, after the half-sine window
%	hi(k).h_unit: unit of h
%	hi(k).t: time values for impulse response data. t(1) is the first sample of the piece.
%	hi(k).t_start: beginning of this impulse (seconds, fundamental at time zero)
%	hi(k).t_ref: time from the first sample of the piece to t_start. The phase refers to t_start.
%	hi(k).onset_found: false when the Farina grid could not be fitted and the calculated times were kept. Every harmonic carries the same value.
%	hi(k).tL_fit: false when the next harmonic arrived before tL
%	hi(k).t_pre_fit: false when less than 4/fLo was kept before the beginning
%
% EXAMPLE:
%   % Measure anechoic loudspeaker response (above 300 Hz) and harmonic distortions (2nd and 3rd) using P=8 octaves, T=3 s, fs=96 kHz, default latency, and 1 V (peak-to-zero) drive voltage:
%   h = mataa_measure_IR_HD (8,3,96000,3,1/300,[],'GENERIC_CHAIN_ACOUSTIC.txt',1,'V');
%   figure(1);
%   semilogx (h(1).f,h(1).mag,'k-;Fundamental;' , h(2).f,h(2).mag,'b-;2nd;' , h(3).f,h(3).mag,'r-;3rd;'); % plot absolute levels
%   xlim([300 20E3]); ylabel ('dB-SPL'); xlabel ('Frequency (Hz)');
%   figure(2);
%   loglog(h(2).f,h(2).percent,'-b;2nd;' , h(3).f,h(3).percent,'r-;3rd;') % plot levels relative to fundamental
%   xlim([300 20E3]); ylabel ('HD (%)'); xlabel ('Frequency (Hz)');
%
% SEE ALSO:
% Theory page 'The Farina method' of the manual: https://mataa.readthedocs.io/en/latest/theory/farina.html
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
% Copyright (C) 2017 Matthias S. Brennwald.
% Contact: mbrennwa@gmail.com
% Further information: https://mbrennwa.github.io/mataa
% SPDX-License-Identifier: GPL-3.0-or-later


% check input:
if (P - fix(P)) ~= 0
	error('mataa_measure_IR_HD: P must be an integer');
end
if P <= 1
	error('mataa_measure_IR_HD: P must be greater than 1 (first octave is used for fade in of test signal)');
end

if ~exist('A','var')
	A = 1; % use default value
end
if ~exist('unit','var')
	unit = 'digital';
end

if (N - fix(N)) ~= 0
	error('mataa_measure_IR_HD: N must be an integer');
end
if N <= 0
	error('mataa_measure_IR_HD: N must be greater than 0');
end

if ~exist ('latency','var')
	latency = [];
end
if ~exist ('cal','var')
	cal = [];
end

% Sweep length: M (integer) sets the start and end phase to zero. Ns follows from M, so the sweep ends exactly at fs/2:
% end frequency = M*P*ln(2)*2^P*fs/Ns = fs/2.
M = round(fs * T / (log(2 ^ P) * 2 ^ (P + 1)));
if M < 1
	error(sprintf('mataa_measure_IR_HD: T is too short for P = %d octaves at fs = %g Hz. Need T >= %g s.', P, fs, 0.5 * log(2 ^ P) * 2 ^ (P + 1) / fs));
end
Ns = round(M * log(2 ^ P) * 2 ^ (P + 1));
disp(sprintf('mataa_measure_IR_HD: sweep length %g s (requested %g s).', Ns / fs, T));

% Harmonic arrival times. tN(1) = 0 is the fundamental. Harmonic k is at time -tN(k).
tN = Ns .* log(1:N) ./ (fs * log(2 ^ P));
t_next = Ns * log(N+1) / (fs * log(2 ^ P)); % harmonic N+1, not analysed
if N > 1
	for k = N:-1:2
		gap = tN(k) - tN(k-1);
		if tL >= gap
			Tmin = tL * log(2 ^ P) / log(k / (k-1));
			error(sprintf('mataa_measure_IR_HD: harmonic %d length tL (%g s) reaches harmonic %d (gap %g s). Need T > %g s, or a shorter tL, or fewer harmonics.', k, tL, k-1, gap, Tmin));
		end
	end
end

% Accurate band: after the one-octave fade-in, before the 1/24-octave fade-out.
fLo = fs / 2^P;
fHi = (fs/2) * 2^(-1/24);
disp('mataa_measure_IR_HD: accurate frequency range:');
disp(sprintf('  fundamental: %g Hz .. %g Hz', fLo, fHi));
for k = 2:N
	fHiK = fHi / k;
	disp(sprintf('  harmonic %d: %g Hz .. %g Hz', k, fLo, fHiK));
	if fHiK <= fLo
		warning(sprintf('mataa_measure_IR_HD: harmonic %d has no accurate frequency range.', k));
	end
end

% Sweep samples:
n = [0:Ns]';

% Generate test signal (sweep):
x = sin(2 .* pi .* M .* exp(n .* log(2 ^ P) ./ Ns));

% 1 octave fade-in at beginning of test signal:
fadeinlen = floor(Ns / P);
window = flipud (mataa_signal_window (repmat(1,fadeinlen,1),'hann_half'));
window = postpad(window, length(x), 1);
x = x .* window;

% 1/24 octave fade-out at end of test signal:
fadeoutlen = floor(Ns / (24 * P));
window = mataa_signal_window (repmat(1,fadeoutlen,1),'hann_half');
window = prepad(window, length(x), 1);
x = x .* window;

% Measure sweep response:
[responseSignal, inputSignal, t, unit] = mataa_measure_signal_response(A*x, fs, latency, 1, mataa_settings('channel_DUT'), cal, unit);
if iscell (unit)
	unit = unit{1};
end

% Inverse filter
invfilter = flipud(x) .* ((2 ^ (P / Ns)) .^ (-n)) .* (P * log(2));
L = length (responseSignal);
invfilter = [ invfilter ; zeros(L-Ns-1,1) ]; % pad x with zeros to match the true length of the test signal (zero padding for latency)

% Convolve the response with the inverse filter to get the IR and the harmonics:
h = mataa_convolve (responseSignal,invfilter);
h = real(h); % discard imaginary part
% 2: restore the half-amplitude of a real sine.
% sqrt(0.5): peak -> RMS, matching mataa_measure_IR.
% https://www.diyaudio.com/community/threads/measurements-and-impulse-processing-the-farina-method-versus-the-h1-estimator-fft.445349/post-8416667
h = (2 / Ns) * sqrt(0.5) * h;
t = [0:length(h)-1]' ./ fs;

% Put the fundamental near time zero. The grid is then slid onto the impulses.
k = round(length(h)*0.45);
t0 = mataa_guess_IR_start(h(k:end),t(k:end));
t = t-t0; % set pulse of fundamental to t = 0

% separate the fundamental and harmonics, convert to frequency domain:
% Keep 4/fLo before each beginning: the band-limited impulse rings before its peak, down to fLo.
pieces = mataa_IR_HD_extract(h, t, tN, tL, 4 / fLo, t_next);
hi = [];
for k = 1:N
	u.h = pieces(k).h;
	u.t = pieces(k).t;
	u.h_unit = unit;
	u.t_start = pieces(k).t_start;
	u.t_ref = pieces(k).t_ref;
	u.onset_found = pieces(k).onset_found;
	u.tL_fit = pieces(k).tL_fit;
	u.t_pre_fit = pieces(k).t_pre_fit;

	[u.mag,u.phase,u.f,u.mag_unit] = mataa_IR_to_FR (u.h,u.t,[],u.h_unit); % convert to frequency domain
	u.phase = u.phase + 360 * u.f * pieces(k).t_ref; % first sample is t_ref before the beginning; refer the phase to the beginning
	% Unwrap again: before the correction the phase can turn by more than 180 degrees per bin (t_ref longer than half the piece), so the first unwrap may be wrong. The corrected phase is smooth.
	u.phase = unwrap((mod(u.phase + 180, 360) - 180) / 180 * pi) / pi * 180;
	u.f = u.f / k;
	kNyq = find (u.f < fs/2);
	u.mag = u.mag(kNyq);
	u.phase = u.phase(kNyq);
	u.f = u.f(kNyq);
	if k > 1
		ref = interp1 (hi(1).f,hi(1).mag,u.f);
		u.percent = 10.^((u.mag - ref)/20) * 100; % difference relative to fundamental, in percent
	else
		u.percent = repmat (100,size(u.f)); % set fundamental to 100%
	end
	hi = [ hi u ];
end
