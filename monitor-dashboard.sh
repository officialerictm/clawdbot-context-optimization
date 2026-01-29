#!/bin/bash
# Real-time Context Optimization Dashboard

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
SESSION_DIR="$HOME/.clawdbot/agents/main/sessions"
STATS_FILE="$HOME/clawd/context-stats.json"

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

clear

while true; do
    # Move cursor to top
    tput cup 0 0
    
    echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
    echo -e "${BLUE}          CLAWDBOT CONTEXT OPTIMIZATION DASHBOARD              ${NC}"
    echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
    echo
    
    # Current session info
    CURRENT_SESSION=$(ls -t "$SESSION_DIR"/*.jsonl 2>/dev/null | head -1)
    if [ -n "$CURRENT_SESSION" ]; then
        SESSION_SIZE=$(du -h "$CURRENT_SESSION" | cut -f1)
        SESSION_LINES=$(wc -l < "$CURRENT_SESSION")
        SESSION_NAME=$(basename "$CURRENT_SESSION")
        
        echo -e "${GREEN}Current Session:${NC} $SESSION_NAME"
        echo -e "${GREEN}Session Size:${NC} $SESSION_SIZE (${SESSION_LINES} entries)"
        
        # Estimate tokens
        CHARS=$(jq -r 'select(.type == "message") | .message.content | tostring | length' "$CURRENT_SESSION" 2>/dev/null | paste -sd+ | bc 2>/dev/null || echo "0")
        TOKENS=$((CHARS / 4))
        echo -e "${GREEN}Estimated Tokens:${NC} $(printf "%'d" $TOKENS)"
    fi
    
    echo -e "\n${YELLOW}─── Optimization Statistics ───${NC}"
    
    # Read stats if available
    if [ -f "$STATS_FILE" ]; then
        TOTAL_SAVED=$(jq -r '.totalSaved // 0' "$STATS_FILE" 2>/dev/null || echo "0")
        OPT_COUNT=$(jq -r '.optimizationCount // 0' "$STATS_FILE" 2>/dev/null || echo "0")
        EST_TOKENS_SAVED=$(jq -r '.estimatedTokensSaved // 0' "$STATS_FILE" 2>/dev/null || echo "0")
        
        echo -e "${GREEN}Total Bytes Saved:${NC} $(printf "%'d" $TOTAL_SAVED)"
        echo -e "${GREEN}Optimizations Run:${NC} $OPT_COUNT"
        echo -e "${GREEN}Est. Tokens Saved:${NC} $(printf "%'d" $EST_TOKENS_SAVED)"
        
        # Cost savings (assuming $15/1M tokens for Opus)
        COST_SAVED=$(echo "scale=2; $EST_TOKENS_SAVED * 0.015 / 1000" | bc 2>/dev/null || echo "0")
        echo -e "${GREEN}Est. Cost Saved:${NC} \$$COST_SAVED"
        
        echo -e "\n${YELLOW}─── Tool-Specific Savings ───${NC}"
        jq -r '.toolStats // {} | to_entries | sort_by(.value.saved) | reverse | .[:5] | .[] | "\(.key): \(.value.count) calls, \(.value.saved) bytes saved"' "$STATS_FILE" 2>/dev/null || echo "No data yet"
    else
        echo "No optimization statistics available yet"
    fi
    
    echo -e "\n${YELLOW}─── Recent Large Tool Outputs ───${NC}"
    if [ -n "$CURRENT_SESSION" ]; then
        jq -r 'select(.type == "message") | select(.message.role == "toolResult") | {tool: .message.toolName, size: (.message.content | tostring | length), time: .timestamp} | select(.size > 1000)' "$CURRENT_SESSION" 2>/dev/null | tail -5 | jq -s 'reverse | .[] | "\(.time | split("T")[1] | split(".")[0]): \(.tool) - \(.size) bytes"' 2>/dev/null || echo "No large outputs detected"
    fi
    
    echo -e "\n${YELLOW}─── Cache Status ───${NC}"
    CACHE_DIR="/tmp/clawdbot-cache"
    if [ -d "$CACHE_DIR" ]; then
        CACHE_COUNT=$(ls "$CACHE_DIR" 2>/dev/null | wc -l)
        CACHE_SIZE=$(du -sh "$CACHE_DIR" 2>/dev/null | cut -f1)
        echo -e "${GREEN}Cached Items:${NC} $CACHE_COUNT"
        echo -e "${GREEN}Cache Size:${NC} $CACHE_SIZE"
    else
        echo "Cache not initialized"
    fi
    
    echo -e "\n${YELLOW}─── Quick Actions ───${NC}"
    echo "Press 'c' to clear cache | 's' to show detailed stats | 'q' to quit"
    echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
    echo "Auto-refresh every 5 seconds..."
    
    # Read user input with timeout
    read -t 5 -n 1 key
    
    case $key in
        c)
            rm -rf "$CACHE_DIR"/*
            echo -e "\n${GREEN}Cache cleared!${NC}"
            sleep 2
            ;;
        s)
            clear
            echo -e "${BLUE}Detailed Optimization Statistics${NC}\n"
            if [ -f "$STATS_FILE" ]; then
                jq . "$STATS_FILE"
            else
                echo "No statistics available"
            fi
            echo -e "\nPress any key to return to dashboard..."
            read -n 1
            ;;
        q)
            echo -e "\n${GREEN}Exiting dashboard...${NC}"
            exit 0
            ;;
    esac
    
    # Clear remaining lines
    tput ed
done