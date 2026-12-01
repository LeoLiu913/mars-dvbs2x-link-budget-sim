% main_Mars_DVB_S2X_Waveform.m
% Mars-to-Earth Deep-Space Communication Link: Waveform Verification
% This script connects the Link Budget output to a full DVB-S2X baseband
% simulation with RF impairments and synchronization.
%
% PREREQUISITE: You MUST run openExample('satcom/DVBS2XRegularModeBitErrorRateExample')
% and copy the HelperDVBS2*.m files to this directory before running!

clear; clc; close all;

%% 1. Link Budget Evaluation (Mars-to-Earth)
disp('--- 1. Evaluating Mars-to-Earth Link Budget ---');

% System Params
sys_params.fc_Hz = 32e9;                  % Ka-band
sys_params.Pt_dBW = 20;                   % 100W
sys_params.Gt_dBi = 57.8;                 % 3m Tx
sys_params.Gr_dBi = 78.8;                 % 34m Rx DSN
sys_params.Tsys_K = 100;                  % 100K noise temp
sys_params.L_pointing_dB = 1.0;
sys_params.L_misc_dB = 0.5;
L_atm_dB = 3.0;                           % Assumed atmospheric loss

% Let's pick a specific distance (e.g., 200 million km)
d_m = 200e9; 
c = 299792458;
L_FSPL_dB = 20 * log10(4 * pi * d_m * sys_params.fc_Hz / c);

Pr_dBW = sys_params.Pt_dBW + sys_params.Gt_dBi + sys_params.Gr_dBi ...
         - L_FSPL_dB - L_atm_dB - sys_params.L_pointing_dB - sys_params.L_misc_dB;

k_dBW = -228.6;
CN0_dBHz = Pr_dBW - (k_dBW + 10 * log10(sys_params.Tsys_K));

fprintf('Distance: %.1f million km\n', d_m/1e9);
fprintf('Available C/N0: %.2f dB-Hz\n', CN0_dBHz);

%% 2. DVB-S2X Waveform Configuration
disp('--- 2. Configuring DVB-S2X Waveform ---');
% We select Science Data Mode parameters
symbolRate = 10e6;                        % 10 Msps
available_EsNo = CN0_dBHz - 10 * log10(symbolRate);
fprintf('Available Es/N0: %.2f dB\n', available_EsNo);

cfgDVBS2X = struct();
cfgDVBS2X.StreamFormat = "TS";
% We choose QPSK 1/2 with Pilots (PLSDecimalCode 4 in DVB-S2, or equivalent)
% Note: Using 191 (64APSK) from example if 4 is not supported directly by helper,
% but for deep space, we'll try a standard QPSK mode with pilots.
% According to DVB-S2 standard, QPSK 1/2 with Pilots is PLSDecimalCode = 4.
cfgDVBS2X.PLSDecimalCode = 4;             
cfgDVBS2X.RolloffFactor = 0.20;
cfgDVBS2X.SamplesPerSymbol = 2;

% Simulation Parameters
simParams.sps = cfgDVBS2X.SamplesPerSymbol;
simParams.numFrames = 10;                 % Process 10 frames to save time
simParams.chanBW = symbolRate * (1 + cfgDVBS2X.RolloffFactor);

% Applying our calculated Es/No from the link budget to the simulation!
simParams.EsNodB = available_EsNo; 

% RF Impairments (Assuming coarse pre-compensation has been done)
% Note: We set CFO to 100 kHz. If we used the raw 3.6 MHz Doppler shift here, 
% the FLL would fail because 3.6 MHz > 11% of 10 Msps. 
simParams.hasCFO = true;
simParams.cfo = 100e3;                    % Residual Doppler offset (100 kHz)
simParams.hasSCO = true;
simParams.sco = 2;                        % 2 ppm
simParams.hasPN = true;
simParams.phNoiseLevel = "Low";

%% 3. Generate Distorted Waveform
disp('--- 3. Generating Distorted Waveform & Noise ---');
% Calls MathWorks Helper Function
[data, txOut, rxIn, phyConfig, rxParams] = HelperDVBS2XRxInputGenerate(cfgDVBS2X, simParams);

