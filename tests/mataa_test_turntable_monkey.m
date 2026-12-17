function R = mataa_test_turntable_monkey(port, minutes, range, seed, logfile)

% function R = mataa_test_turntable_monkey(port, minutes, range, seed, logfile)
%
% DESCRIPTION:
% Random ("monkey") test of the ComXim turntable functions of MATAA with a real turntable. For the given time, the test calls the mataa_turntable_* functions in random order with random arguments and random pauses between the calls: moves by random angles (from 0.01 to 45 degrees, either direction), moves to random angles, position queries, zeroing, closing and reopening the connection (with speed level 40, 60 or 127), and idle times of up to 60 seconds. The platter is kept within +/-range degrees of its start position (cables), and moved back there at the end. The test keeps this range itself (also across zeroing), so it opens the turntable without the cable lock of MATAA (see mataa_turntable_open).
%
% Each call is logged with its time, arguments, duration and result. A call that fails (error) is logged with the error message (a timeout message includes the last bytes received), and the connection is then closed and reopened. Warnings of the driver (e.g. MATAA:TurntableReopened) are logged too. Position queries are compared with the position expected from the moves since the last query (the controller rounds each move, e.g. 5 degrees to 4.99 degrees, so the tolerance grows with the number of moves).
%
% At the end a summary per function is printed: number of calls, failures, warnings, duration (median and max) and position mismatches.
%
% The turntable must be idle and not used by any other program. Stop the test with Ctrl-C; the log file is kept.
%
% INPUT:
% port: serial device, e.g. '/dev/ttyUSB0'.
% minutes (optional): duration of the test in minutes. Default: 30.
% range (optional): maximum angle (degrees) from the start position. Default: 45.
% seed (optional): seed of the random number generator (the same seed gives the same sequence of calls). Default: from the clock.
% logfile (optional): name of the log file. Default: comxim_monkey_YYYYMMDD_HHMMSS.log in the current directory.
%
% OUTPUT:
% R: struct array with one element per call (time, op, arguments, duration, ok, error, warning, position, expected position).
%
% EXAMPLE:
%   addpath /path/to/mataa/mataa_tools /path/to/mataa/tests
%   R = mataa_test_turntable_monkey ('/dev/ttyUSB0', 30);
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

if nargin < 1 || isempty(port),    error('PORT is required.'); end
if nargin < 2 || isempty(minutes), minutes = 30; end
if nargin < 3 || isempty(range),   range = 45; end
if nargin < 4 || isempty(seed),    seed = mod(floor(now * 86400), 2^31); end
if nargin < 5 || isempty(logfile), logfile = sprintf('comxim_monkey_%s.log', datestr(now, 'yyyymmdd_HHMMSS')); end

validateattributes(minutes, {'numeric'}, {'real','scalar','finite','positive'});
validateattributes(range, {'numeric'}, {'real','scalar','finite','positive'});

rand('state', seed);
fid = fopen(logfile, 'w');
if fid < 0
	error('Cannot open the log file %s.', logfile);
end
cleanup = onCleanup(@() fclose(fid)); %#ok<NASGU>
t0 = tic;
L = @(varargin) logline(fid, t0, varargin{:});
L('START', sprintf('port=%s minutes=%g range=%g seed=%d', port, minutes, range, seed));
printf('ComXim monkey test on %s for %g min, range +/-%g deg, seed %d. Log file: %s\n', port, minutes, range, seed, logfile);

