% Internal ComXim turntable driver used by the mataa_turntable_* functions.
%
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

classdef mataa_comxim_turntable < handle
	% Internal ComXim serial connection and command handling.
	properties (Access = private)
		port
		portName
		timeout
		settlingTime
		speedLevel
		synchronized = true
		singleCommand = 'TURNSINGLE'
		lock = true    % keep the rotation within -180..+180 degrees, never cross +/-180 (#158)
		rotation = 0   % tracked rotation from zero (degrees), with the lock on; +180 and -180 are different
	end

	properties (Constant, Access = private)
		driftLimit = 1 % degrees; larger differences between the controller reading and the tracked rotation are reported
	end

	methods
		function tt = mataa_comxim_turntable(port, timeout, settlingTime, speedLevel, lock)
			tt.timeout = timeout;
			tt.speedLevel = speedLevel;
			tt.settlingTime = settlingTime;
			tt.portName = port;
			tt.lock = logical(lock);
			tt.openPort();
			if tt.lock
				% Start the tracked rotation from the controller reading. This
				% assumes that the cables are not wound up.
				try
					tt.rotation = tt.readPosition();
				catch err
					error('MATAA:TurntableNoReadback', ...
						'The cable lock needs position readback (firmware V2R03C01 or later), which failed: %s Open the turntable with lock = false to use it without the lock.', err.message);
				end
				if abs(tt.rotation) > 179.995
					warning('MATAA:TurntableAtEndStop', ...
						'The turntable is at the +/-180 degree end stop, and the side it came from is not known (taken as %+g degrees). Be careful and check the cables for windup before moving it.', tt.rotation);
				end
			end
		end

		function locked = isLocked(tt)
			% True if the cable lock is on.
			locked = tt.lock;
		end

		function angle = trackedRotation(tt)
			% Tracked rotation (degrees) without querying the controller.
			angle = tt.rotation;
		end

		function angle = position(tt)
			% Controller reading (degrees). With the lock on: the tracked
			% rotation, updated from the controller reading.
			angle = tt.readPosition();
			if tt.lock
				tt.track(angle, tt.rotation);
				angle = tt.rotation;
			end
		end

		function zero(tt)
			% Define the current orientation as zero.
			tt.command('CT+SETZERO();');
			tt.rotation = 0;
		end

		function target = lockTarget(tt, angle, side)
			% Target of a move with the lock on: angle wrapped to -180..+180
			% degrees. The +/-180 degree end stop is taken on the side the
			% turntable is on (at zero: the side given by sign(side)), so that
			% the move does not cross it.
			target = mod(angle + 180, 360) - 180;
			if target == -180
				s = sign(tt.rotation);
				if s == 0
					s = sign(side);
				end
				if s == 0
					s = 1;
				end
				target = 180 * s;
			end
		end

		function delete(tt)
			% Close the serial port when the handle is destroyed (goes out of
			% scope, is cleared, or the function that opened it ends or fails).
			tt.port = [];
		end

		function close(tt)
			% Release the last reference to the serial port.
			tt.port = [];
		end

		function T = moveTime(tt, angle)
			% Expected time (s) for a move by angle (degrees) at the speed level
			% of this connection. Measured: about 3.7 s per 10 degrees at speed
			% levels of 40 and above, and no slower above that. Faster levels are
			% not calibrated, so the estimate is an upper limit there.
			secondsPerDegree = 0.37;
			T = secondsPerDegree * abs(double(angle));
		end

		function moveBy(tt, angle)
			tt.checkConnection();
			magnitude = sprintf('%.6f', abs(angle));
			if strcmp(magnitude, '0.000000')
				return
			end
			direction = angle < 0;
			try
				tt.command(sprintf('CT+%s(%d,%s);', tt.singleCommand, direction, magnitude), 'motion', tt.moveTime(angle));
			catch err
				if ~strcmp(tt.singleCommand, 'TURNSINGLE') || ...
						~strcmp(err.identifier, 'MATAA:TurntableUnknownCommand')
					rethrow(err)
				end
				% Older firmware uses the original misspelling. Only retry
				% after an explicit rejection, never after a timeout.
				tt.command(sprintf('CT+TRUNSINGLE(%d,%s);', direction, magnitude), 'motion', tt.moveTime(angle));
				tt.singleCommand = 'TRUNSINGLE';
			end
			if tt.lock
				tt.track(tt.readPosition(), tt.rotation + angle);
			end
			pause(tt.settlingTime);
		end

		function position = command(tt, request, response, expected)
			if nargin < 3
				response = 'ack';
			end
			if nargin < 4
				expected = 0; % expected duration of the command (s), added to the timeout
			end
			limit = tt.timeout + expected;
			tt.checkConnection();

			% Replies carry no transaction ID. After a timeout or interruption
			% a late acknowledgment or event must not satisfy a later command.
			tt.synchronized = false;
			flush(tt.port, 'input');
			start = tic;
			write(tt.port, uint8(request), 'uint8');
			lastSent = toc(start);
			% A query (position readback) is harmless to repeat. The controller sometimes
			% ignores a request and only sends its '#' heartbeat, so a query is sent again
			% if there is no reply after resendAfter seconds. Motion commands are never repeated.
			% If it still does not reply after reopenAfter seconds, the connection is
			% closed and reopened (this is what recovers it, re-sending alone does not), repeatedly while time is left, then the query is sent again.
			resendAfter = 3;
			reopenAfter = 15;
			nResent = 0; nReopened = 0; % counted for the timeout message
			lastReopen = 0; % time of the last (re)open, repeated every reopenAfter s while there is no reply and time is left
			repeatable = strcmp(response, 'position');
			buffer = '';
			raw = ''; % all bytes received, for the error message on timeout
			acknowledged = false;
			completed = false;
			position = NaN;
			tPosition = NaN; % time the angle was received
			ackGrace = 2; % s to wait for CR+OK after the angle; the angle alone is a complete answer to a query
			while toc(start) < limit
				if strcmp(response, 'position') && isfinite(position) && ~acknowledged && toc(start) - tPosition > ackGrace
					tt.synchronized = true; % angle received, no CR+OK (the next command flushes the input)
					return
				end
				if repeatable && ~isfinite(position) && toc(start) - lastReopen > reopenAfter && toc(start) + 10 < limit
					warning('MATAA:TurntableReopened', ...
						'No reply to %s for %g s. Reopening the connection.', request, reopenAfter);
					nReopened = nReopened + 1;
					tt.reopenPort();
					tt.synchronized = false;
					flush(tt.port, 'input');
					buffer = '';
					write(tt.port, uint8(request), 'uint8');
					lastSent = toc(start);
					lastReopen = lastSent;
					continue
				end
				if repeatable && ~isfinite(position) && toc(start) - lastSent > resendAfter % (the heartbeat keeps bytes coming, so test the time, not available)
					nResent = nResent + 1;
					flush(tt.port, 'input');
					buffer = '';
					write(tt.port, uint8(request), 'uint8');
					lastSent = toc(start);
					continue
				end
				available = tt.port.NumBytesAvailable;
				if available == 0
					pause(min(0.01, max(0, limit - toc(start))));
					continue
				end
				bytes = read(tt.port, min(available, 1024), 'uint8');
				buffer = [buffer, char(bytes(:).')]; %#ok<AGROW>
				raw = [raw, char(bytes(:).')]; %#ok<AGROW>
				raw = raw(max (1,end-63):end); % keep the last 64 bytes
				buffer(buffer == '#') = ';'; % Asynchronous heartbeat bytes. A '#' can take the place of the ';' that ends a reply (#152), so it ends a frame (empty frames are skipped).
				if strcmp(response, 'position')
					% The degree symbol can be the only end marker for the
					% offset reading. Accept UTF-8 and single-byte encoding.
					buffer = strrep(buffer, char([194 176]), ';');
					buffer = strrep(buffer, char([161 227]), ';'); % GBK (observed on hardware)
					buffer = strrep(buffer, char(176), ';');
				end
				% Every reply starts with CR+ or OffsetAngle. If the terminator of the
				% previous reply was lost (or a reply was cut off, e.g. by closing the
				% port during a reply), end the previous frame there (#152):
				% (no regexprep: it fails on bytes that are not valid UTF-8, e.g. garbled bytes)
				k = [strfind(buffer, 'CR+'), strfind(buffer, 'OffsetAngle')];
				k = sort(k(k > 1));
				for i = numel(k):-1:1
					before = buffer(k(i)-1);
					if ~any(before == [';', char(13), char(10)]) && ~(before == '+' && buffer(k(i)) == 'O') % (CR+OffsetAngle is one reply)
						buffer = [buffer(1:k(i)-1), ';', buffer(k(i):end)];
					end
				end

				while true
					ending = find(buffer == ';' | buffer == char(13) | buffer == char(10), 1);
					if isempty(ending)
						break
					end
					frame = strtrim(buffer(1:ending-1));
					buffer = buffer(ending+1:end);
					% Accept a reply with extra bytes at its end (seen once: CR+OKG, #152):
					if strncmp(frame, 'CR+OK', 5)
						acknowledged = true;
					elseif strncmp(frame, 'CR+EVENT=TB_END', 15)
						completed = true;
					elseif strncmp(frame, 'CR+ERR=', 7)
						tt.synchronized = true;
						id = 'MATAA:TurntableCommandRejected';
						if strcmp(frame, 'CR+ERR=52')
							id = 'MATAA:TurntableUnknownCommand';
						end
						error(id, 'ComXim rejected %s (%s).', request, frame);
					elseif strcmp(response, 'position') && all(double(frame) < 128) % (regexp fails on bytes that are not valid UTF-8)
						parts = regexp(frame, ...
							'^(?:CR\+)?OffsetAngle\s*=\s*([+-]?\d+(?:\.\d+)?)\s*(CR\+OK)?$', ...
							'tokens', 'once');
						if ~isempty(parts)
							position = str2double(parts{1});
							tPosition = toc(start);
							acknowledged = acknowledged || (numel(parts) > 1 && strcmp(parts{2}, 'CR+OK'));
						end
					end
				end
				% A move is complete with TB_END also if its CR+OK was garbled (the
				% heartbeat can corrupt the end of a reply, #152). The input was
				% flushed before the move, so TB_END is from this move.
				if (acknowledged && (strcmp(response, 'ack') || ...
						(strcmp(response, 'position') && isfinite(position)))) || ...
						(strcmp(response, 'motion') && completed)
					tt.synchronized = true;
					return
				end
				if numel(buffer) > 4096
					error('MATAA:TurntableInvalidResponse', ...
						'Unterminated ComXim response to %s.', request);
				end
			end
			if isempty (raw)
				got = 'no bytes received at all';
			else
				got = sprintf ('last bytes received (hex): %s', strtrim (sprintf ('%02X ', double (raw))));
			end
			error('MATAA:TurntableTimeout', ...
				'Timed out after %.4g seconds waiting for the %s response to %s (%s; query re-sent %d times, connection reopened %d times).', ...
				limit, response, request, got, nResent, nReopened);
		end
	end

	methods (Access = private)
		function angle = readPosition(tt)
			angle = tt.command('CT+GETOFFSETANGLE();', 'position');
		end

		function track(tt, reading, expected)
			% Update the tracked rotation from the controller reading (-180..+180
			% degrees): the angle equivalent to the reading that is nearest to
			% the expected rotation. This absorbs the rounding of each move by
			% the controller and keeps the side of the +/-180 degree end stop.
			d = mod(reading - expected + 180, 360) - 180;
			if abs(d) > tt.driftLimit
				warning('MATAA:TurntablePositionDrift', ...
					'The turntable reports %+.2f degrees, but %+.2f degrees were expected. It may have been moved outside MATAA, or a move went wrong. The tracked rotation is set to %+.2f degrees. Check the cables for windup.', ...
					reading, mod(expected + 180, 360) - 180, expected + d);
			end
			tt.rotation = expected + d;
		end

		function openPort(tt)
			% Open the serial port and set up the controller.
			tt.port = serialport(tt.portName, 115200);
			tt.port.Timeout = min(tt.timeout, 1);
			tt.synchronized = true;
			try
				tt.command('CT();');
			catch err
				% Some firmware versions reject the bare probe (ERR=52). The
				% device did answer, so continue with the real setup commands.
				if ~strcmp(err.identifier, 'MATAA:TurntableUnknownCommand')
					rethrow(err)
				end
			end
			tt.command('CT+EVENT(1);');
			tt.command(sprintf('CT+SETSPEED(%d);', tt.speedLevel));
		end

		function reopenPort(tt)
			% Recovery from a controller that only sends its heartbeat: re-sending
			% on the same connection does not help, closing and reopening does.
			tt.port = [];
			pause(5); % 1 s was not enough in a test; 5 s worked
			tt.openPort();
		end

		function checkConnection(tt)
			if isempty(tt.port)
				error('MATAA:TurntableClosed', 'The turntable connection is closed.');
			end
			if ~tt.synchronized
				error('MATAA:TurntableUnsynchronized', ...
					'The previous command did not finish. Check that the turntable is idle, then close and reopen the connection.');
			end
		end
	end
end
