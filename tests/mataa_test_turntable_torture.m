function R = mataa_test_turntable_torture(port, speedLevel, step, nRep, gaps, idleTime, logfile)

% function R = mataa_test_turntable_torture(port, speedLevel, step, nRep, gaps, idleTime, logfile)
%
% DESCRIPTION:
% Stress test of the serial communication with a ComXim turntable, to find out when, where and how the controller stops answering. The test talks to the controller directly over the serial port (not through the MATAA turntable driver), so that nothing is hidden by the driver's re-sending and input flushing. Every byte sent and received is written with a time stamp to a log file.
%
% The test runs these phases (the platter moves back and forth by +/-step, so it stays near its start position):
%   idle:       listen only, for idleTime seconds (heartbeat '#' interval).
%   query:      position queries (CT+GETOFFSETANGLE) one after the other, with a pause of gap seconds between them.
%   move+query: move, wait gap seconds after the end of the move (CR+EVENT=TB_END), then query the position right away.
%   move+move:  moves only, with gap seconds between the end of one move and the next move. One position check per gap value.
%   mid-move:   a position query sent halfway through a move.
% Each phase is repeated nRep times for each value in gaps (mid-move: nRep times).
%
% A command without a complete reply within its time limit counts as a failure. The test then finds out how the controller can be brought back: by position queries (up to 3, 3 s each), and if that does not help by closing and reopening the port (up to 3 times, 5 s pause before each). If nothing helps, the test stops. Replies that arrive after their command timed out show up as STALE in the log of the next command. Position replies are compared with the position expected from the moves (to find moves that were acknowledged but not done, or done twice).
%
% At the end a summary per phase, gap and command is printed: number of commands, failures, stale replies, latency (median and max), position mismatches and how the failures were recovered.
%
% The turntable must be idle and not used by any other program. Stop the test with Ctrl-C; the log file is kept.
%
% INPUT:
% port: serial device, e.g. '/dev/ttyUSB0'.
% speedLevel (optional): ComXim speed level 0..127 (higher is slower). Default: 40.
% step (optional): size of the back-and-forth moves in degrees. Default: 5.
% nRep (optional): number of repetitions for each gap value. Default: 10.
% gaps (optional): pauses between commands in seconds (see phases above). Default: [2 1 0.5 0.2 0.1 0].
% idleTime (optional): duration of the idle phase in seconds (0 = no idle phase). Default: 30.
% logfile (optional): name of the log file. Default: comxim_torture_YYYYMMDD_HHMMSS.log in the current directory.
%
% OUTPUT:
% R: struct with the results of each command (R.rows), the times of the heartbeat bytes (R.heartbeat, seconds from the start), the number of heartbeat bytes that end or cut a reply (R.hashterm), and the name of the log file (R.logfile).
%
% LOG FILE:
% One line per event: time (s from start), phase, tag, text. Tags: TX (sent), RX (received bytes; CR, LF as \r, \n, other non-printable bytes in hex <..>), DONE, TIMEOUT, ERR, STALE (reply received before the next command, i.e. late), UNKNOWN (unexpected frame), HASHTERM (a '#' heartbeat right after a reply character, i.e. in place of its terminator or inside the reply, #152; the test takes '#' as the end of a reply, like the driver), SPLIT (a reply without terminator, ended at the start of the next reply, CR+ or OffsetAngle, like the driver does), GARBLED (CR+OK or CR+EVENT=TB_END with extra bytes at its end, e.g. CR+OKG; accepted, like the driver does), OPENJUNK (bytes received right after opening the port, e.g. the rest of a reply cut off by closing the port; discarded), OPEN, REOPEN, RESULT.
%
% EXAMPLE:
% Default test (takes about 20 minutes with a 5 degree step):
%   addpath /path/to/mataa/mataa_tools /path/to/mataa/tests
%   R = mataa_test_turntable_torture ('/dev/ttyUSB0');
%
% Short test with small gaps only:
%   R = mataa_test_turntable_torture ('/dev/ttyUSB0', 40, 5, 5, [0.2 0], 0);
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

if nargin < 1 || isempty(port),       error('PORT is required.'); end
if nargin < 2 || isempty(speedLevel), speedLevel = 40; end
if nargin < 3 || isempty(step),       step = 5; end
if nargin < 4 || isempty(nRep),       nRep = 10; end
if nargin < 5 || isempty(gaps),       gaps = [2 1 0.5 0.2 0.1 0]; end
if nargin < 6 || isempty(idleTime),   idleTime = 30; end
if nargin < 7 || isempty(logfile),    logfile = sprintf('comxim_torture_%s.log', datestr(now, 'yyyymmdd_HHMMSS')); end

validateattributes(speedLevel, {'numeric'}, {'real','scalar','integer','>=',0,'<=',127});
validateattributes(step, {'numeric'}, {'real','scalar','finite','positive'});
validateattributes(nRep, {'numeric'}, {'real','scalar','integer','positive'});
validateattributes(gaps, {'numeric'}, {'real','vector','finite','nonnegative'});
validateattributes(idleTime, {'numeric'}, {'real','scalar','finite','nonnegative'});

if exist('OCTAVE_VERSION', 'builtin')
	pkg('load', 'instrument-control');
end

fid = fopen(logfile, 'w');
if fid < 0
	error('Cannot open the log file %s.', logfile);
end
cleanup = onCleanup(@() fclose(fid)); %#ok<NASGU>

% The serial port object is kept in a handle (containers.Map), so that copies of S do not keep the port open when it is closed and reopened.
S = struct('H', containers.Map(), 'portName', port, 'speed', speedLevel, 't0', tic, 'fid', fid, ...
	'buf', '', 'queue', {cell(0,2)}, 'heartbeat', [], 'dead', false, 'rows', {{}}, ...
	'expected', 0, 'single', 'TURNSINGLE', 'hashterm', 0, 'split', 0, 'garbled', 0);

Q = 'CT+GETOFFSETANGLE();';
tMove = 0.37 * step; % s, measured at speed levels >= 40 (faster levels are faster)
nMoves = nRep * (2*numel(gaps) + 1);
tEst = idleTime + nMoves * (tMove + 0.5) + 2 * nRep * sum(gaps) + nRep * numel(gaps) * 0.2;
printf('ComXim torture test on %s, speed level %d, step %g deg, %d repetitions, gaps [%s] s.\n', ...
	port, speedLevel, step, nRep, strtrim(sprintf('%g ', gaps)));
printf('Estimated duration: %.0f min. Log file: %s\n', tEst/60, logfile);

for k = 1:3 % (a garbled reply during the set-up makes the opening fail)
	[S, ok] = tt_open(S, 'open');
	if ok, break; end
end
if ~ok
	error('Cannot open and set up the turntable on %s. See %s.', port, logfile);
end
[S, r] = tt_cmd(S, 'open', 'CT+GETFWV();', need(1, 0, 0), 5);
[S, r] = tt_cmd(S, 'open', 'CT+SETZERO();', need(1, 0, 0), 5);
if ~r.ok
	error('CT+SETZERO failed (%s). See %s.', r.err, logfile);
end
[S, r] = tt_cmd(S, 'open', Q, need(1, 0, 1), 5);
if r.ok
	S.expected = r.pos;
end

% idle:
if idleTime > 0
	phase = 'idle';
	printf('Phase %s (%g s)...\n', phase, idleTime);
	t1 = toc(S.t0);
	while toc(S.t0) - t1 < idleTime
		S = pump(S, phase);
		for i = 1:size(S.queue, 1)
			logline(S, phase, 'UNKNOWN', S.queue{i,2});
		end
		S.queue = cell(0,2);
		pause(0.05);
	end
	hb = S.heartbeat(S.heartbeat >= t1);
	if numel(hb) > 1
		printf('  heartbeat: %d bytes, interval median %.2f s, max %.2f s\n', numel(hb), median(diff(hb)), max(diff(hb)));
	else
		printf('  heartbeat: %d bytes\n', numel(hb));
	end
end

% query:
phase = 'query';
for g = gaps(:)'
	if S.dead, break; end
	printf('Phase %s, gap %g s...\n', phase, g);
	for k = 1:nRep
		[S, r] = tt_cmd(S, phase, Q, need(1, 0, 1), 5);
		S = record(S, phase, g, k, 'query', r);
		if S.dead, break; end
		pause(g);
	end
end

% move+query:
phase = 'move+query';
sgn = 1;
for g = gaps(:)'
	if S.dead, break; end
	printf('Phase %s, gap %g s...\n', phase, g);
	for k = 1:nRep
		a = sgn * step; sgn = -sgn;
		[S, r] = do_move(S, phase, a);
		S = record(S, phase, g, k, 'move', r);
		if S.dead, break; end
		pause(g);
		[S, r] = tt_cmd(S, phase, Q, need(1, 0, 1), 5);
		S = record(S, phase, g, k, 'query', r);
		if S.dead, break; end
	end
end

% move+move:
phase = 'move+move';
for g = gaps(:)'
	if S.dead, break; end
	printf('Phase %s, gap %g s...\n', phase, g);
	for k = 1:nRep
		a = sgn * step; sgn = -sgn;
		[S, r] = do_move(S, phase, a);
		S = record(S, phase, g, k, 'move', r);
		if S.dead, break; end
		pause(g);
	end
	if S.dead, break; end
	pause(1);
	[S, r] = tt_cmd(S, phase, Q, need(1, 0, 1), 5);
	S = record(S, phase, g, 0, 'check', r);
end

% mid-move query:
phase = 'mid-move';
if ~S.dead
	printf('Phase %s...\n', phase);
end
for k = 1:nRep
	if S.dead, break; end
	a = sgn * step; sgn = -sgn;
	[S, r] = tt_send(S, phase, move_request(S, a), true);
	pause(0.5 * 0.37 * abs(a));
	[S, rq] = tt_send(S, phase, Q, false); %#ok<ASGLU> (the replies to both are collected in r)
	[S, r] = tt_wait(S, phase, r, need(2, 1, 1), 0.37*abs(a) + 10);
	if r.ok
		S.expected = S.expected + a;
	end
	S = record(S, phase, NaN, k, 'move+query', r);
end

% back to the start position:
if ~S.dead
	[S, r] = tt_cmd(S, 'end', Q, need(1, 0, 1), 5);
	if r.ok && abs(wrap(r.pos)) > 0.05
		[S, r] = do_move(S, 'end', -wrap(r.pos));
	end
end

summarize(S);
R = struct('rows', [S.rows{:}], 'heartbeat', S.heartbeat, 'hashterm', S.hashterm, 'split', S.split, 'garbled', S.garbled, 'logfile', logfile);
printf('Log file: %s\n', logfile);
H = S.H;
if isKey(H, 'port'), remove(H, 'port'); end

end % main function


% ---------------------------------------------------------------------------

function n = need(ack, fin, pos)
% Completion condition of a command: number of CR+OK, CR+EVENT=TB_END required, position reply required.
n = struct('ack', ack, 'fin', fin, 'pos', pos);
end

function a = wrap(a)
a = a - 360 * round(a / 360);
end

function logline(S, phase, tag, txt)
fprintf(S.fid, '%10.3f\t%-10s\t%-7s\t%s\n', toc(S.t0), phase, tag, txt);
if exist('fflush')
	fflush(S.fid);
end
end

function s = esc(c)
% Printable version of received bytes.
s = '';
for ch = double(c)
	if ch == 13
		s = [s '\r'];
	elseif ch == 10
		s = [s '\n'];
	elseif ch < 32 || ch > 126
		s = [s sprintf('<%02X>', ch)];
	else
		s = [s char(ch)];
	end
end
end

function [S, ok] = tt_open(S, phase)
% Open (or close and reopen) the port and set up the controller like mataa_turntable_open.
ok = false;
H = S.H;
if isKey(H, 'port')
	remove(H, 'port');
	logline(S, phase, 'REOPEN', 'port closed, waiting 5 s');
	pause(5);
end
try
	H('port') = serialport(S.portName, 115200);
catch err
	logline(S, phase, 'OPENERR', err.message);
	return
end
S.buf = '';
S.queue = cell(0,2);
logline(S, phase, 'OPEN', S.portName);
% discard what is left from before (e.g. the rest of a reply cut off by closing the port):
pause(0.2);
S = pump(S, phase);
for i = 1:size(S.queue, 1)
	logline(S, phase, 'OPENJUNK', S.queue{i,2});
end
if ~isempty(S.buf)
	logline(S, phase, 'OPENJUNK', esc(S.buf));
end
S.buf = '';
S.queue = cell(0,2);
[S, r] = tt_cmd(S, phase, 'CT();', need(1, 0, 0), 5);
if ~r.ok && ~strcmp(r.err, 'CR+ERR=52')
	return
end
[S, r] = tt_cmd(S, phase, 'CT+EVENT(1);', need(1, 0, 0), 5);
if ~r.ok, return; end
[S, r] = tt_cmd(S, phase, sprintf('CT+SETSPEED(%d);', S.speed), need(1, 0, 0), 5);
ok = r.ok;
end

function S = pump(S, phase)
% Read the bytes available, log them, remove the heartbeat bytes and split the rest into frames (S.queue: time, frame).
H = S.H;
try
	p = H('port');
	n = p.NumBytesAvailable;
	if n == 0
		return
	end
	b = read(p, n, 'uint8');
catch err
	logline(S, phase, 'RXERR', err.message);
	return
end
c = char(b(:).');
t = toc(S.t0);
logline(S, phase, 'RX', esc(c));
nh = sum(c == '#');
S.heartbeat(end+1:end+nh) = t;
% A '#' right after a frame character (not after a terminator) ends or cuts a frame (#152): log it.
ctx = [S.buf c];
for j = numel(S.buf) + find(c == '#')
	k = j - 1;
	while k > 0 && ctx(k) == '#', k = k - 1; end
	if k > 0 && ~any(ctx(k) == [';' char(13) char(10)])
		S.hashterm = S.hashterm + 1;
		logline(S, phase, 'HASHTERM', esc(ctx(max(1, k-20):j)));
	end
end
c(c == '#') = ';'; % the heartbeat ends a frame, like in the driver (#152)
buf = [S.buf c];
buf = strrep(buf, char([194 176]), ';'); % degree sign, UTF-8
buf = strrep(buf, char([161 227]), ';'); % degree sign, GBK
buf = strrep(buf, char(176), ';');       % degree sign, single byte
% Every reply starts with CR+ or OffsetAngle: end an unterminated frame there, like the driver (#152), and log it:
% (no regexp: it fails on bytes that are not valid UTF-8, e.g. garbled bytes)
k = [strfind(buf, 'CR+'), strfind(buf, 'OffsetAngle')];
k = sort(k(k > 1));
for i = numel(k):-1:1
	before = buf(k(i)-1);
	if ~any(before == [';', char(13), char(10)]) && ~(before == '+' && buf(k(i)) == 'O') % (CR+OffsetAngle is one reply)
		S.split = S.split + 1;
		logline(S, phase, 'SPLIT', esc(buf(max(1, k(i)-20):min(end, k(i)+12))));
		buf = [buf(1:k(i)-1), ';', buf(k(i):end)];
	end
end
while true
	e = find(buf == ';' | buf == char(13) | buf == char(10), 1);
	if isempty(e), break; end
	f = strtrim(buf(1:e-1));
	buf = buf(e+1:end);
	if ~isempty(f)
		S.queue(end+1,:) = {t, f};
	end
end
S.buf = buf;
end

function [S, r] = tt_send(S, phase, request, drain)
% Send a request. With drain = true, frames received before are logged as STALE and discarded.
r = struct('request', request, 'tSend', NaN, 'nAck', 0, 'tAck', NaN, 'tEnd', NaN, 'pos', NaN, ...
	'tPos', NaN, 'err', '', 'note', '', 'ok', false, 'lat', NaN, 'stale', 0);
if drain
	S = pump(S, phase);
	r.stale = size(S.queue, 1);
	for i = 1:r.stale
		logline(S, phase, 'STALE', S.queue{i,2});
	end
	S.queue = cell(0,2);
end
H = S.H;
try
	write(H('port'), uint8(request), 'uint8');
catch err
	logline(S, phase, 'TXERR', err.message);
end
r.tSend = toc(S.t0);
logline(S, phase, 'TX', request);
end

function [S, r] = tt_wait(S, phase, r, expect, limit)
% Wait until the condition expect is met or limit seconds after sending.
while toc(S.t0) - r.tSend < limit
	S = pump(S, phase);
	while ~isempty(S.queue)
		t = S.queue{1,1};
		f = S.queue{1,2};
		S.queue(1,:) = [];
		if (strncmp(f, 'CR+OK', 5) && numel(f) > 5) || (strncmp(f, 'CR+EVENT=TB_END', 15) && numel(f) > 15)
			S.garbled = S.garbled + 1; % reply with extra bytes at its end (seen: CR+OKG), accepted like the driver does (#152)
			logline(S, phase, 'GARBLED', esc(f));
		end
		if strncmp(f, 'CR+OK', 5)
			r.nAck = r.nAck + 1;
			if isnan(r.tAck), r.tAck = t; end
		elseif strncmp(f, 'CR+EVENT=TB_END', 15)
			r.tEnd = t;
		elseif strncmp(f, 'CR+ERR=', 7)
			r.err = f;
			r.lat = t - r.tSend;
			logline(S, phase, 'ERR', sprintf('%s after %.3f s', f, r.lat));
			return
		else
			p = {};
			if all(double(f) < 128) % (regexp fails on bytes that are not valid UTF-8)
				p = regexp(f, '^(?:CR\+)?OffsetAngle\s*=\s*([+-]?\d+(?:\.\d+)?)\s*(CR\+OK)?$', 'tokens', 'once');
			end
			if ~isempty(p)
				r.pos = str2double(p{1});
				r.tPos = t;
				if numel(p) > 1 && strcmp(p{2}, 'CR+OK')
					r.nAck = r.nAck + 1;
				end
			else
				logline(S, phase, 'UNKNOWN', f);
			end
		end
	end
	done = r.nAck >= expect.ack && (~expect.fin || isfinite(r.tEnd)) && (~expect.pos || isfinite(r.pos));
	if ~done && expect.pos && isfinite(r.pos) && (~expect.fin || isfinite(r.tEnd)) && toc(S.t0) - r.tPos > 2
		done = true;
		r.note = 'noack'; % angle without CR+OK, accepted like the driver does
	end
	if ~done && expect.fin && isfinite(r.tEnd) && (~expect.pos || isfinite(r.pos))
		done = true;
		r.note = 'noack'; % move complete with TB_END, CR+OK missing or garbled; accepted like the driver does (#152)
	end
	if done
		r.ok = true;
		r.lat = toc(S.t0) - r.tSend;
		logline(S, phase, 'DONE', sprintf('%s %.3f s %s', r.request, r.lat, r.note));
		return
	end
	pause(0.005);
end
r.err = 'timeout';
logline(S, phase, 'TIMEOUT', sprintf('%s after %g s (CR+OK: %d, TB_END: %d, angle: %d)', ...
	r.request, limit, r.nAck, isfinite(r.tEnd), isfinite(r.pos)));
end

function [S, r] = tt_cmd(S, phase, request, expect, limit)
[S, r] = tt_send(S, phase, request, true);
[S, r] = tt_wait(S, phase, r, expect, limit);
end

function req = move_request(S, a)
req = sprintf('CT+%s(%d,%.6f);', S.single, a < 0, abs(a));
end

function [S, r] = do_move(S, phase, a)
% Move by a degrees and wait for CR+OK and CR+EVENT=TB_END. Falls back to the misspelt command of old firmware.
limit = 0.37 * abs(a) + 10;
[S, r] = tt_cmd(S, phase, move_request(S, a), need(1, 1, 0), limit);
if strcmp(r.err, 'CR+ERR=52') && strcmp(S.single, 'TURNSINGLE')
	S.single = 'TRUNSINGLE';
	[S, r] = tt_cmd(S, phase, move_request(S, a), need(1, 1, 0), limit);
end
if r.ok
	S.expected = S.expected + a;
end
end

function [S, how, pos] = recover(S, phase)
% Find out what brings the controller back after a failure: queries, then reopening the port.
Q = 'CT+GETOFFSETANGLE();';
pos = NaN;
for k = 1:3
	[S, r] = tt_cmd(S, phase, Q, need(1, 0, 1), 3);
	if r.ok
		how = sprintf('query%d', k);
		pos = r.pos;
		return
	end
end
for k = 1:3
	[S, ok] = tt_open(S, phase);
	if ok
		[S, r] = tt_cmd(S, phase, Q, need(1, 0, 1), 5);
		if r.ok
			how = sprintf('reopen%d', k);
			pos = r.pos;
			return
		end
	end
end
how = 'dead';
S.dead = true;
end

function S = record(S, phase, gap, k, kind, r)
% Store the result of a command. After a failure, try to recover and note how.
how = '';
if ~r.ok
	printf('  %s, gap %g s, #%d: %s %s (%s)\n', phase, gap, k, kind, r.request, r.err);
	[S, how, pos] = recover(S, phase);
	printf('    recovered by: %s\n', how);
	if isfinite(pos)
		S.expected = pos; % unknown whether a failed move was done
	end
end
mism = NaN;
if r.ok && any(strcmp(kind, {'query', 'check'}))
	mism = wrap(r.pos - S.expected);
	if abs(mism) > 0.1
		printf('  %s, gap %g s, #%d: position %+.2f deg, expected %+.2f deg\n', phase, gap, k, r.pos, S.expected);
		S.expected = r.pos;
	end
end
row = struct('phase', phase, 'gap', gap, 'k', k, 'kind', kind, 'request', r.request, 'ok', r.ok, ...
	'err', r.err, 'note', r.note, 'lat', r.lat, 'stale', r.stale, 'pos', r.pos, 'mismatch', mism, ...
	'recovery', how, 't', r.tSend);
S.rows{end+1} = row;
logline(S, phase, 'RESULT', sprintf('gap=%g k=%d kind=%s ok=%d err=%s note=%s lat=%.3f stale=%d pos=%g mismatch=%g recovery=%s', ...
	gap, k, kind, r.ok, r.err, r.note, r.lat, r.stale, r.pos, mism, how));
end

function summarize(S)
if isempty(S.rows)
	printf('No results.\n');
	return
end
rows = [S.rows{:}];
keys = cell(1, numel(rows));
for i = 1:numel(rows)
	keys{i} = sprintf('%s|%g|%s', rows(i).phase, rows(i).gap, rows(i).kind);
end
order = {};
for i = 1:numel(keys)
	if ~any(strcmp(order, keys{i}))
		order{end+1} = keys{i}; %#ok<AGROW>
	end
end
printf('\n%-10s %5s %-10s %4s %4s %5s %5s %8s %8s %5s  %s\n', 'phase', 'gap', 'command', 'n', 'fail', 'noack', 'stale', 'lat_med', 'lat_max', 'pos!', 'recovery');
for i = 1:numel(order)
	j = strcmp(keys, order{i});
	x = rows(j);
	lat = [x.lat];
	lat = lat(isfinite(lat));
	if isempty(lat), lat = NaN; end
	mism = [x.mismatch];
	rec = {x.recovery};
	rec = rec(~cellfun(@isempty, rec));
	if isempty(rec)
		recs = '';
	else
		u = unique(rec);
		recs = strjoin(cellfun(@(s) sprintf('%s x%d', s, sum(strcmp(rec, s))), u, 'UniformOutput', false), ', ');
	end
	if isnan(x(1).gap), gs = '-'; else, gs = sprintf('%g', x(1).gap); end
	printf('%-10s %5s %-10s %4d %4d %5d %5d %8.3f %8.3f %5d  %s\n', x(1).phase, gs, x(1).kind, numel(x), ...
		sum(~[x.ok]), sum(strcmp({x.note}, 'noack')), sum([x.stale]), median(lat), max(lat), sum(abs(mism) > 0.1), recs);
end
hb = S.heartbeat;
if numel(hb) > 1
	printf('Heartbeat: %d bytes, interval median %.2f s, max %.2f s.\n', numel(hb), median(diff(hb)), max(diff(hb)));
end
printf('Heartbeat bytes that end or cut a reply (HASHTERM in the log): %d.\n', S.hashterm);
printf('Replies without terminator, split at the start of the next reply (SPLIT in the log): %d.\n', S.split);
printf('Replies with extra bytes at their end (GARBLED in the log): %d.\n', S.garbled);
if S.dead
	printf('The test stopped early: the controller did not answer after reopening the port.\n');
end
end
