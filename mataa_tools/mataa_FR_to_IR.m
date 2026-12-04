function [h,t,unit] = mataa_FR_to_IR (mag,phase,f,unit_mag,N)

% function [h,t,unit] = mataa_FR_to_IR (mag,phase,f,unit_mag,N);
%
% DESCRIPTION:
% Calculate the impulse response h(t) of a system with frequency response mag(f) (in dB) and phase(f) (in degrees). This is the inverse of mataa_IR_to_FR.
%
% If f is not a regular grid starting at f = 0, mag and phase are resampled to a regular grid with the mean frequency step (with a warning). The phase is unwrapped before resampling. If f = 0 is missing, mag = -Inf dB is assumed at f = 0, and the magnitude between f = 0 and the lowest given frequency is interpolated linearly in natural units (a gentle roll-off towards f = 0, not a brick-wall cut that would make the impulse response ring); the phase is extrapolated linearly.
%
% INPUT:
% mag: magnitude (in dB-SPL, dB-V, dB-FS)
% phase: phase (in deg.)
% f: frequency coordinates of mag and phase data (vector, in Hz)
% unit_mag (optional): unit of mag. If no unit is given, unit = 'dB-FS' is assumed.
%	Known units (the units returned by mataa_IR_to_FR, with or without '(rms)'):
%	unit_mag = 'dB-V' or 'dB-V(rms)' (voltage)
%	unit_mag = 'dB-SPL' or 'dB-SPL(rms)' (sound pressure level)
%	unit_mag = 'dB-FS' or 'dB-FS(rms)' (FS = digital Full Scale)
% N (optional): number of samples of h. With the frequencies f = 0 ... f(end) on a regular grid (Nf values), N can be 2*(Nf-1) or 2*(Nf-1)+1. If N is not given, N is guessed from the spectrum: an odd N is chosen only if the imaginary part at the highest frequency is not zero. This guess is wrong for odd N if the spectrum at the highest frequency is real (e.g., a band-limited signal), so give N if it is known (e.g., the length of the impulse response that was used with mataa_IR_to_FR).
%
% OUTPUT:
% h: impulse response (in units corresponding to unit_mag, see also mataa_IR_to_FR)
% t: time (in seconds).
% unit: unit of h (see mataa_IR_to_FR)
%
% EXAMPLE:
% * Impulse response -> frequency response -> impulse response, with the original length (h2 = h without the mean, because mataa_IR_to_FR leaves out f = 0):
%   h = [ 0 ; 1 ; 0.5 ; 0.2 ; 0 ];
%   [mag,phase,f,unit] = mataa_IR_to_FR (h,48000,[],'V');
%   [h2,t2] = mataa_FR_to_IR (mag,phase,f,unit,length(h));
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

if ~exist ('unit_mag','var')
	warning ("mataa_FR_to_IR: unit of input data not given. Assuming unit_mag = 'dB-FS' (FS = digital full scale ranging from -1 to +1).")
	unit_mag = 'dB-FS';
end
if ~exist ('N','var')
	N = [];
end


f = f(:); mag = mag(:); phase = phase(:);

% unwrap the phase (degrees) before any resampling, so that interpolation does not run across the jumps of a wrapped phase:
phase = unwrap (phase/180*pi)/pi*180;


% Check for missing DC component:
no_DC = f(1) > 0;
if no_DC
	warning ('mataa_FR_to_IR: DC component is missing. Assuming mag = -Inf dB at DC...');
	f = [ 0 ; f ];
	mag = [ -1/eps ; mag ]; % use proper numeric value so the code below does not explode
	phase = [ 0 ; phase ];
end


% check f spacing, resample if necessary:
df = mean(diff(f)); % mean f step
sf = std(diff(f)); % standard deviation of f steps
if abs(df/f(2)-1) > 0.0001 || sf/df > 0.0001
	[mag, phase, f] = resample_grid(mag, phase, f, df, no_DC);
end


% convert phase from degrees to radians:
phase = phase/180*pi;


% convert mag from dB(RMS) to natural scale:
mag = 10.^(mag/20);


% determine RMS reference level of mag, depending on unit_mag (the units returned by mataa_IR_to_FR end with '(rms)'):
switch regexprep (unit_mag, '\(rms\)$', '')
	case 'dB-SPL'
		% convert to Pa(rms):
		mag_ref = 20E-6; % reference sound pressure level (RMS)
		unit = 'Pa';

	case 'dB-V'
		% convert to V(rms):
		mag_ref = 1.0; % reference voltage (RMS)
		unit  = 'V';

	case 'dB-FS'
		% convert to FS(rms):
		mag_ref = sqrt(0.5); % reference = sine wave with full amplitude in FS range, RMS level = sqrt(1/2) x FULL-AMPLITUDE
		unit  = 'FS';

	otherwise
		warning (sprintf("mataa_FR_to_IR: unknown unit '%s', mag reference level is undefined!",unit_mag))
		mag_ref = 1.0; % do not change RMS level
		unit = '???';
end

% apply unit conversion using reference level:
mag = mag_ref * mag; % [mag] = unit


% complex spectrum (positive half, including f=0 / DC), same phase convention as mataa_IR_to_FR:
H = mag .* exp(1i*phase);


% convert S(f) from frequency domain to time domain h(t):
[h,t] = mataa_realIFT0 (H,f,N);


function [mag, phase, f] = resample_grid (mag, phase, f, df, no_DC)
% resample mag and phase to a regular frequency grid with step df.
% If no_DC, the first value is the DC placeholder (-Inf dB, not data). Between f = 0 and the lowest data frequency, the magnitude is interpolated linearly in natural units (not in dB) from 0 at f = 0 to the lowest data value. Interpolating in dB from the placeholder would set all these bins to (almost) zero, i.e. a brick-wall cut at the lowest data frequency, which makes the impulse response ring.
warning('mataa_FR_to_IR: irregular f grid! Resampling data to regular frequency values...');
ff = [0:df:f(end)]';
k = 1 + no_DC; % first data point
mag_new = interp1 (f(k:end), mag(k:end), ff, 'linear', mag(k)); % in dB within the data range (the highest frequency is f(end) = max(ff), no extrapolation needed there)
phase_new = interp1 (f(k:end), phase(k:end), ff, 'linear', 'extrap');
if no_DC
	i = find (ff < f(k)); % f = 0 and the bins below the lowest data frequency
	a = 10^(mag(k)/20) * ff(i) / f(k); % linear in natural units, 0 at f = 0
	mag_new(i) = 20*log10 (a);
	mag_new(1) = mag(1); % placeholder at f = 0 (finite value instead of -Inf)
	phase_new(1) = phase(1);
end
mag = mag_new; phase = phase_new; f = ff;
