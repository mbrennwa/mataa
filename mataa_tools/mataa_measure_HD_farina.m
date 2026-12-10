function [hd, info] = mataa_measure_HD_farina (P, T, fs, N, tL, latency, cal, A, unit)

% function [hd, info] = mataa_measure_HD_farina (P, T, fs, N, tL, latency, cal, A, unit)
%
% DESCRIPTION:
% Measures the harmonic distortion (HD) of a DUT at the measured drive level using the "Farina method" (the fundamental and the harmonics are measured at the drive level of the test signal). This uses an exponential sine sweep (chirp) as a test signal. The sweep contains an integer number of octaves P and ends at the Nyquist frequency. Its length is close to T: it is adjusted so that the sweep starts and ends at phase zero.
% The REF input channel is not used. The responses are scaled to the RMS level of a sine whose peak is A. They belong to this drive level (see DRIVE LEVEL below). The unit of the levels is the unit of the DUT output (e.g. Pa, dB-SPL), not a ratio like Pa/V.
% The Farina times fix the spacing of the harmonics. That grid is slid across the impulse response to the position that best matches every harmonic together. Each harmonic is then cut out around its beginning: 4/fLo before it (fLo = fs/2^P), which keeps the ringing before the peak, and tL after it, unless the next harmonic arrives earlier. The piece is then windowed with a half-sine window and converted to the frequency domain.
%
% DRIVE LEVEL:
% hd(k).h is the windowed Farina deconvolution piece at the measured drive level (info.drive_rms). It is not an impulse response in the p = x * h sense (output = input convolved with h), and it is not a Hammerstein kernel either: in the generalized Hammerstein model p = h1 * x + h2 * x^2 + h3 * x^3 + ..., the odd orders (h3, h5, ...) also contribute to the fundamental, and harmonic k grows roughly as A^k with the drive amplitude A. The pieces can therefore not be scaled to another drive level. The levels in hd(k).mag and the percentages belong to the drive level of the measurement (e.g. dB-SPL at info.drive_rms V RMS).
% If the harmonics are small compared with the fundamental (low distortion, see hd(k).percent), hd(1).h / info.drive_rms approximates the linear impulse response in output/input units (e.g. Pa/V), as measured directly by mataa_measure_IR.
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
% T: desired sweep duration (seconds). The actual duration is slightly different (see DESCRIPTION and info.T).
% fs: sampling frequency
% N: number of harmonics included in the analysis, including the fundamental (N = 3: fundamental, 2nd and 3rd harmonic)
% tL: length kept after the beginning of each harmonic, including the fundamental (seconds). This is the arrival of the first reflection, counted from that beginning.
% latency (optional): see mataa_measure_signal_response
% cal (optional): see mataa_measure_signal_response
% A, unit (optional): amplitude and unit of test signal at DUT input (see mataa_measure_signal_response). Note that the 'unit' controls the amplitude of the analogue signal at the DUT input. Default: amplitude = 1, unit = 'FS' (digital full scale; 'digital' is a deprecated alias)
%
% OUTPUT:
% hd: vector of structs with measured data (per harmonic). hd(1) corresponds to the fundamental, hd(k) to the k-th harmonic, with k = 2...N.
%	hd(k).mag: magnitude data at the measured drive level (dB unit info.mag_unit)
%	hd(k).phase: phase data
%	hd(k).percent: percentage of harmonic amplitude relative to fundamental. This is NaN at frequencies below the lowest frequency of the fundamental (hd(1).f(1)), where the fundamental has no data to compare with (a few points at the low end, far outside the accurate range, see info.f_lo). Select the accurate range (info.f_lo to info.f_hi/k) before taking statistics (median and mean of the whole vector are NaN).
%	hd(k).f: frequency values for mag, phase and percent
%	hd(k).h: windowed Farina deconvolution piece at the measured drive level (see DRIVE LEVEL), after the half-sine window (unit info.h_unit)
%	hd(k).t: time values for the piece. t(1) is the first sample of the piece.
%	hd(k).t_start: beginning of this impulse (seconds, fundamental at time zero)
%	hd(k).t_ref: time from the first sample of the piece to t_start. The phase refers to t_start.
%	hd(k).tL_fit: false when the next harmonic arrived before tL
%	hd(k).t_pre_fit: false when less than 4/fLo was kept before the beginning
% info (optional): struct with data that are common to all harmonics:
%	info.drive_rms: RMS value of the test signal at the DUT input (A/sqrt(2))
%	info.drive_unit: unit of drive_rms: the unit of the test signal amplitude A (the 'unit' input, e.g. 'FS' or 'V')
%	info.mag_unit: dB unit of hd(k).mag (e.g. 'dB-SPL')
%	info.h_unit: unit of hd(k).h (e.g. 'Pa')
%	info.onset_found: false when the Farina grid could not be fitted and the calculated times were kept.
%	info.T: actual duration of the sweep (seconds)
%	info.f_lo, info.f_hi: frequency range of accurate results for the fundamental. For harmonic k the upper limit is f_hi/k.
% Note: earlier versions (mataa_measure_IR_HD) returned mag_unit, h_unit and onset_found in every element of hd, and no info. If only one output is requested, these data are not returned.
%
% EXAMPLE:
%   % Measure anechoic loudspeaker response (above 300 Hz) and harmonic distortions (2nd and 3rd) using P=8 octaves, T=3 s, fs=96 kHz, default latency, and 2.83 V zero-to-peak (2 V RMS) drive voltage:
%   [hd, info] = mataa_measure_HD_farina (8,3,96000,3,1/300,[],'GENERIC_ACOUSTIC_CHAIN.txt',2*sqrt(2),'V');
%   figure(1);
%   semilogx (hd(1).f,hd(1).mag,'k-;Fundamental;' , hd(2).f,hd(2).mag,'b-;2nd;' , hd(3).f,hd(3).mag,'r-;3rd;'); % plot absolute levels
%   xlim([300 20E3]); xlabel ('Frequency (Hz)');
%   ylabel (sprintf ('%s @ %g %s RMS', info.mag_unit, info.drive_rms, info.drive_unit));
%   figure(2);
%   loglog(hd(2).f,hd(2).percent,'-b;2nd;' , hd(3).f,hd(3).percent,'r-;3rd;') % plot levels relative to fundamental
%   xlim([300 20E3]); ylabel ('HD (%)'); xlabel ('Frequency (Hz)');
%
% SEE ALSO:
% mataa_measure_IR (linear impulse response in output/input units, independent of the drive level), mataa_plot_HD, mataa_measure_HD_noise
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
	error('mataa_measure_HD_farina: P must be an integer');
