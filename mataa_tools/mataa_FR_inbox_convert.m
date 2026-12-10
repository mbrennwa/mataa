function [mag,unit_mag] = mataa_FR_inbox_convert (mag,f,Vb,r,unit_mag)

% function [mag,unit_mag] = mataa_FR_inbox_convert (mag,f,Vb,r,unit_mag);
%
% DESCRIPTION:
% Convert SPL frequency response measured inside a loudspeaker box to free-field SPL frequency response (2pi). The method follows the description by R.H. Small (see reference below), but does not implement the compensation of acoustic losses (expressed as QL in the Small paper). The microphone-in-box (MIB) technique is useful to determine the acoustic performance of a loudspeaker at low frequencies in the 2pi free field. The MIB technique works well for closed and vented boxes, no matter how many radiators there are. It is not suitable for transmission lines. If Vb is specified (optional), the code calculates the absolute free-field SPL response at distance r (default: r = 1 m). Otherwise the SPL curve is normalised to 0 dB-SPL at 100 Hz. Note that the method yields the 2pi free field SPL response, so it does not account for baffle edge diffraction of similar effects. Also note that the results are strictly only accurate for frequencies with wavelength that are considerably larger than the longest dimension of the loudspeaker box. However, it is often possible to stretch this limit a bit by experimenting with the microphone position within the box (positioning the microphone close to the geometric centre of the box often allows a somewhat higher upper frequency limit).
%
% SEE ALSO:
% - R.H. Small, “Simplified Loudspeaker Measurements at low Frequencies”, J. Audio Engineering Society, Vol. 20, pp. 28-33, 1972
% - https://audioxpress.com/article/measuring-loudspeaker-low-frequency-response
%
% INPUT:
% mag: SPL magnitude inside the box (in dB-SPL, or in dB-SPL @ 1 Vrms for impulse responses in Pa/V from mataa_measure_IR)
% f: frequency values corresponding to the mag data
% Vb (optional): box volume (in L)
% r (optional): distance used to calculate the free-field SPL level (in m, default: r = 1). Only used if Vb is given.
% unit_mag (optional): dB unit of mag, 'dB-SPL' (default) or 'dB-SPL @ 1 Vrms'. The conversion is linear, so the unit is carried through unchanged.
%
% OUTPUT:
% mag: free-field frequency response (magnitude in dB-SPL, or in dB-SPL @ 1 Vrms)
% unit_mag: dB unit of mag (same as the input).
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
% Copyright (C) 2019 Matthias S. Brennwald.
% Contact: mbrennwa@gmail.com
% Further information: https://mbrennwa.github.io/mataa
% SPDX-License-Identifier: GPL-3.0-or-later

% check input arguments: absolute SPL if Vb is given, otherwise normalise to 0 dB at 100 Hz
if numel (f) ~= numel (mag)
	error ('mataa_FR_inbox_convert: mag and f must have the same length.');
end
f = reshape (f, size (mag)); % a row and a column would give a matrix (#145)

if nargin < 3 || isempty (Vb)
	Vb = 1;
	f_norm = 100;
else
	f_norm = [];
	Vb = Vb/1000; % convert to m3
end
if nargin < 4 || isempty (r)
	r = 1;
end

% constants:
rho0  = 1.18;  % density of air at typical room temperature, at sea level (kg/m3)
c     = 343;   % speed of sound (m/s)

% angular frequency:
omega = 2*pi*f;

% convert in-box SPL from dB-SPL to Pa (or from dB-SPL @ 1 Vrms to Pa/V):
if nargin < 5 || isempty (unit_mag)
	unit_mag = 'dB-SPL';
end
[pB, u] = mataa_dB_to_lin (mag, unit_mag); % SPL in Pa (or Pa/V)
if ~any (strcmp (u, {'Pa', 'Pa/V'}))
	error (sprintf ('mataa_FR_inbox_convert: unit_mag must be ''dB-SPL'' or ''dB-SPL @ 1 Vrms'' (got ''%s'').', unit_mag));
end

% Evaluate R.H. Small eqns (1), (2), and (3)
C_AB = Vb/rho0/c^2; % Compliance of air in box, Small eqn (1)
U0   = pB.*omega*C_AB; % Output volume velocity, Small eqn (2)
pr   = rho0/2/pi/r * omega .* U0; % Free-field SPL at distance r, Small eqn (3)

% Convert pr to dB-SPL:
[mag, unit_mag] = mataa_lin_to_dB (pr, u); % free-field SPL in dB-SPL (or dB-SPL @ 1 Vrms)

% normalise SPL (optional):
if ~isempty(f_norm)
	mag = mag - interp1(f,mag,f_norm,"linear","extrap");
end
