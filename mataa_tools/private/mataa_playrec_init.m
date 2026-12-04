function mataa_playrec_init (varargin)

% function mataa_playrec_init (fs, play_device, rec_device, ...)
%
% DESCRIPTION:
% Private helper for mataa_audio_init and mataa_audio_record_open. It is not on the user path. Calls playrec ('init', ...) with the given arguments. If PlayRec cannot open the devices while MATAA holds sound cards reserved from PipeWire (mataa_audio_reserve), the error message says so: a device that goes through PipeWire (e.g. 'pipewire' or 'default') cannot use a reserved card. Example: the input device setting is changed from a direct ALSA device (hw:) to 'pipewire' in the same Octave session, and the PipeWire default source is on the card that MATAA reserved for the hw: device (hardware test session #118).
%
% INPUT:
% the arguments of playrec ('init', ...) after 'init'
%
% OUTPUT:
% (none)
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
% Copyright (C) 2026 Matthias S. Brennwald.
% Contact: mbrennwa@gmail.com
% Further information: https://mbrennwa.github.io/mataa
% SPDX-License-Identifier: GPL-3.0-or-later

try
	playrec ('init', varargin{:});
catch err
	cards = mataa_audio_reserve (); % cards reserved by MATAA (no new reservation)
	if isempty (cards)
		rethrow (err);
	end
	error ('%s\nMATAA has reserved sound card(s) %s from PipeWire (see mataa_audio_reserve). Devices that go through PipeWire (e.g. ''pipewire'' or ''default'') cannot use a reserved card. To give the card(s) back to PipeWire: mataa_audio_reserve (''release'')', strtrim (err.message), num2str (cards));
end
