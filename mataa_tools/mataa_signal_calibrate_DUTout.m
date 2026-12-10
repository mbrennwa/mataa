function [s_cal,t,s_cal_unit] = mataa_signal_calibrate_DUTout (s,t,cal,verbose)

% function [s_cal,t,s_cal_unit] = mataa_signal_calibrate_DUTout (s,t,cal,verbose)
%
% DESCRIPTION:
% This function calibrates the signal s(t) at the output of a DUT using the given calibration data (e.g., for a specific audio interface, microphone, sensor, etc), and it will also (try to) determine the unit of the calibrated data. In other words, this function "converts" the raw data recorded by the sound interface (ADC) to the physical signal seen by the sensor (e.g., by a measurement microphone). See illustration below.
%
% If the transfer function of the analytical chain (sensor, microphone, etc.) given in the cal data is specified using magnitude only (i.e, without phase information), the phase of the transfer function is calculated by assuming a minimum phase system (for example, if the transfer function of a measurement microphone is given by magnitude, it's phase is determined by assuming minimum phase). The DUT response signal is then compensated for the full transfer function taking into account both magnitude and phase. An explicitly given phase (transfer.phase) is in degrees.
%
% If s has more than one channel, different calibration information can be specified for the different channels.
%
% See also mataa_load_calibration and mataa_signal_calibrate_DUTin.
%
%   ILLUSTRATION (example with loudspeaker/DUT tested using a microphone):
%
%   MATAA / COMPUTER ----> DAC (+BUFFER) ---->    DUT     ---->   SENSOR  ---->  ADC (+PREAMP) ----> MATAA / COMPUTER
%    (dimensionless)      (dim.less -> V)      (V -> Pa)         (Pa -> V)      (V -> dim.less)      (dimensionless)
%
%       ===> unit of DUT output / sensor input signal (h_cal) is Pa
%
% INPUT:
% s: signal samples (unit: dimensionless data as obtained by ADC / soundcard). A row or column vector is one channel; a matrix has one channel per column.
% t: time coordinates of samples in s (vector, in seconds) or sampling rate of s (scalar, in samples per second)
% cal: name of calibration file (e.g., 'GENERIC_ACOUSTIC_CHAIN.txt') or calibration data (struct object as obtained from mataa_load_calibration). Without a SENSOR field, a sensor with 1 V/V is assumed (e.g., direct electrical measurement); without an ADC field, an ADC with 1 1/V. An ADC with an autoscaling function (sensitivity_autoscalefunction) is resolved with mataa_cal_autoscale. For calibration of more than one data channels, cal can be specified as a cell array, whereby each cell element is used for the corresponding data channel.
% verbose (optional): flag to control verbosity (bool, default: verbose = false)
%
% OUTPUT:
% s_cal: calibrated signal (column vector, or one column per channel)
% t: time coordinates of samples in s_cal (column vector)
% s_cal_unit: unit of s_cal (string, or cell array of strings with one unit per channel), i.e. the unit of the calibrated DUT output signal
%
% EXAMPLE:
% Feed a 1 kHz sine-wave signal to the DUT and measure the raw response signal without calibration; then calibrate raw data according to GENERIC_ELECTRONIC_CHAIN.txt cal file:
%   fs = 44100;
%   [s,t] = mataa_signal_generator ('sine',fs,0.2,1000);
%   [out,in,t,out_unit,in_unit] = mataa_measure_signal_response(s,fs,0.1,1,1);
%   [X,t_X,unit_X] = mataa_signal_calibrate_DUTin (in,t,'GENERIC_ELECTRONIC_CHAIN.txt'); % calibrate signal at DUT input / DAC(+BUFFER) output
%   [Y,t_Y,unit_Y] = mataa_signal_calibrate_DUTout (out,t,'GENERIC_ELECTRONIC_CHAIN.txt'); % calibrate signal at DUT out / ADC input
%   subplot (2,1,1); plot (t_X,X); ylabel (sprintf('Signal at DUT input (%s)',unit_X));
%   subplot (2,1,2); plot (t_Y,Y); ylabel (sprintf('Signal at DUT output (%s)',unit_Y));
%   xlabel ('Time (s)')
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
% Copyright (C) 2006, 2007, 2008, 2015 Matthias S. Brennwald.
% Contact: mbrennwa@gmail.com
% Further information: https://mbrennwa.github.io/mataa
% SPDX-License-Identifier: GPL-3.0-or-later

if ~exist ('verbose', 'var')
	verbose = false;
end

if isvector (s)
	s = s(:); % one channel (row or column vector)
end

if isscalar (t)
	t = [0:rows(s)-1]'/t;
end
t = t(:);

if ischar (cal) % name of calibration file instead of cal struct
	cal = mataa_load_calibration (cal);
end

if size (s,2) > 1 % s has more than one data channel
	s_cal = [];
	s_cal_unit = {};
	same_cal = ~iscell (cal); % use the same cal data for all channels
	if same_cal
		cal = {cal};
	end
	nCal = length (cal);
	for k = 1:size(s,2)
		if verbose
			disp (sprintf ("Calibrating channel %i...", k))
		end

		% check if cal data available for k-th channel:
		if nCal < k
			if ~same_cal
				warning (sprintf ("mataa_signal_calibrate_DUTout: no calibration data available for channel %i. Will use calibration data given for channel %i!", k, nCal));
			end
			kk = nCal;
		else
			kk = k;
		end
		[x,tt,u] = mataa_signal_calibrate_DUTout (s(:,k), t, cal{kk}, verbose);
		s_cal = [ s_cal x ];
		s_cal_unit{k} = u;
	end
	t = tt;

else
	if iscell (cal)
		cal = cal{1};
	end
	s_cal = s;

	% ADC with autoscaling function (not yet resolved, e.g. if cal is a file name):
	if isfield (cal, 'ADC') && isfield (cal.ADC, 'sensitivity_autoscalefunction') && ~isfield (cal.ADC, 'sensitivity')
		cal = mataa_cal_autoscale (cal);
	end

	if ~isfield (cal, 'SENSOR')
		if verbose
			disp ("No SENSOR calibration data available, assuming 1 V/V (direct electrical measurement).")
		end
		unit_SENSOR_sensitivity = 'V/V';
	else
		[s_cal,t,unit_SENSOR_sensitivity] = __calib (s_cal, t, cal.SENSOR, 'SENSOR', verbose);
	end

	if ~isfield (cal, 'ADC')
		if verbose
			disp ("No ADC calibration data available!")
		end
		unit_ADC_sensitivity = '1/V';
	else
		[s_cal,t,unit_ADC_sensitivity] = __calib (s_cal, t, cal.ADC, 'ADC', verbose);
	end

	% determine unit of DUT output signal:
	% DUT-unit = 1 / SENSOR-unit / ADC-unit
	u_SENS = strsplit (unit_SENSOR_sensitivity, "/");
	u_ADC = strsplit (unit_ADC_sensitivity, "/");
	if numel (u_SENS) < 2 || ~strcmp (u_SENS{1}, u_ADC{2})
		warning ('mataa_signal_calibrate_DUTout: units of SENSOR and ADC do not match! Cannot determine unit of DUT output...');
		s_cal_unit = '???';
	else
		s_cal_unit = u_SENS{2};
	end
end

% helper function for calibration of various units
function [h,t,su] = __calib (h,t,subcal,type,verbose)
h = h(:);

if verbose
	disp (sprintf ("Calibrating for %s '%s':", type, subcal.name))
end
if isfield (subcal, 'sensitivity_autoscalefunction') && ~isfield (subcal, 'sensitivity')
	error ("mataa_signal_calibrate_DUTout: the %s data has an autoscaling function, but no sensitivity (use mataa_cal_autoscale).", type)
end
if ~isfield (subcal, 'sensitivity') % don't know the sensitivity...
	switch toupper (type) % guess sensitivity value and unit
		case {'SENSOR'} % assume "loopback" / wire with sensitivity = 1 V / V (sensor output is the same as input)
			sv = 1;
			su = 'V/V';
		case 'ADC' % assume sensitivity = 1 per V
			sv = 1;
			su = '1/V';
		otherwise
			error (sprintf ("mataa_signal_calibrate_DUTout: device type '%s' unknown.", type))
	end
	if verbose
		disp (sprintf ("     sensitivity unknown! Assuming sensitivity = %g %s", sv, su))
	end
else
	sv = subcal.sensitivity;
	su = subcal.sensitivity_unit;
	if verbose
		disp (sprintf ("     sensitivity = %g %s.", sv, su))
	end
end

% compensate for sensitivity:
h = h / sv;

% check if units are as expected:
if strcmp (toupper (type), 'ADC') && ~strcmp (su, '1/V') % ADC sensitivity should be 1/V
	error (sprintf ("mataa_signal_calibrate_DUTout: ADC sensitivity must be given in 1/V, not '%s'.", su))
end

% compensate for transfer function (frequency response of SENSOR or ADC/aliasing filter):
if ~isfield (subcal, 'transfer')
	if verbose
		disp ("     transfer function unknown, assuming constant unity gain.")
	end
else
	if verbose
		disp (sprintf ("     compensating for transfer function (%i data points).", length (subcal.transfer.f)))
	end

	% non-negative frequencies of the DFT of h (f = 0 ... Nyquist):
	N = length (h);
	dt = (t(end)-t(1)) / (N-1);
	M = floor (N/2);
	f = (0:M)' / (N*dt);

	% interpolate device frequency response to frequency values f (keep end values outside the range of the cal data):
	[fc,ks] = sort (subcal.transfer.f(:)); % ascending frequencies (mataa_load_calibration sorts them, but a cal struct may be built by hand)
	fi = min (max (f, fc(1)), fc(end));
	gain = interp1 (fc, subcal.transfer.gain(ks)(:), fi);
	if isfield (subcal.transfer, 'phase') % phase given explicitly (degrees), unwrapped before interpolation
		phase = interp1 (fc, unwrap (subcal.transfer.phase(ks)(:)/180*pi), fi); % phase in radians
	else % calculate minimum phase of device on the full DFT grid
		phase = mataa_minimum_phase (gain, f, 1/dt)/180*pi; % phase in radians
	end

	% full complex spectrum of the device transfer function (the DC component of h is removed below):
	pp = 10.^(gain/20) .* exp(1i*phase);
	P = [ pp ; conj(flipud(pp(2:ceil(N/2)))) ];

	% deconvolve h from the transfer function:
	H = fft (h) ./ P;
	H(1) = 0; % remove DC
	h = real (ifft (H)); % h is real; the imaginary part is numerical noise (and the Nyquist component for even N)
	t = t(:);

	if verbose
		disp ('...done.');
	end
end
