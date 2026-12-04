function cal = mataa_load_calibration (calfile)

% function cal = mataa_load_calibration (calfile)
%
% DESCRIPTION:
% Load calibration data for test devices from calibration file.
%
% Rows of the transfer function table contain frequency (Hz), gain (dB, relative to the sensitivity), and optionally phase (degrees).
%
% The calibration file is searched for in this order:
%   1. calfile itself, if it is an absolute path (a leading ~ is expanded to the home directory)
%   2. relative to the current directory
%   3. relative to the MATAA calibration/ folder
%   4. on the Octave search path (see file_in_loadpath)
% Files named in FILE lines of a chain file are searched for relative to the folder of the chain file first, then as above (without the current directory). A chain file in your own folder can therefore link to device files in the same folder and to files shipped with MATAA. A FILE line can also name another chain file; its DAC, SENSOR and ADC data are then included. If the same device type (DAC, SENSOR or ADC) is given more than once, the last one is used, with a warning.
%
% INPUT:
% calfile: name of calibration file (e.g., "BEHRINGER_ECM8000_D1303397118_MICROPHONE.txt", "extras/MB_RTX_AUTOSCALING_LEFT.txt", or "/home/me/mycal/MY_CHAIN.txt")
%
% OUTPUT:
% cal: struct with calibration data. Transfer function data are in the 'transfer' field (f in Hz, gain in dB, phase in degrees).
%
% EXAMPLE:
% To load the (generic) calibration data for a Behringer ECM8000 microphone:
%   c = mataa_load_calibration ('BEHRINGER_ECM8000_D1303397118_MICROPHONE.txt');
% To load your own chain file from another folder:
%   c = mataa_load_calibration ('~/mycal/MY_CHAIN.txt');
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
% Copyright (C) 2015 Matthias S. Brennwald.
% Contact: mbrennwa@gmail.com
% Further information: https://mbrennwa.github.io/mataa
% SPDX-License-Identifier: GPL-3.0-or-later


calfile = __find_calfile (calfile, pwd ());

[fid,msg] = fopen (calfile,"rt");
if fid < 0
	error (sprintf("mataa_load_calibration: could not open calibration file '%s' (%s).",calfile,msg));
end
caldir = fileparts (calfile);

f = gain = phase = [];
lineNo = 0;

unwind_protect
	% read file and parse data:
	while (! feof (fid) )

		l = fgetl(fid);
		lineNo = lineNo + 1;

		%%% disp (sprintf("Line %i: %s",lineNo,l));

		% check comments:
		k = strfind (l,"%");
		if any(k)
			if k(1) == 1
				l = "";
			else
				l = l(1:k(1)-1);
			end
		end

		% remove trailing / leading white space:
		l = deblank (l);
		l = fliplr (deblank(fliplr(l)));

		% parse l
		if ~isempty(l)
			if strfind (l,"=") % parse keyword / value
				u = strsplit (l,"=");
				key = deblank(fliplr(deblank(fliplr(u{1}))));
				val = deblank(fliplr(deblank(fliplr(u{2}))));

				switch toupper(key)

					case "NAME"
						cal.name = val;

					case "TYPE"
						switch toupper(val)
							case "SENSOR"
								cal.type = "SENSOR";
							case "MICROPHONE"
								cal.type = "MICROPHONE";
							case "DAC"
								cal.type = "DAC";
							case "ADC"
								cal.type = "ADC";
							case {"CHAIN","FULLCHAIN"}
								cal.type = "CHAIN";
							otherwise
								warning (sprintf("mataa_load_calibration: unknown device type '%s.'",val))
								cal.type = "UNKNOWN";
						end % switch val

					case "SENSITIVITY"
						X = regexp (strtrim (val), '\s+', 'split');
						if length (X) < 2 || isnan (str2double (X{1}))
							error (sprintf ("mataa_load_calibration: cannot determine value / unit of sensitivity in line %i of %s.", lineNo, calfile));
						end
						cal.sensitivity = str2double (X{1});
						cal.sensitivity_unit = X{2};
						% check unit / value consistency later

					case "SENSITIVITY_AUTOSCALEFUNCTION"
						cal.sensitivity_autoscalefunction =  strtrim (val);

					case "FILE" % load data from another file
						u = mataa_load_calibration (__find_calfile (val, caldir));
						if ~isfield (u, 'type') % u is a chain (a chain struct has no type field): take all its devices
							devs = intersect ({'DAC', 'SENSOR', 'ADC'}, fieldnames (u))(:)'; % row, for the loop below
						else
							switch toupper(u.type)
								case "DAC"
									devs = {'DAC'};
								case "ADC"
									devs = {'ADC'};
								case {"SENSOR","MICROPHONE"}
									devs = {'SENSOR'};
								otherwise
									warning (sprintf("mataa_load_calibration: unknown device type '%s' in %s.",u.type,val))
									devs = {};
							end
						end
						if ~exist ('cal', 'var')
							cal = struct ();
						end
						for d = devs
							if isfield (cal, d{1})
								warning (sprintf ("mataa_load_calibration: %s data are given more than once in %s (line %i: %s). Using the last one.", d{1}, calfile, lineNo, val));
							end
							cal.(d{1}) = u.(d{1});
						end
						cal.type = "CHAIN";
						clear u devs

					otherwise
						error (sprintf("mataa_load_calibration: cannot parse unknown keyword '%s.'",key))

				end % switch key

			else % transfer function / gain in dB relative to absolute sensitivity value
				u = str2double (regexp (l, '\s+', 'split'));
				if length (u) < 2 || any (isnan (u))
					error (sprintf ("mataa_load_calibration: cannot parse transfer function data in line %i of %s.", lineNo, calfile));
				end
				f     = [ f    ; u(1) ];
				gain  = [ gain ; u(2) ];
				if length(u) > 2
					phase = [ phase ; u(3) ];
				end
			end
		end % isempty(l)

	end % while feof(fid)