disp('Physical Layer Configuration:');
disp(phyConfig);

%% 4. Configure Receiver Synchronization Chain
disp('--- 4. Initializing Receiver Synchronization ---');
% Because our Es/N0 is low, we MUST tighten the loop bandwidths
rxParams.symbSyncLoopBW = 1e-4; 
rxParams.symbSyncLock   = ceil(1e5 / rxParams.plFrameSize);
rxParams.frameSyncUsePilots = true;       % Crucial for QPSK deep space
rxParams.carrSyncLoopBW = 1e-4;           % Tighter FLL for low SNR

timeFreqSync = HelperDVBS2Synchronizer( ...
    CarrSyncLoopBW = rxParams.carrSyncLoopBW, ...
    SymbSyncLoopBW = rxParams.symbSyncLoopBW, ...
    SamplesPerSymbol = simParams.sps, ...
    DataFrameSize = rxParams.xFecFrameSize);

numPilotBlks = 8; % For normal FEC frames
frameSync = HelperDVBS2FrameSynchronizer( ...
    UsePilots = rxParams.frameSyncUsePilots, ...
    PLFrameLength = rxParams.plFrameSize, ...
    NumOfPilotBlocks = numPilotBlks);

%% 5. Frame Processing Loop (Receiver Chain)
disp('--- 5. Running Synchronization and Decoding ---');

% Initialize FSM and buffers
[numFramesLost, pktsErr, bitsErr, pktsRec, dataStInd, stIdx] = deal(0);
[symSyncOutLen, cCFOEst, cCFOEstMean, syncIndex] = deal([]);
[isLastFrame, isCoarseFreqLocked] = deal(false);
numFreqEst = 0;
dataSize = rxParams.inputFrameSize;
plFrameSize = rxParams.plFrameSize;

stateVal = num2cell([1 2 3 4 5 6 7]);
[STR, FS, CFL, FFS, PS, FPS, PLR] = stateVal{:};
state = STR;
activeState = [true false false false false false false]';

