function mataa_test_turntable_driver

% function mataa_test_turntable_driver
%
% DESCRIPTION:
% Tests the ComXim turntable functions (mataa_turntable_open, _zero, _moveby, _moveto, _position, _close) without a turntable. The serial port (serialport) is replaced by a test class that answers like the controller (firmware V2R05C02): CR+OK; after each command, CR+EVENT=TB_PAUSE; and CR+EVENT=TB_END; at the end of a move, the angle with a GBK degree sign, and '#' heartbeat bytes between replies. pkg is replaced by a test function, so the Octave package instrument-control is not needed. Checks (#152): a '#' heartbeat in place of the ';' after CR+OK, in the reply to a move (the move completes and is not reported as timed out) and in the reply to a position query (the angle is returned without waiting for a missing CR+OK); CR+OK of a move without any terminator; CR+OK with an extra byte at its end (CR+OKG, and byte 0x8F after the CR+OK of a command without motion); a move whose CR+OK is garbled inside is complete with TB_END; cut-off fragments of earlier replies (e.g. after the port was closed during a reply) before a CR+OK and before an angle; heartbeat bytes before and between replies; TB_PAUSE before TB_END; moveto with position readback.
%
% EXAMPLE:
%   addpath /path/to/mataa/tests
%   mataa_test_turntable_driver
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

script_dir = fileparts (mfilename ('fullpath'));
if isempty (script_dir)
	script_dir = pwd;
end
addpath (fullfile (fileparts (script_dir), 'mataa_tools'));
more ('off');

global __tt
stubs = tempname ();
mkdir (stubs);
__write (fullfile (stubs, 'pkg.m'), {
	'function varargout = pkg (varargin)'
	'% test stub: instrument-control is replaced by the serialport test class'
	'varargout = cell (1, nargout);'});
__write (fullfile (stubs, 'serialport.m'), {
	'classdef serialport < handle'
	'	% test stub: ComXim controller'
	'	properties'
	'		Timeout = 1;'
	'		out = '''';'
	'	end'
	'	properties (Dependent)'
	'		NumBytesAvailable'
	'	end'
	'	methods'
	'		function p = serialport (name, baud)'
	'		end'
	'		function n = get.NumBytesAvailable (p)'
	'			n = numel (p.out);'
	'		end'
	'		function b = read (p, n, varargin)'
	'			b = uint8 (p.out(1:n));'
	'			p.out(1:n) = [];'
	'		end'
	'		function flush (p, varargin)'
	'			p.out = '''';'
	'		end'
	'		function write (p, data, varargin)'
	'			global __tt'
	'			s = char (data(:).'');'
	'			__tt.sent{end+1} = s;'
	'			ok = ''CR+OK;'';'
	'			hb = ''#'';'
	'			if __tt.hash_term % heartbeat in place of the terminator of the next CR+OK (#152)'
	'				ok = ''CR+OK#'';'
	'				__tt.hash_term = false;'
	'			end'
	'			if __tt.garbled % extra byte at the end of the next CR+OK (seen: CR+OKG, #152)'
	'				ok = ''CR+OKG#'';'
	'				__tt.garbled = false;'
	'			end'
	'			if __tt.garbled_8f % byte 0x8F after the next CR+OK (seen on hardware, #152)'
	'				ok = [''CR+OK'' char(143) ''#''];'
	'				__tt.garbled_8f = false;'
	'			end'
	'			if __tt.garbled_mid % next CR+OK garbled inside (heartbeat collision, #152)'
	'				ok = ''C#+OK;'';'
	'				__tt.garbled_mid = false;'
	'			end'
	'			if __tt.no_term % next CR+OK without terminator and without heartbeat bytes in the reply (#152)'
	'				ok = ''CR+OK'';'
	'				hb = '''';'
	'				__tt.no_term = false;'
	'			end'
	'			if strncmp (s, ''CT+GETOFFSETANGLE'', 17)'
	'				r = [''OffsetAngle= '' sprintf(''%+.2f'', __tt.pos) char([161 227]) sprintf(''\r\n'') ok];'
	'			elseif strncmp (s, ''CT+TURNSINGLE'', 13)'
	'				v = sscanf (s, ''CT+TURNSINGLE(%d,%f);'');'
	'				__tt.pos = __tt.pos + v(2) * (1 - 2*v(1));'
	'				__tt.pos = __tt.pos - 360 * round (__tt.pos / 360);'
	'				r = [ok hb ''CR+EVENT=TB_PAUSE;'' hb ''CR+EVENT=TB_END;''];'
	'			elseif strncmp (s, ''CT+SETZERO'', 10)'
	'				__tt.pos = 0;'
	'				r = ok;'
	'			else'
	'				r = ok;'
	'			end'
	'			p.out = [p.out hb __tt.prefix r hb];'
	'			__tt.prefix = ''''; % cut-off fragment of an earlier reply, received after the input was flushed (#152)'
	'		end'
	'	end'
	'end'});
w = warning ('off', 'all');
warning ('error', 'Octave:str-to-num'); % the driver must not compare characters with numbers
addpath (stubs);
unwind_protect
	__tt = struct ('pos', 12.5, 'hash_term', false, 'garbled', false, 'garbled_8f', false, 'garbled_mid', false, 'no_term', false, 'prefix', '', 'sent', {{}});
	tt = mataa_turntable_open ('/dev/test', 3, 0, 40);
	__check (any (strcmp (__tt.sent, 'CT+EVENT(1);')) && any (strcmp (__tt.sent, 'CT+SETSPEED(40);')), 'open: events enabled and speed set');

	mataa_turntable_zero (tt);
	__check (mataa_turntable_position (tt) == 0, 'zero, position');

	% heartbeat in place of the ';' after the CR+OK of a move (#152): the move completes:
	__tt.hash_term = true;
	t = tic;
	try
		mataa_turntable_moveby (tt, 5);
		ok = true;
	catch
		ok = false;
	end
	__check (ok && toc (t) < 1, 'moveby: heartbeat in place of the terminator of CR+OK');
	__check (abs (mataa_turntable_position (tt) - 5) < 1e-9, 'position after moveby');

	% heartbeat in place of the ';' after the CR+OK of a position query (#152): the angle is returned without waiting for a CR+OK:
	__tt.hash_term = true;
	t = tic;
	a = mataa_turntable_position (tt);
	__check (abs (a - 5) < 1e-9 && toc (t) < 1, 'position: heartbeat in place of the terminator of CR+OK');

	% CR+OK of a move without any terminator, directly followed by TB_PAUSE and TB_END (#152):
	__tt.no_term = true;
	t = tic;
	try
		mataa_turntable_moveby (tt, -2);
		ok = true;
	catch
		ok = false;
	end
	__check (ok && toc (t) < 1 && abs (mataa_turntable_position (tt) - 3) < 1e-9, 'moveby: CR+OK without terminator');

	% extra byte at the end of the CR+OK of a move (seen on hardware: CR+OKG, #152):
	__tt.garbled = true;
	t = tic;
	try
		mataa_turntable_moveby (tt, 1);
		mataa_turntable_moveby (tt, -1);
		ok = true;
	catch
		ok = false;
	end
	__check (ok && toc (t) < 1, 'moveby: CR+OK with an extra byte at its end');
	__tt.garbled_8f = true;
	t = tic;
	try
		mataa_turntable_zero (tt);
		mataa_turntable_moveby (tt, 3);
		ok = true;
	catch
		ok = false;
	end
	__check (ok && toc (t) < 1 && abs (mataa_turntable_position (tt) - 3) < 1e-9, 'zero: CR+OK followed by byte 0x8F');

	% CR+OK of a move garbled inside: the move is complete with TB_END (#152):
	__tt.garbled_mid = true;
	t = tic;
	try
		mataa_turntable_moveby (tt, 2);
		ok = true;
	catch
		ok = false;
	end
	__check (ok && toc (t) < 1 && abs (mataa_turntable_position (tt) - 5) < 1e-9, 'moveby: garbled CR+OK, complete with TB_END');

	% cut-off fragments of earlier replies before the reply (#152):
	__tt.prefix = 'CR+EVENT=TB_E';
	t = tic;
	try
		mataa_turntable_moveby (tt, 2);
		ok = true;
	catch
		ok = false;
	end
	__check (ok && toc (t) < 1, 'moveby: fragment of an earlier reply before CR+OK');
	__tt.prefix = 'CR+OK';
	t = tic;
	a = mataa_turntable_position (tt);
	__check (abs (a - 7) < 1e-9 && toc (t) < 1, 'position: fragment of an earlier reply before the angle');

	% moveto with readback (query, move, query), negative direction, terminator lost on the move:
	__tt.hash_term = true;
	mataa_turntable_moveto (tt, -30);
	__check (abs (mataa_turntable_position (tt) + 30) < 1e-9, 'moveto -30 deg');
	__check (any (strcmp (__tt.sent, 'CT+TURNSINGLE(1,37.000000);')), 'moveto: counterclockwise move by 37 deg');

	mataa_turntable_close (tt);
	try
		mataa_turntable_position (tt);
		ok = false;
	catch err
		ok = strcmp (err.identifier, 'MATAA:TurntableClosed');
	end
	__check (ok, 'closed connection');
unwind_protect_cleanup
	rmpath (stubs);
	warning (w);
	confirm_recursive_rmdir (false, 'local');
	rmdir (stubs, 's');
	clear -global __tt
end

disp ('mataa_test_turntable_driver: all checks passed.');

function __write (file, lines)
fid = fopen (file, 'wt');
fprintf (fid, '%s\n', lines{:});
fclose (fid);

function __check (cond, msg)
if ~cond
	error (sprintf ('mataa_test_turntable_driver: %s.', msg));
end