unwind_protect_cleanup
	fclose (fid);
end

if ~isempty (phase) && numel (phase) ~= numel (f)
	error (sprintf ("mataa_load_calibration: phase must be given in all or none of the transfer function rows in %s.", calfile));
end

if ~isempty (f)
	cal.transfer.f    = f;
	cal.transfer.gain = gain;
	if ~isempty (phase)
		cal.transfer.phase = phase;
	end
	[cal.transfer.f,k] = sort (cal.transfer.f);
	cal.transfer.gain = cal.transfer.gain(k);
	if isfield (cal.transfer,'phase')
		cal.transfer.phase = cal.transfer.phase(k);
	end
end

if ~exist ('cal', 'var') || ~isfield (cal, 'type')
	error (sprintf ("mataa_load_calibration: no TYPE given in %s.", calfile));
end

% check sensitivity value / unit:
if isfield (cal,'sensitivity')
	switch toupper(cal.type)
		case {"SENSOR","MICROPHONE"}
			if strcmp(cal.sensitivity_unit,"mV/Pa")
				cal.sensitivity_unit = "V/Pa";
				cal.sensitivity = cal.sensitivity / 1000;
			end
			%    		if ~strcmp(cal.sensitivity_unit,"V/Pa")
			%    			error ("mataa_load_calibration: sensitivity unit '%s' for SENSOR or MICROPHONE not supported (unit must be V/Pa).",cal.sensitivity_unit,cal.sensitivity_unit);
			%    		end

		case "DAC"
			if ~strcmp(cal.sensitivity_unit,"V")
				error ("mataa_load_calibration: DAC sensitivity unit '%s' not supported (unit must be V).",cal.sensitivity_unit);
			end

		case "ADC"
			if ~strcmp(cal.sensitivity_unit,"1/V")
				error ("mataa_load_calibration: ADC sensitivity unit '%s' not supported (unit must be 1/V).",cal.sensitivity_unit);
			end

		otherwise
			warning (sprintf("mataa_load_calibration: unknown device type '%s.'",cal.type))

	end % switch
end % if isfield (cal,'sensitivity')


% clean up struct format and remove 'type' field:
switch toupper(cal.type)
	case "ADC" % move to adc sub-struct:
		dummy.ADC = rmfield(cal,'type');
		cal = dummy;
		cal.type = "ADC";
	case "DAC" % move to dac sub-struct:
		dummy.DAC = rmfield(cal,'type');
		cal = dummy;
		cal.type = "DAC";
	case {"SENSOR","MICROPHONE"} % move to sensor sub-struct:
		dummy.SENSOR = rmfield(cal,'type');
		cal = dummy;
		cal.type = "SENSOR";
	case {"CHAIN"} % check struct format:
		cal = rmfield(cal,'type');
		if isfield (cal,'transfer')
			warning ("mataa_load_calibration: including an overall transfer function with a 'full chain' calibration file is not recommended and may produce unpredictable results.")
		end
	otherwise
		error (sprintf("mataa_load_calibration: unknown device type '%s.'",cal.type))
end


function f = __find_calfile (name, basedir)
% find calibration file: absolute path, relative to basedir, relative to the MATAA calibration/ folder, or on the search path. Returns the full path of the file.
name = tilde_expand (name);
if is_absolute_filename (name)
	f = name;
	return
end
candidates = { fullfile(basedir,name) , fullfile(mataa_path("calibration"),name) };
for k = 1:numel (candidates)
	if exist (candidates{k}, "file") == 2
		f = candidates{k};
		return
	end
end
f = file_in_loadpath (name);
if isempty (f)
	error (sprintf ("mataa_load_calibration: could not find calibration file '%s' (searched in %s, in %s, and on the search path).", name, basedir, mataa_path("calibration")));
end
