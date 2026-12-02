function y = mataa_interp (xi,yi,x)

% function y = mataa_interp (xi,yi,x);
%
% DESCRIPTION:
% Linear interpolation of y(x) from yi(xi). If x is outside the range of xi, mataa_interp returns a linear extrapolation of the yi.
%
% INPUT:
% xi, yi: known data points (vectors of the same length)
% x: values at which y is to be calculated (vector)
%
% OUTPUT:
% y: interpolated (or extrapolated) values at x
%
% Linear interpolation is available in Octave as interp1. This function dates from a time when interp1 was not available in plain Octave, so mataa_interp is obsolete and may be removed in the future.
%
% FIXME: THIS CODE IS AS INEFFICIENT AS IT GETS!
% 
% DISCLAIMER:
% This file is part of MATAA.
% 
% MATAA is free software; you can redistribute it and/or modify
% it under the terms of the GNU General Public License as published by
% the Free Software Foundation; either version 2 of the License, or
% (at your option) any later version.
% 
% MATAA is distributed in the hope that it will be useful,
% but WITHOUT ANY WARRANTY; without even the implied warranty of
% MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
% GNU General Public License for more details.
% 
% You should have received a copy of the GNU General Public License
% along with MATAA; if not, write to the Free Software
% Foundation, Inc., 51 Franklin St, Fifth Floor, Boston, MA  02110-1301  USA
% 
% Copyright (C) 2006, 2007, 2008 Matthias S. Brennwald.
% Contact: mbrennwa@gmail.com
% Further information: https://mbrennwa.github.io/mataa

if exist('interp1','file')
    y = interp1(xi,yi,x,'linear','extrap');
else
    X = x;
    Y = repmat(NaN,size(X));
    
    for k=1:length(X)
        x = X(k);
        n=find(x==xi);
        
        if ~isempty(n)
        	y=yi(n);
        else
        	nLow = max(find(xi < x));
        	nHigh = min(find(xi > x));
        	
        	if isempty(nLow)
        		y = yi(1) + (yi(2)-yi(1))/(xi(2)-xi(1)) * (x-xi(1));
        	elseif isempty(nHigh)
        		y = yi(end) + (yi(end)-yi(end-1))/(xi(end)-xi(end-1)) * (x-xi(end));
        	else
        		a = (x-xi(nLow)) / (xi(nHigh)-xi(nLow));
        		y = a*yi(nHigh) + (1-a)*yi(nLow);
        	end
        end
        Y(k)=y;
    end
    
    y=Y;
end
