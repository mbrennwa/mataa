% DESCRIPTION:
% Use this script for impedance measurements.
% The script asks for the measurement parameters and the calibration file. Parameters that are already set as variables in the workspace (e.g. fs, fL, fH, U0rms, R0, calfile) are used without asking, so a repeated measurement asks only for the missing ones. Use 'clear' to be asked again.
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
%
% Copyright (C) 2018 Matthias S. Brennwald.
% Contact: mbrennwa@gmail.com
% Further information: https://mbrennwa.github.io/mataa
% SPDX-License-Identifier: GPL-3.0-or-later



% sample rate:
if ~exist('fs','var')
	fs = input (sprintf ('Enter sampling rate (Hz, default = %g): ', mataa_audio_default_samplerate ()));
end
if isempty(fs)
	fs = mataa_audio_default_samplerate ();
end
disp (sprintf('Sampling rate fs = %g Hz',fs))

% sine sweep:
if ~exist('fL','var')
	fL = [];
end
while isempty (fL) || fL <= 0 % no default: ask until a positive value is given
	fL = input ('Sine sweep start frequency (Hz): ');
end
disp (sprintf('Sine sweep start frequency fL = %g Hz',fL))

if ~exist('fH','var')
	fH = input (sprintf ('Sine sweep end frequency (Hz, leave empty for fH = %g Hz): ', fs/2));
end
fH = min([fs/2,fH]);
disp (sprintf('Sine sweep end frequency fH = %g Hz',fH))

if ~exist('U0rms','var')
	U0rms = [];
end
while isempty (U0rms) || U0rms <= 0 % no default: ask until a positive value is given
	U0rms = input ('Sine sweep amplitude (V-RMS): ');
end
disp (sprintf('Sine sweep amplitude U0rms = %g V-RMS',U0rms))

% reference resistor:
if ~exist('R0','var')
	R0 = [];
end
while isempty (R0) || R0 <= 0 % no default: ask until a positive value is given
	R0 = input ('Enter reference resistor value (Ohm): ');
end
disp (sprintf('Reference resistor R0 = %g Ohm',R0))

% SPL smoothing / resolution:
if ~exist('res','var')
	res = input ('Impedance curve smoothing (octave-fraction, leave empty for no smoothing): ');
end
if isempty(res) || res <= 0
	disp ('No smoothing')
	res = 0; % mataa_measure_impedance: resolution = 0 turns smoothing off
else
	disp (sprintf('Impedance curve smoothing 1/res = 1/%i octave',res))
	res = 1/res;
end

% Plot colour:
if ~exist('col','var')
	col = input ('Plot colour (char: k, r, g, b, c, m, y, leave empty for r): ','s');
end
col = tolower (strtrim (col));
if ~any (strcmp (col, {'k', 'r', 'g', 'b', 'c', 'm', 'y'}))
	col = 'r';
end
disp (sprintf('Plot color col = %s',col))
style = sprintf('%s-',col);

% calibration file (used for the DUT and REF channels; a calfile variable that is already set is used without asking, e.g. calfile = 'GENERIC_ELECTRONIC_CHAIN.txt'):
if ~exist('calfile','var')
	calfile = input ('Calibration file (leave empty for GENERIC_ELECTRONIC_CHAIN.txt): ','s');
	if isempty (calfile)
		calfile = 'GENERIC_ELECTRONIC_CHAIN.txt';
	end
end
disp (sprintf('Calibration file = %s',calfile))

% Ready? Input ok?
input ('Ready to start? Press ENTER...');

% impedance measurement:
[Zmag,Zphase,f] = mataa_measure_impedance (fL,fH,R0,fs,res,calfile,U0rms*sqrt(2),'V');

% plot result:
semilogx (f,Zmag,style)


% always save to "LastMeasurementIMPEDANCE.mat" (in the current folder):
save ('-V7','LastMeasurementIMPEDANCE.mat','f','Zmag','Zphase','fL','fH','R0','fs','res','calfile','U0rms');

% Ask to save file:
x = input ('Do you want to save raw data (impedance magnitude and phase) to a file (y/N)?','s');
if isempty(x)
	x = 'N';
end
if upper(x) == 'Y'
	[fn,fp] = uiputfile('*.mat','Choose file to save raw data...');
	if ischar(fn)
		fn = fullfile (fp,fn);
		info = input ('Enter data description: ','s');
		save ('-V7',fn,'f','Zmag','Zphase','fL','fH','R0','fs','res','calfile','U0rms','info');
		disp (sprintf('Saved impedance data to file %s.',fn));
	else
		disp ('File not saved.')
	end
end
