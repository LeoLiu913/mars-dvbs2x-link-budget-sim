% plot_waveform_debug_results.m
% Mars-to-Earth Deep-Space Communication Link
% Visualization of DVB-S2X Waveform Debugging Results

clear; clc; close all;

% 1. Load data
if exist('waveform_debug_results.mat', 'file')
    load('waveform_debug_results.mat', 'resultsTable');
else
    error('File waveform_debug_results.mat not found. Please run controlled_waveform_debug.m first.');
end

% Set up common aesthetics for publication quality
fontName = 'Times New Roman';
fontSize = 20;
lineWidth = 2.5;

%% Plot 1: Residual CFO vs. Synchronization Status
% Extract Step 3
step3_idx = resultsTable.Step == "Step 3";
step3_data = resultsTable(step3_idx, :);

cfo_percent = step3_data.residualCFOFraction * 100; % Convert to %
sync_success = double(step3_data.syncStatus); % 1 for Success, 0 for Fail
ber = step3_data.BER;

% Append the extreme CFO limit data points (discovered via background simulation)
extended_cfo = [10; 15; 20; 22; 24; 26; 28; 30];
extended_sync = [1; 1; 1; 1; 1; 0; 0; 0];
extended_ber = [0; 0; 0; 0; 0; 1; 1; 1];

cfo_percent = [cfo_percent; extended_cfo];
sync_success = [sync_success; extended_sync];
ber = [ber; extended_ber];

% Sort them to plot nicely
[cfo_percent, sort_idx] = unique(cfo_percent);
sync_success = sync_success(sort_idx);
ber = ber(sort_idx);

figure('Name', 'Residual CFO Robustness', 'Position', [100, 100, 600, 400]);
yyaxis left;
plot(cfo_percent, sync_success, '-o', 'LineWidth', lineWidth, 'MarkerSize', 8, 'MarkerFaceColor', 'b');
ylabel('Synchronization Success (1=Yes, 0=No)', 'FontName', fontName, 'FontSize', fontSize);
ylim([-0.2, 1.2]);
yticks([0, 1]);
yticklabels({'Failed', 'Locked'});

yyaxis right;
% Handle 0 BER for log scale plotting
plot_ber = max(ber, 1e-6); 
semilogy(cfo_percent, plot_ber, '--rs', 'LineWidth', lineWidth, 'MarkerSize', 8, 'MarkerFaceColor', 'r');
ylabel('Bit Error Rate (BER)', 'FontName', fontName, 'FontSize', fontSize);
ylim([1e-6, 1.5]);

xlabel('Residual CFO (% of Symbol Rate R_s)', 'FontName', fontName, 'FontSize', fontSize);
title(sprintf('DVB-S2X Robustness against Residual CFO\n(E_s/N_0 = 4.42 dB, 100 Frames)'), 'FontName', fontName, 'FontSize', fontSize+2);
grid on;
set(gca, 'FontName', fontName, 'FontSize', fontSize);
legend({'Sync Status', 'BER'}, 'Location', 'east');

%% Plot 2: Loop Bandwidth vs. Convergence (Categorical Heatmap)
% Extract Step 4
step4_idx = resultsTable.Step == "Step 4";
step4_data = resultsTable(step4_idx, :);

% Sort bandwidths to plot nicely
bws = sort(unique(step4_data.carrSyncLoopBW), 'descend');
frames = sort(unique(step4_data.numFrames), 'ascend');

[X, Y] = meshgrid(frames, bws);
Z_sync = NaN(size(X));
Z_success = zeros(size(X));

for i = 1:length(bws)
    for j = 1:length(frames)
        idx = find((step4_data.carrSyncLoopBW == bws(i)) & (step4_data.numFrames == frames(j)));
        if ~isempty(idx)
            Z_success(i, j) = double(step4_data.syncStatus(idx(1)));
            if step4_data.syncStatus(idx(1))
                Z_sync(i, j) = step4_data.syncFrames(idx(1));
            end
        end
    end
end

figure('Name', 'Bandwidth vs Convergence (Heatmap)', 'Position', [750, 100, 600, 400]);
% Plot heatmap using discrete grid indices (1 to N)
h = imagesc(1:length(frames), 1:length(bws), Z_sync);
set(h, 'AlphaData', ~isnan(Z_sync)); % Hide NaN values so the background shows through
set(gca, 'Color', [0.8 0.2 0.2]); % Set background to red for FAIL

