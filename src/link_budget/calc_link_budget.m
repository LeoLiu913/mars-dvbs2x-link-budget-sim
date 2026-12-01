function results = calc_link_budget(sys_params, mode_params)
    % calc_link_budget - Calculates link budget metrics
    % Inputs:
    %   sys_params: Struct with Pt_dBW, Gt_dBi, Gr_dBi, L_FSPL_dB, L_atm_dB, L_pointing_dB, L_misc_dB, Tsys_K
    %   mode_params: Struct with Rs, rolloff, M, codeRate, req_EbN0_dB
    % Outputs:
    %   results: Struct containing calculated link metrics
    
    k_dBW = -228.6; % Boltzmann constant 10*log10(1.380649e-23) in dBW/K/Hz
    
    % Extract system parameters
    Pt_dBW = sys_params.Pt_dBW;
    Gt_dBi = sys_params.Gt_dBi;
    Gr_dBi = sys_params.Gr_dBi;
    L_FSPL_dB = sys_params.L_FSPL_dB;
    L_atm_dB = sys_params.L_atm_dB;
    L_pointing_dB = sys_params.L_pointing_dB;
    L_misc_dB = sys_params.L_misc_dB;
    Tsys_K = sys_params.Tsys_K;
    
    % Extract mode parameters
    Rs = mode_params.Rs;
    rolloff = mode_params.rolloff;
    req_EbN0_dB = mode_params.req_EbN0_dB;
    M = mode_params.M;
    codeRate = mode_params.codeRate;
    
    % 1. Received power (dBW)
    Pr_dBW = Pt_dBW + Gt_dBi + Gr_dBi - L_FSPL_dB - L_atm_dB - L_pointing_dB - L_misc_dB;
    
    % 2. Occupied bandwidth approximation (Hz)
    B_Hz = Rs * (1 + rolloff);
    
    % 3. Noise power (dBW)
    % N_dBW = 10 * log10(k * Tsys * B)
    N_dBW = k_dBW + 10 * log10(Tsys_K) + 10 * log10(B_Hz);
    
    % 4. Carrier-to-noise density (dB-Hz)
    % CN0_dBHz = Pr_dBW - 10 * log10(k * Tsys)
    CN0_dBHz = Pr_dBW - (k_dBW + 10 * log10(Tsys_K));
    
    % 5. Information data rate (bps)
    R_info_bps = Rs * log2(M) * codeRate;
    
    % 6. Energy per bit to noise density (dB)
    EbN0_available_dB = CN0_dBHz - 10 * log10(R_info_bps);
    
    % 7. Link margin (dB)
    margin_dB = EbN0_available_dB - req_EbN0_dB;
    
    % Store results
    results = struct();
    results.Pr_dBW = Pr_dBW;
    results.B_Hz = B_Hz;
    results.N_dBW = N_dBW;
    results.CN0_dBHz = CN0_dBHz;
    results.R_info_bps = R_info_bps;
    results.EbN0_available_dB = EbN0_available_dB;
    results.margin_dB = margin_dB;
end
