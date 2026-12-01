function textStr = bits_to_text(bitArray)
    % Converts a column vector of bits back to an ASCII text string
    % Assumes each character is represented by 8 bits.
    
    % Ensure it's a column vector
    bitArray = bitArray(:);
    
    % Find the number of complete characters we can form
    numChars = floor(length(bitArray) / 8);
    
    % Truncate any trailing bits that don't form a full character
    bitArray = bitArray(1:numChars*8);
    
    % Reshape into an 8-column matrix where each row is a character (MSB to LSB)
    binMatrix = reshape(bitArray, 8, [])';
    
    % Convert bits to decimal values
    weights = 2.^(7:-1:0);
    asciiVals = sum(double(binMatrix) .* weights, 2);
    
    % Convert to characters
    textStr = char(asciiVals)';
end
