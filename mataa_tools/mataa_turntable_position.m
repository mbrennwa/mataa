function angle = mataa_turntable_position(tt)
% Read the controller's angular offset from zero in degrees.
% Positive angles are clockwise. This requires position readback support.

angle = tt.command('CT+GETOFFSETANGLE();', 'position');
end
