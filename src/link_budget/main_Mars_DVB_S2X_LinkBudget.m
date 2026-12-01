% main_Mars_DVB_S2X_LinkBudget.m
% Mars-to-Earth Deep-Space Communication Link
% Traditional communication system design without deep learning.

clear; clc; close all;

%% 1. Define System Parameters (Assumptions)
sys_params = struct();
sys_params.fc_Hz = 32e9;                  % Ka-band carrier frequency (32 GHz)
sys_params.Pt_dBW = 10 * log10(100);      % Transmit power 100W (Assumption)
sys_params.Gt_dBi = 57.8;                 % Tx antenna gain (Assumption, ~3m dish)
sys_params.Gr_dBi = 78.8;                 % Rx antenna gain (Assumption, ~34m DSN)
sys_params.Tsys_K = 100;                  % System noise temperature in K (Assumption)
sys_params.L_pointing_dB = 1.0;           % Pointing loss (Assumption)
sys_params.L_misc_dB = 0.5;               % Miscellaneous loss (Assumption)

disp('--- System Parameters ---');
disp(sys_params);

%% 2. Atmospheric Loss Estimation
% Simplified model assumptions
A_gas = 0.8; A_rain = 2.0; A_cloud = 0.2; A_scintillation = 0.0;
sys_params.L_atm_dB = estimate_atmospheric_loss(A_gas, A_rain, A_cloud, A_scintillation);
fprintf('Estimated Atmospheric Loss: %.1f dB\n\n', sys_params.L_atm_dB);

%% 3. MODCOD Options
modcod_table = create_modcod_table();
disp('--- DVB-S2X Candidate MODCODs ---');
disp(modcod_table);

%% 4. Define Modes
% Beacon Mode (Reliable telemetry, low rate)
beacon_mode = struct();
beacon_mode.Rs = 1e6;       % 1 Msps symbol rate
beacon_mode.rolloff = 0.20;
beacon_mode.M = 4;          % QPSK
beacon_mode.codeRate = 1/4; % Low code rate
beacon_mode.req_EbN0_dB = -2.3; 

% Science Data Mode (High rate)
science_mode = struct();
science_mode.Rs = 10e6;     % 10 Msps symbol rate
science_mode.rolloff = 0.20;
science_mode.M = 4;         % QPSK
science_mode.codeRate = 1/2; 
science_mode.req_EbN0_dB = 1.0;

%% 5. Link Budget Sweeping
d_min_km = 54.6e6;
d_max_km = 401e6;
distances_km = linspace(d_min_km, d_max_km, 100);
distances_m = distances_km * 1e3;

% Preallocate arrays
FSPL_array = zeros(size(distances_km));
Pr_array = zeros(size(distances_km));
EbN0_beacon_array = zeros(size(distances_km));
EbN0_science_array = zeros(size(distances_km));
margin_beacon_array = zeros(size(distances_km));
margin_science_array = zeros(size(distances_km));
selected_modcod_names = cell(size(distances_km));

