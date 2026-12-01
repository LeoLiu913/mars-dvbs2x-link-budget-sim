% demo_mars_text_transmission.m
% Mars-to-Earth Deep-Space Communication Link
% End-to-End Demonstration: Text to Baseband to RF to Baseband to Text

clear; clc; close all;

disp('==================================================');
disp('   Mars-to-Earth Text Transmission Demonstration  ');
disp('==================================================');

% 1. Define the Message (CCSDS Telemetry Simulation)
message = 'Hello Earth, this is Mars Base. Science data telemetry nominal. Environmental sensors green. Awaiting further instructions.';
fprintf('<strong>[TX] Original Message:</strong>\n%s\n\n', message);

% 2. Convert Text to CCSDS Space Packet (Bits)
apid = 127; % Application Process ID
seqCount = 1;
txBits = ccsds_encode(message, apid, seqCount);

% 3. Configure DVB-S2X Link
Rs = 10e6; 
modcod_name = 'QPSK 1/2';
cfgDVBS2X = build_dvbs2x_config_from_modcod(modcod_name);

simParams = struct();
simParams.sps = cfgDVBS2X.SamplesPerSymbol;
simParams.numFrames = 100; % Provide enough frames for the FLL to lock
simParams.chanBW = Rs * (1 + cfgDVBS2X.RolloffFactor);
simParams.EsNodB = 4.42; % Deep space SNR
simParams.cfo = 0.01 * Rs; % 1% Residual CFO
simParams.sco = 0;
simParams.hasSCO = false;
simParams.phNoiseLevel = "Low";
simParams.hasPN = false;
simParams.carrSyncLoopBW = 1e-4; % Crucial for deep space
simParams.symbSyncLoopBW = 1e-4;
simParams.hasCFO = true;

% Inject our custom text bits as the payload!
simParams.customPayload = txBits;

% 4. Run the Waveform Verification Simulation (The "Channel")
disp('<strong>[CHANNEL]</strong> Transmitting through 400 Million km of deep space (Es/N0 = 4.42 dB)...');
disp('<strong>[CHANNEL]</strong> Injecting 1% Residual Doppler CFO and AWGN...');
disp('<strong>[RX]</strong> Running DVB-S2X Synchronization FSM (STR -> CFL -> FFS -> PS -> PLR)...');
res = run_dvbs2x_waveform_case(cfgDVBS2X, simParams);

% 5. Recover and Display Result
if res.SyncSuccess
    disp('<strong>[RX]</strong> Synchronization SUCCESS! Decoding bits...');
    
    % The receiver outputs a continuous stream of bits. 
    % We need to find our message in it.
    % 1. Show the RAW bitstream converted directly to text (Before CCSDS Decode)
    % This will show the messy stream with 'G' sync bytes and partial frames.
    rawText = bits_to_text(res.decBits);
    fprintf('\n<strong>[RX] 1. Raw Bitstream (Before CCSDS Decode):</strong>\n');
    disp(rawText(1:min(length(rawText), length(message)*2)));
    
    % 2. Use our ccsds_decode function to search for the valid Space Packet
    % in the raw bitstream and extract the payload and headers.
    [decodedText, rxApid, rxSeqCount, isValid] = ccsds_decode(res.decBits);
    
    if isValid
        fprintf('\n<strong>[RX] Valid CCSDS Space Packet Found!</strong>\n');
        fprintf('  - APID: %d\n', rxApid);
        fprintf('  - Sequence Count: %d\n', rxSeqCount);
        fprintf('\n<strong>[RX] Decoded Telemetry Payload:</strong>\n');
        disp(decodedText);
    else
        fprintf('\n<strong>[RX] Error: Could not find a valid CCSDS Space Packet in the bitstream.</strong>\n');
    end
else
    fprintf('\n<strong>[RX]</strong> Synchronization FAILED at stage: %s\n', res.failureStage);
end

disp('==================================================');
