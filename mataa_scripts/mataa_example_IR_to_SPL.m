% DESCRIPTION:
% Example for the theory page 'From impulse response to SPL curve' of the manual, which follows the article 'How Loudspeaker Impulse Responses Become Sound Pressure Level (SPL) Plots: The Good, the Bad, and the Ugly' (https://github.com/mbrennwa/how-impulse-responses-become-spl-plots). Uses the reflection-free impulse response of a 12PR320 woofer (mataa_IR_demo ('12PR320')): gates it as if the first room reflection arrived 3.15 ms after the direct sound, calculates the SPL curve of the gated part, applies a window, pads zeros, and compares the result with the reference from the full impulse response. No audio hardware is needed. The manual includes the blocks between the % [name] and % [name-end] markers.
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
[h0,t0,unit] = mataa_IR_demo ('12PR320');   % woofer, 1 m on axis, no reflections, in Pa/V
mataa_plot_IR (h0,t0,'12PR320',unit);
% [load-end]

% [gate]
t_start = 3.08E-3;   % start of the impulse (end of the flight time), read from the plot
T = 3.15E-3;         % first reflection 3.15 ms after the direct sound
[h,t] = mataa_signal_crop (h0,t0,t_start,t_start+T);   % gated impulse response
[mag,phase,f,unit_mag] = mataa_IR_to_FR (h,t,[],unit); % SPL in dB-SPL @ 1 Vrms, no smoothing
df = f(2) - f(1);    % frequency resolution, equal to f(1) and 1/T (about 317 Hz)
mataa_plot_FR (mag,phase,f,'gated',[],0,unit_mag);
% [gate-end]

% [window]
hw = mataa_signal_window (h,'hann_half',[],1/3);   % flat for the first third, then a half-cosine to zero
% [window-end]

% [zeropad]
[hwz,twz] = mataa_signal_pad_zeros (hw,t,0.1);           % pad zeros to 0.1 s
[mag_p,phase_p,f_p] = mataa_IR_to_FR (hwz,twz,[],unit);  % SPL on a 10 Hz grid
% [zeropad-end]

% [reference]
[h_ref,t_ref] = mataa_signal_crop (h0,t0,0,15.5E-3);     % first 15.5 ms of the reflection-free data
[mag_ref,phase_ref,f_ref] = mataa_IR_to_FR (h_ref,t_ref,[],unit);
semilogx (f_ref,mag_ref,'r-' , f,mag,'b.-' , f_p,mag_p,'k-');
xlim ([30 22E3]); ylim ([40 100]);
xlabel ('Frequency (Hz)'); ylabel (sprintf ('SPL (%s)',unit_mag));
legend ('reference (15.5 ms)','gated (3.15 ms)','windowed and zero-padded');
% [reference-end]

% [onecall]
preproc.t_pre = 0; preproc.t_len = T; preproc.t_tail = 2/3*T; preproc.t0 = t_start; % gate as above, fade-out over the last two thirds
preproc.window_shape = 'hann'; preproc.df = 10;                         % half-Hann fade-out, 10 Hz grid
[mag_g,phase_g,f_g,unit_g,f_min] = mataa_IR_to_FR (h0,t0,[],unit,preproc); % SPL from f_min = 1/T (about 317 Hz) upwards
% [onecall-end]
