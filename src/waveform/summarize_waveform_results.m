function summarize_waveform_results(sweep_results, distances_km, EsN0_array, modcod_array, vr_kmps, mission_doppler_Hz)
    % summarize_waveform_results - Plots Link Budget and Waveform Verification metrics
    
    figure('Name', 'Mars-Earth DVB-S2X Verification', 'Position', [100, 100, 1200, 800]);
    
    % 1. Es/N0 vs Distance
    subplot(2, 3, 1);
    plot(distances_km / 1e6, EsN0_array, 'b', 'LineWidth', 2);
    xlabel('Distance (million km)'); ylabel('Es/N0 (dB)');
    title('Available Es/N0 vs Distance'); grid on;
    
    % 2. Selected MODCOD vs Distance
    subplot(2, 3, 2);
    modcod_cats = categorical(modcod_array);
    plot(distances_km / 1e6, modcod_cats, 'k.', 'MarkerSize', 15);
    xlabel('Distance (million km)'); ylabel('MODCOD');
    title('Selected MODCOD'); grid on;
    
    % 3. Mission-level Doppler
    subplot(2, 3, 3);
    plot(vr_kmps, mission_doppler_Hz / 1e6, 'r', 'LineWidth', 2);
    xlabel('Radial Velocity (km/s)'); ylabel('Doppler Shift (MHz)');
    title('Mission-Level Doppler (Ka-Band)'); grid on;
    
    % Extract sweep data
    fractions = [sweep_results.cfo_fraction] * 100; % Convert to percentage
    ber_vals = [sweep_results.BER];
    per_vals = [sweep_results.PER];
    sync_vals = [sweep_results.SyncSuccess];
    
    % 4. BER vs Residual CFO Fraction
    subplot(2, 3, 4);
    semilogy(fractions, ber_vals, 'mo-', 'LineWidth', 2, 'MarkerFaceColor', 'm');
    xlabel('Residual CFO (% of Rs)'); ylabel('BER');
    title('BER vs Residual CFO'); grid on;
    ylim([1e-6 1.5]);
    
    % 5. PER vs Residual CFO Fraction
    subplot(2, 3, 5);
    semilogy(fractions, per_vals, 'go-', 'LineWidth', 2, 'MarkerFaceColor', 'g');
    xlabel('Residual CFO (% of Rs)'); ylabel('PER');
    title('PER vs Residual CFO'); grid on;
    ylim([1e-3 1.5]);
    
    % 6. Sync Success
    subplot(2, 3, 6);
    stairs(fractions, sync_vals, 'b-', 'LineWidth', 2);
    xlabel('Residual CFO (% of Rs)'); ylabel('Sync Success (1=Yes, 0=No)');
    title('Synchronization Success'); grid on;
    ylim([-0.2 1.2]);
    
    % Also print a summary table to the console
    disp('--- Residual CFO Tracking Performance ---');
    summary_table = struct2table(sweep_results);
    summary_table.cfo_fraction = summary_table.cfo_fraction * 100;
    summary_table.Properties.VariableNames{'cfo_fraction'} = 'Residual_CFO_Percent_Rs';
    disp(summary_table);
end
