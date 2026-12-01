function results = run_dvbs2x_waveform_case(cfgDVBS2X, simParams)
    % run_dvbs2x_waveform_case - Executes the MathWorks DVB-S2X receiver FSM
    % Updated for MATLAB R2025a Helper Structure
    
    results = struct('BER', 1, 'PER', 1, 'SyncSuccess', false, 'pktsRec', 0, 'numFramesLost', 0, 'failureStage', 'N/A', 'decBits', [], 'syncFrames', NaN);
    
    if exist('HelperDVBS2XRxInputGenerate', 'file') ~= 2
        error('MISSING FILES: Run openExample(''satcom/DVBS2XRegularModeBitErrorRateExample'') and copy HelperDVBS2*.m to this directory.');
    end
    
    % 1. Generate Input Waveform with Impairments
    [data, txOut, rxIn, phyConfig, rxParams] = HelperDVBS2XRxInputGenerate(cfgDVBS2X, simParams);
    
    % 2. Configure Receiver
    % Use simParams override if provided, else default to deep-space tight loops
    if isfield(simParams, 'symbSyncLoopBW')
        rxParams.symbSyncLoopBW = simParams.symbSyncLoopBW;
    else
        rxParams.symbSyncLoopBW = 1e-4; 
    end
    if isfield(simParams, 'carrSyncLoopBW')
        rxParams.carrSyncLoopBW = simParams.carrSyncLoopBW;
    else
        rxParams.carrSyncLoopBW = 1e-4;
    end
    rxParams.symbSyncLock = ceil(1e5/rxParams.plFrameSize);

    coarseCFOEstMinFrames = floor(4/(rxParams.carrSyncLoopBW*length(rxParams.pilotInd)));
    
    % In R2025a, TimeFreqSynchronizer handles Symbol Timing, Frame Sync, and Coarse Freq FLL
    timeFreqSync = HelperDVBS2TimeFreqSynchronizer( ...
        'CarrSyncLoopBW', rxParams.carrSyncLoopBW, ...
        'SymbSyncLoopBW', rxParams.symbSyncLoopBW, ...
        'SamplesPerSymbol', simParams.sps, ...
        'DataFrameSize', rxParams.xFecFrameSize);
        
    % Initialize missing state variables not provided by R2025a InputGenerate
    rxParams.fineFreqEstTemp = zeros(1, 5);
    rxParams.totalSyncFrames = 0;
        
    % 3. Initialize FSM Variables
    [numFramesLost, pktsErr, bitsErr, pktsRec, dataStInd, stIdx] = deal(0);
    [symSyncOutLen, cCFOEst, cCFOEstMean, syncIndex] = deal([]);
    [isLastFrame, isCoarseFreqLocked] = deal(false);
    numFreqEst = 0;
    dataSize = rxParams.inputFrameSize;
    plFrameSize = rxParams.plFrameSize;
    
    stateVal = num2cell([1 2 3 4 5 6]);
    [STR, CFL, FFS, PS, FPS, PLR] = stateVal{:};
    stateStrNames = {'STR', 'CFL', 'FFS', 'PS', 'FPS', 'PLR'};
    max_state_reached = STR;
    
    state = STR;
    activeState = [true false false false false false]';
    
    % 4. FSM Processing Loop
    while stIdx < length(rxIn)
        endIdx = stIdx + rxParams.plFrameSize*simParams.sps;
        isLastFrame = endIdx > length(rxIn);
        
        if ~isLastFrame
            rxData = rxIn(stIdx+1:endIdx);
            
            % Matched Filter, Timing Sync, Frame Sync, Coarse Freq Estimation
            [coarseFreqSyncOut, syncIndex, phEst] = timeFreqSync(rxData, isCoarseFreqLocked);
            coarseCFOEst = diff(phEst(1:simParams.sps:end)/(2*pi));
            cCFOEst = [cCFOEst; coarseCFOEst];
            
            if state > max_state_reached
                max_state_reached = state;
            end
            
            switch state
                case STR
                    symSyncOutLen = [symSyncOutLen; length(coarseFreqSyncOut)];
                    if rxParams.frameCount >= rxParams.symbSyncLock && syncIndex > 0
                        state = CFL;
                    end
                case CFL
                    activeState(CFL) = true;
                    cCFOEstMean = [cCFOEstMean; mean(coarseCFOEst)];
                    if length(cCFOEstMean) > coarseCFOEstMinFrames
                        diffVal = diff(abs(cCFOEstMean));
                        if all(abs(diffVal(end-2:end)) < 1e-2)
                            isCoarseFreqLocked = true;
                            state = FFS;
                        end
                    end
                case FFS
                    activeState(FFS) = true;
                    if rxParams.fineFreqCorrVal ~= 0
                        rxParams.fineFreqEstTemp(1:end-1) = rxParams.fineFreqEstTemp(2:end);
                        rxParams.fineFreqEstTemp(end) = freqEst;
                        numFreqEst = numFreqEst + 1;
                    end
                    if numFreqEst >= 5
                        cg = abs(diff(rxParams.fineFreqEstTemp(end-4:end)));
                        if all(cg(end-2:end) < 1e-5)
                            state = PS;
                            activeState(FFS) = false;
                        end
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
            
            if ~isempty(rxParams.cfBuffer)
                fineFreqIn = [rxParams.cfBuffer; coarseFreqSyncOut(1:rxParams.plFrameSize-length(rxParams.cfBuffer))];
            end
            if syncIndex > 0
                rxParams.cfBuffer = coarseFreqSyncOut(syncIndex:end);
            end
            
            % Fine Frequency Estimation
            if activeState(FFS)
                rxParams.fineFreqCorrVal = HelperDVBS2FineFreqEst( ...
                    fineFreqIn(rxParams.pilotInd), rxParams.numPilotBlks, ...
                    rxParams.refPilots, rxParams.fineFreqCorrVal);
                freqEst = angle(rxParams.fineFreqCorrVal)/(pi*19);
            end
            
            % Phase Compensation
            if activeState(PS)
                ind = (rxParams.frameCount-2)*plFrameSize:(rxParams.frameCount-1)*plFrameSize-1;
                phErr = exp(-1j*2*pi*freqEst*ind);
                fineFreqOut = fineFreqIn .* phErr(:);
                
                [phEstRes, prevPhaseEstTemp] = HelperDVBS2PhaseEst( ...
                    fineFreqOut, rxParams.refPilots, rxParams.prevPhaseEst, rxParams.pilotInd);
                
                if rxParams.prevPhaseEst ~= 0
                    coarsePhaseCompOut = HelperDVBS2PhaseCompensate(rxParams.ffBuffer, ...
                        rxParams.pilotPhEst, rxParams.pilotInd, phEstRes(2));
                end
                
                rxParams.ffBuffer = fineFreqOut;
                rxParams.pilotPhEst = phEstRes;
                if rxParams.prevPhaseEst ~= 0
                    phaseCompOut = coarsePhaseCompOut;
                end
                rxParams.prevPhaseEst = prevPhaseEstTemp;
            end
            
            % Header and Data Recovery
            if activeState(PLR)
                rxPLHeader = phaseCompOut(1:90);
                try
                    phyParams = dvbsPLHeaderRecover(rxPLHeader, 'Mode', 'DVB-S2/S2X regular');
                    expectedPLSCode = cfgDVBS2X.PLSDecimalCode;
                    if mod(expectedPLSCode, 2) == 0
                        expectedPLSCode = expectedPLSCode + 1;
                    end
                    if phyParams.PLSDecimalCode ~= expectedPLSCode
                        disp(['Wrong PLS Code. Expected: ', num2str(expectedPLSCode), ', Got: ', num2str(phyParams.PLSDecimalCode)]);
                        numFramesLost = numFramesLost + 1;
                    else
                        rxFrame = phaseCompOut(1:plFrameSize);
                        nVar = HelperDVBS2NoiseVarEstimate(rxFrame, rxParams.pilotInd, rxParams.refPilots, false);
                        [decBitsTemp, isFrameLost, pktCRC] = dvbs2xBitRecover(rxFrame, nVar);
                        decBits = decBitsTemp{:};
                        
                        if ~isFrameLost && length(decBits) ~= dataSize
                            isFrameLost = true;
                        end
                        
                        if ~isFrameLost
                            pktsErr = pktsErr + numel(pktCRC{:}) - sum(pktCRC{:});
                            pktsRec = pktsRec + numel(pktCRC{:});
                        end
                        
                        if isFrameLost
                            numFramesLost = numFramesLost + 1;
                        else
                            bitInd = (dataStInd-2)*dataSize+1:(dataStInd-1)*dataSize;
                            bitsErr = bitsErr + sum(data(bitInd) ~= decBits);
                            results.decBits = [results.decBits; decBits(:)];
                        end
                    end
                catch ME
                    disp(['PLR Error: ', ME.message]);
                    numFramesLost = numFramesLost + 1;
                end
            end
        end
        dataStInd = dataStInd + 1;
        stIdx = endIdx;
        rxParams.frameCount = rxParams.frameCount + 1;
    end
    
    % 5. Compile Results
    if pktsRec > 0
        results.SyncSuccess = true;
        results.BER = bitsErr / (pktsRec * 1504);
        results.PER = pktsErr / pktsRec;
        results.failureStage = 'None';
        results.syncFrames = rxParams.totalSyncFrames;
    else
        results.SyncSuccess = false;
        results.BER = 1;
        results.PER = 1;
        results.failureStage = stateStrNames{max_state_reached};
        results.syncFrames = NaN;
    end
    results.pktsRec = pktsRec;
    results.numFramesLost = numFramesLost;
end
