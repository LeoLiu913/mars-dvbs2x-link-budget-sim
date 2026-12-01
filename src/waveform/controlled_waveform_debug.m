% controlled_waveform_debug.m
% Mars-to-Earth Deep-Space Communication Link
% Controlled Debugging Sequence for DVB-S2X Waveform

clear; clc; close all;

disp('==================================================');
disp('   DVB-S2X Controlled Debugging Sequence          ');
disp('==================================================');

% Prepare the output table format
varNames = {'Step', 'EsN0_dB', 'MODCOD', 'PLSDecimalCode', 'residualCFOFraction', 'carrSyncLoopBW', 'numFrames', 'syncStatus', 'failureStage', 'BER', 'PER', 'syncFrames'};
varTypes = {'string', 'double', 'string', 'double', 'double', 'double', 'double', 'logical', 'string', 'double', 'double', 'double'};
resultsTable = table('Size', [0, length(varNames)], 'VariableTypes', varTypes, 'VariableNames', varNames);

% Base config
Rs = 10e6; 
modcod_name = 'QPSK 1/2';
cfgDVBS2X = build_dvbs2x_config_from_modcod(modcod_name);

%% Step 1: Baseline Sanity Check (High Es/N0, No Impairments)
disp('--- Step 1: Baseline Sanity Check ---');
simParams1 = struct();
simParams1.sps = cfgDVBS2X.SamplesPerSymbol;
simParams1.numFrames = 50; 
simParams1.chanBW = Rs * (1 + cfgDVBS2X.RolloffFactor);
simParams1.EsNodB = 15.0; % High SNR
simParams1.cfo = 0;
simParams1.sco = 0;
simParams1.phNoiseLevel = "Low";
simParams1.hasCFO = false;
simParams1.hasSCO = false;
simParams1.hasPN = false;
simParams1.carrSyncLoopBW = 1e-4;
simParams1.symbSyncLoopBW = 1e-4;

% res1 = run_dvbs2x_waveform_case(cfgDVBS2X, simParams1);
% resultsTable(end+1, :) = {'Step 1', simParams1.EsNodB, modcod_name, cfgDVBS2X.PLSDecimalCode, 0, simParams1.carrSyncLoopBW, simParams1.numFrames, res1.SyncSuccess, string(res1.failureStage), res1.BER, res1.PER, res1.syncFrames};
% fprintf('Result: Sync=%d, Stage=%s, BER=%.2e\n\n', res1.SyncSuccess, res1.failureStage, res1.BER);

%% Step 2: Mars Deep-Space Baseline (Link Budget Es/N0, No Impairments)
disp('--- Step 2: Mars Deep-Space Baseline (4.42 dB) ---');
simParams2 = simParams1;
simParams2.EsNodB = 4.42; % Deep space SNR

% res2 = run_dvbs2x_waveform_case(cfgDVBS2X, simParams2);
% resultsTable(end+1, :) = {'Step 2', simParams2.EsNodB, modcod_name, cfgDVBS2X.PLSDecimalCode, 0, simParams2.carrSyncLoopBW, simParams2.numFrames, res2.SyncSuccess, string(res2.failureStage), res2.BER, res2.PER, res2.syncFrames};
% fprintf('Result: Sync=%d, Stage=%s, BER=%.2e\n\n', res2.SyncSuccess, res2.failureStage, res2.BER);

%% Step 3: Sweep Residual CFO (Only if Step 2 succeeds, or we just run it anyway for data)
disp('--- Step 3: Sweep Residual CFO ---');
cfo_fractions = [0, 0.001, 0.005, 0.01, 0.02, 0.05];
simParams3 = simParams2;
simParams3.hasCFO = true;
simParams3.numFrames = 100;

for i = 1:length(cfo_fractions)
    % frac = cfo_fractions(i);
    % simParams3.cfo = frac * Rs;
    % fprintf('  Testing CFO = %.1f%% of Rs...\n', frac*100);
    % res3 = run_dvbs2x_waveform_case(cfgDVBS2X, simParams3);
    % resultsTable(end+1, :) = {'Step 3', simParams3.EsNodB, modcod_name, cfgDVBS2X.PLSDecimalCode, frac, simParams3.carrSyncLoopBW, simParams3.numFrames, res3.SyncSuccess, string(res3.failureStage), res3.BER, res3.PER, res3.syncFrames};
end
fprintf('\n');

%% Step 4: Sweep Loop Bandwidth & Frame Numbers
disp('--- Step 4: Sweep Loop Bandwidth and Frame Numbers ---');
carr_bws = [1e-3, 5e-4, 1e-4, 5e-5, 1e-5];
frame_nums = [100, 300, 500, 1000];

simParams4 = simParams2; % No CFO, just test convergence
simParams4.hasCFO = false;
simParams4.cfo = 0;

for bw = carr_bws
    for fn = frame_nums
        simParams4.carrSyncLoopBW = bw;
        simParams4.symbSyncLoopBW = 1e-4; % Keep timing sync fixed
        simParams4.numFrames = fn;
        
        fprintf('  Testing BW = %.1e, Frames = %d...\n', bw, fn);
        res4 = run_dvbs2x_waveform_case(cfgDVBS2X, simParams4);
        resultsTable(end+1, :) = {'Step 4', simParams4.EsNodB, modcod_name, cfgDVBS2X.PLSDecimalCode, 0, bw, fn, res4.SyncSuccess, string(res4.failureStage), res4.BER, res4.PER, res4.syncFrames};
    end
end

disp('==================================================');
disp('   Debugging Sequence Complete                    ');
disp('==================================================');

% Display the final table
disp(resultsTable);

% Save to file
save('waveform_debug_results.mat', 'resultsTable');
disp('Results saved to waveform_debug_results.mat');
