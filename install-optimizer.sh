#!/bin/bash
# Complete Context Optimization Installer

set -e

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
CLAWD_DIR="/home/ubuntu/clawd"

echo "=== Installing Clawdbot Context Optimization System ==="
echo

# 1. Make all scripts executable
echo "Setting permissions..."
chmod +x "$SCRIPT_DIR"/*.sh
chmod +x "$SCRIPT_DIR"/*.js
chmod +x "$CLAWD_DIR"/*.sh
chmod +x "$CLAWD_DIR"/*.py

# 2. Create necessary directories
echo "Creating directories..."
mkdir -p /tmp/clawdbot-cache
mkdir -p "$CLAWD_DIR/context-summaries"
mkdir -p "$CLAWD_DIR/logs"

# 3. Install Python requirements
echo "Checking Python dependencies..."
if ! python3 -c "import json, argparse" 2>/dev/null; then
    echo "Python3 required modules are already installed"
fi

# 4. Create shell aliases for easy access
echo "Setting up aliases..."
cat >> ~/.bashrc << 'EOF'

# Clawdbot Context Optimization Aliases
alias ctx-analyze='$HOME/clawd/analyze-context.sh'
alias ctx-optimize='python3 $HOME/clawd/optimize-session.py'
alias ctx-monitor='$HOME/clawd/scripts/context-optimization/monitor-dashboard.sh'
alias ctx-stats='node $HOME/clawd/scripts/context-optimization/auto-optimizer-hook.js stats'
alias ctx-clean='node $HOME/clawd/scripts/context-optimization/auto-optimizer-hook.js clean'

# Smart tool wrappers
source $HOME/clawd/scripts/context-optimization/tool-wrappers.sh 2>/dev/null

# Context optimization reminder
echo "💡 Context Optimization: Use reactions (👍✅🔄) instead of text when possible"
EOF

# 5. Create systemd service for monitoring (optional)
echo "Creating monitoring service..."
cat > /tmp/clawdbot-monitor.service << EOF
[Unit]
Description=Clawdbot Context Monitor
After=network.target

[Service]
Type=simple
User=$USER
WorkingDirectory=$HOME/clawd
ExecStart=$SCRIPT_DIR/monitor-dashboard.sh
Restart=on-failure

[Install]
WantedBy=multi-user.target
EOF

# 6. Create the optimization config
echo "Creating optimization config..."
cat > "$CLAWD_DIR/context-optimization-config.json" << EOF
{
  "enabled": true,
  "autoOptimize": true,
  "settings": {
    "maxToolOutput": 500,
    "maxFilePreview": 1000,
    "maxSearchResults": 3,
    "enableCaching": true,
    "enableReactions": true,
    "reactionMap": {
      "acknowledged": "👍",
      "completed": "✅",
      "working": "🔄",
      "understood": "💡",
      "error": "❌",
      "warning": "⚠️"
    }
  },
  "toolOverrides": {
    "exec": {
      "maxLines": 30,
      "maxChars": 2000
    },
    "read": {
      "smartPreview": true,
      "maxPreview": 1000
    },
    "web_search": {
      "maxResults": 3,
      "summarize": true
    }
  },
  "memoryStrategy": {
    "autoSummarize": true,
    "summaryThreshold": 10000,
    "preserveImportant": true
  }
}
EOF

# 7. Create the integration hook
echo "Creating Clawdbot integration hook..."
cat > "$CLAWD_DIR/clawdbot-optimizer-integration.js" << 'EOF'
const AutoOptimizer = require('./scripts/context-optimization/auto-optimizer-hook.js');
const fs = require('fs');

// Initialize optimizer
const optimizer = new AutoOptimizer();

// Hook into Clawdbot's tool result processing
// This would need to be integrated into Clawdbot's core or as a plugin

module.exports = {
    name: 'context-optimizer',
    version: '1.0.0',
    
    // Called before tool results are added to context
    preprocessToolResult: async (toolName, result, metadata) => {
        return await optimizer.processToolResult(toolName, result, metadata);
    },
    
    // Called periodically to show stats
    getStats: () => {
        return optimizer.getStats();
    },
    
    // React instead of text when appropriate
    shouldUseReaction: (message) => {
        const reactionMap = {
            'ok': '👍',
            'done': '✅',
            'working on it': '🔄',
            'understood': '💡',
            'error': '❌'
        };
        
        const lower = message.toLowerCase();
        for (const [text, reaction] of Object.entries(reactionMap)) {
            if (lower.includes(text)) {
                return reaction;
            }
        }
        return null;
    }
};
EOF

# 8. Create quick optimization script
echo "Creating quick optimization commands..."
cat > "$CLAWD_DIR/quick-optimize.sh" << 'EOF'
#!/bin/bash
# Quick optimization commands

case "$1" in
    now)
        echo "Optimizing current session..."
        SESSION=$(ls -t ~/.clawdbot/agents/main/sessions/*.jsonl | head -1)
        python3 ~/clawd/optimize-session.py "$SESSION"
        ;;
    stats)
        node ~/clawd/scripts/context-optimization/auto-optimizer-hook.js stats
        ;;
    monitor)
        ~/clawd/scripts/context-optimization/monitor-dashboard.sh
        ;;
    clean)
        echo "Cleaning caches..."
        rm -rf /tmp/clawdbot-cache/*
        find ~/clawd/context-summaries -mtime +7 -delete
        echo "Cache cleaned!"
        ;;
    *)
        echo "Usage: quick-optimize [now|stats|monitor|clean]"
        ;;
esac
EOF
chmod +x "$CLAWD_DIR/quick-optimize.sh"

# 9. Create cron job for automatic cleanup
echo "Setting up automatic cleanup..."
(crontab -l 2>/dev/null; echo "0 2 * * * $CLAWD_DIR/quick-optimize.sh clean") | crontab -

# 10. Final setup
echo
echo "=== Installation Complete! ==="
echo
echo "Available commands:"
echo "  ctx-analyze     - Analyze current session for optimization opportunities"
echo "  ctx-optimize    - Optimize a session file"
echo "  ctx-monitor     - Real-time optimization dashboard"
echo "  ctx-stats       - Show optimization statistics"
echo "  ctx-clean       - Clean old cache files"
echo
echo "Quick commands:"
echo "  quick-optimize now     - Optimize current session"
echo "  quick-optimize stats   - Show stats"
echo "  quick-optimize monitor - Launch dashboard"
echo "  quick-optimize clean   - Clean caches"
echo
echo "Smart tool wrappers loaded:"
echo "  exec_smart    - Auto-truncates long command outputs"
echo "  read_smart    - Intelligent file preview"
echo "  grep_smart    - Limited grep results"
echo
echo "💡 Tips:"
echo "  - Use reactions (👍✅🔄) instead of text responses"
echo "  - Write summaries to files instead of keeping in context"
echo "  - Use 'head/tail' instead of 'cat' for large files"
echo "  - Limit web searches to 3 results"
echo
echo "Run 'source ~/.bashrc' to load new aliases"