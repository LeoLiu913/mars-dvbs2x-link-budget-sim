% mars_earth_link_budget.m
% Mars-to-Earth Deep-Space Communication Link Budget
% Based on DVB-S2X (PHY/MODCOD) and CCSDS (Data Framing architecture)

clear; clc; close all;

%% Step 1: Define mission and system parameters
disp('--- Step 1: Mission and System Parameters ---');
fc = 32e9;                  % Carrier frequency: 32 GHz (Ka-band)
c = 299792458;              % Speed of light (m/s)
lambda = c / fc;
Pt_W = 100;                 % Transmit power: 100 W
Pt_dBW = 10 * log10(Pt_W);
Gt_dBi = 57.8;              % Transmit antenna gain (3m HGA, 60% eff)
Gr_dBi = 78.8;              % Receive antenna gain (34m DSN BWG)
Tsys = 100;                 % System noise temperature (K)
k_dBW = -228.6;             % Boltzmann constant (dBW/K/Hz)
L_point = 1.0;              % Pointing loss (dB)
L_misc = 0.5;               % Miscellaneous implementation loss (dB)
L_atm_nom = 3.0;            % Nominal atmospheric loss (dB)

% Target data rates
Rb_science = 3.2e6;         % 3.2 Mbps for Science Data Mode
Rb_beacon = 40e3;           % 40 kbps for Beacon Mode

fprintf('Carrier Freq: %.1f GHz\n', fc/1e9);
fprintf('Tx Power: %.1f dBW\n', Pt_dBW);
fprintf('Tx/Rx Gains: %.1f dBi / %.1f dBi\n', Gt_dBi, Gr_dBi);

%% Step 2: Create MODCOD candidate table
disp(' ');
disp('--- Step 2: DVB-S2X MODCOD Candidates ---');
% Format: {Mode, Modulation, Code Rate, Roll-off, Required Eb/N0 (dB)}
modcod_candidates = {
    'Science Mode', 'QPSK', '2/5', 0.20, -0.3;
    'Science Mode', 'QPSK', '1/2', 0.20,  1.0;
    'Beacon Mode',  'QPSK', '1/4', 0.20, -2.3;
    'Beacon Mode',  'BPSK', '1/5', 0.20, -3.5
};
disp('Mode         | Modulation | Code Rate | Roll-off | Req Eb/N0 (dB)');
disp('-----------------------------------------------------------------');
for i = 1:size(modcod_candidates, 1)
    fprintf('%-12s | %-10s | %-9s | %-8.2f | %-14.1f\n', ...
        modcod_candidates{i,1}, modcod_candidates{i,2}, ...
        modcod_candidates{i,3}, modcod_candidates{i,4}, modcod_candidates{i,5});
end

% Select feasible MODCODs based on candidates
req_EbN0_science = -0.3; % Selecting QPSK 2/5
req_EbN0_beacon = -2.3;  % Selecting QPSK 1/4

%% Step 3: Compute Link Budget across Distances
disp(' ');
disp('--- Step 3: Link Budget vs Distance ---');
d_min_km = 54.6e6;  % Minimum Earth-Mars distance
d_max_km = 401e6;   % Maximum Earth-Mars distance (conjunction)
distances_km = linspace(d_min_km, d_max_km, 100);
distances_m = distances_km * 1000;

% Initialize arrays
FSPL_dB = zeros(1, length(distances_m));
L_atm_dB = L_atm_nom * ones(1, length(distances_m)); % Assuming constant weather for this sweep
Pr_dBW = zeros(1, length(distances_m));
C_N0_dBHz = zeros(1, length(distances_m));
Eb_N0_science_dB = zeros(1, length(distances_m));
Eb_N0_beacon_dB = zeros(1, length(distances_m));
margin_science = zeros(1, length(distances_m));
margin_beacon = zeros(1, length(distances_m));

