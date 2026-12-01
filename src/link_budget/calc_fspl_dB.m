function L_FSPL_dB = calc_fspl_dB(d_m, fc_Hz)
    % calc_fspl_dB - Calculates free-space path loss (FSPL) in dB
    % d_m: Distance in meters
    % fc_Hz: Carrier frequency in Hz
    
    c = 299792458; % Speed of light in m/s
    if d_m <= 0 || fc_Hz <= 0
        error('Distance and frequency must be positive values.');
    end
    
    % FSPL equation: 20 * log10(4 * pi * d * fc / c)
    L_FSPL_dB = 20 * log10(4 * pi * d_m * fc_Hz / c);
end
