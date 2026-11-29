function mataa_turntable_moveto(tt, angle, tolerance)
% Move to the absolute ANGLE (degrees clockwise from the defined zero).
% Angles are taken modulo 360. Take the shortest path; at 180 degrees,
% move clockwise. Requires position readback support.
% TOLERANCE defaults to 0.1 degrees. Return without moving if already
% within tolerance; otherwise wait for completion and settling, then
% verify the reported position within that tolerance.

if nargin < 3 || isempty(tolerance)
    tolerance = 0.1;
end
validateattributes(angle, {'numeric'}, {'real','scalar','finite'});
validateattributes(tolerance, {'numeric'}, ...
    {'real','scalar','finite','positive','<',180});

target = mod(double(angle), 360);
delta = angleDifference(target, mataa_turntable_position(tt));
if abs(delta) <= tolerance
    return
end

mataa_turntable_moveby(tt, delta);
position = mataa_turntable_position(tt);
if abs(angleDifference(target, position)) > tolerance
    error('MATAA:TurntablePositionMismatch', ...
        'Turntable reported %.4g degrees after moving to %.4g degrees (tolerance %.4g).', ...
        position, target, tolerance);
end
end

function delta = angleDifference(target, position)
delta = 180 - mod(180 - (target - position), 360);
end
