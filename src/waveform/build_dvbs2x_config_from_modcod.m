function cfgDVBS2X = build_dvbs2x_config_from_modcod(modcod_name)
    % build_dvbs2x_config_from_modcod - Maps string to DVB-S2X config struct
    
    cfgDVBS2X = struct();
    cfgDVBS2X.StreamFormat = "TS";
    cfgDVBS2X.RolloffFactor = 0.20;
    cfgDVBS2X.SamplesPerSymbol = 2;
    
    % DVB-S2 standard PLS decimal codes (using Pilot-aided modes)
    switch modcod_name
        case 'QPSK 1/4'
            cfgDVBS2X.PLSDecimalCode = 2; % QPSK 1/4 with pilots
        case 'QPSK 1/3'
            cfgDVBS2X.PLSDecimalCode = 4; % QPSK 1/3 with pilots
        case 'QPSK 1/2'
            cfgDVBS2X.PLSDecimalCode = 8; % QPSK 1/2 with pilots
        case '8PSK 2/3'
            cfgDVBS2X.PLSDecimalCode = 21; % 8PSK 2/3 with pilots
        otherwise
            error('Unsupported MODCOD: %s', modcod_name);
    end
end
