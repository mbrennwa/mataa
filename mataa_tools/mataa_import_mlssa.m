function [mlsvec,mlsfs,stimulus_amp,mlsdf,info] = mataa_import_mlssa (File)

% function [mlsvec,mlsfs,stimulus_amp,mlsdf,info] = mataa_import_mlssa (File);
%
% DESCRIPTION:
% Reads a MLSSA .TIM or .FRQ file and extracts all data from it.
%
% INPUT:
% File (optional): should contain the filename, including path and extension (.TIM or .FRQ). If File is empty, a file dialog is presented.
%
% OUTPUT:
% mlsvec: the impulse response (for .TIM files) or the transfer function (for .FRQ files; containing nfft/2 + 1 complex values)
% mlsfs: the sampling frequency
% stimulus_amp: the stimulus amplitude used during the measurement
% mlsdf: the frequency increment (only for .FRQ files)
% info: struct with the auxiliary parameters of the MLSSA measurement setup (fftsize, window_type, sample_rate, filter_band, filter_gain, filter_gain_num, trigger_delay, trigger_type, stimulus_type, stimulus_period, stimulus_order, stimulus_amp, stimulus_on, acquire_size, acquire_algorithm, filter_type, printer_type, beeper_on, dc_couple, autorange_on, units_factor, units_label, db_reference, stim_units_factor, stim_units_label, ratio_mode, phase_units, equalize_on, stimulus_low, stimulus_high), and the comment and title (title only for .TIM files) of the file. See Comment 4.
%
% Comment 1:	The output parameter stimulus_amp might be needed to scale the impulse
%		response correctly. MLSSA does not scale the impulse versus the stimulus_amp
%		so that if different stimulus_amp have been used, the corresponding impulse
%		responses will display different amplitudes. The transfer functions (.FRQ)
%		are however scaled correctly.
%
% Comment 2:	The impulse response can be retrieved from the transfer function by inserting
%		the values for negative frequencies:
%		   [mlsvec,mlsfs,stimulus_amp,mlsdf] = mataa_import_mlssa ('TEST.FRQ');
%		   npoints = length(mlsvec);
%		   mlsvec = [mlsvec; conj(mlsvec( npoints-1:-1:2 ))];
%		   ir = real(ifft(mlsvec));	% ir should be a real quantity. Any remaining
%						% imaginary values will reflect numerical errors
%						% or an incorrect transfer function.
%		Note however that if a window was used before calculating the transfer function
%		the windowed impulse response will be extracted.
%
% Comment 3:	The MLSSA files contain a large number of auxiliary parameters that are returned in
%		the info struct. Refer to the appendix of the MLSSA manual for information about these
%		parameters, which are those in the setup of the MLSSA measurements. According to
%		the manual, this setup structure can be changed in future versions. This one is
%		valid for version 9.0.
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
% Copyright (C) 2007, 2008 Matthias S. Brennwald.
% Contact: mbrennwa@gmail.com
% Further information: https://mbrennwa.github.io/mataa
% SPDX-License-Identifier: GPL-3.0-or-later
%
% The program is based on code written by Peter Svensson (svensson[at]iet.ntnu.no) originally published at http://www.iet.ntnu.no/~svensson/readmls.m (no longer online). Peter Svensson explicitly agreed to provide his work for inclusion in MATAA.


if nargin == 0,
	File = [];
end

if isempty(File),
	[File,Filepath] = uigetfile('*.*','Please select the MLSSA file');
	if ~ischar(File),
		return
	else,
		File = [Filepath,File];
	end
end
[~,~,ext] = fileparts (File);
switch upper (ext)
	case '.TIM'
		filext = 'TIM';
	case '.FRQ'
		filext = 'FRQ';
	otherwise
		error ('mataa_import_mlssa: the file extension must be .TIM (time data) or .FRQ (frequency data): %s', File);
end

%--------------------------------------------------------------------------
% First the file is test opened with ieee-le. If it doesn't give the
% correct id_tag, try with ieee-be.

Machinetype = 'ieee-le';
fid = fopen(File,'r',Machinetype);
if fid == -1,
	error(['mataa_import_mlssa: the file ',File,' was not found'])
end

id_tag1 = fread(fid,1,'ushort');
id_tag2 = fread(fid,1,'ushort');

correcttype = 0;

if filext == 'TIM' & id_tag1 == 43981 % id_tag2 == 65535,
	correcttype = 1;
elseif filext == 'FRQ' & id_tag1 == 48350 & id_tag2 == 65535,
	correcttype = 1;
end

