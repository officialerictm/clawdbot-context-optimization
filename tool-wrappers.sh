#!/bin/bash
# Smart tool wrappers that automatically limit output

# Create directory if it doesn't exist
mkdir -p /home/ubuntu/clawd/scripts/context-optimization

# Smart exec wrapper
exec_smart() {
    local cmd="$*"
    local output=$(eval "$cmd" 2>&1)
    local lines=$(echo "$output" | wc -l)
    local chars=${#output}
    
    if [[ $lines -gt 50 || $chars -gt 2000 ]]; then
        echo "[Output truncated: $lines lines, $chars chars]"
        echo "=== First 10 lines ==="
        echo "$output" | head -10
        echo "=== Last 10 lines ==="
        echo "$output" | tail -10
        echo "=== Full output saved to: /tmp/last_exec_output.txt ==="
        echo "$output" > /tmp/last_exec_output.txt
    else
        echo "$output"
    fi
}

# Smart file reader
read_smart() {
    local file="$1"
    local limit="${2:-1000}"
    
    if [[ ! -f "$file" ]]; then
        echo "File not found: $file"
        return 1
    fi
    
    local size=$(stat -f%z "$file" 2>/dev/null || stat -c%s "$file" 2>/dev/null)
    local lines=$(wc -l < "$file")
    
    if [[ $size -gt 5000 ]]; then
        echo "[File info: $size bytes, $lines lines]"
        echo "=== First 20 lines ==="
        head -20 "$file"
        echo -e "\n... [truncated] ...\n"
        echo "=== Last 20 lines ==="
        tail -20 "$file"
        echo "=== Use 'read_segment $file <start_line> <end_line>' for specific sections ==="
    else
        cat "$file"
    fi
}

# Read specific segment
read_segment() {
    local file="$1"
    local start="${2:-1}"
    local end="${3:-50}"
    sed -n "${start},${end}p" "$file"
}

# Smart grep with context
grep_smart() {
    local pattern="$1"
    shift
    local files="$*"
    
    local results=$(grep -n "$pattern" $files 2>/dev/null)
    local matches=$(echo "$results" | wc -l)
    
    if [[ $matches -gt 20 ]]; then
        echo "[Found $matches matches, showing first 20]"
        echo "$results" | head -20
        echo "[Full results saved to: /tmp/last_grep_results.txt]"
        echo "$results" > /tmp/last_grep_results.txt
    else
        echo "$results"
    fi
}

# Export functions for subshells
export -f exec_smart read_smart read_segment grep_smart

echo "Smart tool wrappers loaded. Available commands:"
echo "  exec_smart <command>     - Auto-truncates long outputs"
echo "  read_smart <file>        - Smart file reading with preview"
echo "  read_segment <file> <start> <end> - Read specific lines"
echo "  grep_smart <pattern> <files> - Grep with result limiting"