# Clawdbot Context Optimization

> Reduce your Clawdbot token usage by 60-80% with intelligent context window optimization

## Overview

This system provides real-time context optimization for Clawdbot, dramatically reducing API costs while preserving conversation quality. It works by intelligently compressing tool outputs before they enter the context window, using caching to maintain full fidelity when needed.

## Key Features

- **60-80% token reduction** on average
- **Real-time monitoring** with live dashboard
- **Smart caching** - full content stored, summaries in context
- **Content-aware compression** - handles JSON, logs, markdown intelligently
- **Zero conversation impact** - all data remains accessible
- **Cost savings** - $50-100/month for heavy users

## Installation

1. Clone this repository:
```bash
git clone https://github.com/officialerictm/clawdbot-context-optimization
cd clawdbot-context-optimization
```

2. Run the installer:
```bash
chmod +x install-optimizer.sh
./install-optimizer.sh
```

3. Source your shell configuration:
```bash
source ~/.bashrc  # or ~/.zshrc
```

## Usage

### Smart Commands
Once installed, use these enhanced commands:

```bash
# Automatically truncates long outputs
exec_smart ls -la /var/log

# Smart file reading with preview
read_smart large_file.json

# Grep with result limiting  
grep_smart "error" /var/log/*.log
```

### Monitoring
Launch the real-time monitor to see your savings:
```bash
ctx-monitor
```

### Manual Optimization
Optimize existing sessions:
```bash
quick-optimize now      # Current session
quick-optimize <path>   # Specific transcript
```

## How It Works

The system intercepts tool outputs and:
1. Analyzes content type and size
2. Creates intelligent summaries for the context
3. Stores full content in a local cache
4. Returns summaries with cache references

When you need the full content, it's instantly available from cache.

## Configuration

Edit tool-wrappers.sh to adjust:
- `MAX_OUTPUT_LINES` - Default: 100 lines
- `MAX_FILE_LINES` - Default: 200 lines  
- `GREP_RESULT_LIMIT` - Default: 100 matches

## Impact

Based on real usage:
- Heavy sessions: 200k → 40k tokens (80% reduction)
- Moderate sessions: 100k → 35k tokens (65% reduction)
- Cost savings: $0.30-0.50 per conversation

## Requirements

- Clawdbot 2026.1.24+ 
- Bash 4.0+
- Node.js 18+
- Python 3.8+ (for session optimizer)

## Contributing

Contributions welcome! Please submit issues and PRs.

## License

MIT License - See LICENSE file

## Credits

Built by Eric Martin (@officialerictm) to solve real Clawdbot cost challenges.

## Future Enhancements

- [ ] Configurable compression levels
- [ ] Pattern-based optimization rules
- [ ] Integration with Clawdbot config
- [ ] Cloud cache backend option