function modcod_table = create_modcod_table()
    % create_modcod_table - Creates candidate DVB-S2X-like MODCOD options
    % Note: Required Eb/N0 values are assumed approximations for AWGN channels.
    % This represents the physical layer modes.

    ModeName = {'QPSK 1/4'; 'QPSK 1/3'; 'QPSK 1/2'; 'QPSK 3/4'; '8PSK 2/3'};
    Modulation = {'QPSK'; 'QPSK'; 'QPSK'; 'QPSK'; '8PSK'};
    ModOrder_M = [4; 4; 4; 4; 8];
    CodeRate = [1/4; 1/3; 1/2; 3/4; 2/3];
    Req_EbN0_dB = [-2.3; -1.2; 1.0; 4.0; 6.6]; % Assumed required Eb/N0 (dB)
    
    modcod_table = table(ModeName, Modulation, ModOrder_M, CodeRate, Req_EbN0_dB, ...
        'VariableNames', {'ModeName', 'Modulation', 'ModOrder_M', 'CodeRate', 'Req_EbN0_dB'});
end