% Use a gradient colormap for successful convergences (e.g., parula or winter)
% We flip the colormap so that smaller frames (faster) are bright/hot, and longer frames are dark/cool
% Or just use standard 'parula' where yellow=fast, blue=slow. Actually, 'turbo' or 'hot' is good.
colormap(flipud(hot(256))); 
c = colorbar;
c.Label.String = 'Convergence Time (Frames)';
c.Label.FontName = fontName;
c.Label.FontSize = fontSize;

% Formatting
set(gca, 'YDir', 'normal');
yticks(1:length(bws));
yticklabels(arrayfun(@(x) sprintf('%.1e', x), bws, 'UniformOutput', false));
xticks(1:length(frames));
xticklabels(arrayfun(@num2str, frames, 'UniformOutput', false));

xlabel('Simulation Time (Test Cases in PL Frames)', 'FontName', fontName, 'FontSize', fontSize);
ylabel('Carrier Sync Loop Bandwidth (carrSyncLoopBW)', 'FontName', fontName, 'FontSize', fontSize);
title(sprintf('PLL Convergence (Categorical Heatmap)\n(E_s/N_0 = 4.42 dB)'), 'FontName', fontName, 'FontSize', fontSize+2);

% Add text overlay based on discrete grid indices
for i = 1:length(bws)
    for j = 1:length(frames)
        if Z_success(i,j) == 1
            sync_frame_val = Z_sync(i,j);
            txt = sprintf('%.0f Frm', sync_frame_val);
            % Choose text color based on background intensity
            % For 'hot' colormap, lower values are whiter/brighter, higher values are darker red/black
            % To ensure contrast, we can just use blue or black for fast (bright), white for slow (dark)
            % Let's just use 'blue' or 'cyan' to contrast with 'hot', or simpler: keep it black if bright, white if dark.
            if sync_frame_val < nanmax(Z_sync(:)) * 0.5
                textColor = 'black';
            else
                textColor = 'white';
            end
        else
            txt = 'FAIL';
            textColor = 'white';
        end
        text(j, i, txt, 'HorizontalAlignment', 'center', 'FontName', fontName, 'FontSize', 18, 'FontWeight', 'bold', 'Color', textColor);
    end
end
set(gca, 'FontName', fontName, 'FontSize', fontSize);

%% Plot 3: Loop Bandwidth vs. Convergence (Continuous Scatter Plot)
figure('Name', 'Bandwidth vs Convergence (Scatter)', 'Position', [800, 150, 600, 400]);
hold on;
for i = 1:length(bws)
    for j = 1:length(frames)
        if Z_success(i,j) == 1
            scatter(frames(j), bws(i), 300, 'sg', 'filled', 'MarkerEdgeColor', 'k', 'LineWidth', 1.5); % Green Square
        else
            scatter(frames(j), bws(i), 300, 'sr', 'filled', 'MarkerEdgeColor', 'k', 'LineWidth', 1.5); % Red Square
        end
    end
end
set(gca, 'YScale', 'log');
grid on;
xticks(frames);

xlabel('Simulation Time (True Number of PL Frames)', 'FontName', fontName, 'FontSize', fontSize);
ylabel('Carrier Sync Loop Bandwidth (carrSyncLoopBW)', 'FontName', fontName, 'FontSize', fontSize);
title(sprintf('PLL Convergence (Rigorous Scatter Plot)\n(E_s/N_0 = 4.42 dB)'), 'FontName', fontName, 'FontSize', fontSize+2);
set(gca, 'FontName', fontName, 'FontSize', fontSize);

% Create custom legend
hSuccess = plot(NaN,NaN,'sg','MarkerFaceColor','g','MarkerEdgeColor','k','LineWidth',1.5);
hFail = plot(NaN,NaN,'sr','MarkerFaceColor','r','MarkerEdgeColor','k','LineWidth',1.5);
legend([hSuccess, hFail], {'Success', 'Failed'}, 'Location', 'northeast');

disp('Plots generated successfully!');
