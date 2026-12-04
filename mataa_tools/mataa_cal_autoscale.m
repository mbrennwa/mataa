function cal = mataa_cal_autoscale (c)

% function cal = mataa_cal_autoscale (c);
%
% DESCRIPTION:
% Execute the "autoscaling" function(s) for the ADC and DAC device(s) described by the calibration struct c, and return the ADC and DAC sensitivities in cal struct in the same format as with fixed/non-autoscaling calibration structs.
%
% The autoscaling function is given in the calibration file as sensitivity_autoscalefunction = NAME('ARG', ...), for example RTX6001_AUTOSCALINGFUNCTION_ADC('LEFT'). Only a function name with optional quoted text arguments is accepted; the function is called with feval. Anything else (for example other code) gives an error.
%
% INPUT:
% c: calibration struct, name of a calibration file (string, loaded with mataa_load_calibration), or cell array of calibration structs
%
% OUTPUT:
% cal: calibration struct like c, with the ADC and DAC fields replaced by the results of their autoscaling functions (a cell array if c is a cell array)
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

if ischar (c) % name of calibration file instead of cal struct
	c = mataa_load_calibration (c);
end

if iscell (c) % cell array of cal structs
	cal = cellfun (@mataa_cal_autoscale, c, 'UniformOutput', false);
	return
end

cal = c; % copy all fields (including SENSORs etc.)

% overwrite ADC and DAC data with the autoscaling results:
for d = {'ADC', 'DAC'}
	dev = d{1};
	if isfield (c, dev) && isfield (c.(dev), 'sensitivity_autoscalefunction')
		u = __call_autoscale (c.(dev).sensitivity_autoscalefunction);
		cal.(dev) = u.(dev);
	end
end

function u = __call_autoscale (str)
% call the autoscale function given in the cal file, e.g. "RTX6001_AUTOSCALINGFUNCTION_ADC('LEFT')". Only a function name with optional quoted text arguments is accepted, so no other code from the cal file is executed.
tok = regexp (str, '^\s*([A-Za-z]\w*)\s*(\((.*)\))?\s*$', 'tokens', 'once');
if isempty (tok)
	error ('mataa_cal_autoscale: cannot parse autoscale function: %s', str);
end
args = {};
argstr = '';
if numel (tok) >= 3 % Octave leaves out the tokens of an unmatched optional group, e.g. for a function name without parentheses
	argstr = strtrim (tok{3});
end
if ~isempty (argstr)
	a = regexp (argstr, '^(''[^'']*''|"[^"]*")(\s*,\s*(''[^'']*''|"[^"]*"))*$', 'once');
	if isempty (a)
		error ('mataa_cal_autoscale: autoscale function arguments must be quoted text: %s', str);
	end
	args = regexp (argstr, '''([^'']*)''|"([^"]*)"', 'tokens');
	args = cellfun (@(x) [x{:}], args, 'UniformOutput', false);
end
u = feval (tok{1}, args{:});
