function mataa_turntable_moveby(tt, angle)
% Rotate by ANGLE degrees relative to the current orientation.
% Positive angles are clockwise. This call waits for movement completion
% and the settling time configured by MATAA_TURNTABLE_OPEN.

validateattributes(angle, {'numeric'}, {'real','scalar','finite'});
tt.moveBy(double(angle));
end
