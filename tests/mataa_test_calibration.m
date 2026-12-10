function mataa_test_calibration

% function mataa_test_calibration
%
% DESCRIPTION:
% Tests the calibration functions without audio hardware (issues #61, #107): calibration of signals with more than one channel (mataa_signal_calibrate_DUTin, mataa_signal_calibrate_DUTout), compensation of a transfer function without time shift, cal data without a sensitivity value, autoscaling of ADC and DAC data (mataa_cal_autoscale, using test autoscale functions), and that mataa_load_calibration closes the file after a parse error. Also (#107): row vectors as one channel, column time vectors, direct calls of DUTin/DUTout with a chain file with autoscaling ADC/DAC, DUTout without SENSOR, autoscale function without parentheses, nested chain files, devices given twice; temporary calibration files are written to a temporary folder, not to calibration/.
%
% EXAMPLE:
%   addpath /path/to/mataa/tests
%   mataa_test_calibration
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

fs = 48000;
N = 4800;
s = zeros (N,1); s(100) = 1;
s2 = zeros (N,1); s2(300) = 0.5;

% --- DUTin, two channels, one cal for both:
cal = mataa_load_calibration ('GENERIC_ELECTRONIC_CHAIN.txt');
[x,t,u] = mataa_signal_calibrate_DUTin ([s s2], fs, cal);
__check (isequal (size (x), [N 2]), 'DUTin: two channels in, two channels out');
__check (iscell (u) && numel (u) == 2, 'DUTin: one unit per channel');
__check (max (abs (x(:,2) - s2*cal.DAC.sensitivity)) < 1e-12, 'DUTin: second channel calibrated');

% --- DUTout, two channels, different cal for each:
cal2 = cal;
cal2.ADC.sensitivity = 2 * cal.ADC.sensitivity;
[y,t,u] = mataa_signal_calibrate_DUTout ([s s2], fs, {cal cal2});
__check (isequal (size (y), [N 2]), 'DUTout: two channels in, two channels out');
__check (iscell (u) && numel (u) == 2, 'DUTout: one unit per channel');
yy = mataa_signal_calibrate_DUTout (s2, fs, cal2);
__check (max (abs (y(:,2) - yy)) < 1e-12, 'DUTout: second channel uses the second cal');

% --- row vectors are one channel, t is a column (#107):
[x,t,u] = mataa_signal_calibrate_DUTin (s', fs, cal);
__check (ischar (u) && isequal (size (x), [N 1]) && isequal (size (t), [N 1]), 'DUTin: row vector is one channel, column output and time');
[y,t,u] = mataa_signal_calibrate_DUTout (s', fs, 'GENERIC_ACOUSTIC_CHAIN.txt');
__check (ischar (u) && isequal (size (y), [N 1]) && isequal (size (t), [N 1]), 'DUTout: row vector is one channel (with a transfer function), column output and time');
[y,t] = mataa_signal_calibrate_DUTout (s, (0:N-1)/fs, cal);
__check (isequal (size (t), [N 1]), 'DUTout: time as a column without a transfer function');

% --- DUTout with a transfer function: no time shift, correct gain (#52, DUTout part):
c.ADC.name = 'test ADC'; c.ADC.sensitivity = 1; c.ADC.sensitivity_unit = '1/V';
c.SENSOR.name = 'test sensor'; c.SENSOR.sensitivity = 1; c.SENSOR.sensitivity_unit = 'V/V';
c.SENSOR.transfer.f = [10 ; 1000 ; 20000];
c.SENSOR.transfer.gain = 20*log10 (2) * [1 ; 1 ; 1];
c.SENSOR.transfer.phase = [0 ; 0 ; 0];
for n = [N N+1] % even and odd length
	x = zeros (n,1); x(100) = 1; x(300) = 1;
	[y,ty] = mataa_signal_calibrate_DUTout (x, fs, c);
	__check (numel (y) == n && numel (ty) == n, sprintf ('DUTout transfer: length kept (N = %i)', n));
	[~,k] = sort (y, 'descend');
	__check (isequal (sort (k(1:2)), [100 ; 300]), sprintf ('DUTout transfer: no time shift (N = %i)', n));
	__check (abs (y(100) - (0.5 - 1/n)) < 1e-9, sprintf ('DUTout transfer: gain compensated (N = %i)', n));
end

% --- DUTout with an unsorted transfer table (a hand-built cal struct, #133): same result as the sorted table:
c.SENSOR.transfer.f = [20000 ; 10 ; 1000];
c.SENSOR.transfer.gain = 20*log10 (2) * [1 ; 1 ; 1];
c.SENSOR.transfer.gain(2) = 0; % 10 Hz: 0 dB, to tell the entries apart
c.SENSOR.transfer.phase = [0 ; 0 ; 0];
x = zeros (N,1); x(100) = 1; x(300) = 1;
y_uns = mataa_signal_calibrate_DUTout (x, fs, c);
c.SENSOR.transfer.f = [10 ; 1000 ; 20000];
c.SENSOR.transfer.gain = 20*log10 (2) * [0 ; 1 ; 1];
y_srt = mataa_signal_calibrate_DUTout (x, fs, c);
__check (max (abs (y_uns - y_srt)) < 1e-12, 'DUTout transfer: unsorted frequencies give the same result as sorted ones');

% --- DUTout with a pure delay in the transfer function (phase in degrees): output is advanced by the delay:
d = 10/fs;
c.SENSOR.transfer.f = linspace (0, fs/2, 1000)';
c.SENSOR.transfer.gain = zeros (1000,1);
c.SENSOR.transfer.phase = -360*c.SENSOR.transfer.f*d;
x = zeros (N,1); x(110) = 1;
y = mataa_signal_calibrate_DUTout (x, fs, c);
[~,k] = max (y);
__check (k == 100, 'DUTout transfer: delay removed');

% --- same with the phase wrapped to -180...+180 degrees (#49):
c.SENSOR.transfer.phase = mod (c.SENSOR.transfer.phase + 180, 360) - 180;
yw = mataa_signal_calibrate_DUTout (x, fs, c);
__check (max (abs (yw - y)) < 1e-9, 'DUTout transfer: wrapped phase');

% --- mataa_minimum_phase against an analytic minimum-phase filter (#102):
% 2nd-order high-pass, Butterworth poles at 200 Hz, double zero at z = 0.9 (inside the unit circle)
rp = exp (-2*pi*200/fs/sqrt(2)); th = 2*pi*200/fs/sqrt(2);
bmp = [1 -1.8 0.81]; amp = [1 -2*rp*cos(th) rp^2];
Hmp = @(f) polyval (fliplr (bmp), exp(-2i*pi*f/fs)) ./ polyval (fliplr (amp), exp(-2i*pi*f/fs));
for n = [N N+1] % even and odd DFT length
	f = (0:floor(n/2))' * fs/n;
	H = Hmp (f);
	m = 20*log10 (abs (H));
	p = mataa_minimum_phase (m, f, fs);
	__check (max (abs (p - unwrap (angle (H))/pi*180)) < 0.01, sprintf ('minimum_phase: analytic filter (N = %i)', n));
	__check (max (abs (mataa_minimum_phase (m+30, f, fs) - p)) < 1e-9, sprintf ('minimum_phase: independent of level (N = %i)', n));
	m(1) = m(2); % without DC, mag(1) is used at DC
	p1 = mataa_minimum_phase (m, f, fs);
	__check (max (abs (mataa_minimum_phase (m(2:end)', f(2:end)', fs) - p1(2:end)')) < 1e-9, sprintf ('minimum_phase: grid without DC, row vectors (N = %i)', n));
end
__check (abs (mataa_minimum_phase ([0 -3 -6], [0 1 2]*1000) - mataa_minimum_phase ([0 -3 -6], [0 1 2]*1000, 4000)) < 1e-12, 'minimum_phase: default fs = 2*f(end)');
for bad = {{[0 1 3]*100, []}, {[0 1 2]*100, 1000}}
	try
		mataa_minimum_phase ([0 -1 -2], bad{1}{:});
		ok = false;
	catch err
		ok = strncmp (err.message, 'mataa_minimum_phase:', 20);
	end
	__check (ok, 'minimum_phase: error for a grid that is not a DFT grid up to Nyquist');
end

% --- DUTout with a magnitude-only transfer function: minimum phase removes the sensor response (#102):
c = struct ();
c.ADC.name = 'test ADC'; c.ADC.sensitivity = 1; c.ADC.sensitivity_unit = '1/V';
c.SENSOR.name = 'test sensor'; c.SENSOR.sensitivity = 1; c.SENSOR.sensitivity_unit = 'V/V';
c.SENSOR.transfer.f = linspace (0, fs/2, 2001)';
c.SENSOR.transfer.gain = 20*log10 (abs (Hmp (c.SENSOR.transfer.f)));
for n = [N N+1]
	x = zeros (n,1); x(100) = 1;
	y = mataa_signal_calibrate_DUTout (filter (bmp, amp, x), fs, c);
	__check (max (abs (y - (x - 1/n))) < 1e-3, sprintf ('DUTout transfer: minimum phase from magnitude (N = %i)', n));
end

% --- DUTout: ADC data without sensitivity value:
c = struct ();
c.ADC.name = 'test ADC';
c.SENSOR.name = 'test sensor'; c.SENSOR.sensitivity = 2; c.SENSOR.sensitivity_unit = 'V/Pa';
[y,~,u] = mataa_signal_calibrate_DUTout (s, fs, c);
__check (strcmp (u, 'Pa') && abs (y(100) - 0.5) < 1e-12, 'DUTout: ADC without sensitivity');

% --- mataa_cal_autoscale with test autoscale functions:
tmp = tempname ();
mkdir (tmp);
addpath (tmp);
unwind_protect
	__write (fullfile (tmp, 'TEST_AUTOSCALE_ADC.m'), {
		'function c = TEST_AUTOSCALE_ADC (ch)'
		'c.ADC.name = [''ADC '' ch]; c.ADC.sensitivity = 3; c.ADC.sensitivity_unit = ''1/V'';'});
	__write (fullfile (tmp, 'TEST_AUTOSCALE_DAC.m'), {
		'function c = TEST_AUTOSCALE_DAC (ch)'
		'c.DAC.name = [''DAC '' ch]; c.DAC.sensitivity = 5; c.DAC.sensitivity_unit = ''V'';'});

	c = struct ();
	c.DAC.sensitivity_autoscalefunction = 'TEST_AUTOSCALE_DAC(''LEFT'')';
	a = mataa_cal_autoscale (c);
	__check (a.DAC.sensitivity == 5 && strcmp (a.DAC.name, 'DAC LEFT'), 'autoscale: DAC only');

	c.ADC.sensitivity_autoscalefunction = 'TEST_AUTOSCALE_ADC ("RIGHT")';
	c.SENSOR.name = 'keep me';
	a = mataa_cal_autoscale (c);
	__check (a.ADC.sensitivity == 3 && a.DAC.sensitivity == 5 && strcmp (a.SENSOR.name, 'keep me'), 'autoscale: ADC and DAC');

	a = mataa_cal_autoscale ({c});
	__check (iscell (a) && a{1}.ADC.sensitivity == 3, 'autoscale: one-element cell array');

	c = struct ();
	c.ADC.sensitivity_autoscalefunction = 'TEST_AUTOSCALE_ADC(''LEFT''); error(''code from cal file executed'')';
	try
		mataa_cal_autoscale (c);
		ok = false;
	catch err
		ok = strncmp (err.message, 'mataa_cal_autoscale:', 20);
	end
	__check (ok, 'autoscale: other code in the cal file is rejected');

	% --- mataa_load_calibration closes the file after a parse error:
	calfile = fullfile (tmp, 'BAD_DATA.txt'); % in the temporary folder, not in the calibration/ folder of the repository
	__write (calfile, {'NAME = test', 'TYPE = SENSOR', 'SENSITIVITY = 1 V/Pa', '100 0', '1k 0'});
	n_open = numel (fopen ('all'));
	try
		mataa_load_calibration (calfile);
		ok = false;
	catch err
		ok = ~isempty (strfind (err.message, 'line 5'));
	end
	delete (calfile);
	__check (ok, 'load_calibration: error with line number for bad data');
	__check (numel (fopen ('all')) == n_open, 'load_calibration: file closed after an error');

	% --- mataa_load_calibration with files outside calibration/ (#49):
	mycal = fullfile (tmp, 'mycal'); % not on the search path
	mkdir (mycal);
	__write (fullfile (mycal, 'MY_SENSOR.txt'), {'NAME = my sensor', 'TYPE = SENSOR', 'SENSITIVITY = 20 mV/Pa', '100 1 -10', '1000 0 0'});
	__write (fullfile (mycal, 'MY_CHAIN.txt'), {'TYPE = CHAIN', 'FILE = GENERIC_DAC.txt', 'FILE = MY_SENSOR.txt', 'FILE = GENERIC_ADC.txt'});
	__write (fullfile (tmp, 'MY_PATH_SENSOR.txt'), {'NAME = path sensor', 'TYPE = SENSOR', 'SENSITIVITY = 1 V/Pa'});
	cs = mataa_load_calibration (fullfile (mycal, 'MY_SENSOR.txt'));
	__check (abs (cs.SENSOR.sensitivity - 0.02) < 1e-12 && isequal (cs.SENSOR.transfer.phase, [-10 ; 0]), 'load_calibration: absolute path');
	cc = mataa_load_calibration (fullfile (mycal, 'MY_CHAIN.txt'));
	__check (strcmp (cc.SENSOR.name, 'my sensor') && isfield (cc, 'DAC') && isfield (cc, 'ADC'), 'load_calibration: chain file outside calibration/ with FILE lines to its own folder and to calibration/');
	d0 = pwd ();
	unwind_protect
		cd (mycal);
		cr = mataa_load_calibration ('MY_SENSOR.txt');
	unwind_protect_cleanup
		cd (d0);
	end
	__check (strcmp (cr.SENSOR.name, 'my sensor'), 'load_calibration: relative to current directory');
	cp = mataa_load_calibration ('MY_PATH_SENSOR.txt');
	__check (strcmp (cp.SENSOR.name, 'path sensor'), 'load_calibration: file on the search path');
	try
		mataa_load_calibration ('NO_SUCH_CALIBRATION_FILE.txt');
		ok = false;
	catch err
		ok = ~isempty (strfind (err.message, 'could not find'));
	end
	__check (ok, 'load_calibration: error for missing file');
	__write (fullfile (mycal, 'MIXED_PHASE.txt'), {'TYPE = SENSOR', 'SENSITIVITY = 1 V/Pa', '100 0 -10', '1000 0'});
	try
		mataa_load_calibration (fullfile (mycal, 'MIXED_PHASE.txt'));
		ok = false;
	catch err
		ok = ~isempty (strfind (err.message, 'all or none'));
	end
	__check (ok, 'load_calibration: error for phase in only some rows');

	% --- autoscale function without parentheses (#107):
	__write (fullfile (tmp, 'TEST_AUTOSCALE_ADC_NOARGS.m'), {
		'function c = TEST_AUTOSCALE_ADC_NOARGS ()'
		'c.ADC.name = ''ADC no args''; c.ADC.sensitivity = 7; c.ADC.sensitivity_unit = ''1/V'';'});
	c = struct ();
	c.ADC.sensitivity_autoscalefunction = 'TEST_AUTOSCALE_ADC_NOARGS';
	a = mataa_cal_autoscale (c);
	__check (a.ADC.sensitivity == 7, 'autoscale: function name without parentheses');

	% --- DUTin / DUTout called directly with a chain file with autoscaling ADC and DAC (#107):
	__write (fullfile (mycal, 'AS_ADC.txt'), {'NAME = autoscale ADC', 'TYPE = ADC', 'SENSITIVITY_AUTOSCALEFUNCTION = TEST_AUTOSCALE_ADC(''LEFT'')'});
	__write (fullfile (mycal, 'AS_DAC.txt'), {'NAME = autoscale DAC', 'TYPE = DAC', 'SENSITIVITY_AUTOSCALEFUNCTION = TEST_AUTOSCALE_DAC(''LEFT'')'});
	__write (fullfile (mycal, 'AS_CHAIN.txt'), {'TYPE = CHAIN', 'FILE = AS_DAC.txt', 'FILE = AS_ADC.txt'});
	aschain = fullfile (mycal, 'AS_CHAIN.txt');
	[x,~,u] = mataa_signal_calibrate_DUTin (s, fs, aschain);
	__check (strcmp (u, 'V') && abs (x(100) - 5) < 1e-12, 'DUTin: chain file with autoscaling DAC');
	[y,~,u] = mataa_signal_calibrate_DUTout (s, fs, aschain);
	__check (strcmp (u, 'V') && abs (y(100) - 1/3) < 1e-12, 'DUTout: chain file with autoscaling ADC, no SENSOR (1 V/V)');
	c = mataa_load_calibration (aschain);
	c = rmfield (c, 'DAC');
	try
		mataa_signal_calibrate_DUTin (s, fs, c);
		ok = false;
	catch err
		ok = ~isempty (strfind (err.message, 'no DAC data'));
	end
	__check (ok, 'DUTin: error without DAC data');

	% --- nested chain files and devices given twice (#107):
	__write (fullfile (mycal, 'OUTER_CHAIN.txt'), {'TYPE = CHAIN', 'FILE = MY_CHAIN.txt'});
	cn = mataa_load_calibration (fullfile (mycal, 'OUTER_CHAIN.txt'));
	__check (strcmp (cn.SENSOR.name, 'my sensor') && isfield (cn, 'DAC') && isfield (cn, 'ADC') && ~isfield (cn, 'type'), 'load_calibration: chain file that includes another chain file');
	__write (fullfile (mycal, 'TWICE_CHAIN.txt'), {'TYPE = CHAIN', 'FILE = MY_SENSOR.txt', 'FILE = MY_PATH_SENSOR.txt'});
	lastwarn ('');
	evalc ('ct = mataa_load_calibration (fullfile (mycal, ''TWICE_CHAIN.txt''));'); % warning enabled (Octave 8 does not set lastwarn for disabled warnings), output captured by evalc
	__check (strcmp (ct.SENSOR.name, 'path sensor') && ~isempty (strfind (lastwarn (), 'more than once')), 'load_calibration: warning for a device given twice, last one used');
unwind_protect_cleanup
	rmpath (tmp);
	confirm_recursive_rmdir (false, 'local');
	rmdir (tmp, 's');
end

disp ('mataa_test_calibration: all checks passed.');

function __write (file, lines)
fid = fopen (file, 'wt');
fprintf (fid, '%s\n', lines{:});
fclose (fid);

function __check (cond, msg)
if ~cond
	error (sprintf ('mataa_test_calibration: %s.', msg));
end
