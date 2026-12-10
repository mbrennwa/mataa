% DESCRIPTION:
% This script runs various tests to check the set up of MATAA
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
%
% Copyright (C) 2006, 2007, 2008 Matthias S. Brennwald.
% Contact: mbrennwa@gmail.com
% Further information: https://mbrennwa.github.io/mataa
% SPDX-License-Identifier: GPL-3.0-or-later

more('off'),

err = 0;

disp('****** MATAA self test ******')

disp(sprintf('You are running Octave version %s.',version))

disp(sprintf('The computer platform is %s.',mataa_computer))

try
	p = mataa_path('main');
	if exist(p,'dir');
		disp(sprintf('MATAA main path is %s.',mataa_path('main')))
	else
		disp(sprintf('** ERROR: MATAA main path does not exist (%s)!',p))
	end
catch
	disp(sprintf('** ERROR: %s',lasterr));
end

try
	p = mataa_path('signals');
	if exist(p,'dir');
		disp(sprintf('MATAA test-signals path is %s.',p))
	else
		disp(sprintf('** ERROR: MATAA test-signals path does not exist (%s)!',p))
	end
catch
	disp(sprintf('** ERROR: %s',lasterr));
end

try
	p = mataa_path('tools');
	if exist(p,'dir');
		disp(sprintf('MATAA tools path is %s.',p))
	else
		disp(sprintf('** ERROR: MATAA tools path does not exist (%s)!',p))
	end
catch
	disp(sprintf('** ERROR: %s',lasterr));
end

try
	if strcmpi (mataa_settings ('audio_IO_method'), 'TestTone') % TestTone is needed only with this audio I/O method (the default is PlayRec)
		p = mataa_path('TestTone');
		if exist(p,'dir');
			disp(sprintf('MATAA TestTone path is %s.',p))
		else
			disp(sprintf('** ERROR: MATAA TestTone path does not exist (%s), but audio_IO_method is TestTone (see MATAA manual).',p))
		end
	end
catch
	disp(sprintf('** ERROR: %s',lasterr));
end

try
	p = mataa_path('mataa_scripts');
	if exist(p,'dir');
		disp(sprintf('MATAA scripts path is %s.',p))
	else
		disp(sprintf('** ERROR: path to MATAA scripts does not exist (%s)!',p))
	end
catch
	disp(sprintf('** ERROR: %s',lasterr));
end

try
	p = mataa_path('calibration');
	if exist(p,'dir');
		disp(sprintf('MATAA path to calibration data is %s.',p))
	else
		disp(sprintf('** ERROR: path to calibration data does not exist (%s). This may be no problem if you do not use calibration data for microphones, sensors, audio devices, etc.',p))
	end
catch
	disp(sprintf('** ERROR: %s',lasterr));
end

try
	disp('Testing sound input/output...')
	a = mataa_audio_info;
	disp(['  The audio device that will be used for audio output is: ' , a.output.name ]);
	disp(['  The audio host API is (output): ' , a.output.API ]);
	disp(['     Number of channels of output device: ' , num2str(a.output.channels) ]);
	disp(['     Minimum sampling rate (sound output): ' , num2str(min(a.output.sampleRates)) , ' Hz' ]);
	disp(['     Maximum sampling rate (sound output): ' , num2str(max(a.output.sampleRates)) , ' Hz' ]);
	disp(['  The audio device that will be used for audio input is: ' , a.input.name ]);
	disp(['  The audio host API is (input): ' , a.input.API ]);
	disp(['     Number of channels of input device: ' , num2str(a.input.channels) ]);
	disp(['     Minimum sampling rate (sound input): ' , num2str(min(a.input.sampleRates)) , ' Hz' ]);
	disp(['     Maximum sampling rate (sound input): ' , num2str(max(a.input.sampleRates)) , ' Hz' ]);

	% find an appropriate sample rate:
	fs = intersect (a.input.sampleRates,a.output.sampleRates);
	if isempty (fs)
		error ('no sample rate works with both the audio input device <%s> and the output device <%s>. Check the audio_InputDeviceName and audio_OutputDeviceName settings (mataa_settings, mataa_audio_list_devices), and that the devices are not in use by another program.', a.input.name, a.output.name);
	end
	[dummy,kk] = min(abs(fs-44100)); fs = fs(kk);

	f0 = 1000;
	T = 0.1;
	disp('  The audio I/O test will be done using a sine-wave signal with:')
	disp(sprintf('     frequency = %i Hz',f0))
	disp(sprintf('     duration = %f s',T))
	disp(sprintf('     sampling rate = %i Hz',fs))
	disp('     amplitude = 50% of full scale')
	out = 0.5 * mataa_signal_generator('sine',fs,T,f0); % half scale: a loopback with equal output and input ranges does not clip
	chan = 1:min ([2 a.input.channels a.output.channels]); % stereo devices: both channels (e.g. DUT and REF), the signal is played on all of them
	disp(sprintf('     channels = %s (the signal is played on output channel(s) %s and recorded on the input channel(s) with the same numbers)',mat2str(chan),mat2str(chan)))
	disp('  Starting sound I/O...')
	% 0.3 s of zeros before and after the signal: covers the latency, and the start-up of inputs that deliver (almost) no signal at first (e.g. built-in digital microphones, about 0.2 s).
	% verbose = 0: no 'Repeat the measurement?' prompt if the input clips (the self-test must run without user input, e.g. in evalc from mataa_install); clipping is reported below.
	w_clip = warning ('off','mataa:signal_clipped'); % clipping is reported below
	in = mataa_measure_signal_response(repmat(out,1,numel(chan)),fs,0.3,0,chan);
	warning (w_clip);
	disp('   ...sound input/output done.')
	disp('   You may have noticed a short beep at the output of your sound output device.')
	m = max(abs(in),[],1);
	for k=1:size(in,2)
		disp(sprintf('   The max. amplitude of the input signal in channel %i is %i%%',chan(k),round(m(k)*100)))
		if m(k) >= 0.95
			disp(sprintf('   ** WARNING: the input signal in channel %i is clipped. The audio input/output works, but reduce the output level or increase the input range (e.g. the input range / attenuator of an audio analyser) before measuring.',chan(k)))
		elseif m(k) < 0.01 && any(m >= 0.01)
			disp(sprintf('   ** WARNING: no signal in channel %i (but in another channel). Connect a loopback cable from output %i to input %i to test this channel too.',chan(k),chan(k),chan(k)))
		end
	end
	disp('   (these values will depend on the setup of your audio device(s) and the connections to it.)')
	disp('...testing of sound input/output completed.')
catch
	disp(sprintf('** ERROR: %s',lasterr));
end

disp('****** MATAA self test completed ******')
