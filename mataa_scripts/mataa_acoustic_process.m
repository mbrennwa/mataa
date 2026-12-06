% DESCRIPTION:
% Use this script to process impulse response measurements from mataa_acoustic_measure.m
% (Calculate step response and SPL response, and save data to TMD and FRD files).
% The impulse response from mataa_acoustic_measure is in Pa/V (sound pressure per volt of drive), independent of the drive level of the measurement. The SPL response is then in dB-SPL @ 1 Vrms. To get the sound pressure at another drive level (e.g. 2.83 V-RMS), the script asks for the drive level and multiplies the impulse response by it (unit Pa, SPL response in dB-SPL).
% Data files from older versions of MATAA have a unit without '/' (Pa) and contain the RMS drive level of the measurement (U0rms). For these files, the drive level asked for replaces U0rms (h / U0rms * drive level). The script does not convert old files otherwise: you decide what the data are.
% The unit and the drive level are written to the comment lines of the exported TMD and FRD files.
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

% load data:
[fname,fpath] = uigetfile ('*.mat', 'Select MAT file with raw impulse response data');
X = load ([fpath fname]);
disp (sprintf('Loaded file %s%s.',fpath,fname))
if isfield(X,'U0');
	X.U0rms = X.U0; % convert field name from older version
end
if ~isfield(X,'sig');
	X.sig = 'sweep'; % add / convert from older version
end
if ~isfield(X,'Nrepeat');
	X.Nrepeat = 1; % add / convert from older version
end
if ~isfield(X,'info');
	X.info = ''; % add if missing (e.g., with "last measurement files")
end

% cut-off / time gate:
fc = input ('Lower cut-off frequency for SPL display (--> gate time) (Hz): ');
if isempty (fc)
	disp ('Time gating turned off, fc = [].')
else
	disp (sprintf('Time-domain gating / cut-off frequency fc = %g Hz',fc))
end

% Drive level (the impulse response is per volt of drive if the unit ends with '/V'):
per_volt = numel (X.unit) > 2 && strcmp (X.unit(end-1:end),'/V');
old_style = isempty (strfind (X.unit,'/')) && isfield (X,'U0rms'); % unit without '/' and drive level of the measurement known (file from older version)
drive_info = ''; % drive level text for the comment lines of the exported files
if per_volt
	disp (sprintf('The impulse response is in %s (per volt of drive), independent of the drive level of the measurement.',X.unit))
	u0 = input (sprintf('Drive level (RMS voltage) for the results (leave empty to keep %s, i.e. SPL at 1 V-RMS): ',X.unit));
	if isempty (u0)
		disp (sprintf('Drive level scaling turned off, results in %s.',X.unit))
	else
		disp (sprintf('Scaling impulse response to %g V-RMS drive level (unit %s).',u0,X.unit(1:end-2)))
		X.h = X.h * u0;
		X.unit = X.unit(1:end-2);
		drive_info = sprintf ('Drive level: %g V-RMS',u0);
	end
elseif old_style
	disp (sprintf('The impulse response is in %s, for a drive level of %g V-RMS (file from an older version of MATAA).',X.unit,X.U0rms))
	u0 = input ('Normalise impulse response to drive level (RMS voltage, leave empty to skip normalisation): ');
	if isempty (u0)
		disp ('Level normalisation turned off.')
		drive_info = sprintf ('Drive level: %g V-RMS',X.U0rms);
	else
		disp (sprintf('Normalising impulse response to %g V-RMS drive level.',u0))
		X.h = X.h / X.U0rms * u0;
		drive_info = sprintf ('Drive level: %g V-RMS',u0);
	end
else
	disp (sprintf('The impulse response is in %s. The drive level of the data is not known, so no scaling to a drive level is possible.',X.unit))
end

% SPL smoothing / resolution:
res = input ('SPL response smoothing (octave-fraction, leave empty for no smoothing): ');
if res <= 0
	res = [];
end
if isempty(res)
	disp ('SPL response smoothing turned off, res = [].')
else
	disp (sprintf('SPL response smoothing 1/res = 1/%i octave',res))
end

% Plot colour:
col = input ('Plot colour (char: k, R, g, b, c, m, y): ','s');
col = tolower(col);
if isempty(cell2mat(strfind(col,{'k', 'r', 'g', 'b', 'c', 'm', 'y'})))
	col = 'r';
