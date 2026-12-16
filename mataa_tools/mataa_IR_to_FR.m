function [mag,phase,f,unit,f_min] = mataa_IR_to_FR (h,t,smooth_interval,unit,preproc)

% function [mag,phase,f,unit,f_min] = mataa_IR_to_FR (h,t,smooth_interval,unit,preproc);
%
% DESCRIPTION:
% Calculate frequency response (magnitude in dB and phase in degrees) of a system with impulse response h(t)
% h is the discrete-time impulse response (the response to one input sample of unit size; for impulse responses from mataa_measure_IR the unit is the ratio output/input, e.g. Pa/V). The frequency response is the discrete Fourier transform of h, without a factor of the sampling interval (see the theory page 'The impulse response and convolution' of the manual).
%
% The frequency values are spaced by 1/T, where T is the length of h. For a finer spacing df, pad h with zeros to the length 1/df before calling mataa_IR_to_FR: [h,t] = mataa_signal_pad_zeros (h,t,1/df). Zero padding interpolates the frequency response, but adds no information: the response below about 1/T of the measured (gated) impulse response is not determined by the measurement (see the theory page 'From impulse response to SPL curve' of the manual).
%
% With the optional argument preproc, the impulse response is gated, windowed and zero-padded in the same call, and the frequencies below f_min = 1/preproc.t_len, which are not covered by the gated impulse response, are removed.
%
% INPUT:
% h: impulse response (in Pa/V, V/V, FS/FS, etc., or the signal unit V, Pa, FS, etc.)
% t: time coordinates of samples in h (vector, in seconds) or sampling rate of h (scalar, in Hz). If h comes with time values (e.g. from mataa_measure_IR), use them: a sampling rate does not tell the time of the first sample, so the phase refers to the first sample, and a warning is given if the phase output is used.
% smooth_interval (optional): if specified, the frequency response is smoothed over the octave interval smooth_interval.
% unit (optional): unit of h, e.g. 'V' (Volt), 'Pa' (Pascal), 'FS' (digital full scale, values ranging from -1 to +1), or a ratio of units like 'Pa/V', 'V/V' or 'FS/FS'. Impulse responses measured with mataa_measure_IR are in the ratio of the output unit to the input unit (e.g. 'Pa/V' for a loudspeaker, 'V/V' for an electronic device). If no unit is given, unit = 'FS' is assumed.
% preproc (optional): struct with the following fields, to gate, window and zero-pad h before the Fourier transform. If preproc is not given or empty, h is used as it is.
%	preproc.t_pre, preproc.t_len, preproc.t_tail: gate and fades, see mataa_IR_window (the section t0-t_pre ... t0+t_len is kept, faded in over t_pre and faded out over the last t_tail)
%	preproc.window_shape (optional): window function of the fades, see mataa_IR_window (default: 'sin')
%	preproc.t0 (optional): start of the impulse response, see mataa_IR_window (default: determined with mataa_guess_IR_start)
%	preproc.df (optional): frequency spacing (Hz); the windowed section is padded with zeros to the length 1/df (see mataa_signal_pad_zeros). Default: no zero padding (spacing 1/(t_pre+t_len)).
%	The output contains only the frequencies f >= f_min = 1/t_len (t_len is the part of the gate after the start of the impulse response; if the gate is clipped to the end of the data, the clipped length is used). The fades shorten the effective length, so the data just above f_min are still affected by the gate. As for any h, the phase refers to the first sample of the gated section (t0-t_pre), or to t = 0 if the section starts before 0.
%
% OUTPUT:
% mag: magnitude of frequency response (in dB, RMS levels). The dB reference depends on the unit of h (see mataa_lin_to_dB):
%	input unit = 'V'   ---> output unit = 'dB-V'     // a sine wave with a RMS level of 1 V corresponds to 0 dB-V
%	input unit = 'Pa'  ---> output unit = 'dB-SPL'   // a sine wave with a RMS level of 20 uPa corresponds to 0 dB-SPL
%	input unit = 'FS'  ---> output unit = 'dB-FS'    // AES17: a sine wave with peaks at full scale (RMS level 0.707 FS) corresponds to 0 dB-FS
%	input unit = 'Pa/V' ---> output unit = 'dB-SPL @ 1 Vrms' // sound pressure level at a drive level of 1 V RMS (e.g. for a loudspeaker impulse response from mataa_measure_IR). To get the SPL at another drive level U (in V RMS), multiply h by U and use unit 'Pa': mataa_IR_to_FR (h*U,t,[],'Pa') gives dB-SPL at U V RMS.
%	input unit = 'V/V' ---> output unit = 'dB-V/V'  // gain in dB (e.g. for an electronic device)
%	other ratios of units 'X/Y' (e.g. 'FS/FS', 'Pa/FS') ---> output unit = 'dB-X/Y', reference 1; other single units 'X' ---> 'dB-X', reference 1 (see mataa_lin_to_dB)
%	unit with '???' or empty unit: error (no dB reference, see mataa_lin_to_dB)
% phase: phase of frequency response (in degrees). This is the TOTAL phase including the 'excess phase' due to (possible) time delay of h(h). phase is unwrapped (i.e. it is not limited to +/-180 degrees, and there are no discontinuities at +/- 180 deg.). The phase refers to the first sample of h. Exception: if t starts before 0 (e.g. impulse responses from mataa_measure_IR with loopback), the phase refers to t = 0. If t starts after 0 (e.g. flight time cut off), the time before the first sample is not included in the phase.
% f: frequency coordinates of mag and phase
% unit: unit of mag (see above). mataa_FR_to_IR accepts all of these units, to convert back to the impulse response.
% f_min: lowest frequency covered by the gated impulse response (Hz, 1/preproc.t_len, see above). f_min = 0 if preproc is not given (no frequencies removed).
%
% EXAMPLE:
%   [h,t,unit_h] = mataa_IR_demo ('12PR320'); % load demo IR (12PR320 woofer, unit Pa/V)
%   [mag,phase,f,unit_mag] = mataa_IR_to_FR(h,t,1/12,unit_h); % calculate magnitude(f) and phase(f), smoothed to 1/12 octave resolution
%   subplot (2,1,1); semilogx (f,mag); ylabel (sprintf('SPL (%s)',unit_mag)); % plot magnitude response (dB-SPL @ 1 Vrms)
%   [mag,phase,f,unit_mag] = mataa_IR_to_FR(h*2.83,t,1/12,'Pa'); % SPL at 2.83 V RMS drive (dB-SPL)
%   subplot (2,1,2); semilogx (f,phase); ylabel ('Phase (deg.)'); xlabel ('Frequency (Hz)'); % plot phase response
%   [hz,tz] = mataa_signal_pad_zeros (h,t,1/2); % pad with zeros to 0.5 s, for frequency values spaced by 2 Hz (interpolated)
%   [mag,phase,f] = mataa_IR_to_FR(hz,tz,[],unit_h);
%   preproc.t_pre = 0.1E-3; preproc.t_len = 3.15E-3; preproc.t_tail = 2E-3; preproc.window_shape = 'hann'; preproc.df = 10; % gate of 3.15 ms (first reflection), half-Hann fade-out over the last 2 ms, padded to a 10 Hz spacing
%   [mag,phase,f,unit_mag,f_min] = mataa_IR_to_FR(h,t,[],unit_h,preproc); % SPL above f_min = 1/3.15 ms = 317 Hz
%
% SEE ALSO:
% mataa_signal_pad_zeros, mataa_IR_window
% Theory page 'From impulse response to SPL curve' of the manual: https://mataa.readthedocs.io/en/latest/theory/ir_to_spl.html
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
% Copyright (C) Matthias S. Brennwald.
% Contact: mbrennwa@gmail.com
% Further information: https://mbrennwa.github.io/mataa
% SPDX-License-Identifier: GPL-3.0-or-later

