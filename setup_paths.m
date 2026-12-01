% setup_paths.m
% Adds repository source folders (and optional MathWorks helper folder)
% to the MATLAB search path and checks waveform-simulation prerequisites.

repoRoot = fileparts(mfilename('fullpath'));
addpath(genpath(fullfile(repoRoot, 'src')));

helperDir = fullfile(repoRoot, 'external', 'mathworks_helpers');
if isfolder(helperDir)
    addpath(helperDir);
end

fprintf('[mars-dvbs2x-link-budget-sim] Added src/ to MATLAB path.\n');

requiredHelpers = { ...
    'HelperDVBS2XRxInputGenerate', ...
    'HelperDVBS2TimeFreqSynchronizer', ...
    'HelperDVBS2FineFreqEst', ...
    'HelperDVBS2FrameSync', ...
    'HelperDVBS2NoiseVarEstimate', ...
    'HelperDVBS2PhaseEst', ...
    'HelperDVBS2PhaseCompensate', ...
    'HelperDVBS2PhaseNoise' ...
};

missing = requiredHelpers(cellfun(@(fn) exist(fn, 'file') == 0, requiredHelpers));
if isempty(missing)
    fprintf('[OK] All 8 MathWorks DVB-S2X helper files found. Full waveform verification ready.\n');
else
    fprintf('[INFO] Link-budget & CCSDS modules are ready (no extra helpers required).\n');
    fprintf('[INFO] %d MathWorks DVB-S2X helper(s) not on path (needed only for src/waveform/):\n', numel(missing));
    fprintf('       Run: openExample(''satcom/DVBS2XRegularModeBitErrorRateExample'')\n');
    fprintf('       Then copy HelperDVBS2*.m and dvbs2xLDPCParityMatrices.mat into:\n');
    fprintf('       %s\n', helperDir);
end
