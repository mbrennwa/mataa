% DESCRIPTION:
% Use this script for acoustic measurements of impulse response
% (step response and SPL response are also calculated and plotted on screen, but not saved to disk).
% The impulse response is measured in Pa/V (sound pressure per volt of drive) and does not depend on the amplitude of the test signal (U0rms). The SPL response is then shown in dB-SPL @ 1 Vrms. If a drive level is given (e.g. Udrive = 2.83 V-RMS), the SPL response is the sound pressure level at this drive level (dB-SPL). The step response and the raw data saved to file are always in Pa/V.
% The script asks for the measurement parameters and the calibration file(s). Parameters that are already set as variables in the workspace (e.g. fs, sig, T, U0rms, Udrive, loopback, calfile) are used without asking, so a repeated measurement asks only for the missing ones. Use 'clear' to be asked again.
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

% test signal
if ~exist('sig','var')
	sig = input ('Test signal: sine (S)weep, (M)aximum length sequence, (P)ink noise, (W)hite noise (S/m/p/w): ','s');
	sig = toupper(sig);
	switch sig
		case 'M'
			sig = 'MLS';
		case 'P'
			sig = 'pinknoise';
		case 'W'
			sig = 'whitenoise';
		otherwise
			sig = 'sweep';
	end
end
disp (sprintf('Test signal sig = %s',sig))

switch (sig)

		% MLS
	case 'MLS'
		if ~exist('nMLS','var')
			nMLS = input ('Number of MLS taps n (MLS length = 2^n-1 samples, leave empty for n = 16): ');
		end
		if isempty (nMLS)
			nMLS = 16;
		end
		disp (sprintf('Number of MLS taps n = %i',nMLS))
		s0 = mataa_signal_generator ('MLS',fs,0,nMLS); % MLS of length 2^n-1
		fH = fL = [];
		T = length(s0) / fs; % length of signal

		% sine sweep:
	otherwise
		if ~exist('T','var')
			T = input ('Test signal length (s, leave empty for T = 1 s): ');
		end
		if isempty (T)
			T = 1;
		end

		switch sig

			case 'sweep'
				if ~exist('fL','var')
					fL = input (sprintf ('Sine sweep start frequency (Hz, leave empty for fL = %g Hz): ', 1/T));
				end
				fL = max([1/T,fL]);
				disp (sprintf('Sine sweep start frequency fL = %g Hz',fL))

				if ~exist('fH','var')
					fH = input (sprintf ('Sine sweep end frequency (Hz, leave empty for fH = %g Hz): ', fs/2));
				end
				fH = min([fs/2,fH]);
				disp (sprintf('Sine sweep end frequency fH = %g Hz',fH))

				s0 = mataa_signal_generator ('sweep',fs,T,[fL fH]); % log-sweep from fL to fH



				% Pink noise:
			case 'pinknoise'
				s0 = mataa_signal_generator ('pink',fs,T); % pink noise sequence of length T

				% White noise:
			case 'whitenoise'
				s0 = mataa_signal_generator ('white',fs,T); % white noise sequence of length T

		end
end

if ~strcmp(sig,'sweep')
	fL = []; fH = [];
end

disp (sprintf('Test signal length T = %g s',T))

% Set RMS value of test signal:
if ~exist('U0rms','var')
	U0rms = [];
end
while isempty (U0rms) || U0rms <= 0 % no default: ask until a positive value is given
	U0rms = input ('Test signal amplitude (V-RMS): ');
end
disp (sprintf('Test signal amplitude U0rms = %g V-RMS',U0rms))
s0 = s0 * U0rms/sqrt(sum(s0.^2)/length(s0)); % normalise to desired RMS level


% Number of repeats for averaging:
if ~exist('Nrepeat','var')
	Nrepeat = input ('Number of repeats for averaging (leave empty for Nrepeat = 1): ');
end
if isempty (Nrepeat)
	Nrepeat = 1;
end
Nrepeat = round(Nrepeat);
if Nrepeat == 1
	disp ('Single measurement / no averaging, Nrepeat = 1.');
else
	disp (sprintf('Number of repeated measurements for averaging Nrepeat = %i',Nrepeat))
end

if ~exist('loopback','var')
	x = input ('Do you want to use loopback compensation (Y/n)?','s');
	if isempty(x)
		x = 'Y';
	end
	if upper(x) == 'Y'
		loopback = 1;
	else
		loopback = 0;
	end
end
% calibration files (a calfile variable that is already set is used without asking, e.g. calfile = 'extras/RTX6001_ELECTRONIC-AUTOSCALING_CHAIN_LEFT.txt'):
if ~exist('calfile','var')
	if loopback
		calfile = input ('Calibration file for the DUT channel (leave empty for GENERIC_ACOUSTIC_CHAIN.txt): ','s');
		if isempty (calfile)
			calfile = 'GENERIC_ACOUSTIC_CHAIN.txt';
		end
		x = input ('Calibration file for the REF channel (leave empty for GENERIC_ELECTRONIC_CHAIN.txt): ','s');
		if isempty (x)
			x = 'GENERIC_ELECTRONIC_CHAIN.txt';
		end
		calfile = {calfile x}; % in the order DUT, REF (as the channels in mataa_measure_IR)
	else
		calfile = input ('Calibration file (leave empty for GENERIC_ACOUSTIC_CHAIN.txt): ','s');
		if isempty (calfile)
			calfile = 'GENERIC_ACOUSTIC_CHAIN.txt';
		end
	end
