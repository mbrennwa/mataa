function [mag_s, phase_s, f_s] = mataa_FR_smooth_erb (mag, phase, f, width_erb)

% function [mag_s, phase_s, f_s] = mataa_FR_smooth_erb (mag, phase, f, width_erb);
%
% DESCRIPTION:
% Smooth frequency response in ERB bands (frequency bands that match human auditory resolution).
% The magnitude (in dB) and the unwrapped phase are smoothed separately with a Gaussian window on the
% ERB-rate scale (like mataa_FR_smooth). The smoothed magnitude therefore does not depend on a delay
% (e.g. flight time) in the data.
%
% Uses Glasberg & Moore ERB-rate scale:
%   erbRate(f)  = 21.4 * log10(1 + 4.37e-3*f)
%   invErbRate  = (10^(erb/21.4)-1)/4.37e-3
%
% The arguments are in the same order as with mataa_FR_smooth (octave bands): mag, phase, f.
%
% INPUT:
% mag: magnitude (dB)
% phase: phase (degrees, may be wrapped)
% f: frequency vector (Hz), arbitrary spacing, must be > 0
% width_erb: smoothing width in ERB-rate units (typically 0.3...3)
%
% OUTPUT:
% mag_s: smoothed magnitude (dB), evaluated at the original f
% phase_s: smoothed phase (degrees, unwrapped), evaluated at the original f
% f_s: frequency values of mag_s and phase_s (the original f, as a column vector)
%
% EXAMPLE:
%   [h,t,unit] = mataa_IR_demo ('12PR320');
%   [mag,phase,f,unit_mag] = mataa_IR_to_FR (h,t,[],unit);
%   [mag_s,phase_s,f_s] = mataa_FR_smooth_erb (mag,phase,f,1); % 1 ERB
%   semilogx (f,mag,f_s,mag_s); xlabel ('Frequency (Hz)'); ylabel (unit_mag)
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
% Copyright (C) 2025 Matthias S. Brennwald.
% Contact: mbrennwa@gmail.com
% Further information: https://mbrennwa.github.io/mataa
% SPDX-License-Identifier: GPL-3.0-or-later

f_s = f(:);
if (width_erb <= 0)
	mag_s = mag(:); phase_s = phase(:); return;
end

erb_step  = 0.05;

% ---- input checks / reshape ----
f = f(:);
mag = mag(:);
phase = phase(:);

if any(f <= 0), error('mataa_FR_smooth_erb: all frequency values must be > 0 Hz.'); end
if ~(numel(f)==numel(mag) && numel(f)==numel(phase))
	error('mataa_FR_smooth_erb: f, mag, and phase must have the same length.');
end

% sort by frequency (important for interpolation)
[f, idx] = sort(f);
mag = mag(idx);
phase = phase(idx);

% ---- magnitude (dB) and unwrapped phase (rad) ----
% These are smoothed separately (like in mataa_FR_smooth), not as complex values: averaging complex
% values over a window that spans several turns of the phase (delay in the data, e.g. flight time)
% would make the average, and hence the smoothed magnitude, collapse towards zero.
ph_rad = unwrap (deg2rad (phase)); % continuous, so that averaging the phase makes sense
X = [mag, ph_rad]; % columns: magnitude, phase

% ---- Hz -> ERB-rate ----
erb = erb_rate(f);

% ---- uniform ERB grid ----
erb_min = erb(1);
erb_max = erb(end);
erb_g = (erb_min:erb_step:erb_max).';

% ---- interpolate onto ERB grid ----
X_g = interp1(erb, X, erb_g, 'linear', 'extrap');

% ---- ERB-domain smoothing (Gaussian) ----
% Gaussian sigma chosen so that FWHM = width_erb
% FWHM = 2*sqrt(2*ln(2)) * sigma  => sigma = FWHM / 2.3548
sigma = width_erb / 2.354820045;
% kernel support: +/- 4 sigma (enough for practical purposes)
half_width = max(1, ceil((4*sigma)/erb_step));
x = (-half_width:half_width).' * erb_step;
g = exp(-(x.^2)/(2*sigma^2));
g = g / sum(g);

% pad to reduce edge shrinkage
% (magnitude: repeat the end values; phase: point reflection about the end values, which keeps a
% linear phase (delay) linear up to the ends instead of flattening it)
n = size (X_g,1);
hw = min (half_width, n-1); % reflection needs enough points
X_pad = [repmat(X_g(1,:), half_width, 1); X_g; repmat(X_g(end,:), half_width, 1)];
X_pad(half_width-hw+1:half_width,2)             = 2*X_g(1,2)   - X_g(hw+1:-1:2,2);
X_pad(half_width+n+1:half_width+n+hw,2)         = 2*X_g(end,2) - X_g(end-1:-1:end-hw,2);
X_pad(1:half_width-hw,2) = X_pad(half_width-hw+1,2);
X_pad(half_width+n+hw+1:end,2) = X_pad(half_width+n+hw,2);
X_sm_g = zeros (size (X_g));
for k = 1:2
	c = conv (X_pad(:,k), g, 'same');
	X_sm_g(:,k) = c(half_width+1:end-half_width);
end

% ---- back to original f grid ----
X_s = interp1(erb_g, X_sm_g, erb, 'linear', 'extrap');
mag_s_sorted = X_s(:,1);
phase_s_sorted = X_s(:,2) * 180/pi; % degrees, continuous

% unsort to original order
inv_idx = zeros(size(idx));
inv_idx(idx) = 1:numel(idx);
mag_s = mag_s_sorted(inv_idx);
phase_s = phase_s_sorted(inv_idx);

% ---------- helpers ----------
function e = erb_rate(f)
e = 21.4 .* log10(1 + 4.37e-3 .* f);
