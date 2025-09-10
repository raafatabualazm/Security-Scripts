#!/bin/bash

# Check if exactly two arguments are provided
if [ $# -ne 2 ]; then
    echo "Usage: $0 <input_file> <output_file>"
    echo "Example: $0 ips.txt failed_ips.txt"
    exit 1
fi

# Get input and output files from command line arguments
input_file="$1"
output_file="$2"

# Check if input file exists
if [ ! -f "$input_file" ]; then
    echo "Error: Input file '$input_file' does not exist."
    exit 1
fi

# Clear the output file if it exists
> "$output_file"

# Loop over each IP in the input file
while IFS= read -r ip; do
    # Skip empty lines
    [[ -z "$ip" ]] && continue
    
    # Run ssh-audit with --level=fail and capture output
    output=$(ssh-audit "$ip" --level=fail 2>&1)
    
    # Check if output contains "fail" (case-insensitive)
    if echo "$output" | grep -iq "fail"; then
        echo "$ip" >> "$output_file"
    fi
done < "$input_file"

echo "Scan complete. Failed IPs saved to $output_file."