for i = 1:length(distances_m)
    d = distances_m(i);
    
    % Free-Space Path Loss
    FSPL_dB(i) = 20 * log10(4 * pi * d / lambda);
    
    % Received Power
    Pr_dBW(i) = Pt_dBW + Gt_dBi + Gr_dBi - FSPL_dB(i) - L_atm_dB(i) - L_point - L_misc;
    
    % Noise Power Spectral Density
    N0_dBW = k_dBW + 10 * log10(Tsys);
    
    % Carrier-to-Noise Density
    C_N0_dBHz(i) = Pr_dBW(i) - N0_dBW;
    
    % Available Eb/N0
    Eb_N0_science_dB(i) = C_N0_dBHz(i) - 10 * log10(Rb_science);
    Eb_N0_beacon_dB(i) = C_N0_dBHz(i) - 10 * log10(Rb_beacon);
    
    % Link Margin
    margin_science(i) = Eb_N0_science_dB(i) - req_EbN0_science;
    margin_beacon(i) = Eb_N0_beacon_dB(i) - req_EbN0_beacon;
end

fprintf('At max distance (%.0f million km):\n', d_max_km/1e6);
fprintf('FSPL = %.1f dB\n', FSPL_dB(end));
fprintf('Pr = %.1f dBW\n', Pr_dBW(end));
fprintf('C/N0 = %.1f dB-Hz\n', C_N0_dBHz(end));
fprintf('Science Mode Eb/N0 = %.1f dB (Margin = %.1f dB)\n', Eb_N0_science_dB(end), margin_science(end));
fprintf('Beacon Mode Eb/N0 = %.1f dB (Margin = %.1f dB)\n', Eb_N0_beacon_dB(end), margin_beacon(end));

%% Step 4: Estimate Doppler Shift
disp(' ');
disp('--- Step 4: Doppler Shift Estimates ---');
vr_kmps = [1, 5, 10, 20, 34]; % Example radial velocities in km/s
disp('Radial Velocity (km/s) | Doppler Shift (kHz)');
disp('--------------------------------------------');
for i = 1:length(vr_kmps)
    fd_Hz = (vr_kmps(i) * 1000 / c) * fc;
    fprintf('%-22.1f | %-18.1f\n', vr_kmps(i), fd_Hz / 1000);
end

%% Step 5: Generate Plots
disp(' ');
disp('--- Step 5: Generating Plots ---');

fig = figure('Name', 'Mars-Earth Link Budget Analysis', 'Position', [100, 100, 800, 600]);

% Plot 1: Received Power and C/N0 vs Distance
subplot(2, 1, 1);
yyaxis left;
plot(distances_km / 1e6, Pr_dBW, 'LineWidth', 2);
ylabel('Received Power (dBW)');
ylim([-150, -120]);
yyaxis right;
plot(distances_km / 1e6, C_N0_dBHz, 'LineWidth', 2);
ylabel('C/N_0 (dB-Hz)');
ylim([60, 90]);
xlabel('Mars-Earth Distance (million km)');
title('Received Power and C/N_0 vs. Distance (Ka-band, 100W, 3m/34m)');
grid on;

% Plot 2: Link Margin vs Distance
subplot(2, 1, 2);
plot(distances_km / 1e6, margin_science, 'b', 'LineWidth', 2); hold on;
plot(distances_km / 1e6, margin_beacon, 'r', 'LineWidth', 2);
yline(0, 'k--', 'Zero Margin Threshold', 'LineWidth', 1.5, 'LabelHorizontalAlignment', 'left');
xlabel('Mars-Earth Distance (million km)');
ylabel('Link Margin (dB)');
title('Link Margin for Science (3.2 Mbps) and Beacon (40 kbps) Modes');
legend(sprintf('Science (QPSK 2/5, Req %.1f dB)', req_EbN0_science), ...
       sprintf('Beacon (QPSK 1/4, Req %.1f dB)', req_EbN0_beacon), ...
       'Location', 'best');
grid on;

disp('Script execution complete. Plots generated successfully.');
