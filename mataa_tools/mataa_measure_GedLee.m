function [Gm,tf] = mataa_measure_GedLee ( f0,T,fs,N_h,latency,cal,amplitude,unit,N_avg,do_plot)

% function [Gm,tf] = mataa_measure_GedLee ( f0,T,fs,N_h,latency,cal,amplitude,unit,N_avg,do_plot);
%
% DESCRIPTION:
% Measure the GedLee distortion metric. This is achieved by measuring the distortion harmonics from a sine signal to construct the transfer function of the system, which is analysed according to the GedLee metric to obtain "Gm".
%
% INPUT:
% f0, T, fs, N_h, latency, cal, N_avg: see mataa_measure_HD_noise
% amplitude, unit (optional): see mataa_measure_HD_noise. amplitude may be a vector of different amplitude values.
% do_plot (optional): flag (boolean) or figure number (positive integer). Use this to set plotting of the DUT output spectrum used to determine the transfer function for GedLee analysis. This is useful to check if the right number of harmonics (N_h) is used, or if the harmonics are lost in the noise floor With do_plot = true, the spectrum is plotted into the current figure (a figure is opened if there is none); with a figure number, it is plotted into that figure, and the figure that was current before is made current again at the end (default: do_plot = true).
%
% OUTPUT:
% Gm: GedLee metric
% tf: normalised transfer function (as used to determine Gm)
%
% REFERENCES:
% [1] "Weighting Up", Keith Howard
%
% EXAMPLES:
% (single amplitude):
%   [Gm,tf] = mataa_measure_GedLee (1000,0.3,44100,10,0.2);
%   plot (linspace(-1,1,length(tf)),tf);
%   xlabel ('Input (normalised)'); ylabel ('Output (normalised)'); title ('Transfer function')
%
% (range of amplitudes, calibrated):
%   ampl = logspace(-3,0,10)*5;
%   [Gm,tf] = mataa_measure_GedLee (1000,0.3,88200,10,0.2,'GENERIC_ACOUSTIC_CHAIN.txt',ampl,'V',3);
%   semilogx (ampl/sqrt(2),Gm)
%   xlabel ('Signal (V-RMS)'); ylabel ('Gm value')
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
if ~exist ('N_avg','var')
	N_avg = 1;
end

if ~exist ('do_plot','var')
	do_plot = true;
end
old_fig = [];
if ~islogical(do_plot) && do_plot > 0 % figure number
	if ~isempty (findobj ('type','figure'))
		old_fig = gcf ();
	end
	figure (do_plot);
end

% init Gm and tf
Gm = tf = [];
unit0 = unit;

% measure tf and Gm:
for i = 1:length(amplitude)

	% measure harmonic distortion spectrum:
	[HD,fHD,THD,THDN,L,fL,unit] = mataa_measure_HD_noise ( f0,T,fs,N_h,latency,cal,amplitude(i),unit0,'hann',[],[],N_avg );

	% amplitudes and phase angles (normalised to fundamental; mataa_measure_HD_noise returns the phases relative to the fundamental):
	ampli = HD(1,:) / HD(1,1);
	phase = HD(2,:);
	k = find (~isna(ampli));
	if length(k) < N_h
		N_h = length(k);
		warning (sprintf("mataa_measure_GedLee: specified harmonics extend beyond Nyquist frequency! Using N_h = %i...",N_h))
		ampli = ampli(k);
		phase = phase(k);
	end

	% plot spectrum to check harmonics:
	if do_plot
		semilogy(fL,L(:,1)/sqrt(2)) % RMS (L is zero-to-peak)
		title (sprintf('DUT output spectrum used for GedLee at %g %s-RMS',amplitude(i)/sqrt(2),unit0))
		xlabel ('Frequency (Hz)')
		ylabel (sprintf('Amplitude (%s-RMS)',unit))
		pause(0.1)
	end

	% determine transfer function:
	Nt = 5000;
	tt = [-round(Nt/4):round(Nt/4)]/Nt / f0;
	u_tf = repmat (0,size(tt)); % init transfer function
	for kh = 1:N_h % not i: i is the loop index of the amplitudes
		u_tf = u_tf + ampli(kh) * sin(2*pi*fHD(kh)*tt + phase(kh) );
	end
	xs = sin (2*pi*fHD(1)*tt + phase(1)); % x values (pure sine curve)
	xl = linspace (-1,1,length(tt)); % x values (linear)
	u_tf = interp1(xs,u_tf,xl,'linear','extrap'); % convert tf from tf(xs) to tf(xl)

	% calculate GedLee metric (Gm):
	dx = (xl(end)-xl(1)) / (length(xl)-1);
	u_Gm = sqrt( sum ( cos(xl(2:end-1)*pi/2).^2 .* (diff(diff(u_tf))/dx^2).^2 * dx ) );

	Gm = [ Gm ; u_Gm ];
	tf = [ tf ; u_tf ];

end

if ~isempty (old_fig)
	figure (old_fig)
end
