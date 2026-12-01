function L_atm_dB = estimate_atmospheric_loss(A_gas, A_rain, A_cloud, A_scintillation)
    % estimate_atmospheric_loss - Calculates total atmospheric loss
    % Uses a simplified model based on user-defined assumed values.
    % Note: This is a simplified sum and NOT a full ITU-R P.618 statistical implementation.
    
    if nargin < 4
        A_scintillation = 0.5; % Assumed scintillation loss (dB)
    end
    if nargin < 3
        A_cloud = 0.5;         % Assumed cloud loss (dB)
    end
    if nargin < 2
        A_rain = 3.0;          % Assumed rain fade (dB)
    end
    if nargin < 1
        A_gas = 1.0;           % Assumed gaseous absorption (dB)
    end
    
    L_atm_dB = A_gas + A_rain + A_cloud + A_scintillation;
end
