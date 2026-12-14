function val = mataa_settings (field,value)

% function val = mataa_settings (field,value)
%
% DESCRIPTION:
% Retrieve and set MATAA settings.
%
% mataa_settings with no arguments returns all the settings
% mataa_settings(field) returns the value of the setting of 'field'
% mataa_settings(field,val) sets the value of the setting 'field' to 'val'.
% mataa_settings('reset') resets the settings to default values
%
% The settings are stored in the file .mataa_settings.mat in the directory given by mataa_path ('settings'). The file is created with the default settings if it does not exist. Settings that are missing in the file have their default values.
%
% Settings for the appearance of the plots (see mataa_plot_style):
%
% plotColor: colour of the data lines (default: 'b')
%
% plotFontName: name of the font (default: '', which means Arial)
%
% plotFontSize: font size in points (default: 10)
%
% plotLineWidth: width of the data lines in points; the axes and grid lines are drawn with 3/4 of this width (default: 1.6)
%
% INPUT:
% field (optional): name of the setting (string), or 'reset' to reset all settings to their default values
% value (optional): new value of the setting
%
% OUTPUT:
% val: all settings (struct, if no field is given), the value of the setting 'field', or the new value (if value is given). Empty if the field does not exist.
%
% EXAMPLES:
% ** get the current settings (this also shows you the available fields):
%   mataa_settings
%
% ** get the current plot colour:
%   mataa_settings('plotColor')
%
% ** set the plot colour to red:
%   mataa_settings('plotColor','r')
%
% ** In principle, you can store anything in the MATAA settings file. For instance, you can store the birthday of your grandmother, so you'll never forget that:
%   mataa_settings('BirthdayOfMyGrandmother','1st of April 1925');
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

file = sprintf ('%s.mataa_settings.mat', mataa_path ('settings'));

if nargin > 0 && ~ischar (field)
	error ('mataa_settings: the name of the setting must be a string.');
end
if nargin > 1 && strcmp (field, 'reset')
	error ('mataa_settings: ''reset'' is not a setting. Use mataa_settings (''reset'') to reset all settings to their default values.');
end

reset_to_def = ~exist (file, 'file');
if ~reset_to_def && nargin == 1
	reset_to_def = strcmp (field, 'reset');
end

if reset_to_def
	% create / reset to default settings:
	settings = __defaults ();

	disp (sprintf ('Creating / resetting to MATAA default settings (file: %s)...', file));
	__save (file, settings);
	val = settings;
	disp (settings);
	disp ('...done.');
else
	settings = load (file).mataa_settings;
	% settings that are missing in the file (e.g. a file written by an older version of MATAA) have their default values:
	def = __defaults ();
	for name = fieldnames (def)'
		if ~isfield (settings, name{1})
			settings.(name{1}) = def.(name{1});
		end
	end
end

if nargin == 0 % return all settings
	val = settings;
elseif nargin == 1 % read and return the value of the specified field
	if isfield (settings, field)
		val = settings.(field);
	elseif ~strcmp (field, 'reset')
		warning (sprintf ('mataa_settings: Unknown field value in mataa_settings: %s.', field));
		val = [];
	end
else % set the field to the specified value and save the settings file
	if ~isfield (settings, field) % new name: allowed (see help text), but warn if it looks like a misspelt name of a MATAA setting (#145)
		for name = fieldnames (__defaults ())'
			if __edit_distance (lower (field), lower (name{1})) <= 2
				warning ('mataa:settings:similar_name', 'mataa_settings: storing the new setting ''%s''. Did you mean ''%s''?', field, name{1});
			end
		end
	end
	settings.(field) = value;
	__save (file, settings);
	val = value;
end

function settings = __defaults ()
% default values of the settings
settings.plotColor = 'b';
settings.plotFontName = ''; % empty: Arial
settings.plotFontSize = 10;
settings.plotLineWidth = 1.6;
settings.plotWindow_IR = 1;
settings.plotWindow_SR = 2;
settings.plotWindow_FR = 3;
settings.plotWindow_CSD = 4;
settings.plotWindow_ETC = 5;
settings.plotWindow_HD = 6;
settings.plotWindow_impedance = 7;
settings.plotWindow_TBES = 8;
settings.plotWindow_polars = 9;

settings.channel_DUT = 1;
settings.channel_REF = 2;

settings.audio_IO_method = 'PlayRec';

settings.audio_InputDeviceName  = 'unknown';
settings.audio_OutputDeviceName = 'unknown';

settings.interchannel_delay = 0;

settings.audioinfo_skipcheck = 0; % don't test the supported sample rates in mataa_audio_info (PlayRec: return the standard rates untested; TestTone: return generic audio info for a typical audio interface, stereo, full duplex). This is useful for audio interfaces which do nasty things when the sample rates are tested (such as the RTX-6001 which goes crazy with relays clicking)

function d = __edit_distance (a, b)
% number of characters to insert, delete or replace to get from a to b (Levenshtein distance)
D = zeros (numel (a)+1, numel (b)+1);
D(:,1) = 0:numel (a);
D(1,:) = 0:numel (b);
for i = 1:numel (a)
	for j = 1:numel (b)
		D(i+1,j+1) = min ([D(i,j+1)+1, D(i+1,j)+1, D(i,j)+(a(i) ~= b(j))]);
	end
end
d = D(end,end);

function __save (file, mataa_settings)
% the variable in the file is called mataa_settings, as in existing settings files
save ('-mat', file, 'mataa_settings');