if ~exist ('unit','var')
	warning ("mataa_IR_to_FR: unit of input data not given. Assuming unit = 'FS' (digital full scale ranging from -1 to +1).")
	unit = 'FS';
end

if isscalar(t)
	if isargout (2) % the phase is used (not for [mag,~,f] = ...)
		warning ('mataa:phase_without_time', 'mataa_IR_to_FR: sampling rate given instead of time values. The phase refers to the first sample of h. If h has time values (e.g. from mataa_measure_IR), use them instead. To turn this warning off: warning (''off'', ''mataa:phase_without_time'').');
	end
	t = [0:1/t:(length(h)-1)/t];
end

% preprocessing: gate, window and zero padding (#50):
f_min = 0;
if exist ('preproc','var') && ~isempty (preproc)
	if ~isstruct (preproc) || ~isscalar (preproc)
		error ('mataa_IR_to_FR: preproc must be a struct (or empty).');
	end
	fn = fieldnames (preproc);
	known = {'t_pre','t_len','t_tail','window_shape','t0','df'};
	bad = fn(~ismember (fn, known));
	if ~isempty (bad)
		error ('mataa_IR_to_FR: unknown field preproc.%s (known fields: %s).', bad{1}, strjoin (known, ', '));
	end
	missing = setdiff ({'t_pre','t_len','t_tail'}, fn);
	if ~isempty (missing)
		error ('mataa_IR_to_FR: preproc.%s is missing (preproc needs t_pre, t_len and t_tail).', missing{1});
	end
	window_shape = []; if isfield (preproc,'window_shape'), window_shape = preproc.window_shape; end
	t_start = []; if isfield (preproc,'t0'), t_start = preproc.t0; end
	[h,t,t_start] = mataa_IR_window (h, t, preproc.t_pre, preproc.t_len, preproc.t_tail, window_shape, t_start);
	dt = (t(end)-t(1)) / (numel(t)-1);
	f_min = 1 / min (preproc.t_len, t(end)+dt-t_start); % length of the gate after the start of the impulse response (shorter if clipped to the data)
	if isfield (preproc,'df') && ~isempty (preproc.df)
		if ~isscalar (preproc.df) || ~(preproc.df > 0)
			error ('mataa_IR_to_FR: preproc.df must be a positive scalar.');
		end
		[h,t] = mataa_signal_pad_zeros (h, t, 1/preproc.df);
	end
end

h = h(:); % make sure h is column vector

%%% Don't do this (just consider what happens if h(1) = 1 and h(2:end) = 0):
%%% h = h - linspace(h(1),h(end),length(h))' + mean(h); % make sure s is periodic

[p,f] = mataa_realFT(h,t);

% Determine RMS levels:
%%% - p is only half of the full (symmetric) spectrum, therefore needs to be multiplied by 2 to get the full RMS level
%%% - Each frequency bin corresponds a sine/cosine AMPLITUDE, so RMS = 0.707 x AMPLITUDE
%%% p_rms = 2 * sqrt(0.5) * abs(p); THIS GIVES 3 dB too high results!!

p_rms = abs(p); % this gives correct levels

% NOTE: above normalisation was checked to be correct using the following tests to confirm that "p_rms = abs(p);" gives the correct normalisation / dB-levels:
% Test1:
% - measure slow sweep response from loopback connection at RTX-6001 analyser (gain = 1.0 = 0.0 dB). Determine RMS level at ADC input (RMS1)
% - measure impulse response and used mataa_IR_to_FR to determine frequency response (flat line).
% - Compare the level of the flat line (RMS2) with RMS1. RMS1 and RMS2 should be equal.
%
% Test2:
% - measure RMS signal of a bass loudspeaker (nearfield) playing a slow sweep from 110 Hz to 140 Hz (flat response), determine RMS level of DUT output (RMS1 = 96.29 dB-SPL)
% - Use mataa_IR_to_FR to determine SPL nearfield response from the nearfield impulse response of the same loudspeaker with no smoothing and long time-gate, determined mean SPL from 110 Hz to 140 Hz (RMS2 = 96.28 dB-SPL)
% - RMS1 and RMS2 are identical, so the above normalisation seems to be correct

% convert RMS levels to dB (dB reference of the unit, see mataa_lin_to_dB):
[mag, unit] = mataa_lin_to_dB (p_rms, unit, 'rms'); % error for an unknown unit


% unwrap the phase, and convert from radians to degrees
if t(1) < 0 % h has a part before t = 0 (e.g. mataa_measure_IR with loopback): refer the phase to t = 0, not to the first sample (#146)
	p = p .* exp (-2i*pi*f*t(1));
end
phase = unwrap(angle(p))/pi*180;

if f_min > 0 % preproc given: remove the frequencies below f_min, which are not covered by the gated impulse response
	k = find (f >= f_min*(1-1e-9));
	mag = mag(k); phase = phase(k); f = f(k);
end

if exist("smooth_interval","var")
	if ~isempty (smooth_interval)
		%%% THIS IS ANNOYING IF USED IN A LOOP: disp ('mataa_IR_to_FR: smoothing data...')
		[mag,phase,f] = mataa_FR_smooth(mag,phase,f,smooth_interval);
		%%% disp ('mataa_IR_to_FR: ...done.')
	end
end
