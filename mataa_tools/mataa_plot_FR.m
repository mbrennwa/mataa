function mataa_plot_FR (mag,phase,f,annote,fNorm,phaseUnwrap,unit_mag)

% function mataa_plot_FR (mag,phase,f,annote,fNorm,phaseUnwrap,unit_mag);
%
% DESCRIPTION:
% Plots frequency response magnitude, and phase (optional)
%
% INPUT:
% mag: magnitude of frequency response (in dB)
% phase (optional): phase of frequency response (in degrees). If you don't want to plot phase, but other optional arguments below are required, use phase = [].
% f: frequency coordinates of mag and phase (in Hz)
% annote (optional): text note to be added to the plot title. If you don't want to add a note, but other optional arguments below are required, use annote = ''.
% fNorm (optional): frequency to which the magnitude plot is normalised. If you don't want to normalise the plot, but other optional arguments below are required, use fNorm = [].
% phaseUnwrap (optional): if phaseUnwrap is not zero, the phase is unwrapped (so that discontinuities at +/- 180 deg. are avoided). Otherwise, phase is wrapped to +/- 180 deg.
% unit_mag (optional): dB unit of mag (e.g. 'dB-SPL @ 1 Vrms', 'dB-SPL', 'dB-V' or 'dB-V/V', as returned by mataa_IR_to_FR), shown in the axis label. Not shown if the plot is normalised (fNorm).
%
% EXAMPLES:
%   [h,t,unit] = mataa_IR_demo;
%   [mag,phase,f,unit_mag] = mataa_IR_to_FR(h,t,1/12,unit);
%   mataa_plot_FR(mag,[],f); % plain vanilla plot of magnitude vs. frequency (without phase)
%   mataa_plot_FR(mag,phase,f,'demo',[],0,unit_mag); % with phase, and the dB unit in the axis label
%   mataa_plot_FR(mag,[],f,'demo',1000); % plots magnitude with an annotation to the plot title and normalises mag by mag(f=1000).
%   mataa_plot_FR(mag,phase,f,'demo again',80,1); % plots magnitude and phase with an annotation to the plot title. Magnitude is normalised such that mag(f=80) = 0 dB, and phase is unwrapped.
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
% Copyright (C) 2006, 2007, 2008 Matthias S. Brennwald.
% Contact: mbrennwa@gmail.com
% Further information: https://mbrennwa.github.io/mataa
% SPDX-License-Identifier: GPL-3.0-or-later

if ~exist ('annote','var')
	annote = '';
end

if length (annote) > 0
	annote = sprintf (' (%s)',annote);
end

if ~exist('fNorm','var')
	fNorm = [];
end

if ~isempty(fNorm)
	mag = mag - interp1 (f,mag,fNorm,'linear','extrap');
	y1lab = sprintf('Magnitude (dB, rel. %g Hz)',fNorm);
else
	if ~exist('unit_mag','var') || isempty(unit_mag)
		y1lab = 'Magnitude (dB)';
	else
		y1lab = sprintf('Magnitude (%s)',unit_mag);
	end
end

if ~exist('phaseUnwrap','var')
	phaseUnwrap = 0;
end

annote = sprintf ('MATAA: frequency response%s',annote);

if phaseUnwrap
	phase = unwrap(phase/180*pi)/pi*180;
else
	phase = mod (phase+180,360)-180;
end

h = mataa_plot_two_logX (f,mag,phase,mataa_settings ('plotWindow_FR'),annote,'Frequency (Hz)',y1lab,'Phase (deg.)');

if ~isnan(h(2))
	if ~phaseUnwrap
		r = axis(h(2)); r([3,4]) = [-180 180]; axis(r);
		set (h(2),'ytick',[-180:90:180]);
	end
end
