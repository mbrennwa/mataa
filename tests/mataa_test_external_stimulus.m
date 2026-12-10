function mataa_test_external_stimulus

% function mataa_test_external_stimulus
%
% DESCRIPTION:
% Synthetic checks for the external-stimulus path. This file lives in tests/,
% which is not part of the user path. Does not open a sound device and does
% not change MATAA settings.
%
% Checks the WAV round trip, alignment (including a rejected noise buffer
% and a stimulus that starts before the buffer), deconvolution of a known
% two-point impulse, and the same impulse after mataa_signal_calibrate_DUTout
% with FLAT_MICROPHONE.txt. The calibrated impulse must stay at the start.
%
% EXAMPLE:
%   addpath /path/to/mataa/tests
%   mataa_test_external_stimulus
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

script_dir = fileparts(mfilename('fullpath'));
if isempty(script_dir)
	script_dir = pwd;
end
tools_dir = fullfile(fileparts(script_dir), 'mataa_tools');
priv_dir = fullfile(tools_dir, 'private');
addpath(tools_dir);

more('off');

fs = 48000;
n = round(0.2 * fs);
tt = (0:n-1)' / fs;
x = 0.5 * sin(2 * pi * 440 * tt + 0.7);
if x(1) == 0 || x(end) == 0
	error('mataa_test_external_stimulus: test stimulus touches zero at an end.');
end

