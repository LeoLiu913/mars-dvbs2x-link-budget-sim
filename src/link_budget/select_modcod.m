function best_modcod = select_modcod(EbN0_available_dB, modcod_table)
    % select_modcod - Selects the best feasible MODCOD
    % Selects the MODCOD with the highest code rate / modulation order
    % that has a required Eb/N0 strictly less than the available Eb/N0.
    
    % Filter feasible options (margin >= 0)
    feasible_idx = modcod_table.Req_EbN0_dB <= EbN0_available_dB;
    feasible_options = modcod_table(feasible_idx, :);
    
    if isempty(feasible_options)
        % No feasible MODCOD
        best_modcod = table();
    else
        % Sort by required Eb/N0 descending to find the highest throughput feasible
        sorted_options = sortrows(feasible_options, 'Req_EbN0_dB', 'descend');
        best_modcod = sorted_options(1, :);
    end
end
