function platform = mataa_computer

% function platform = mataa_computer;
%
% DESCRIPTION:
% Returns the current computer platform.
%
% INPUT:
% (none)
%
% OUTPUT:
% platform: string indicating the computer platform, one of:
% MAC: macOS (Darwin)
% PCWIN: MS Windows
% LINUX_X86-32: Linux on x86, 32 bit
% LINUX_X86-64: Linux on x86, 64 bit
% LINUX_PPC: Linux on PowerPC
% LINUX_ARM_GNUEABIHF: Linux on 32-bit ARM (hard float)
% LINUX_ARM_AARCH64: Linux on 64-bit ARM
% LINUX_UNKNOWN: Linux on another processor
% LINUX: a Unix system that could not be identified further
% UNKNOWN: unknown platform (unknown to MATAA)
% 
% DISCLAIMER:
% This file is part of MATAA.
% 
% MATAA is free software; you can redistribute it and/or modify
% it under the terms of the GNU General Public License as published by
% the Free Software Foundation; either version 2 of the License, or
% (at your option) any later version.
% 
% MATAA is distributed in the hope that it will be useful,
% but WITHOUT ANY WARRANTY; without even the implied warranty of
% MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
% GNU General Public License for more details.
% 
% You should have received a copy of the GNU General Public License
% along with MATAA; if not, write to the Free Software
% Foundation, Inc., 51 Franklin St, Fifth Floor, Boston, MA  02110-1301  USA
% 
% Copyright (C) 2006, 2007, 2008 Matthias S. Brennwald.
% Contact: mbrennwa@gmail.com
% Further information: https://mbrennwa.github.io/mataa

platform = computer;

if (~isempty(strfind(platform,'apple')) && ~isempty(strfind(platform,'darwin')))
	platform='MAC';
elseif ~isempty(strfind(platform,'linux')) % e.g. platform = 'x86_64-unknown-linux-gnu'
	if ~isempty(strfind(platform,'x86_64'))
		platform = 'LINUX_X86-64';
	elseif ~isempty(strfind(platform,'i386'))
		platform = 'LINUX_X86-32';
	elseif ~isempty(strfind(platform,'i486'))
		platform = 'LINUX_X86-32';
	elseif ~isempty(strfind(platform,'i586'))
		platform = 'LINUX_X86-32';
	elseif ~isempty(strfind(platform,'i686'))
		platform = 'LINUX_X86-32';
	elseif  ~isempty(strfind(platform,'powerpc'))
		platform = 'LINUX_PPC';
	elseif  ~isempty(strfind(platform,'gnueabihf'))
		platform = 'LINUX_ARM_GNUEABIHF';
	elseif  ~isempty(strfind(platform,'aarch64'))
		platform = 'LINUX_ARM_AARCH64';
	else
		platform = 'LINUX_UNKNOWN';
	end
elseif ~isempty(strfind(platform,'-pc-')) % e.g. platform = 'i686-pc-cygwin'
	platform='PCWIN';
elseif ~isempty(strfind(platform,'-w64-')) % e.g. platform = 'i686-w64-mingw32'
	platform='PCWIN';
else % try again (it seems the above may fail, especially in some Windows / Octave combinations)
	if ismac
		platform = 'MAC';
	elseif isunix
		platform = 'LINUX'; % just a blind assumption that UNIX = LINUX (which is wrong)
	elseif ispc
		platform = 'PCWIN';
	else
		platform='UNKNOWN';
	end

end