wav = [tempname() '.wav'];
unwind_protect
	% The aligner is private to mataa_tools, so it is not on the user path.
	addpath(priv_dir);
	mataa_stimulus_wav_write(x, fs, wav, 0.05, 0.02);
	[s, fs2, T_lead, T_trail] = mataa_stimulus_wav_read(wav);
	n_lead_file = round(0.05 * fs);
	n_trail_file = round(0.02 * fs);
	s_file = [ zeros(n_lead_file, 1) ; x ; zeros(n_trail_file, 1) ];
	__check(fs2 == fs, 'sample rate changed');
	__check(length(s) == length(s_file), 'read dropped part of the file');
	__check(max(abs(s - s_file)) < 1e-6, 'WAV samples did not round-trip');
	__check(abs(T_lead - 0.05) <= 1/fs, 'lead-in length changed');
	__check(abs(T_trail - 0.02) <= 1/fs, 'trail length changed');

	D = 1000;
	tail = 500;
	y = [ zeros(D,1) ; x ; zeros(tail,1) ];
	[y_crop, x_ref, rho] = mataa_signal_align_stimulus(y, x, fs);
	__check(rho > 0.2, 'delayed stimulus correlation is weak');
	__check(max(abs(y_crop(1:length(x)) - x)) < 1e-12, 'crop does not start at the stimulus');
	__check(length(y_crop) == length(x) + tail, 'crop dropped the tail or kept the lead-in');
	__check(max(abs(x_ref - [x ; zeros(tail,1)])) < 1e-12, 'reference padding is wrong');

	rejected = false;
	try
		mataa_signal_align_stimulus(randn(5 * length(x), 1), x, fs);
	catch err
		msg = err.message;
		if ~isempty(strfind(msg, 'correlation')) || ~isempty(strfind(msg, 'inside'))
			rejected = true;
		else
			rethrow(err);
		end
	end
	__check(rejected, 'noise was accepted as the stimulus');

	rejected = false;
	try
		mataa_signal_align_stimulus([ x(200:end) ; zeros(300,1) ], x, fs);
	catch err
		msg = err.message;
		if ~isempty(strfind(msg, 'inside')) || ~isempty(strfind(msg, 'correlation'))
			rejected = true;
		else
			rethrow(err);
		end
	end
	__check(rejected, 'a stimulus that starts before the buffer was accepted');

	yd = [ zeros(40,1) ; 1 ; zeros(15,1) ];
	[y_dirac, x_dirac, rho_dirac] = mataa_signal_align_stimulus(yd, 1, fs);
	__check(y_dirac(1) == 1, 'Dirac onset was missed');
	__check(x_dirac(1) == 1, 'Dirac reference was missed');
	__check(rho_dirac > 0.99, 'Dirac correlation collapsed');

	% fudge = 0 is rejected before anything is recorded (#138):
	try
		mataa_measure_signal_response_external(wav, 0);
		ok = false;
	catch err
		ok = ~isempty(strfind(err.message, 'fudge must be'));
	end
	__check(ok, 'fudge = 0 was accepted');

	h_true = [1; -0.5];
	y = [ zeros(800,1) ; conv(x, h_true) ; zeros(400,1) ];
	[y_crop, x_ref, rho] = mataa_signal_align_stimulus(y, x, fs);
	__check(rho > 0.2, 'convolved stimulus correlation is weak');
	rms = sqrt(sum(x.^2) / length(x));
	% reg = 0 (plain division, #130): the stimulus is a 440 Hz sine without noise; away from 440 Hz its spectrum is mostly more than 100 dB down, which the default regularisation would suppress. Without noise, the plain division gives the exact taps:
	h = mataa_IR_deconvolve(y_crop, x_ref, rms, 0);
	[~, i_peak] = max(abs(h));
	__check(i_peak <= 2, sprintf('impulse peak is at sample %d, not at the start', i_peak));
	__check(h(i_peak) > 0, 'impulse sign was reversed');
	__check(h(i_peak + 1) < 0, 'second tap sign was reversed');
	__check(abs(h(i_peak) / rms - 1) < 0.05, sprintf('first tap is %g, expected about %g', h(i_peak), rms));
	__check(abs(h(i_peak + 1) / rms + 0.5) < 0.05, sprintf('second tap is %g, expected about %g', h(i_peak + 1), -0.5 * rms));
	% mataa_measure_IR_external passes rms = 1 (#119): h is the plain ratio of the recording to the stimulus, it does not depend on the stimulus level:
	h_unit = mataa_IR_deconvolve(y_crop, x_ref, 1, 0);
	__check(abs(h_unit(i_peak) - 1) < 0.05 && abs(h_unit(i_peak + 1) + 0.5) < 0.05, sprintf('with rms = 1 the taps are %g and %g, expected 1 and -0.5', h_unit(i_peak), h_unit(i_peak + 1)));
	h_half = mataa_IR_deconvolve(0.5 * y_crop, 0.5 * x_ref, 1, 0);
	__check(max(abs(h_half - h_unit)) < 1e-6 * max(abs(h_unit)), 'the deconvolution depends on the stimulus level');

	% Whole stimulus file, with fudge before and after so the file can sit
	% early or late. The crop is the file only. A long lead-in and a negative
	% lobe before the peak must both survive.
	T_lead = 2;
	T_trail = 0.05;
	n_lead = round(T_lead * fs);
	n_trail = round(T_trail * fs);
	n_fudge = round(0.05 * fs);
	n_flight = round(0.5e-3 * fs);
	n_sine = round(0.6e-3 * fs);
	t_sine = (0:n_sine)' / fs;
	lobe = -0.8 * sin(pi * t_sine / t_sine(end));
	h_rise = [ zeros(n_flight, 1) ; lobe ; exp(-(0:round(0.8e-3 * fs))' / (0.25e-3 * fs)) ];
	x_sw = mataa_signal_generator('sweep', fs, 0.2, [100 fs/2]);
	x_sw = x_sw(:);
	s_sw = [ zeros(n_lead, 1) ; x_sw ; zeros(n_trail, 1) ];
	tau = round(0.02 * fs);
	y_sw = [ zeros(tau, 1) ; conv(s_sw, h_rise) ; zeros(n_fudge, 1) ];
	[y_file, x_file, rho_file] = mataa_signal_align_stimulus(y_sw, s_sw, fs, 'file');
	__check(rho_file > 0.2, 'file correlation is weak');
	__check(length(y_file) == length(s_sw), sprintf('file window is %d samples, file is %d', length(y_file), length(s_sw)));
	__check(length(y_file) < length(y_sw), 'file crop kept the fudge');
	__check(max(abs(x_file - s_sw)) < 1e-12, 'file reference is not the stimulus file');
	rms_sw = sqrt(sum(x_sw.^2) / length(x_sw));
	h_file = mataa_IR_deconvolve(y_file, x_file, rms_sw);
	[~, i_file] = max(abs(h_file));
	__check(i_file > n_flight + round(0.3e-3 * fs), sprintf('file impulse peak is at sample %d; the rise was cropped', i_file));
	__check(abs(h_file(1)) < 0.2 * abs(h_file(i_file)), 'file impulse is already large at the first sample');
	__check(min(h_file(1:i_file)) < -0.3 * abs(h_file(i_file)), 'negative lobe before the peak was cropped');
	__check(abs(abs(h_file(i_file)) / rms_sw - 1) < 0.15, sprintf('file-span peak is %g, expected about %g', h_file(i_file), rms_sw));

	% Same pad as mataa_measure_IR_external: delay the recording, not the file.
	n_pad = round(0.01 * fs);
	h_pad = mataa_IR_deconvolve([ zeros(n_pad, 1) ; y_file ], [ x_file ; zeros(n_pad, 1) ], rms_sw);
	[~, i_pad] = max(abs(h_pad));
	__check(abs(h_pad(1)) < 0.2 * abs(h_pad(i_pad)), 'padded impulse is already large at the first sample');
	__check(i_pad > n_pad, sprintf('padded impulse peak is at sample %d, pad is %d', i_pad, n_pad));
	__check(min(h_pad(1:i_pad)) < -0.3 * abs(h_pad(i_pad)), 'padded impulse lost the negative lobe');

	[y_cal, t_cal, unit_cal] = mataa_signal_calibrate_DUTout(y_crop, fs, 'FLAT_MICROPHONE.txt');
	y_cal = y_cal(:);
	t_cal = t_cal(:);
	__check(length(y_cal) == length(t_cal), 'calibrated time vector does not match the signal');
	__check(strcmp(unit_cal, 'Pa'), sprintf('calibrated unit is %s, expected Pa', unit_cal));
	x_cal = [ x(:) ; zeros(length(y_cal) - length(x), 1) ];
	h_cal = mataa_IR_deconvolve(y_cal, x_cal, rms, 0); % plain division, as for the 440 Hz sine above
	[~, i_peak_cal] = max(abs(h_cal));
	__check(i_peak_cal <= 2, sprintf('calibrated impulse peak is at sample %d (not at the start)', i_peak_cal));
	__check(i_peak_cal < length(h_cal) / 2, 'calibrated impulse was time-reversed');
	__check(h_cal(i_peak_cal) > 0, 'calibrated impulse sign was reversed');
	__check(h_cal(i_peak_cal + 1) < 0, 'calibrated second tap sign was reversed');
	% FLAT_MICROPHONE.txt is 15 mV/Pa. With no ADC field the capture gain is that sensitivity.
	sens = 0.015;
	__check(abs(h_cal(i_peak_cal) / rms * sens - 1) < 0.02, sprintf('calibrated peak is %g Pa, expected about %g Pa', h_cal(i_peak_cal), rms / sens));
unwind_protect_cleanup
	if any(strcmp(strsplit(path, pathsep), priv_dir))
		rmpath(priv_dir);
	end
	if exist(wav, 'file')
		delete(wav);
	end
end

disp('mataa_test_external_stimulus: all checks passed.');

function __check (cond, msg)
if ~cond
	error(sprintf('mataa_test_external_stimulus: %s', msg));
end
