% main_Mars_DVBS2X_WaveformVerification.m
% Mars-to-Earth Deep-Space Communication Link
% Project Workflow: Link Budget -> DVB-S2X Waveform -> Receiver Sync -> Results

clear; clc; close all;

%% 1. Dummy Link Budget Calculation (Simulating System-Level Output)
disp('--- 1. Generating Link Budget Base Data ---');
fc_Hz = 32e9; 
c = 299792458;
Rs_science = 10e6; % 10 Msps Science Mode

% Distances for plotting
distances_km = linspace(54.6e6, 401e6, 50);
EsN0_array = zeros(size(distances_km));
modcod_array = cell(size(distances_km));

for i = 1:length(distances_km)
    d_m = distances_km(i) * 1e3;
    L_FSPL_dB = 20 * log10(4 * pi * d_m * fc_Hz / c);
    
    % Assumed fixed link setup (100W, 3m Tx, 34m Rx, 100K Tsys)
    Pr_dBW = 20 + 57.8 + 78.8 - L_FSPL_dB - 3.0 - 1.0 - 0.5; 
    CN0_dBHz = Pr_dBW - (-228.6 + 10 * log10(100));
    
    % Convert to Es/N0
    EsN0_array(i) = convert_link_budget_to_esn0(CN0_dBHz, Rs_science);
    
    % Basic MODCOD selection logic (simplification of our previous table)
    if EsN0_array(i) > 4.0
        modcod_array{i} = 'QPSK 1/2';
    elseif EsN0_array(i) > -1.2
        modcod_array{i} = 'QPSK 1/3';
    else
        modcod_array{i} = 'QPSK 1/4'; % Fallback to Beacon
    end
end

% Mission Doppler calculation
vr_kmps = [1, 5, 10, 20, 34];
mission_doppler_Hz = calc_mission_doppler(vr_kmps, fc_Hz);

%% 2. Select Representative Case for Waveform Simulation
disp('--- 2. Selecting Boundary Distance Case for Verification ---');
% Find a distance where Es/N0 is close to 4 dB (Boundary for QPSK 1/2)
[~, idx] = min(abs(EsN0_array - 4.5)); 
boundary_distance = distances_km(idx);
boundary_EsN0 = EsN0_array(idx);
selected_modcod = 'QPSK 1/2'; % We force QPSK 1/2 for this test case

fprintf('Selected Distance: %.1f million km\n', boundary_distance / 1e6);
fprintf('Available Es/N0: %.2f dB\n', boundary_EsN0);
fprintf('Tested MODCOD: %s\n\n', selected_modcod);

%% 3. Build DVB-S2X Config
cfgDVBS2X = build_dvbs2x_config_from_modcod(selected_modcod);

% Base simulation parameters
simParams_base = struct();
simParams_base.sps = cfgDVBS2X.SamplesPerSymbol;
simParams_base.numFrames = 100; % Increased to 100 to allow PLL convergence
simParams_base.chanBW = Rs_science * (1 + cfgDVBS2X.RolloffFactor);
simParams_base.EsNodB = boundary_EsN0;

% Fixed RF Impairments (CFO swept later)
simParams_base.hasCFO = true;
simParams_base.hasSCO = true;
simParams_base.sco = 2; % 2 ppm
simParams_base.hasPN = true;
simParams_base.phNoiseLevel = "Low";

%% 4. Sweep Residual CFO
disp('--- 3. Running Waveform Verification (Sweeping Residual CFO) ---');
% Test 0%, 0.1%, 1%, 5%, 11% of symbol rate
% MathWorks Coarse FLL tracking limit is ~11%
cfo_fractions = [0, 0.001, 0.01, 0.05, 0.11];

try
    sweep_results = sweep_residual_cfo(cfgDVBS2X, simParams_base, cfo_fractions, Rs_science);
catch ME
    disp('SIMULATION ABORTED.');
    disp(getReport(ME));
    return;
end

%% 5. Summarize Results
disp('--- 4. Generating Plots ---');
summarize_waveform_results(sweep_results, distances_km, EsN0_array, modcod_array, vr_kmps, mission_doppler_Hz);

disp('Waveform verification complete. Notice how synchronization fails when Residual CFO approaches 11% limit.');