timeout = 10;
speed = 40;
tt = mataa_turntable_open(port, timeout, 0, speed, false); % no cable lock: the test keeps its own range (#158)
mataa_turntable_zero(tt);
phys = 0;     % platter angle from the start position (for the range), from the commanded moves
known = 0;    % expected controller angle
nMoves = 0;   % moves since the last position reading (for the rounding tolerance)
rows = {};

wrap = @(a) a - 360 * round(a / 360);
ops   = {'moveby', 'moveto', 'position', 'zero', 'reopen', 'idle'};
p_ops = [0.40 0.25 0.25 0.03 0.04 0.03];

while toc(t0) < 60 * minutes
	op = ops{find(rand < cumsum(p_ops), 1)};
	arg = NaN;
	switch op
		case 'moveby'
			arg = random_angle();
			if abs(phys + arg) > range
				arg = -arg;
			end
			if abs(phys + arg) > range
				continue
			end
		case 'moveto'
			arg = round((2*rand - 1) * range * 100) / 100; % controller angle
			if abs(phys + wrap(arg - known)) > range
				continue
			end
		case 'idle'
			arg = 5 + 55 * rand;
	end

	lastwarn('');
	err = '';
	pos = NaN;
	t1 = tic;
	try
		switch op
			case 'moveby'
				mataa_turntable_moveby(tt, arg);
				phys = phys + arg; known = wrap(known + arg); nMoves = nMoves + 1;
			case 'moveto'
				d = wrap(arg - known);
				mataa_turntable_moveto(tt, arg, 0.05);
				phys = phys + d; known = arg; nMoves = 0; % moveto checks the position itself
			case 'position'
				pos = mataa_turntable_position(tt);
			case 'zero'
				mataa_turntable_zero(tt);
				known = 0; nMoves = 0;
			case 'reopen'
				speeds = [40 60 127];
				speed = speeds(randi(3));
				arg = speed;
				mataa_turntable_close(tt);
				tt = mataa_turntable_open(port, timeout, 0, speed, false); % no cable lock: the test keeps its own range (#158)
			case 'idle'
				pause(arg);
		end
	catch e
		err = sprintf('%s: %s', e.identifier, e.message);
	end
	dt = toc(t1);
	[wmsg, wid] = lastwarn();
	if strncmp(wid, 'Octave:', 7) % not from MATAA (e.g. Octave:mixed-string-concat in instrument-control)
		L('OCTWARN', sprintf('%s %s', wid, wmsg));
		wid = ''; wmsg = '';
	end
	mism = NaN;
	bad = false;
	if isfinite(pos)
		mism = wrap(pos - known);
		bad = abs(mism) > 0.05 + 0.02 * nMoves;
		if bad
			printf('  %.0f s: position %+.2f deg, expected %+.2f deg\n', toc(t0), pos, known);
		end
		known = pos; nMoves = 0;
	end
	row = struct('t', toc(t0) - dt, 'op', op, 'arg', arg, 'dt', dt, 'ok', isempty(err), 'err', err, ...
		'warn', wid, 'pos', pos, 'mismatch', mism, 'bad', bad);
	rows{end+1} = row; %#ok<AGROW>
	L('CALL', sprintf('%s(%g) %.3f s ok=%d pos=%g mismatch=%g warn=%s %s', op, arg, dt, isempty(err), pos, mism, wid, wmsg));
	if ~isempty(err)
		printf('  %.0f s: %s(%g) failed after %.1f s: %s\n', toc(t0), op, arg, dt, err);
		L('ERROR', err);
		% recover like a user would: close and reopen the connection, then read the position:
		recovered = false;
		for k = 1:3
			try
				mataa_turntable_close(tt);
				pause(5);
				tt = mataa_turntable_open(port, timeout, 0, speed, false); % no cable lock: the test keeps its own range (#158)
				p = mataa_turntable_position(tt);
				L('RECOVER', sprintf('reopened (attempt %d), position %+.2f deg (expected %+.2f deg)', k, p, known));
				% a failed move may or may not have been done:
				if any(strcmp(op, {'moveby', 'moveto'}))
					phys = phys + wrap(p - known);
				end
				known = p; nMoves = 0;
				recovered = true;
				break
			catch e
				L('RECOVER', sprintf('attempt %d failed: %s', k, e.message));
			end
		end
		if ~recovered
			printf('  The turntable cannot be reopened. Stopping.\n');
			break
		end
	end

	% random pause before the next call:
	u = rand;
	if u < 0.3
		gap = 0;
	elseif u < 0.6
		gap = 0.5 * rand;
	elseif u < 0.9
		gap = 0.5 + 2.5 * rand;
	else
		gap = 3 + 17 * rand;
	end
	pause(gap);
end

% back to the start position:
try
	if abs(phys) > 0.01
		mataa_turntable_moveby(tt, -phys);
		L('END', sprintf('moved back by %+.2f deg', -phys));
	end
	mataa_turntable_close(tt);
catch e
	L('END', sprintf('move back failed: %s', e.message));
	printf('Moving back to the start position failed (%s). The platter is about %+.1f deg from the start.\n', e.message, phys);
end

R = [rows{:}];
summarize(R);
printf('Seed: %d. Log file: %s\n', seed, logfile);

end % main function


function a = random_angle()
u = rand;
if u < 0.15
	m = 0.01 + 0.49 * rand;
elseif u < 0.75
	m = 1 + 9 * rand;
else
	m = 10 + 35 * rand;
end
a = round(m * 100) / 100 * sign(rand - 0.5);
end

function logline(fid, t0, tag, txt)
fprintf(fid, '%10.3f\t%-8s\t%s\n', toc(t0), tag, txt);
if exist('fflush')
	fflush(fid);
end
end

function summarize(R)
if isempty(R)
	printf('No calls.\n');
	return
end
printf('\n%-9s %5s %5s %5s %8s %8s %5s\n', 'call', 'n', 'fail', 'warn', 'dt_med', 'dt_max', 'pos!');
ops = unique({R.op});
for i = 1:numel(ops)
	x = R(strcmp({R.op}, ops{i}));
	dt = [x.dt];
	printf('%-9s %5d %5d %5d %8.3f %8.3f %5d\n', ops{i}, numel(x), sum(~[x.ok]), sum(~cellfun(@isempty, {x.warn})), ...
		median(dt), max(dt), sum([x.bad]));
end
end
