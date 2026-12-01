% test_cfo_limit.m
% Mars-to-Earth Deep-Space Communication Link
% Find the exact breaking point of the FLL for Residual CFO

clear; clc; close all;

disp('==================================================');
disp('   Finding CFO Breaking Point (Waterfall Curve)   ');
disp('==================================================');

varNames = {'residualCFOFraction', 'syncStatus', 'BER'};
varTypes = {'double', 'logical', 'double'};
cfoTable = table('Size', [0, length(varNames)], 'VariableTypes', varTypes, 'VariableNames', varNames);

% Base config
Rs = 10e6; 
modcod_name = 'QPSK 1/2';
cfgDVBS2X = build_dvbs2x_config_from_modcod(modcod_name);

simParams = struct();
simParams.sps = cfgDVBS2X.SamplesPerSymbol;
simParams.numFrames = 100; 
simParams.chanBW = Rs * (1 + cfgDVBS2X.RolloffFactor);
simParams.EsNodB = 4.42; % Deep space SNR
simParams.sco = 0;
simParams.hasSCO = false;
simParams.phNoiseLevel = "Low";
simParams.hasPN = false;
simParams.carrSyncLoopBW = 1e-4;
simParams.symbSyncLoopBW = 1e-4;
simParams.hasCFO = true;

% Sweep from 5% up to 15% to find where it breaks (FLL limit is typically ~10-11%)
cfo_fractions = [0, 0.05, 0.08, 0.10, 0.11, 0.12, 0.15];

for i = 1:length(cfo_fractions)
    frac = cfo_fractions(i);
    simParams.cfo = frac * Rs;
    fprintf('  Testing CFO = %4.1f%% of Rs... ', frac*100);
    res = run_dvbs2x_waveform_case(cfgDVBS2X, simParams);
    fprintf('Sync: %d, BER: %.2e\n', res.SyncSuccess, res.BER);
    cfoTable(end+1, :) = {frac, res.SyncSuccess, res.BER};
end

disp('==================================================');
disp(cfoTable);
save('cfo_limit_results.mat', 'cfoTable');
disp('Results saved to cfo_limit_results.mat');
