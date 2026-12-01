function fd_Hz = calc_doppler_shift(vr_kmps, fc_Hz)
    % calc_doppler_shift - Calculates Doppler shift
    % vr_kmps: Radial velocity in km/s
    % fc_Hz: Carrier frequency in Hz
    
    c_kmps = 299792.458; % Speed of light in km/s
    
    % Doppler shift equation: fd = (vr / c) * fc
    fd_Hz = (vr_kmps / c_kmps) .* fc_Hz;
end
