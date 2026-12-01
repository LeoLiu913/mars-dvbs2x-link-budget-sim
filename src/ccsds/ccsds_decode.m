function [payloadStr, apid, seqCount, isValid] = ccsds_decode(bitArray)
    % ccsds_decode - Parses a bitstream to find and decode a CCSDS Space Packet
    % Returns the ASCII payload, APID, and Sequence Count.
    
    payloadStr = '';
    apid = 0;
    seqCount = 0;
    isValid = false;
    
    % Ensure column vector
    bitArray = bitArray(:);
    
    % We need at least 48 bits (6 bytes) for the primary header
    if length(bitArray) < 48
        return;
    end
    
    % In our simulation, the stream might have DVB-S2X 'sync bytes' mixed in
    % Or the packet might be repeated. We will search for the first valid CCSDS header.
    % We know Version = 000, Type = 0, SecFlag = 0.
    % So the first 5 bits of a valid packet in our simulation will be '00000'.
    
    % Find first occurrence of '00000'
    % To be safe, we just convert the bitstream to bytes and look for our packet
    numBytes = floor(length(bitArray) / 8);
    cleanBits = bitArray(1:numBytes*8);
    binMatrix = reshape(cleanBits, 8, [])';
    weights = 2.^(7:-1:0);
    byteStream = sum(double(binMatrix) .* weights, 2);
    
    % Search for a valid header
    for i = 1:(length(byteStream) - 6)
        % Check if first byte implies Version=0, Type=0, Sec=0
        % which means the first 5 bits are 0. So byte(1) <= 7 (which contains APID MSBs)
        if byteStream(i) <= 7
            % Reconstruct Header Words
            word1 = bitshift(byteStream(i), 8) + byteStream(i+1);
            word2 = bitshift(byteStream(i+2), 8) + byteStream(i+3);
            word3 = bitshift(byteStream(i+4), 8) + byteStream(i+5);
            
            extracted_apid = bitand(word1, 2047); % 11 bits
            extracted_seqFlags = bitshift(word2, -14);
            extracted_seqCount = bitand(word2, 16383);
            lengthField = word3;
            
            payloadLen = lengthField + 1;
            
            % Check if we have enough bytes left to read the payload
            if (i + 5 + payloadLen) <= length(byteStream)
                % Valid packet candidate!
                apid = extracted_apid;
                seqCount = extracted_seqCount;
                
                payloadBytes = byteStream((i+6):(i+5+payloadLen));
                payloadStr = char(payloadBytes)';
                isValid = true;
                return; % Found the first valid packet, we can exit
            end
        end
    end
end