disp('--- Link Budget Sweep & MODCOD Selection ---');
for i = 1:length(distances_m)
    % Calculate FSPL
    sys_params.L_FSPL_dB = calc_fspl_dB(distances_m(i), sys_params.fc_Hz);
    FSPL_array(i) = sys_params.L_FSPL_dB;
    
    % Evaluate Beacon Mode
    beacon_res = calc_link_budget(sys_params, beacon_mode);
    EbN0_beacon_array(i) = beacon_res.EbN0_available_dB;
    margin_beacon_array(i) = beacon_res.margin_dB;
    
    % Evaluate Science Mode
    science_res = calc_link_budget(sys_params, science_mode);
    EbN0_science_array(i) = science_res.EbN0_available_dB;
    margin_science_array(i) = science_res.margin_dB;
    Pr_array(i) = science_res.Pr_dBW; % Same received power for both (depends on Pt, not mode)
    
    % Select best MODCOD for Science Data rate based on available Eb/N0
    best_modcod = select_modcod(science_res.EbN0_available_dB, modcod_table);
    if isempty(best_modcod)
        selected_modcod_names{i} = 'None (Link Fails)';
    else
        selected_modcod_names{i} = best_modcod.ModeName{1};
    end
    
    % Print start, mid, end points
    if i == 1 || i == 50 || i == 100
        fprintf('Distance: %.1f million km\n', distances_km(i)/1e6);
        fprintf('  FSPL: %.1f dB, Received Power: %.1f dBW\n', FSPL_array(i), Pr_array(i));
        fprintf('  Beacon Mode  - Eb/N0: %5.1f dB, Margin: %5.1f dB\n', EbN0_beacon_array(i), margin_beacon_array(i));
        fprintf('  Science Mode - Eb/N0: %5.1f dB, Margin: %5.1f dB\n', EbN0_science_array(i), margin_science_array(i));
        fprintf('  Best Science MODCOD: %s\n\n', selected_modcod_names{i});
    end
end

%% 6. Doppler Shift Estimation
disp('--- Doppler Shift Estimation ---');
vr_kmps = [1, 5, 10, 20, 34];
fd_Hz = calc_doppler_shift(vr_kmps, sys_params.fc_Hz);
doppler_table = table(vr_kmps', fd_Hz', 'VariableNames', {'Radial_Velocity_km_s', 'Doppler_Shift_Hz'});
disp(doppler_table);

%% 7. Generate Plots
figure('Name', 'Mars-Earth Link Budget', 'Position', [100, 100, 1000, 600]);

% Plot 1: FSPL vs Distance
subplot(2, 3, 1);
plot(distances_km / 1e6, FSPL_array, 'k', 'LineWidth', 2);
xlabel('Distance (million km)'); ylabel('FSPL (dB)');
title('Free-Space Path Loss'); grid on;

% Plot 2: Received Power
subplot(2, 3, 2);
plot(distances_km / 1e6, Pr_array, 'b', 'LineWidth', 2);
xlabel('Distance (million km)'); ylabel('Received Power (dBW)');
title('Received Power vs Distance'); grid on;

% Plot 3: Eb/N0
subplot(2, 3, 3);
plot(distances_km / 1e6, EbN0_beacon_array, 'g', 'LineWidth', 2); hold on;
plot(distances_km / 1e6, EbN0_science_array, 'm', 'LineWidth', 2);
xlabel('Distance (million km)'); ylabel('Available Eb/N0 (dB)');
legend('Beacon Mode', 'Science Mode');
title('Eb/N0 vs Distance'); grid on;

% Plot 4: Link Margin
subplot(2, 3, 4);
plot(distances_km / 1e6, margin_beacon_array, 'g', 'LineWidth', 2); hold on;
plot(distances_km / 1e6, margin_science_array, 'm', 'LineWidth', 2);
yline(0, 'r--', 'LineWidth', 1.5);
xlabel('Distance (million km)'); ylabel('Link Margin (dB)');
legend('Beacon Mode', 'Science Mode', 'Zero Margin');
title('Link Margin'); grid on;

% Plot 5: Doppler Shift
subplot(2, 3, 5);
plot(vr_kmps, fd_Hz / 1e3, 'r', 'LineWidth', 2);
xlabel('Radial Velocity (km/s)'); ylabel('Doppler Shift (kHz)');
title('Doppler Shift at Ka-band'); grid on;

% Plot 6: Selected MODCOD visualization (categorical)
subplot(2, 3, 6);
modcod_cats = categorical(selected_modcod_names);
cat_order = [modcod_table.ModeName', {'None (Link Fails)'}];
modcod_cats = reordercats(modcod_cats, intersect(cat_order, categories(modcod_cats), 'stable'));
plot(distances_km / 1e6, modcod_cats, 'k.', 'MarkerSize', 10);
xlabel('Distance (million km)'); ylabel('Selected MODCOD');
title('Optimal Science MODCOD'); grid on;
