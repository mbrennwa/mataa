function ok = mataa_run_tests

% function ok = mataa_run_tests
%
% DESCRIPTION:
% Runs all tests in tests/ that need no audio hardware and no turntable, and reports which ones fail. Used by the automatic checks on GitHub (.github/workflows/tests.yml). mataa_test_external_stimulus needs the Octave package 'signal'.
%
% OUTPUT:
% ok: true if all tests passed
%
% EXAMPLE:
%   addpath /path/to/mataa/tests
%   mataa_run_tests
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

tests = {'mataa_test_examples', 'mataa_test_multitone', 'mataa_test_HD_farina_extract', 'mataa_test_measure_HD_farina', ...
	'mataa_test_audio_info', 'mataa_test_audio_info_playrec', 'mataa_test_external_stimulus', 'mataa_test_measure_IR_external', 'mataa_test_settings', 'mataa_test_calibration', 'mataa_test_measure_signal_response', 'mataa_test_signal_processing', 'mataa_test_FR_smooth', 'mataa_test_plots', 'mataa_test_import_export', 'mataa_test_scripts', 'mataa_test_impedance_fit', 'mataa_test_distortion', 'mataa_test_spectrum_analyser', 'mataa_test_audio_record', 'mataa_test_install', 'mataa_test_no_beep', 'mataa_test_turntable_driver'};
failed = {};
for k = 1:numel(tests)
	printf ('\n===== %s =====\n', tests{k});
	try
		feval (tests{k});
	catch err
		printf ('FAILED: %s\n', err.message);
		failed{end+1} = tests{k};
	end
	close all
end
ok = isempty (failed);
if ok
	printf ('\nAll %d tests passed.\n', numel (tests));
else
	printf ('\n%d of %d tests failed: %s\n', numel (failed), numel (tests), strjoin (failed, ', '));
end
