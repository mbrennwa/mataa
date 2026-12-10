function phase = mataa_phase_remove_delay (phase,f,delay)

% function phase = mataa_phase_remove_delay (phase,f,delay);
%
% DESCRIPTION:
% This function removes excess phase due to time delay.
%
% INPUT:
% phase: phase, including excess phase due to time delay (unwrapped, in degrees)
% f: frequency coordinates of phase (in Hz)
% delay: time delay to be removed from the phase (in seconds)
%
% OUTPUT:
% phase: phase with excess phase corresponding to delay removed (unwrapped, in degrees)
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

if numel (f) ~= numel (phase)
	error ('mataa_phase_remove_delay: phase and f must have the same length.');
end
f = reshape (f, size (phase)); % a row and a column would give a matrix (#145)

exPhase = -360*f*delay; % excess phase in degrees, see D'Appolito, J.: Testing Loudspeakers, page 111
phase = phase - exPhase;