end
if loopback
	if ~iscell (calfile)
		calfile = {calfile calfile}; % same file for DUT and REF
	end
	disp (sprintf('DUT --> channel %i, calibration file %s',mataa_settings('channel_DUT'),calfile{1}));
	disp (sprintf('REF --> channel %i, calibration file %s',mataa_settings('channel_REF'),calfile{2}));
else
	if iscell (calfile)
		calfile = calfile{1}; % e.g. from an earlier run with loopback: DUT file
	end
	disp (sprintf('DUT --> channel %i',mataa_settings('channel_DUT')));
	disp (sprintf('Calibration file = %s',calfile))
end

% cut-off / time gate:
if ~exist('fc','var')
	fc = input ('Lower cut-off frequency for SPL display (--> gate time) (Hz, leave empty for no gating): ');
end
if isempty (fc)
	disp ('Time gating turned off, fc = [].')
else
	disp (sprintf('Time-domain gating / cut-off frequency fc = %g Hz',fc))
end

% SPL smoothing / resolution:
if ~exist('res','var')
	res = input ('SPL response smoothing (octave-fraction, leave empty for no smoothing): ');
end
if res <= 0
	res = [];
end
if isempty(res)
	disp ('SPL response smoothing turned off, res = [].')
else
	disp (sprintf('SPL response smoothing 1/res = 1/%i octave',res))
end

% Drive level for the SPL plot (the impulse response is in Pa/V, independent of the test signal amplitude):
if ~exist('Udrive','var')
	Udrive = input ('Drive level for the SPL plot (V-RMS, leave empty for SPL at 1 V-RMS, i.e. unit Pa/V): ');
end
if isempty (Udrive)
	disp ('No drive level scaling, results per volt of drive (SPL at 1 V-RMS).')
else
	disp (sprintf('Drive level for the SPL plot Udrive = %g V-RMS',Udrive))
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


% Ready? Input ok?
input ('Ready to start? Press ENTER...');

% measure impulse response:
[h,t,unit] = mataa_measure_IR (s0,fs,Nrepeat,0.2,loopback,calfile,'V');

% time gating:
[t_start,t_rise] = mataa_guess_IR_start (h,fs);
if isempty(fc)
	[hh,th] = mataa_signal_crop (h,fs,t_start-t_rise,t(end));
else
	[hh,th] = mataa_signal_crop (h,fs,t_start-t_rise,t_start + 1/fc);
end
hh = detrend (hh);

% scale to the drive level for the SPL response (h is per volt of drive if the unit ends with '/V'). The step response stays per volt:
spl_scale = 1;
unit_spl = unit;
if ~isempty (Udrive)
	if numel (unit) > 2 && strcmp (unit(end-1:end),'/V')
		spl_scale = Udrive;
		unit_spl = unit(1:end-2);
	else
		warning ('mataa_acoustic_measure: unit %s is not per volt, the drive level is not applied.',unit);
	end
end

% step response:
[s,ts] = mataa_IR_to_SR (hh,th);

% SPL response:
if isempty(res)
	[mag,phase,f,unit_mag] = mataa_IR_to_FR (hh*spl_scale,fs,[],unit_spl);
else
	[mag,phase,f,unit_mag] = mataa_IR_to_FR (hh*spl_scale,fs,1/res,unit_spl);
end


figure(1)
plot (ts,s,style);
title ('Step response')
ylabel (sprintf ('Amplitude (%s)',unit))
hold on

figure(2)
semilogx (f,mag,style)
% axis ([fL fH -30 5])
grid on
title ('SPL response')
xlabel ('Frequency (Hz)')
ylabel (sprintf ('SPL (%s)',unit_mag))
hold on

% always save to "LastMeasurementIMPULSERESPONSE.mat" (in the current folder; mataa_acoustic_measure and mataa_electronic_measure use the same file):
save ('-V7','LastMeasurementIMPULSERESPONSE.mat','h','t','unit','fL','fH','fs','T','calfile','loopback','U0rms','sig','Nrepeat');

% Ask to save file:
x = input ('Do you want to save raw data (impulse response) to a file (y/N)?','s');
if isempty(x)
	x = 'N';
end
if upper(x) == 'Y'
	[fn,fp] = uiputfile('*.mat','Choose file to save raw data...');
	if ischar(fn)
		info = input ('Enter data description: ','s');
		save ('-V7',[fp fn],'h','t','unit','fL','fH','fs','T','calfile','loopback','U0rms','sig','Nrepeat','info');
		disp (sprintf('Saved impulse response data to file %s.',[fp fn]));
	else
		disp ('File not saved.')
	end
end
