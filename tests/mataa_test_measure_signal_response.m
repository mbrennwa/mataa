function mataa_test_measure_signal_response

% function mataa_test_measure_signal_response
%
% DESCRIPTION:
% Tests mataa_measure_signal_response and functions that use it without audio hardware (issues #62, #70, #105). PlayRec, the PlayRec initialisation and the user prompt (input) are replaced by test functions: the "audio interface" returns the test signal (loopback) with a gain that can be set per call. Checks: one over-range channel in a test signal with more than one channel, a channel above the DAC limit when the signal is given in volts, a repeated measurement after clipping, and the units returned for cal data without DAC or ADC data. Also checks mataa_measure_sine_distortion with a signal length T*fs that is not an integer, and the sample-rate error of mataa_measure_impedance (issue #70). The test uses a temporary HOME directory, so the user's settings file is not touched (Linux and macOS only). Also (#105): the PlayRec stub is a loopback per channel (input c records output c) and checks that the number of data channels matches the output channels; a single-channel signal with ADC channel 2 is played on outputs 1 and 2; two signals on outputs 1, 2 recorded on inputs 3, 4; cal = [] with two channels; mataa_measure_IR with loopback and one cal for both channels. Also (#119): the unit 'digital' is a deprecated alias of 'FS' (same result, with a warning). Also: cal data with ADC but without SENSOR is calibrated with a 1 V/V sensor (#129); mataa_measure_multitone with a level in V and without cal_REF (#128); smoothed impedance phase across +/-180 degrees (#136); clipping is reported (warning) also with verbose = 0 (#131); loopback = [] in mataa_measure_IR is the default (#134); input checks of mataa_measure_signal_response and mataa_measure_IR (#133, #138).
%
% EXAMPLE:
%   addpath /path/to/mataa/tests
%   mataa_test_measure_signal_response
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

if strcmp (mataa_computer, 'PCWIN')
	disp ('mataa_test_measure_signal_response: skipped on Windows.');
	return
end

global __loopback_gain __answers __n_rec __play __init __delay __fir
home0 = getenv ('HOME');
home = tempname ();
mkdir (home);
setenv ('HOME', home);
stubs = tempname ();
mkdir (stubs);
__write (fullfile (stubs, 'playrec.m'), {
	'function out = playrec (cmd, varargin)'
	'global __loopback_gain __n_rec __play __delay __fir'
	'persistent page_data is_init'
	'switch cmd'
	'	case ''playrec'' % loopback: input channel c records output channel c (zero if output c is not played)'
	'		d = varargin{1}; outch = varargin{2}; inch = varargin{4};'
	'		if columns (d) ~= numel (outch), error (''playrec stub: %i data channels for %i output channels'', columns (d), numel (outch)); end'
	'		__play = struct (''outch'', outch, ''inch'', inch);'
	'		page_data = zeros (rows (d), numel (inch));'
	'		for k = 1:numel (inch), j = find (outch == inch(k)); if ~isempty (j), page_data(:,k) = d(:,j); end, end'
	'		out = 1;'
	'	case ''getRec'''
	'		__n_rec = __n_rec + 1;'
	'		out = page_data .* __loopback_gain(min (__n_rec, end), 1:columns (page_data));'
	'		if ~isempty (__delay), for k = 1:columns (out), dk = __delay(min (k, end)); if dk > 0, out(:,k) = [zeros(dk, 1) ; out(1:end-dk,k)]; end, end, end % latency (samples), one value for all channels or one per channel'
	'		if ~isempty (__fir), out = conv2 (out, __fir(:), ''same''); end % zero-phase (linear-phase, centred) filter: responds before the bulk latency, like the filters of an audio interface'
	'	case ''getDevices'''
	'		out = struct (''deviceID'', 0, ''name'', ''TEST DEVICE'', ''hostAPI'', ''ALSA'', ''defaultSampleRate'', 48000, ''inputChans'', 8, ''outputChans'', 8);'
	'	case ''init'''
	'		is_init = true; out = [];'
	'	case ''isInitialised'''
	'		out = ~isempty (is_init) && is_init;'
	'	case ''reset'''
	'		is_init = false; out = [];'
	'	otherwise'
	'		out = [];'
	'end'});
__write (fullfile (stubs, 'mataa_audio_init.m'), {
	'function ok = mataa_audio_init (varargin)'
	'global __init'
	'__init = varargin;'
	'ok = true;'});
__write (fullfile (stubs, 'input.m'), {
	'function a = input (prompt, varargin)'
	'global __answers'
	'a = __answers{1};'
	'__answers(1) = [];'});
w = warning ('off', 'all');
addpath (stubs);
unwind_protect
	evalc ('mataa_settings (''reset'');');
	mataa_settings ('audio_InputDeviceName', 'TEST DEVICE');
	mataa_settings ('audio_OutputDeviceName', 'TEST DEVICE');

	fs = 48000;
	x = 0.5 * sin (2*pi*1000*(0:4799)'/fs);

	% one channel of two above full scale (digital) -> error:
	__loopback_gain = [1 1]; __n_rec = 0; __answers = {};
	try
		evalc ('mataa_measure_signal_response ([x 2.5*x], fs, 0.01, 1, [1 2]);');
		ok = false;
	catch err
		ok = ~isempty (strfind (err.message, 'higher than 1.0'));
	end
	__check (ok, 'one over-range channel (digital) is detected');

	% clipping in one channel, other channel fine -> ask once, repeat, then succeed:
	__loopback_gain = [2.5 1 ; 1 1]; __n_rec = 0; __answers = {'Y'};
	evalc ('[y,in,t] = mataa_measure_signal_response ([x x], fs, 0.01, 1, [1 2]);');
	__check (__n_rec == 2 && isempty (__answers), 'repeated measurement after clipping');
	__check (max (abs (y(:,1))) < 0.95, 'data from the repeated measurement returned');

	% clipping without verbose (#131): no prompt (no answers queued), no repetition, but a warning with the identifier mataa:signal_clipped; no warning without clipping:
	__loopback_gain = [2.5 1]; __n_rec = 0; __answers = {};
	lastwarn ('', '');
	warning ('on', 'mataa:signal_clipped');
	evalc ('[y,in,t] = mataa_measure_signal_response ([x x], fs, 0.01, 0, [1 2]);');
	[~, wid] = lastwarn ();
	__check (__n_rec == 1 && strcmp (wid, 'mataa:signal_clipped'), 'clipping with verbose = 0: warning, no repetition');
	__loopback_gain = [1 1]; __n_rec = 0;
	lastwarn ('', '');
	evalc ('[y,in,t] = mataa_measure_signal_response ([x x], fs, 0.01, 0, [1 2]);');
	[~, wid] = lastwarn ();
	__check (~strcmp (wid, 'mataa:signal_clipped'), 'no clipping with verbose = 0: no warning');
	warning ('off', 'all');

	% signal in volts, channel 2 above the DAC limit -> ask, do not measure:
	cal = mataa_load_calibration ('GENERIC_ELECTRONIC_CHAIN.txt');
	vmax = cal.DAC.sensitivity;
	__loopback_gain = [1 1]; __n_rec = 0; __answers = {'N'};
	try
		evalc ('mataa_measure_signal_response ([0.5*vmax*x/0.5 2*vmax*x/0.5], fs, 0.01, 1, [1 2], {cal cal}, ''V'');');
		ok = false;
	catch err
		ok = ~isempty (strfind (err.message, 'measurement failed'));
	end
	__check (ok && __n_rec == 0, 'channel above the DAC limit stops the measurement');

	% input checks (#133, #138): a row-vector X0 is one channel; NaN in X0, a negative latency and an ADC channel that the input device does not have are errors; X0_unit = [] is the default; the RMS of a silent channel is 0, not NaN:
	__loopback_gain = [1 1]; __n_rec = 0; __answers = {};
	evalc ('[y,in] = mataa_measure_signal_response (x'', fs, 0.01, 1, 1);');
	__check (columns (y) == 1 && columns (in) == 1, 'row vector X0 is one channel');
	for c = {{'NaN in X0', {[x(1:10) ; NaN ; x(12:end)], fs, 0.01, 1, 1}, 'NaN'}, {'negative latency', {x, fs, -0.01, 1, 1}, 'latency'}, {'ADC channel 9', {x, fs, 0.01, 1, 9}, 'channel 9'}}
		try
			evalc ('mataa_measure_signal_response (c{1}{2}{:});');
			ok = false;
		catch err
			ok = ~isempty (strfind (err.message, c{1}{3}));
		end
		__check (ok, sprintf ('mataa_measure_signal_response: %s is rejected', c{1}{1}));
	end
	evalc ('[y,in] = mataa_measure_signal_response (x, fs, 0.01, 1, 1, [], []);');
	__check (columns (y) == 1, 'X0_unit = [] is the default');
	cal0 = mataa_load_calibration ('GENERIC_ELECTRONIC_CHAIN.txt');
	evalc ('[y,in,t,uo,ui,rms0] = mataa_measure_signal_response ([x 0*x], fs, 0.01, 1, [1 2], {cal0 cal0});');
	__check (isfinite (rms0(2)) && rms0(2) == 0 && abs (rms0(1) - cal0.DAC.sensitivity * sqrt (mean (x.^2))) < 1e-9, sprintf ('X0_RMS of a silent channel is %g (not NaN)', rms0(2)));

	% cal data without DAC: five outputs, DUT input unit 'FS' (raw samples):
	c = rmfield (cal, 'DAC');
	__loopback_gain = [1 1]; __n_rec = 0; __answers = {};
	evalc ('[y,in,t,uout,uin] = mataa_measure_signal_response (x, fs, 0.01, 1, 1, c);');
	__check (strcmp (uin{1}, 'FS') && ~strcmp (uout{1}, 'FS'), 'cal without DAC: units');

	% cal data without ADC: DUT output unit 'FS' (raw samples):
	c = rmfield (cal, 'ADC');
	evalc ('[y,in,t,uout,uin] = mataa_measure_signal_response (x, fs, 0.01, 1, 1, c);');
	__check (strcmp (uout{1}, 'FS') && ~strcmp (uin{1}, 'FS'), 'cal without ADC: units');

	% cal data with ADC but without SENSOR (#129): calibrated for the ADC with a 1 V/V sensor, unit V (not raw FS):
	c = rmfield (cal, 'SENSOR');
	__loopback_gain = [1 1]; __n_rec = 0; __answers = {};
	evalc ('[y,in,t,uout,uin] = mataa_measure_signal_response (x, fs, 0.01, 1, 1, c);');
	k = round (0.01*fs) + (1:rows (x));
	__check (strcmp (uout{1}, 'V') && max (abs (y(k) - x/cal.ADC.sensitivity)) < 1e-9 * max (abs (x/cal.ADC.sensitivity)), sprintf ('cal without SENSOR: calibrated for the ADC (unit %s)', uout{1}));

	% mataa_measure_IR: latency is optional, N must be an integer (#133):
	__loopback_gain = [0.5 1]; __n_rec = 0;
	evalc ('[h,th,uh] = mataa_measure_IR (0.5*mataa_signal_generator (''pink'', fs, 0.2), fs, 1);');
	__check (numel (h) > 0, 'measure_IR: latency is optional');
	try
		evalc ('mataa_measure_IR (x, fs, 1.5, 0.01);');
		ok = false;
	catch err
		ok = ~isempty (strfind (err.message, 'integer'));
	end
	__check (ok, 'measure_IR: non-integer N is rejected');

	% mataa_measure_sine_distortion with a recording of only zeros: clear error (#133):
	__loopback_gain = [0 0]; __n_rec = 0;
	try
		evalc ('mataa_measure_sine_distortion (1000, 0.1, fs, 0.01, [], 0.5);');
		ok = false;
	catch err
		ok = ~isempty (strfind (err.message, 'recorded signal is zero'));
	end
	__check (ok, 'sine distortion: recording of zeros gives a clear error');
	__loopback_gain = [1 1]; __n_rec = 0;

	% mataa_measure_sine_distortion with T*fs not an integer and no latency padding (#70):
	__loopback_gain = [1 1]; __n_rec = 0; __answers = {};
	evalc ('[L,f,fi,L0] = mataa_measure_sine_distortion (1000, 0.1 + 0.3/fs, fs, 0, [], 0.5);');
	[~,k] = max (L(:,1));
	__check (numel (f) == 2400 && abs (f(k) - 1000) < 1e-6 && L0 > 0, 'sine distortion: non-integer T*fs');

	% DAC output channels (#105): a single-channel signal is played on outputs 1 ... max(channels), so channel_DUT = 2 gets the signal:
	__loopback_gain = [1 1]; __n_rec = 0; __answers = {};
	evalc ('[y,in,t] = mataa_measure_signal_response (x, fs, 0.01, 1, 2);');
	__check (isequal (__play.outch, [1 2]) && isequal (__play.inch, 2) && max (abs (y - in)) < 1e-12 && max (abs (y)) > 0.4, 'single channel, ADC channel 2: signal on outputs 1 and 2, input 2 recorded');
	__check (__init{4} == 2 && __init{5} == 2, 'single channel, ADC channel 2: PlayRec with 2 outputs and 2 inputs');
	% two signals on DAC outputs 1 and 2, recorded on ADC inputs 3 and 4 (2 DACs, 4 ADCs, header example):
	evalc ('mataa_measure_signal_response ([x x], fs, 0.01, 1, [3 4]);');
	__check (isequal (__play.outch, [1 2]) && isequal (__play.inch, [3 4]) && __init{4} == 2 && __init{5} == 4, 'two channels on outputs 1, 2, inputs 3, 4');
	% no cal (cal = []) with two channels:
	evalc ('[y,in,t,uout] = mataa_measure_signal_response ([x x], fs, 0.01, 1, [1 2], []);');
	__check (columns (y) == 2, 'two channels with cal = []');

	% mataa_measure_IR with loopback and one cal for both channels (#105):
	cal1 = mataa_load_calibration ('GENERIC_ELECTRONIC_CHAIN.txt');
	s = mataa_signal_generator ('pink', fs, 0.1);
	evalc ('[h,th,uh] = mataa_measure_IR (0.5*s, fs, 1, 0.01, 1, cal1);');
	[~,k] = max (abs (h));
	__check (abs (th(k)) < 1e-9 && abs (th(1) + 0.01) < 1e-9 && numel (th) == numel (h) && strcmp (uh, 'V/V'), sprintf ('measure_IR: loopback with one cal (peak at t = %g s, t starts at %g s, unit %s)', th(k), th(1), uh));
	% level with loopback and a band-limited sweep (#146): the ringing before the peak must be kept, otherwise the level in the band is too low (-0.5 dB with sweep_smooth to 20 kHz):
	evalc ('[h,th,uh] = mataa_measure_IR (0.5*mataa_signal_generator (''sweep_smooth'', fs, 1, [50 20000]), fs, 1, 0.1, 1);');
	H = 20*log10 (abs (fft (h))); fk = (0:numel (h)-1)'*fs/numel (h); k = fk > 100 & fk < 15000;
	__check (max (abs (H(k))) < 0.05, sprintf ('measure_IR: level with loopback and a band-limited sweep (max. error %.2f dB)', max (abs (H(k)))));
	% phase referred to t = 0, as in the help text:
	[~,ph,fp] = mataa_IR_to_FR (h, th, [], uh); ph = mataa_phase_remove_delay (ph, fp, -th(1)); k = fp > 100 & fp < 15000;
	__check (max (abs (mod (ph(k)+180, 360) - 180)) < 1, 'measure_IR: phase with loopback, referred to t = 0');

	% loopback = [] is the default (no loopback), not 'loopback on' (#134): only the DUT channel is recorded:
	__loopback_gain = [0.5 1]; __n_rec = 0;
	evalc ('[h,th,uh] = mataa_measure_IR (0.5*s, fs, 1, 0.01, []);');
	__check (isequal (__play.inch, 1) && strcmp (uh, 'FS/FS') && abs (h(1)/0.5 - 1) < 1e-3, sprintf ('measure_IR: loopback = [] means no loopback (recorded inputs %s, unit %s)', mat2str (__play.inch), uh));

	% mataa_audio_guess_latency with a loopback latency of 240 samples and channel_DUT = 2 (#113):
	mataa_settings ('channel_DUT', 2);
	__loopback_gain = [1 1]; __n_rec = 0; __delay = 240;
	evalc ('lat = mataa_audio_guess_latency (fs, 0.1);');
	__delay = 0;
	mataa_settings ('channel_DUT', 1);
	__check (abs (lat*fs - 240) <= 10, sprintf ('audio_guess_latency: latency %g samples, expected 240 (start of the impulse found by mataa_guess_IR_start, a few samples early)', lat*fs));

	% mataa_measure_IR without loopback (#114, #119): the loopback gain 0.5 gives an impulse response at the first sample only (deconvolution from the test signal), with and without cal. h is the ratio of the DUT output to the DUT input, in units of FS/FS without cal and V/V with cal; it is not scaled by the RMS of the test signal.
	__loopback_gain = [0.5 1]; __n_rec = 0;
	s = mataa_signal_generator ('pink', fs, 0.2);
	evalc ('[h,th,uh] = mataa_measure_IR (0.5*s, fs, 2, 0.01, 0);');
	h1 = 0.5;
	__check (__n_rec == 2 && abs (h(1)/h1 - 1) < 1e-3 && max (abs (h(2:end))) < 1e-3*h1 && abs (th(2) - 1/fs) < 1e-12 && strcmp (uh, 'FS/FS'), sprintf ('measure_IR: no loopback, two averages, h(1) = %g, expected %g, unit %s', h(1), h1, uh));
	cal1 = mataa_load_calibration ('GENERIC_ELECTRONIC_CHAIN.txt');
	__n_rec = 0;
	evalc ('[h,th,uh] = mataa_measure_IR (0.5*s, fs, 1, 0.01, 0, cal1, ''FS'');');
	% DUT output (V) = 0.5 * digital / ADC sensitivity, DUT input (V) = digital * DAC sensitivity; h is the ratio (V/V):
	h1 = 0.5 / (cal1.ADC.sensitivity * cal1.DAC.sensitivity);
	__check (strcmp (uh, 'V/V') && abs (h(1)/h1 - 1) < 1e-3 && max (abs (h(2:end))) < 1e-3*abs (h(1)), sprintf ('measure_IR: no loopback with cal (h(1) = %g, expected %g, unit %s)', h(1), h1, uh));

	% h does not depend on the level of the test signal (#119): same h at two drive levels, with and without cal:
	__loopback_gain = [0.5 1]; __n_rec = 0;
	evalc ('[ha,th_a,uha] = mataa_measure_IR (0.5*s, fs, 1, 0.01, 0);');
	evalc ('[hb,th_b,uhb] = mataa_measure_IR (0.1*s, fs, 1, 0.01, 0);');
	__check (strcmp (uha, 'FS/FS') && strcmp (uhb, 'FS/FS') && max (abs (ha - hb)) < 1e-6 * max (abs (ha)) && abs (ha(1)/0.5 - 1) < 1e-3, 'measure_IR: same h at two drive levels (no cal)');
	evalc ('[ha,th_a,uha] = mataa_measure_IR (0.5*s, fs, 1, 0.01, 0, cal1, ''FS'');');
	evalc ('[hb,th_b,uhb] = mataa_measure_IR (0.1*s, fs, 1, 0.01, 0, cal1, ''FS'');');
	__check (strcmp (uha, 'V/V') && strcmp (uhb, 'V/V') && max (abs (ha - hb)) < 1e-6 * max (abs (ha)), 'measure_IR: same h at two drive levels (with cal, DUT input in V)');
	% with loopback:
	__loopback_gain = [1 1]; __n_rec = 0;
	evalc ('[ha,th_a,uha] = mataa_measure_IR (0.5*s, fs, 1, 0.01, 1, cal1, ''FS'');');
	evalc ('[hb,th_b,uhb] = mataa_measure_IR (0.1*s, fs, 1, 0.01, 1, cal1, ''FS'');');
	__check (strcmp (uha, 'V/V') && max (abs (ha - hb)) < 1e-6 * max (abs (ha)), 'measure_IR: same h at two drive levels (with loopback)');

	% the unit 'digital' of the test signal is a deprecated alias of 'FS' (#119): same result, with a warning (none for 'FS'):
	__loopback_gain = [0.5 1]; __n_rec = 0;
	warning ('error', 'mataa:deprecated_unit_digital'); % turn the warning into an error to detect it
	got_warning = false;
	try
		evalc ('[ha,th_a,uha] = mataa_measure_IR (0.5*s, fs, 1, 0.01, 0, cal1, ''FS'');');
	catch
		got_warning = true;
	end
	__check (~got_warning, 'unit ''FS'' gives no deprecation warning');
	try
		evalc ('[hb,th_b,uhb] = mataa_measure_IR (0.5*s, fs, 1, 0.01, 0, cal1, ''digital'');');
	catch err
		got_warning = strcmp (err.identifier, 'mataa:deprecated_unit_digital');
	end
	warning ('on', 'mataa:deprecated_unit_digital');
	__check (got_warning, 'unit ''digital'' warns (deprecated)');
	warning ('off', 'mataa:deprecated_unit_digital');
	evalc ('[hb,th_b,uhb] = mataa_measure_IR (0.5*s, fs, 1, 0.01, 0, cal1, ''digital'');');
	warning ('on', 'mataa:deprecated_unit_digital');
	__check (isequal (ha, hb) && strcmp (uha, uhb), 'unit ''digital'' gives the same result as ''FS''');

	% mataa_measure_impedance, measurement path (#114): DUT channel gain 0.5, REF channel gain 1 -> Z = R0 * 0.5/(1-0.5) = R0 at all frequencies:
	__loopback_gain = [0.5 1]; __n_rec = 0;
	evalc ('[Zmag,Zphase,fZ] = mataa_measure_impedance (100, 5000, 8, fs, 0, [], 0.5);'); % amplitude 0.5: full scale would trigger the clipping check (and its prompt)
	__check (numel (fZ) > 10 && min (fZ) >= 100 && max (fZ) <= 5000 && max (abs (Zmag - 8)) < 1e-6 && max (abs (Zphase)) < 1e-6, sprintf ('measure_impedance: flat 8 Ohm (got %g ... %g Ohm)', min (Zmag), max (Zmag)));
	% smoothed phase across +/-180 degrees (#136): DUT channel delayed by 6 samples, Z = R0 * 0.5*exp(-i*psi) / (1 - 0.5*exp(-i*psi)) with psi = 2*pi*f*6/fs; the phase passes -180 degrees at 4 kHz:
	__n_rec = 0; __delay = [6 0];
	evalc ('[Zmag,Zphase,fZ] = mataa_measure_impedance (100, 5000, 8, fs, 1/12, [], 0.5);');
	__delay = 0;
	E = exp (-1i*2*pi*fZ*6/fs); Zx = 8 * 0.5*E ./ (1 - 0.5*E);
	dphi = abs (angle (exp (1i*(Zphase - angle (Zx)/pi*180)/180*pi))) / pi*180; % phase error, degrees (a few degrees from the smoothing of the curved phase, about 180 degrees where wrapped phase is averaged)
	__check (max (dphi) < 5 && max (abs (Zphase)) <= 180, sprintf ('measure_impedance: smoothed phase across +/-180 degrees (max. error %g degrees)', max (dphi)));

	% mataa_measure_multitone and mataa_plot_multitone with a linear loopback (#114): no distortion, the excited bins carry the power:
	__loopback_gain = [1 1]; __n_rec = 0;
	vis = get (0, 'defaultfigurevisible'); set (0, 'defaultfigurevisible', 'off');
	evalc ('[dut,ref] = mataa_measure_multitone (''electronic'', 200, 10000, fs, 0.1, ''FS'', 0.01, [], [], struct (''N'', 4800, ''n_analyse'', 2));');
	__check (isfield (dut, 'P_mean') && abs (sum (dut.P_mean(dut.excited)) / sum (dut.P_mean) - 1) < 1e-6 && dut.D_mtn_mean < 1e-4 && abs (dut.rms - 0.1) < 1e-3, sprintf ('measure_multitone: linear loopback (D_mtn %g, rms %g)', dut.D_mtn_mean, dut.rms));
	% without cal_REF the reference channel is still recorded, uncalibrated:
	__check (__n_rec == 1 && isequal (__play.inch, [1 2]) && isfield (ref, 'P_mean') && ref.D_mtn_mean < 1e-4 && abs (ref.rms - 0.1) < 1e-3, 'measure_multitone: reference recorded without cal_REF');
	% level in V with cal_DUT and without cal_REF (#128): the reference DAC uses the DAC data of cal_DUT, the reference recording stays raw (FS):
	calm = mataa_load_calibration ('GENERIC_ELECTRONIC_CHAIN.txt');
	Vrms = 0.1 * calm.DAC.sensitivity; % 0.1 FS RMS at the DAC
	__n_rec = 0;
	evalc ('[dutV,refV] = mataa_measure_multitone (''electronic'', 200, 10000, fs, Vrms, ''V'', 0.01, calm, [], struct (''N'', 4800, ''n_analyse'', 2));');
	__check (__n_rec == 1 && strcmp (dutV.unit, 'V') && strcmp (refV.unit, 'FS') && abs (refV.rms - 0.1) < 1e-3 && abs (dutV.rms - 0.1/calm.ADC.sensitivity/calm.SENSOR.sensitivity) < 1e-3 * dutV.rms, sprintf ('measure_multitone: level in V without cal_REF (device %g %s, reference %g %s)', dutV.rms, dutV.unit, refV.rms, refV.unit));
	hp = mataa_plot_multitone (dut);
	__check (isfield (hp, 'spectrum') && ishghandle (hp.spectrum), 'plot_multitone: spectrum drawn');
	[hp, hr] = mataa_plot_multitone (dut, ref);
	__check (isfield (hr, 'spectrum') && ishghandle (hr.spectrum), 'plot_multitone: reference spectrum drawn');
	% uncalibrated data are in FS, shown in dB-FS (AES17): the tones together have RMS 0.1 FS, i.e. 20*log10(0.1*sqrt(2)) dB-FS:
	lab_d = get (get (get (hp.spectrum, 'parent'), 'ylabel'), 'string');
	lab_r = get (get (get (hr.spectrum, 'parent'), 'ylabel'), 'string');
	Lp = get (hp.peaks, 'ydata');
	__check (strcmp (dut.unit, 'FS') && strcmp (lab_d, 'Device (dB-FS)') && strcmp (lab_r, 'Reference (dB-FS)') && abs (10*log10 (sum (10.^(Lp/10))) - 20*log10 (0.1*sqrt(2))) < 0.01, sprintf ('plot_multitone: dB-FS labels and levels (<%s>, <%s>)', lab_d, lab_r));
	close all; set (0, 'defaultfigurevisible', vis);
	% mataa_measure_multitone with a linear-phase filter in the loopback (#18, #118): the filter responds before the bulk latency, so without a tail after the analysed periods the last period contains the end of the stimulus (RTX6001: D_mtn of a loopback -73 dB instead of the noise floor). Windowed-sinc low-pass, cut-off 0.45*fs, 65 taps; the tones (200 Hz ... 10 kHz) pass with a gain within 1e-3 of 1:
	k = (-32:32)'; __fir = 0.9 * sinc (0.9*k) .* (0.54 + 0.46*cos (pi*k/32)); __fir = __fir / sum (__fir);
	__n_rec = 0;
	evalc ('dut = mataa_measure_multitone (''electronic'', 200, 10000, fs, 0.1, ''FS'', 0.01, [], [], struct (''N'', 4800, ''n_analyse'', 2));');
	__fir = [];
	__check (dut.D_mtn_mean < 1e-6, sprintf ('measure_multitone: linear-phase filter in the loopback, no end of the stimulus in the analysed periods (D_mtn %g)', dut.D_mtn_mean));
	% mataa_measure_multitone with the device channel delayed by 3000 samples (62.5 ms, about 21 m of sound travel) relative to the reference, longer than the tail (2400 samples): the start is found in each channel, so neither block contains the end of its stimulus:
	__n_rec = 0; __delay = [3000 0];
	evalc ('[dut,ref] = mataa_measure_multitone (''electronic'', 200, 10000, fs, 0.1, ''FS'', 0.1, [], [], struct (''N'', 4800, ''n_analyse'', 2));');
	__delay = 0;
	__check (dut.D_mtn_mean < 1e-6 && ref.D_mtn_mean < 1e-6, sprintf ('measure_multitone: device delayed relative to the reference (D_mtn device %g, reference %g)', dut.D_mtn_mean, ref.D_mtn_mean));
	% nothing connected to the reference channel: no error, the device result is unchanged, the reference holds no stimulus:
	__loopback_gain = [1 0]; __n_rec = 0;
	evalc ('[dut,ref] = mataa_measure_multitone (''electronic'', 200, 10000, fs, 0.1, ''FS'', 0.01, [], [], struct (''N'', 4800, ''n_analyse'', 2));');
	__check (dut.D_mtn_mean < 1e-4 && abs (dut.rms - 0.1) < 1e-3 && isfield (ref, 'P_mean') && ref.rms == 0, sprintf ('measure_multitone: silent reference channel (device D_mtn %g, reference rms %g)', dut.D_mtn_mean, ref.rms));
	% param.reference = false: only the device channel is recorded, ref = struct():
	__loopback_gain = [1 1]; __n_rec = 0;
	evalc ('[dut,ref] = mataa_measure_multitone (''electronic'', 200, 10000, fs, 0.1, ''FS'', 0.01, [], [], struct (''N'', 4800, ''n_analyse'', 2, ''reference'', false));');
	__check (isequal (__play.inch, 1) && isequal (__play.outch, 1) && isempty (fieldnames (ref)) && dut.D_mtn_mean < 1e-4, 'measure_multitone: reference = false records the device channel only');

	% mataa_deConvolve undoes mataa_convolve (#114):
	x = [1 ; 0.5 ; zeros(14,1)]; y = randn (16,1);
	__check (max (abs (mataa_deConvolve (mataa_convolve (x, y), x) - y)) < 1e-12, 'deConvolve: inverse of convolve');

	% mataa_selftest with a clipping loopback (#98, RTX6001 with loopback cables): completes without a prompt (no answers queued, so input () would fail) and reports the clipping:
	addpath (fullfile (fileparts (script_dir), 'mataa_scripts'));
	__loopback_gain = [3 3]; __n_rec = 0; __answers = {};
	out = evalc ('mataa_selftest');
	__check (~isempty (strfind (out, 'testing of sound input/output completed')) && ~isempty (strfind (out, 'is clipped')) && isempty (strfind (out, '** ERROR')) && __n_rec == 1, 'selftest: clipping loopback completes without a prompt and reports clipping');
	__loopback_gain = [1 1]; __n_rec = 0;
	out = evalc ('mataa_selftest');
	__check (~isempty (strfind (out, 'channel 1 is 50%')) && ~isempty (strfind (out, 'channel 2 is 50%')) && isempty (strfind (out, 'is clipped')) && isequal (__play.outch, [1 2]) && isequal (__play.inch, [1 2]), 'selftest: unity loopback on channels 1 and 2 at 50% without clipping');
	__check (isempty (strfind (out, 'no calibration data')) && isempty (regexp (out, '^mataa_\w+\.m$', 'lineanchors', 'once')), 'selftest: no calibration message and no file listings');
	% loopback cable on channel 1 only: warning for channel 2:
	__loopback_gain = [1 0]; __n_rec = 0;
	out = evalc ('mataa_selftest');
	__check (~isempty (strfind (out, 'no signal in channel 2')) && isempty (strfind (out, 'no signal in channel 1')) && ~isempty (strfind (out, 'testing of sound input/output completed')), 'selftest: no loopback on channel 2 is reported');

	% mataa_measure_impedance: no sample rate above 2*fHigh gives a clear error (#70):
	try
		evalc ('mataa_measure_impedance (10, 1e6, 10);');
		ok = false;
	catch err
		ok = ~isempty (strfind (err.message, 'no sample rate above'));
	end
	__check (ok, 'impedance: no usable sample rate');
unwind_protect_cleanup
	rmpath (stubs);
	warning (w);
	setenv ('HOME', home0);
	confirm_recursive_rmdir (false, 'local');
	rmdir (stubs, 's');
	rmdir (home, 's');
	clear -global __loopback_gain __answers __n_rec __play __init __delay __fir
end

disp ('mataa_test_measure_signal_response: all checks passed.');

function __write (file, lines)
fid = fopen (file, 'wt');
fprintf (fid, '%s\n', lines{:});
fclose (fid);

function __check (cond, msg)
if ~cond
	error (sprintf ('mataa_test_measure_signal_response: %s.', msg));
end
