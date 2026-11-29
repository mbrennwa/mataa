function tt = mataa_turntable_open(port, timeout, settlingTime)
% Open a ComXim USB serial turntable at 115200 baud.
% TT = MATAA_TURNTABLE_OPEN(PORT, TIMEOUT, SETTLINGTIME)
% PORT is the serial device, e.g. '/dev/ttyUSB0'. TIMEOUT defaults to 60 s
% per command, including any movement. SETTLINGTIME defaults to 0 s and
% is applied after the controller reports movement complete.
% Open the connection while the turntable is idle and use it exclusively.
% GNU Octave requires the optional instrument-control package.

if isstring(port) && isscalar(port)
    port = char(port);
end
validateattributes(port, {'char'}, {'row','nonempty'});
if nargin < 2 || isempty(timeout)
    timeout = 60;
end
if nargin < 3 || isempty(settlingTime)
    settlingTime = 0;
end
validateattributes(timeout, {'numeric'}, {'real','scalar','finite','positive'});
validateattributes(settlingTime, {'numeric'}, {'real','scalar','finite','nonnegative'});

if exist('OCTAVE_VERSION', 'builtin')
    try
        pkg('load', 'instrument-control');
    catch err
        error('MATAA:TurntableDependency', ...
            'ComXim support requires Octave instrument-control: %s', err.message);
    end
end

tt = mataa_comxim_turntable(port, double(timeout), double(settlingTime));
end
