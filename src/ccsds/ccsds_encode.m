function ccsdsBits = ccsds_encode(payloadStr, apid, seqCount)
    % ccsds_encode - Encapsulates a text payload into a CCSDS Space Packet
    % 
    % A CCSDS Space Packet Primary Header is exactly 6 bytes (48 bits):
    % [0:2]   Packet Version Number (3 bits) - 000 for Version 1
    % [3]     Packet Type (1 bit) - 0 for Telemetry (TM)
    % [4]     Sec Header Flag (1 bit) - 0 for not present
    % [5:15]  APID (11 bits) - Application Process ID
    % [16:17] Sequence Flags (2 bits) - 11 for unsegmented data
    % [18:31] Packet Name/Seq Count (14 bits) - Counter
    % [32:47] Packet Data Length (16 bits) - (Total Payload Bytes) - 1

    if nargin < 2; apid = 127; end
    if nargin < 3; seqCount = 1; end

    % Convert payload string to uint8 bytes
    payloadBytes = uint8(payloadStr);
    payloadLen = length(payloadBytes);
    
    % 1. Header Word 1: Version(3), Type(1), Sec(1), APID(11)
    version = 0; % 3 bits
    type = 0;    % 1 bit
    secFlag = 0; % 1 bit
    
    word1 = bitshift(version, 13) + bitshift(type, 12) + bitshift(secFlag, 11) + apid;
    
    % 2. Header Word 2: Seq Flags(2), Seq Count(14)
    seqFlags = 3; % '11' = 3 (unsegmented)
    word2 = bitshift(seqFlags, 14) + seqCount;
    
    % 3. Header Word 3: Packet Data Length (16 bits)
    % CCSDS defines this field as (Payload Bytes) - 1
    lengthField = payloadLen - 1;
    word3 = lengthField;
    
    % Pack header into 6 bytes
    headerBytes = zeros(1, 6, 'uint8');
    headerBytes(1) = bitshift(word1, -8);
    headerBytes(2) = bitand(word1, 255);
    headerBytes(3) = bitshift(word2, -8);
    headerBytes(4) = bitand(word2, 255);
    headerBytes(5) = bitshift(word3, -8);
    headerBytes(6) = bitand(word3, 255);
    
    % Combine Header and Payload
    packetBytes = [headerBytes, payloadBytes];
    
    % Convert all bytes to a column vector of bits (MSB first)
    binStr = dec2bin(packetBytes, 8);
    binMatrix = binStr - '0';
    ccsdsBits = reshape(binMatrix', [], 1);
end