if correcttype == 0,
	fclose(fid);
	Machinetype = 'ieee-be';
	fid = fopen(File,'r',Machinetype);
	id_tag1 = fread(fid,1,'ushort');
	id_tag2 = fread(fid,1,'ushort');
	if filext == 'TIM' & id_tag1 == 52651 % id_tag2 == 65535,
		correcttype = 1;
	elseif filext == 'FRQ' & id_tag1 == 57020 & id_tag2 == 65535,
		correcttype = 1;
	end
end

%-------------------------------------------------------------------------------
% If correcttype has the value 1, we know that the file was successfully opened.

if correcttype == 1,
	if filext == 'TIM',
		acquisition_algorithm = fread(fid,1,'short');
		delta_time = fread(fid,1,'float');
		mlsfs = 1/delta_time*1000;
		data_length = fread(fid,1,'ulong');
		mlsvec = fread(fid,[data_length,1],'float');
		title = char(fread(fid,80,'uchar')).';
		mlsdf = NaN;
	elseif filext == 'FRQ',
		delta_frequency = fread(fid,1,'float');
		mlsdf = delta_frequency*1000;
		data_length = fread(fid,1,'ulong');
		nfft = 2*(data_length-1);
		F = fread(fid,data_length*2,'float');
		mlsvec = F(1:2:2*data_length) + j*F(2:2:2*data_length);
		acquisition_algorithm = NaN; title = '';
		mlsfs = nfft*mlsdf;
	end

	comment = char(fread(fid,60,'uchar')).';

	% Now, read the long struct containing all the auxiliary parameters.

	fftsize = fread(fid,1,'ulong');
	window_type = fread(fid,1,'short');
	sample_rate = fread(fid,1,'float');
	filter_band = fread(fid,1,'float');
	filter_gain = fread(fid,1,'float');
	filter_gain_num = fread(fid,1,'short');
	trigger_delay = fread(fid,1,'ulong');
	trigger_type = fread(fid,1,'short');
	stimulus_type = fread(fid,1,'short');
	stimulus_period = fread(fid,1,'ulong');
	stimulus_order = fread(fid,1,'short');
	stimulus_amp = fread(fid,1,'float');
	stimulus_on = fread(fid,1,'short');
	acquire_size = fread(fid,1,'ulong');
	acquire_algorithm = fread(fid,1,'short');
	filter_type = fread(fid,1,'short');
	printer_type = fread(fid,1,'short');
	beeper_on = fread(fid,1,'short');
	dc_couple = fread(fid,1,'short');
	autorange_on = fread(fid,1,'short');
	units_factor = fread(fid,1,'float');
	units_label = char(fread(fid,11,'uchar'));
	db_reference = fread(fid,1,'float');
	stim_units_factor = fread(fid,1,'float');
	stim_units_label = char(fread(fid,11,'uchar'));
	ratio_mode = fread(fid,1,'short');
	phase_units = fread(fid,1,'short');
	equalize_on = fread(fid,1,'short');
	stimulus_low = fread(fid,1,'ulong');
	stimulus_high = fread(fid,1,'ulong');
	fclose(fid);

	% auxiliary parameters (text fields as row vectors without the trailing zero bytes):
	info = struct ();
	info.fftsize = fftsize;
	info.window_type = window_type;
	info.sample_rate = sample_rate;
	info.filter_band = filter_band;
	info.filter_gain = filter_gain;
	info.filter_gain_num = filter_gain_num;
	info.trigger_delay = trigger_delay;
	info.trigger_type = trigger_type;
	info.stimulus_type = stimulus_type;
	info.stimulus_period = stimulus_period;
	info.stimulus_order = stimulus_order;
	info.stimulus_amp = stimulus_amp;
	info.stimulus_on = stimulus_on;
	info.acquire_size = acquire_size;
	info.acquire_algorithm = acquire_algorithm;
	info.filter_type = filter_type;
	info.printer_type = printer_type;
	info.beeper_on = beeper_on;
	info.dc_couple = dc_couple;
	info.autorange_on = autorange_on;
	info.units_factor = units_factor;
	info.units_label = __text (units_label);
	info.db_reference = db_reference;
	info.stim_units_factor = stim_units_factor;
	info.stim_units_label = __text (stim_units_label);
	info.ratio_mode = ratio_mode;
	info.phase_units = phase_units;
	info.equalize_on = equalize_on;
	info.stimulus_low = stimulus_low;
	info.stimulus_high = stimulus_high;
	info.comment = __text (comment);
	info.title = __text (title);

else,	% The file couldn't be opened as expected
	fclose(fid);
	error('mataa_import_mlssa: the file was found but is not a valid MLSSA %s file.', filext)
end

function s = __text (c)
s = deblank (strrep (c(:)', char (0), ' '));
