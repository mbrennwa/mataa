function [s_cal,t,s_cal_unit] = mataa_signal_calibrate_DUTin (s,t,cal,verbose)

% function [s_cal,t,s_cal_unit] = mataa_signal_calibrate_DUTin (s,t,cal,verbose)
%
% DESCRIPTION:
% This function calibrates the signal s(t) at the input of a DUT using the given DAC(+BUFFER) calibration data, and it will also (try to) determine the unit of the calibrated data. In other words, this function "converts" the raw data sent to the sound interface (DAC) to the physical signal at the DAC(+BUFFER) output as seen by the DUT. See illustration below.
%
% If s has more than one channel, different calibration information can be specified for the different channels.
%
% See also mataa_load_calibration and mataa_signal_calibrate_DUTout.
%
%   ILLUSTRATION (example with loudspeaker/DUT tested using a microphone):
%
%   MATAA / COMPUTER ----> DAC (+BUFFER) ---->    DUT     ---->   SENSOR  ---->  ADC (+PREAMP) ----> MATAA / COMPUTER
%    (dimensionless)      (dim.less -> V)      (V -> Pa)         (Pa -> V)      (V -> dim.less)      (dimensionless)
%
%       ===> unit of DUT output / sensor input signal (h_cal) is Pa
%
% INPUT:
% s: signal samples (unit: dimensionless data as sent to the DAC / soundcard). A row or column vector is one channel; a matrix has one channel per column.
% t: time coordinates of samples in s (vector, in seconds) or sampling rate of s (scalar, in samples per second)
% cal: name of calibration file or calibration data (struct object as obtained from mataa_load_calibration). cal struct must contain DAC field. A DAC with an autoscaling function (sensitivity_autoscalefunction) is resolved with mataa_cal_autoscale. For calibration of more than one data channels, cal can be specified as a cell array, whereby each cell element is used for the corresponding data channel.
% verbose (optional): flag to control verbosity (bool, default: verbose = false)
%
% OUTPUT:
% s_cal: calibrated signal (column vector, or one column per channel)
% t: time coordinates of samples in s_cal (column vector)
% s_cal_unit: unit of s_cal (string, or cell array of strings with one unit per channel), i.e. the unit of the calibrated DUT input signal
%
% EXAMPLE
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

if ~exist('verbose','var')
	verbose = false;
end

if isvector (s)
	s = s(:); % one channel (row or column vector)
end

if isscalar(t)
	t = [0:rows(s)-1]'/t;
end
t = t(:);

if ischar(cal) % name of calibration file instead of cal struct
	cal = mataa_load_calibration (cal);
end

if size(s,2) > 1 % s has more than one data channel
	s_cal = [];
	s_cal_unit = {};
	same_cal = ~iscell(cal); % use the same cal data for all channels
	if same_cal
		cal = {cal};
	end
	nCal = length(cal);
	for k = 1:size(s,2)
		if verbose
			disp (sprintf("Calibrating channel %i...",k))
		end

		% check if cal data available for k-th channel:
		if nCal < k
			if ~same_cal
				warning (sprintf("mataa_signal_calibrate_DUTin: no calibration data available for channel %i. Will use calibration data given for channel %i!",k,nCal));
			end
			kk = nCal;
		else
			kk = k;
		end
		[x,tt,u] = mataa_signal_calibrate_DUTin (s(:,k),t,cal{kk},verbose);
		s_cal = [ s_cal x ];
		s_cal_unit{k} = u;
	end
	t = tt;

else
	if iscell(cal)
		cal = cal{1};
	end

	if ~isfield(cal,'DAC')
		error ("mataa_signal_calibrate_DUTin: the cal data has no DAC data!");
	end

	% DAC with autoscaling function (not yet resolved, e.g. if cal is a file name):
	if isfield (cal.DAC, 'sensitivity_autoscalefunction') && ~isfield (cal.DAC, 'sensitivity')
		cal = mataa_cal_autoscale (cal);
	end
	if ~isfield (cal.DAC, 'sensitivity')
		error ('mataa_signal_calibrate_DUTin: the DAC data has no sensitivity.');
	end

	% determine DUT input voltage
	if verbose
		disp (sprintf("Determining DUT input signal from DAC '%s'...",cal.DAC.name))
		disp (sprintf("     sensitivity = %g %s.",cal.DAC.sensitivity,cal.DAC.sensitivity_unit));
	end
	s_cal = s * cal.DAC.sensitivity;
	s_cal_unit = cal.DAC.sensitivity_unit;

	if isfield (cal.DAC,'transfer')
		warning (sprintf("mataa_signal_calibrate_DUTin: compensation for frequency-dependent transfer function of DAC is not implemented. Ignoring transfer function of DAC '%s'!",cal.DAC.name));
	end

end
