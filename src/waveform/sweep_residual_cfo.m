function sweep_results = sweep_residual_cfo(cfgDVBS2X, simParams_base, cfo_fractions, symbolRate)
    % sweep_residual_cfo - Sweeps residual CFO to test synchronizer limits
    
    num_fractions = length(cfo_fractions);
    sweep_results = struct('cfo_fraction', num2cell(cfo_fractions), ...
                           'BER', cell(1, num_fractions), ...
                           'PER', cell(1, num_fractions), ...
                           'SyncSuccess', cell(1, num_fractions));
                           
    for i = 1:num_fractions
        simParams = simParams_base;
        % residual CFO based on a fraction of the symbol rate
        simParams.cfo = cfo_fractions(i) * symbolRate;
        fprintf('  -> Testing Residual CFO: %.2f%% of Rs (%.1f kHz)\n', cfo_fractions(i)*100, simParams.cfo/1e3);
        
        res = run_dvbs2x_waveform_case(cfgDVBS2X, simParams);
        
        sweep_results(i).BER = res.BER;
        sweep_results(i).PER = res.PER;
        sweep_results(i).SyncSuccess = res.SyncSuccess;
        
        if res.SyncSuccess
            fprintf('     [SUCCESS] BER: %.2e, PER: %.2e\n', res.BER, res.PER);
        else
            fprintf('     [FAILED] Synchronization lost (BER/PER = 1)\n');
        end
    end
end
