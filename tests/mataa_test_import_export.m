function mataa_test_import_export

% function mataa_test_import_export
%
% DESCRIPTION:
% Tests the import and export of data files (issues #65, #58, #75): FRD and TMD export -> import round trips (including blank header lines and Windows line endings), the time resolution of TMD files with long signals, the size check for the phase in mataa_export_FRD, AIFF import, and MLSSA import of a synthetic .TIM file with the optional output file in a path with a space.
%
% EXAMPLE:
% > addpath /path/to/mataa/tests
% > mataa_test_import_export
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

tmp = [tempname() ' with space'];
mkdir (tmp);
unwind_protect
	% --- FRD round trip (#65):
	f = logspace (1, 4, 50)';
	mag = 80 + 5*sin (f/1000);
	phase = 180*cos (f/2000);
	file = fullfile (tmp, 'test.frd');
	mataa_export_FRD (f, mag, phase, 'a comment', file);
	[f2,mag2,phase2,comments] = mataa_import_FRD (file);
	__check (max (abs (f2-f)) < 1e-5 && max (abs (mag2-mag)) < 1e-5 && max (abs (phase2-phase)) < 1e-5, 'FRD round trip');
	__check (any (strcmp (comments, 'a comment')), 'FRD comment');

	% --- FRD export: phase of the wrong length (#65):
	try
		mataa_export_FRD (f, mag, phase(1:end-1), '', fullfile (tmp, 'bad.frd'));
		ok = false;
	catch err
		ok = ~isempty (strfind (err.message, 'phase must be of the same size'));
	end
	__check (ok, 'FRD export: phase length check');

	% --- FRD/TMD import with a blank header line and Windows line endings (#65):
	file = fullfile (tmp, 'crlf.frd');
	__write (file, sprintf ('* comment\r\n\r\n* second comment\r\n100 1 2\r\n200 3 4\r\n'));
	[f2,mag2,phase2,comments] = mataa_import_FRD (file);
	__check (isequal (f2', [100 200]) && isequal (phase2', [2 4]) && numel (comments) == 2, 'FRD import: blank header line, CRLF');
	file = fullfile (tmp, 'crlf.tmd');
	__write (file, sprintf ('* comment\r\n\r\n0 0.5\r\n0.001 0.25\r\n0.002 0\r\n'));
	[t2,s2] = mataa_import_TMD (file);
	__check (isequal (s2', [0.5 0.25 0]) && abs (t2(2) - 0.001) < 1e-12, 'TMD import: blank header line, CRLF');

	% --- TMD round trip of a long signal (time resolution):
	fs = 48000;
	t = (0:fs-1)'/fs; % 1 s
	s = sin (2*pi*1000*t);
	file = fullfile (tmp, 'test.tmd');
	mataa_export_TMD (t, s, 'a comment', file);
	lastwarn ('');
	[t2,s2,comments] = mataa_import_TMD (file);
	__check (max (abs (t2-t)) < 1e-9 && max (abs (s2-s)) < 1e-9, 'TMD round trip, 1 s at 48 kHz');
	__check (isempty (strfind (lastwarn (), 'not evenly spaced')), 'TMD round trip: time values evenly spaced');

	% --- AIFF import (#58):
	file = fullfile (tmp, 'test.aiff');
	audiowrite (file, [0.5 ; -0.25 ; 0.125 ; 0], fs);
	[t2,s2] = mataa_import_AIFF (file);
	__check (isequal (s2', [0.5 -0.25 0.125 0]) && abs (t2(2) - 1/fs) < 1e-15, 'AIFF import');

	% --- MLSSA import of a synthetic TIM file, output file in a path with a space (#65, #75):
	file = fullfile (tmp, 'test.TIM');
	data = [1 ; 0.5 ; -0.25 ; 0];
	fid = fopen (file, 'w', 'ieee-le');
	fwrite (fid, [43981 65535], 'ushort');
	fwrite (fid, 0, 'short'); % acquisition algorithm
	fwrite (fid, 1000/fs, 'float'); % time step (ms)
	fwrite (fid, numel (data), 'ulong');
	fwrite (fid, data, 'float');
	fwrite (fid, zeros (80+60, 1), 'uchar'); % title, comment
	fwrite (fid, zeros (200, 1), 'uchar'); % auxiliary parameters (zero)
	fclose (fid);
	outfile = fullfile (tmp, 'mlssa out.mat');
	[v,vfs] = mataa_import_mlssa (file, outfile, 'with IR');
	__check (isequal (v, data) && abs (vfs - fs) < 1, 'MLSSA import');
	X = load (outfile);
	__check (isfield (X, 'mlsvec') && isfield (X, 'stimulus_amp'), 'MLSSA output file');
	try
		mataa_import_mlssa (fullfile (tmp, 'test.xyz'));
		ok = false;
	catch err
		ok = ~isempty (strfind (err.message, 'file extension'));
	end
	__check (ok, 'MLSSA import: unknown extension');
unwind_protect_cleanup
	confirm_recursive_rmdir (false, 'local');
	rmdir (tmp, 's');
end

disp ('mataa_test_import_export: all checks passed.');

function __write (file, text)
fid = fopen (file, 'w'); % binary mode, keeps the line endings in text
fwrite (fid, text);
fclose (fid);

function __check (cond, msg)
if ~cond
	error (sprintf ('mataa_test_import_export: %s.', msg));
end
