function fd_Hz = calc_mission_doppler(vr_kmps, fc_Hz)
    % calc_mission_doppler - Calculates mission-level Doppler shift
    c_kmps = 299792.458;
    fd_Hz = (vr_kmps / c_kmps) .* fc_Hz;
end