while stIdx < length(rxIn)
    endIdx = stIdx + rxParams.plFrameSize * simParams.sps;
    isLastFrame = endIdx > length(rxIn);
    
    if ~isLastFrame
        rxData = rxIn(stIdx+1:endIdx);
        
        % 5.1 Symbol Timing and Coarse Carrier Freq
        [coarseFreqSyncOut, phEst] = timeFreqSync(rxData, syncIndex, isCoarseFreqLocked);
        coarseCFOEst = diff(phEst(1:simParams.sps:end)/(2*pi));
        cCFOEst = [cCFOEst; coarseCFOEst];
        
        % FSM State Transitions (Simplified from example)
        switch state
            case STR
                symSyncOutLen = [symSyncOutLen; length(coarseFreqSyncOut)];
                if rxParams.frameCount >= rxParams.symbSyncLock
                    state = FS;
                end
            case FS
                activeState(FS) = true;
                if ~isempty(syncIndex)
                    state = CFL;
                end
            case CFL
                activeState(CFL) = true;
                cCFOEstMean = [cCFOEstMean; mean(coarseCFOEst)];
                if length(cCFOEstMean) > 10 % simplistic convergence
                    isCoarseFreqLocked = true;
                    state = FFS;
                end
            case FFS
                activeState(FFS) = true;
                if rxParams.fineFreqCorrVal ~= 0
                    rxParams.fineFreqEstTemp(1:end-1) = rxParams.fineFreqEstTemp(2:end);
                    rxParams.fineFreqEstTemp(end) = freqEst;
                    numFreqEst = numFreqEst + 1;
                end
                if numFreqEst >= 5
                    state = PS;
                    activeState(FFS) = false;
                end
            case PS
                activeState(PS) = true;
                if rxParams.prevPhaseEst ~= 0
                    state = PLR;
                    rxParams.totalSyncFrames = rxParams.frameCount;
                end
            case PLR
                activeState(PLR) = true;
        end
        
        % 5.2 Frame Sync
        if activeState(FS)
            syncIndex = frameSync(coarseFreqSyncOut);
        end
        
        % Data buffer handling
        if ~isempty(rxParams.cfBuffer)
            fineFreqIn = [rxParams.cfBuffer; coarseFreqSyncOut(1:rxParams.plFrameSize-length(rxParams.cfBuffer))];
        end
        if ~isempty(syncIndex)
            rxParams.cfBuffer = coarseFreqSyncOut(syncIndex:end);
        end
        
        % 5.3 Fine Frequency
        if activeState(FFS)
            rxParams.fineFreqCorrVal = HelperDVBS2FineFreqEst( ...
                fineFreqIn(rxParams.pilotInd), rxParams.numPilots, ...
                rxParams.refPilots, rxParams.fineFreqCorrVal);
            freqEst = angle(rxParams.fineFreqCorrVal)/(pi*19);
        end
        
        % 5.4 Phase Compensation
        if activeState(PS)
            ind = (rxParams.frameCount-2)*plFrameSize:(rxParams.frameCount-1)*plFrameSize-1;
            phErr = exp(-1j*2*pi*freqEst*ind);
            fineFreqOut = fineFreqIn .* phErr(:);
            
            [phEstRes, prevPhaseEstTemp] = HelperDVBS2PhaseEst( ...
                fineFreqOut, rxParams.refPilots, rxParams.prevPhaseEst, rxParams.pilotInd);
            
            if rxParams.prevPhaseEst ~= 0
                coarsePhaseCompOut = HelperDVBS2PhaseCompensate(rxParams.ffBuffer, ...
                    rxParams.pilotEst, rxParams.pilotInd, phEstRes(2));
            end
            
            rxParams.ffBuffer = fineFreqOut;
            rxParams.pilotEst = phEstRes;
            if rxParams.prevPhaseEst ~= 0
                phaseCompOut = coarsePhaseCompOut;
            end
            rxParams.prevPhaseEst = prevPhaseEstTemp;
        end
        
        % 5.5 Decoding
        if activeState(PLR)
            rxPLHeader = phaseCompOut(1:90);
            % Use try-catch because header decode might fail due to noise
            try
                phyParams = dvbsPLHeaderRecover(rxPLHeader, Mode="DVB-S2/S2X regular");
                rxFrame = phaseCompOut(1:plFrameSize);
                
                nVar = HelperDVBS2NoiseVarEstimate(rxFrame, rxParams.pilotInd, rxParams.refPilots, false);
                [decBitsTemp, isFrameLost, pktCRC] = dvbs2xBitRecover(rxFrame, nVar);
                decBits = decBitsTemp{:};
                
                if ~isFrameLost
                    pktsErr = pktsErr + numel(pktCRC{:}) - sum(pktCRC{:});
                    pktsRec = pktsRec + numel(pktCRC{:});
                    
                    bitInd = (dataStInd-2)*dataSize+1:(dataStInd-1)*dataSize;
                    bitsErr = bitsErr + sum(data(bitInd) ~= decBits);
                    fprintf('Frame %d: Decoded successfully.\n', rxParams.frameCount);
                else
                    fprintf('Frame %d: Frame lost (CRC Failed).\n', rxParams.frameCount);
                    numFramesLost = numFramesLost + 1;
                end
            catch
                fprintf('Frame %d: PL Header decode failed.\n', rxParams.frameCount);
                numFramesLost = numFramesLost + 1;
            end
        end
    end
    dataStInd = dataStInd + 1;
    stIdx = endIdx;
    rxParams.frameCount = rxParams.frameCount + 1;
end

%% 6. Final Metrics
disp('--- 6. Final Results ---');
fprintf('Target Es/No: %.2f dB\n', simParams.EsNodB);
if pktsRec > 0
    fprintf('Packets Received: %d\n', pktsRec);
    fprintf('PER: %.2e\n', pktsErr / pktsRec);
    fprintf('BER: %.2e\n', bitsErr / (pktsRec * 1504));
else
    fprintf('All frames lost due to low SNR or lack of sync convergence.\n');
end
