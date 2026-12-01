function tt = mataa_turntable_open(port, timeout, settlingTime, speedLevel)
% Open a ComXim USB serial turntable at 115200 baud.
% TT = MATAA_TURNTABLE_OPEN(PORT, TIMEOUT, SETTLINGTIME, SPEEDLEVEL)
% PORT is the serial device, e.g. '/dev/ttyUSB0'. TIMEOUT defaults to 60 s
% per command, including any movement. SETTLINGTIME defaults to 0 s and
% is applied after the controller reports movement complete.
% SPEEDLEVEL (integer 0..127, default 40) is sent to the controller as
% CT+SETSPEED on every open, because the controller forgets it at power-up.
% Higher numbers are slower. On a NT600RUBL100ProV6 with a heavy platter load,
% levels up to about 20 lost position (about 0.2 degrees per move, mostly at
% the start and end of each move), whereas levels 40 and above were slow
% enough not to lose measurable steps. Levels above about 40 are no slower.
% The controller reports its own commanded angle, not a measured one, so
% lost steps are not visible in MATAA_TURNTABLE_POSITION.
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
if nargin < 4 || isempty(speedLevel)
    speedLevel = 40;
end
validateattributes(speedLevel, {'numeric'}, {'real','scalar','integer','>=',0,'<=',127});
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

tt = mataa_comxim_turntable(port, double(timeout), double(settlingTime), double(speedLevel));
end