end
disp (sprintf('Plot color col = %s',col))
style = sprintf('%s-',col);


% Ready? Input ok?
input ('Ready? Press ENTER...');

% time gating, detrend:
if isempty(fc)
	[t_start,t_rise] = mataa_guess_IR_start (X.h,X.t);
	[h,t] = mataa_signal_crop (X.h,X.t,t_start-t_rise,X.t(end),false); % keep the time values of the measurement
	T = t(end)-t(1);
else
	[t_start,t_rise] = mataa_guess_IR_start (X.h,X.t);
	[h,t] = mataa_signal_crop (X.h,X.t,t_start-t_rise,t_start + 1/fc,false); % keep the time values of the measurement
	T = 1/fc;
end
h = detrend (h);

% step response:
[s,ts] = mataa_IR_to_SR (h,t);

% SPL response:
if isempty(res)
	[mag,phase,f,unit_mag] = mataa_IR_to_FR (h,X.fs,[],X.unit);
else
	[mag,phase,f,unit_mag] = mataa_IR_to_FR (h,X.fs,1/res,X.unit);
end


subplot (3,1,1)
plot ((t-t(1))*1000,h,style);
title ('Impulse response')
xlabel ('Time (ms)')
ylabel (sprintf ('Amplitude (%s)',X.unit)) % Pa/V for acoustic data (Pa for data scaled to a drive level)
axis (1000*[0,T]);
hold on

subplot (3,1,2)
plot ((ts-ts(1))*1000,s,style);
title ('Step response')
xlabel ('Time (ms)')
ylabel (sprintf ('Amplitude (%s)',X.unit))
axis (1000*[0,T]);
hold on

subplot (3,1,3)
semilogx(f,mag,style);
title ('Frequency response')
xlabel ('Frequency (Hz)')
ylabel (unit_mag) % dB-SPL @ 1 Vrms for acoustic data (dB-SPL for data scaled to a drive level)
axis ([1/T,f(end)]);
grid on
hold on

% Ask to save TMD file (impulse response):
x = input ('Do you want to export impulse response to TMD file (y/N)?','s');
if isempty(x)
	x = 'N';
end
if upper(x) == 'Y'
	[fn,fp] = uiputfile('*.TMD','Choose file to save impulse response data...');
	if ischar(fn)
		fn = fullfile (fp,fn);
		info = input ('Enter impulse response data description: ','s');
		mataa_export_TMD (t,h,{info; sprintf('Unit: %s',X.unit); drive_info},fn);
		disp (sprintf('Exported impulse response data to file %s.',fn));
	else
		disp ('File not saved.')
	end
end


% Ask to save TMD file (step response):
x = input ('Do you want to export step response to TMD file (y/N)?','s');
if isempty(x)
	x = 'N';
end
if upper(x) == 'Y'
	[fn,fp] = uiputfile('*.TMD','Choose file to save step response data...');
	if ischar(fn)
		fn = fullfile (fp,fn);
		info = input ('Enter step response data description: ','s');
		mataa_export_TMD (ts,s,{info; sprintf('Unit: %s',X.unit); drive_info},fn);
		disp (sprintf('Exported step response data to file %s.',fn));
	else
		disp ('File not saved.')
	end
end


% Ask to save FRD file (SPL response):
x = input ('Do you want to export SPL response to FRD file (y/N)?','s');
if isempty(x)
	x = 'N';
end
if upper(x) == 'Y'
	[fn,fp] = uiputfile('*.FRD','Choose file to save SPL response data...');
	if ischar(fn)
		fn = fullfile (fp,fn);
		info = input ('Enter SPL response data description: ','s');
		mataa_export_FRD (f,mag,phase,{info; sprintf('Magnitude unit: %s',unit_mag); drive_info},fn);
		disp (sprintf('Exported SPL response data to file %s.',fn));
	else
		disp ('File not saved.')
	end
end

% code template to save figure file;
% set(gcf,'PaperUnits','inches'); set(gcf,'PaperOrientation','portrait'); set(gcf,'PaperSize',[8,15]); set(gcf,'PaperPosition',[0,0,8,15]); print ('acoustic.png')
