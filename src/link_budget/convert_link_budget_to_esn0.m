function EsN0_dB = convert_link_budget_to_esn0(CN0_dBHz, Rs)
    % convert_link_budget_to_esn0 - Converts C/N0 to Es/N0
    % Es/N0 = C/N0 - 10*log10(Rs)
    EsN0_dB = CN0_dBHz - 10 * log10(Rs);
end
