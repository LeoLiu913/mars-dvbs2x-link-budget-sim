function bitArray = text_to_bits(textStr)
    % Converts an ASCII text string to a column vector of bits (0s and 1s)
    % Each character is converted to 8 bits.
    
    % Convert characters to uint8 ASCII values
    asciiVals = uint8(textStr);
    
    % Convert to binary matrix (characters as rows, 8 bits as columns)
    binStr = dec2bin(asciiVals, 8);
    
    % Convert the '0' and '1' characters back to numeric 0 and 1
    binMatrix = binStr - '0';
    
    % Transpose and flatten to a column vector
    % Transpose ensures MSB to LSB order is preserved within each byte
    bitArray = reshape(binMatrix', [], 1);
end