end
if P <= 1
	error('mataa_measure_HD_farina: P must be greater than 1 (first octave is used for fade in of test signal)');
end

if ~exist('A','var')
	A = 1; % use default value
end
if ~exist('unit','var')
	unit = 'FS';
end
unit = mataa_unit_FS_alias (unit); % 'digital' is deprecated (#119)

if (N - fix(N)) ~= 0
	error('mataa_measure_HD_farina: N must be an integer');
end
if N <= 0
	error('mataa_measure_HD_farina: N must be greater than 0');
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
	error(sprintf('mataa_measure_HD_farina: T is too short for P = %d octaves at fs = %g Hz. Need T >= %g s.', P, fs, 0.5 * log(2 ^ P) * 2 ^ (P + 1) / fs));
end
Ns = round(M * log(2 ^ P) * 2 ^ (P + 1));
disp(sprintf('mataa_measure_HD_farina: sweep length %g s (requested %g s).', Ns / fs, T));

% Harmonic arrival times. tN(1) = 0 is the fundamental. Harmonic k is at time -tN(k).
tN = Ns .* log(1:N) ./ (fs * log(2 ^ P));
t_next = Ns * log(N+1) / (fs * log(2 ^ P)); % harmonic N+1, not analysed
if N > 1
	for k = N:-1:2
		gap = tN(k) - tN(k-1);
		if tL >= gap
			Tmin = tL * log(2 ^ P) / log(k / (k-1));
			error(sprintf('mataa_measure_HD_farina: harmonic %d length tL (%g s) reaches harmonic %d (gap %g s). Need T > %g s, or a shorter tL, or fewer harmonics.', k, tL, k-1, gap, Tmin));
		end
	end
end

% Accurate band: after the one-octave fade-in, before the 1/24-octave fade-out.
fLo = fs / 2^P;
fHi = (fs/2) * 2^(-1/24);
disp('mataa_measure_HD_farina: accurate frequency range:');
disp(sprintf('  fundamental: %g Hz .. %g Hz', fLo, fHi));
for k = 2:N
	fHiK = fHi / k;
	disp(sprintf('  harmonic %d: %g Hz .. %g Hz', k, fLo, fHiK));
	if fHiK <= fLo
		warning(sprintf('mataa_measure_HD_farina: harmonic %d has no accurate frequency range.', k));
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
unit_in = unit; % unit of the test signal (DUT input)
[responseSignal, inputSignal, t, unit] = mataa_measure_signal_response(A*x, fs, latency, 1, mataa_settings('channel_DUT'), cal, unit);
if iscell (unit)
	unit = unit{1};
end

% Inverse filter
invfilter = flipud(x) .* ((2 ^ (P / Ns)) .^ (-n)) .* (P * log(2));
L = length (responseSignal);

% Convolve the response with the inverse filter to get the IR and the harmonics. mataa_convolve is circular: pad both to the length of the linear convolution (L + Ns), so an impulse response longer than the latency padding is not cut at the end of the record and wrapped around to its beginning (#130):
nconv = L + Ns;
h = mataa_convolve ([ responseSignal ; zeros(nconv-L,1) ], [ invfilter ; zeros(nconv-Ns-1,1) ]);
h = real(h); % discard imaginary part
% 2: restore the half-amplitude of a real sine.
% sqrt(0.5): peak -> RMS, matching mataa_measure_IR.
% https://www.diyaudio.com/community/threads/measurements-and-impulse-processing-the-farina-method-versus-the-h1-estimator-fft.445349/post-8416667
h = (2 / Ns) * sqrt(0.5) * h;
t = [0:length(h)-1]' ./ fs;

% Put the fundamental near time zero. The grid is then slid onto the impulses.
k = round(length(h)*0.45);
try
	t0 = mataa_guess_IR_start(h(k:end),t(k:end),[],0); % verbose = 0: no prompt in the middle of the measurement (#133)
catch
	% no well-shaped impulse found (e.g. no signal at the input: the impulse response is all zeros; or a low crest factor): use the largest sample; the grid is fitted below. No prompt: it would block the measurement.
	warning('mataa:HD_farina_no_impulse','mataa_measure_HD_farina: the impulse response does not look well-shaped (no signal at the audio input, or masked by noise?). Using the largest sample as the start of the impulse. Check the connections and the result (info.onset_found).');
	[~,ip] = max(abs(h(k:end)));
	t0 = t(k+ip-1);
end
t = t-t0; % set pulse of fundamental to t = 0

% separate the fundamental and harmonics, convert to frequency domain:
% Keep 4/fLo before each beginning: the band-limited impulse rings before its peak, down to fLo.
pieces = mataa_HD_farina_extract(h, t, tN, tL, 4 / fLo, t_next);
hd = [];
for k = 1:N
	u.h = pieces(k).h;
	u.t = pieces(k).t;
	u.t_start = pieces(k).t_start;
	u.t_ref = pieces(k).t_ref;
	u.tL_fit = pieces(k).tL_fit;
	u.t_pre_fit = pieces(k).t_pre_fit;

	[u.mag,u.phase,u.f,mag_unit] = mataa_IR_to_FR (u.h,u.t,[],unit); % convert to frequency domain
	u.phase = u.phase + 360 * u.f * pieces(k).t_ref; % first sample is t_ref before the beginning; refer the phase to the beginning
	% Unwrap again: before the correction the phase can turn by more than 180 degrees per bin (t_ref longer than half the piece), so the first unwrap may be wrong. The corrected phase is smooth.
	u.phase = unwrap((mod(u.phase + 180, 360) - 180) / 180 * pi) / pi * 180;
	kNyq = find (u.f < fs/2); % drop the bin at the Nyquist frequency (before the division by k: after it, f/k < fs/2 is always true for k > 1)
	u.f = u.f / k;
	u.mag = u.mag(kNyq);
	u.phase = u.phase(kNyq);
	u.f = u.f(kNyq);
	if k > 1
		ref = interp1 (hd(1).f,hd(1).mag,u.f);
		u.percent = 10.^((u.mag - ref)/20) * 100; % difference relative to fundamental, in percent
	else
		u.percent = repmat (100,size(u.f)); % set fundamental to 100%
	end
	hd = [ hd u ];
end

% data common to all harmonics:
info.drive_rms = A / sqrt(2);
info.drive_unit = unit_in; % unit of the test signal amplitude ('FS' or, e.g., 'V')
info.mag_unit = mag_unit;
info.h_unit = unit;
info.onset_found = pieces(1).onset_found;
info.T = Ns / fs;
info.f_lo = fLo;
info.f_hi = fHi;
