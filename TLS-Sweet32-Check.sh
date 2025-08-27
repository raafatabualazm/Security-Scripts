#!/bin/bash
# Usage: ./script.sh <input_file> <tls_output_file> <cipher_output_file>
# input_file: File containing list of IPs, one per line
# tls_output_file: File to write vulnerable IP:port for TLS 1.0/1.1
# cipher_output_file: File to write vulnerable IP:port for 3DES/SWEET32
if [ $# -ne 3 ]; then
    echo "Usage: $0 <input_file> <tls_output_file> <cipher_output_file>"
    exit 1
fi
input_file="$1"
tls_output_file="$2"
cipher_output_file="$3"
# Clear the output files if they exist
> "$tls_output_file"
> "$cipher_output_file"
while IFS= read -r ip; do
    if [ -z "$ip" ]; then
        continue
    fi
    echo "Scanning $ip with RustScan + nmap..."
    scan_output=$(rustscan -a "$ip" -- -sV --script ssl-enum-ciphers 2>/dev/null)
    any_tls_vuln=false
    any_cipher_vuln=false
    vulnerable_tls=false
    vulnerable_cipher=false
    port=""
    while IFS= read -r line; do
        if [[ $line =~ ^([0-9]+)/tcp ]]; then
            # Process previous port if vulnerable
            if $vulnerable_tls && [ -n "$port" ]; then
                echo "$ip:$port" >> "$tls_output_file"
                echo "$ip:$port is vulnerable (supports TLS 1.0 or 1.1)"
                any_tls_vuln=true
            fi
            if $vulnerable_cipher && [ -n "$port" ]; then
                echo "$ip:$port" >> "$cipher_output_file"
                echo "$ip:$port is vulnerable (supports 3DES or vulnerable to SWEET32)"
                any_cipher_vuln=true
            fi
            port="${BASH_REMATCH[1]}"
            vulnerable_tls=false
            vulnerable_cipher=false
        elif [[ $line =~ TLSv1\.0:|TLSv1\.1: ]]; then
            vulnerable_tls=true
        elif echo "$line" | grep -Eq "3DES|SWEET32"; then
            vulnerable_cipher=true
        fi
    done <<< "$scan_output"
    # Check the last port
    if $vulnerable_tls && [ -n "$port" ]; then
        echo "$ip:$port" >> "$tls_output_file"
        echo "$ip:$port is vulnerable (supports TLS 1.0 or 1.1)"
        any_tls_vuln=true
    fi
    if $vulnerable_cipher && [ -n "$port" ]; then
        echo "$ip:$port" >> "$cipher_output_file"
        echo "$ip:$port is vulnerable (supports 3DES or vulnerable to SWEET32)"
        any_cipher_vuln=true
    fi
    if ! $any_tls_vuln && ! $any_cipher_vuln; then
        echo "$ip is not vulnerable"
    fi
done < "$input_file"
echo "Scan complete. TLS vulnerable IP:ports written to $tls_output_file"
echo "Cipher vulnerable IP:ports written to $cipher_output_file"