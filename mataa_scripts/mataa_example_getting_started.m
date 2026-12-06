% DESCRIPTION:
% Example from the 'Working with MATAA' page of the manual: analysis of a measured loudspeaker impulse response (mataa_IR_demo ('CAFMEH')). Loads the impulse response, gates it before the first room reflection, and plots the frequency response in dB-SPL @ 1 Vrms (and calculates it in dB-SPL at 2.83 V RMS), the step response and the energy-time curve. No audio hardware is needed. The manual includes the blocks between the % [name] and % [name-end] markers.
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
% Copyright (C) 2026 Matthias S. Brennwald.
% Contact: mbrennwa@gmail.com
% Further information: https://mbrennwa.github.io/mataa
% SPDX-License-Identifier: GPL-3.0-or-later

% [load]
[h,t,unit] = mataa_IR_demo ('CAFMEH');   % tweeter, on axis at 1 m, in Pa/V (sound pressure per volt of drive)
mataa_plot_IR (h,t,'CAFMEH, 1 m');
% [load-end]

% [gate]
[t_start,t_rise] = mataa_guess_IR_start (h,t);    % where the impulse begins
[h,t] = mataa_signal_crop (h,t,t_start,t_start+0.0035);   % 3.5 ms, before the first reflection
h = mataa_signal_window (h,'hann_half');          % fade out smoothly at the end
mataa_plot_IR (h,t,'gated');
% [gate-end]

% [response]
[mag,phase,f,unit_mag] = mataa_IR_to_FR (h,t,1/12,unit);   % in dB-SPL @ 1 Vrms, smoothed to 1/12 octave
mataa_plot_FR (mag,phase,f,'CAFMEH, gated',[],0,unit_mag);
% [response-end]

% [drive]
[mag283,~,f283,unit283] = mataa_IR_to_FR (h*2.83,t,1/12,'Pa');   % SPL at 2.83 V RMS drive: scale h by the drive level, the unit is then Pa (dB-SPL)
% [drive-end]

% [more]
s = mataa_IR_to_SR (h,t);           % step response
mataa_plot_SR (s,t,'CAFMEH');
[etc,t_etc] = mataa_IR_to_ETC (h,t);    % energy-time curve
mataa_plot_ETC_dB (etc,t_etc,'CAFMEH');
% [more-end]
