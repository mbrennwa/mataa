function fs = mataa_audio_default_samplerate

% function fs = mataa_audio_default_samplerate
%
% DESCRIPTION:
% Returns a default sampling rate that is supported by the selected audio input and output devices (see mataa_audio_info). This is 44100 Hz if the devices support it, otherwise the supported rate closest to 44100 Hz. If the supported rates are not known (e.g. because no audio device is available), 44100 Hz is returned.
%
% OUTPUT:
% fs: sampling rate (Hz)
%
% EXAMPLE:
%   fs = mataa_audio_default_samplerate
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

fs = 44100;
info = mataa_audio_info ();
if isfield (info, 'input') && isfield (info, 'output') && isfield (info.input, 'sampleRates') && isfield (info.output, 'sampleRates')
	rates = intersect (info.input.sampleRates, info.output.sampleRates);
	if ~isempty (rates)
		[~, k] = min (abs (rates - fs));
		fs = rates(k);
	end
end
