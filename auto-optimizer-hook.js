#!/usr/bin/env node
/**
 * Clawdbot Auto-Optimizer Hook
 * Automatically optimizes tool outputs before they enter the context
 */

const fs = require('fs');
const path = require('path');
const crypto = require('crypto');

class AutoOptimizer {
    constructor() {
        this.config = {
            maxToolOutput: 500,
            maxFilePreview: 1000,
            maxSearchResults: 3,
            enableCaching: true,
            cacheDir: '/tmp/clawdbot-cache',
            summaryDir: '/home/ubuntu/clawd/context-summaries',
            statsFile: '/home/ubuntu/clawd/context-stats.json'
        };
        
        // Ensure directories exist
        [this.config.cacheDir, this.config.summaryDir].forEach(dir => {
            if (!fs.existsSync(dir)) {
                fs.mkdirSync(dir, { recursive: true });
            }
        });
        
        // Load stats
        this.stats = this.loadStats();
    }
    
    loadStats() {
        try {
            return JSON.parse(fs.readFileSync(this.config.statsFile, 'utf8'));
        } catch {
            return {
                totalSaved: 0,
                optimizationCount: 0,
                toolStats: {}
            };
        }
    }
    
    saveStats() {
        fs.writeFileSync(this.config.statsFile, JSON.stringify(this.stats, null, 2));
    }
    
    /**
     * Main hook function called by Clawdbot
     */
    async processToolResult(toolName, result, metadata = {}) {
        const startSize = JSON.stringify(result).length;
        let optimized = result;
        
        switch (toolName) {
            case 'exec':
                optimized = this.optimizeExec(result, metadata);
                break;
            case 'read':
                optimized = this.optimizeRead(result, metadata);
                break;
            case 'web_search':
                optimized = this.optimizeWebSearch(result, metadata);
                break;
            case 'browser':
                optimized = this.optimizeBrowser(result, metadata);
                break;
            case 'nodes':
                optimized = this.optimizeNodes(result, metadata);
                break;
            default:
                optimized = this.genericOptimize(result, metadata);
        }
        
        const endSize = JSON.stringify(optimized).length;
        const saved = startSize - endSize;
        
        if (saved > 0) {
            this.updateStats(toolName, saved);
            
            // Save full content for reference
            if (saved > 1000) {
                const hash = crypto.createHash('md5').update(JSON.stringify(result)).digest('hex');
                const summaryPath = path.join(this.config.summaryDir, `${toolName}_${hash}.json`);
                fs.writeFileSync(summaryPath, JSON.stringify({
                    timestamp: new Date().toISOString(),
                    tool: toolName,
                    metadata,
                    original: result,
                    optimized,
                    saved
                }, null, 2));
                
                optimized._fullContentPath = summaryPath;
            }
        }
        
        return optimized;
    }
    
    optimizeExec(result, metadata) {
        const text = this.extractText(result);
        const lines = text.split('\n');
        const chars = text.length;
        
        if (lines.length > 30 || chars > this.config.maxToolOutput) {
            // Cache the full output
            const cacheKey = this.cacheResult('exec', text);
            
            return {
                type: 'exec_summary',
                lines: lines.length,
                chars: chars,
                preview: {
                    first: lines.slice(0, 10).join('\n'),
                    last: lines.slice(-10).join('\n')
                },
                patterns: this.detectPatterns(text),
                cache_key: cacheKey,
                _help: "Full output cached. Use 'cat /tmp/clawdbot-cache/" + cacheKey + "' to view"
            };
        }
        
        return result;
    }
    
    optimizeRead(result, metadata) {
        const text = this.extractText(result);
        const lines = text.split('\n');
        
        if (text.length > this.config.maxFilePreview) {
            const cacheKey = this.cacheResult('read', text);
            
            // Intelligent content analysis
            const analysis = {
                type: 'file_preview',
                size: text.length,
                lines: lines.length,
                preview: {
                    start: text.substring(0, 300),
                    end: text.substring(text.length - 300)
                },
                structure: this.analyzeStructure(text),
                cache_key: cacheKey
            };
            
            // Add content-specific insights
            if (metadata.path && metadata.path.endsWith('.json')) {
                try {
                    const parsed = JSON.parse(text);
                    analysis.json_summary = this.summarizeJson(parsed);
                } catch {}
            } else if (metadata.path && metadata.path.endsWith('.md')) {
                analysis.markdown_headers = this.extractMarkdownHeaders(lines);
            }
            
            return analysis;
        }
        
        return result;
    }
    
    optimizeWebSearch(result, metadata) {
        if (result.results && result.results.length > this.config.maxSearchResults) {
            const fullResults = result.results;
            const cacheKey = this.cacheResult('search', fullResults);
            
            return {
                ...result,
                results: fullResults.slice(0, this.config.maxSearchResults),
                _truncated: true,
                _totalResults: fullResults.length,
                _topDomains: this.extractTopDomains(fullResults),
                _cache_key: cacheKey,
                _help: `Showing top ${this.config.maxSearchResults} of ${fullResults.length} results. Full results cached.`
            };
        }
        return result;
    }
    
    optimizeBrowser(result, metadata) {
        if (result.snapshot && result.snapshot.length > 2000) {
            const cacheKey = this.cacheResult('browser', result.snapshot);
            
            return {
                ...result,
                snapshot: '[Snapshot cached: ' + cacheKey + ']',
                _snapshot_size: result.snapshot.length,
                _elements_found: (result.snapshot.match(/\[.*?\]/g) || []).length,
                _cache_key: cacheKey
            };
        }
        return result;
    }
    
    optimizeNodes(result, metadata) {
        // Optimize large node responses
        if (JSON.stringify(result).length > 1000) {
            const summary = {
                type: 'nodes_summary',
                action: metadata.action || 'unknown',
                status: result.status || result.ok,
                key_info: {}
            };
            
            // Extract key information based on action
            if (result.sessions) {
                summary.key_info.session_count = result.sessions.length;
                summary.key_info.active_sessions = result.sessions.filter(s => s.status === 'active').length;
            }
            
            if (result.nodes) {
                summary.key_info.node_count = result.nodes.length;
                summary.key_info.online_nodes = result.nodes.filter(n => n.online).length;
            }
            
            return summary;
        }
        return result;
    }
    
    genericOptimize(result, metadata) {
        const size = JSON.stringify(result).length;
        
        if (size > this.config.maxToolOutput * 2) {
            const cacheKey = this.cacheResult('generic', result);
            
            return {
                type: 'large_result_summary',
                original_type: typeof result,
                size: size,
                preview: JSON.stringify(result).substring(0, 200) + '...',
                cache_key: cacheKey,
                _help: 'Large result cached at: /tmp/clawdbot-cache/' + cacheKey
            };
        }
        
        return result;
    }
    
    // Helper methods
    extractText(result) {
        if (typeof result === 'string') return result;
        if (Array.isArray(result) && result[0]?.text) return result[0].text;
        if (result.text) return result.text;
        if (result.content) return result.content;
        return JSON.stringify(result);
    }
    
    detectPatterns(text) {
        const patterns = {};
        
        // Detect repeated lines
        const lines = text.split('\n');
        const lineFreq = {};
        lines.forEach(line => {
            if (line.trim()) {
                lineFreq[line] = (lineFreq[line] || 0) + 1;
            }
        });
        
        const repeated = Object.entries(lineFreq)
            .filter(([line, count]) => count > 3)
            .sort((a, b) => b[1] - a[1])
            .slice(0, 3);
            
        if (repeated.length > 0) {
            patterns.repeated_lines = repeated.map(([line, count]) => ({
                line: line.substring(0, 50) + (line.length > 50 ? '...' : ''),
                count
            }));
        }
        
        // Detect common patterns
        if (text.includes('error')) patterns.has_errors = true;
        if (text.includes('warning')) patterns.has_warnings = true;
        if (/\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3}/.test(text)) patterns.has_ips = true;
        if (/[0-9a-f]{64}/i.test(text)) patterns.has_hashes = true;
        
        return patterns;
    }
    
    analyzeStructure(text) {
        const structure = {
            paragraphs: text.split('\n\n').length,
            avg_line_length: Math.round(text.split('\n').reduce((sum, line) => sum + line.length, 0) / text.split('\n').length),
            empty_lines: text.split('\n').filter(line => !line.trim()).length
        };
        
        // Detect structure type
        if (text.includes('```')) structure.has_code_blocks = true;
        if (text.match(/^\s*[-*+]\s+/m)) structure.has_lists = true;
        if (text.match(/^\s*\d+\.\s+/m)) structure.has_numbered_lists = true;
        if (text.match(/^#{1,6}\s+/m)) structure.has_headers = true;
        
        return structure;
    }
    
    extractMarkdownHeaders(lines) {
        return lines
            .filter(line => line.match(/^#{1,6}\s+/))
            .map(line => ({
                level: line.match(/^#+/)[0].length,
                text: line.replace(/^#+\s+/, '').trim()
            }))
            .slice(0, 10);
    }
    
    summarizeJson(obj) {
        const summary = {
            type: typeof obj === 'array' ? 'array' : 'object',
            size: JSON.stringify(obj).length
        };
        
        if (Array.isArray(obj)) {
            summary.length = obj.length;
            summary.sample = obj.slice(0, 2);
        } else {
            summary.keys = Object.keys(obj).slice(0, 10);
            summary.depth = this.getJsonDepth(obj);
        }
        
        return summary;
    }
    
    getJsonDepth(obj, currentDepth = 1) {
        if (typeof obj !== 'object' || obj === null) return currentDepth;
        
        let maxDepth = currentDepth;
        for (const value of Object.values(obj)) {
            if (typeof value === 'object' && value !== null) {
                const depth = this.getJsonDepth(value, currentDepth + 1);
                maxDepth = Math.max(maxDepth, depth);
            }
        }
        
        return maxDepth;
    }
    
    extractTopDomains(results) {
        const domains = {};
        results.forEach(r => {
            try {
                const domain = new URL(r.url).hostname.replace('www.', '');
                domains[domain] = (domains[domain] || 0) + 1;
            } catch {}
        });
        
        return Object.entries(domains)
            .sort((a, b) => b[1] - a[1])
            .slice(0, 5)
            .map(([domain, count]) => ({ domain, count }));
    }
    
    cacheResult(type, content) {
        if (!this.config.enableCaching) return null;
        
        const hash = crypto.createHash('md5')
            .update(typeof content === 'string' ? content : JSON.stringify(content))
            .digest('hex');
            
        const cacheKey = `${type}_${Date.now()}_${hash.substring(0, 8)}`;
        const cachePath = path.join(this.config.cacheDir, cacheKey);
        
        fs.writeFileSync(cachePath, 
            typeof content === 'string' ? content : JSON.stringify(content, null, 2)
        );
        
        // Clean old cache files
        this.cleanCache();
        
        return cacheKey;
    }
    
    cleanCache() {
        const files = fs.readdirSync(this.config.cacheDir);
        const now = Date.now();
        const maxAge = 24 * 60 * 60 * 1000; // 24 hours
        
        files.forEach(file => {
            const filePath = path.join(this.config.cacheDir, file);
            const stats = fs.statSync(filePath);
            
            if (now - stats.mtime.getTime() > maxAge) {
                fs.unlinkSync(filePath);
            }
        });
    }
    
    updateStats(toolName, bytesSaved) {
        this.stats.totalSaved += bytesSaved;
        this.stats.optimizationCount += 1;
        this.stats.toolStats[toolName] = this.stats.toolStats[toolName] || { count: 0, saved: 0 };
        this.stats.toolStats[toolName].count += 1;
        this.stats.toolStats[toolName].saved += bytesSaved;
        this.stats.lastOptimization = new Date().toISOString();
        
        // Save stats every 10 optimizations
        if (this.stats.optimizationCount % 10 === 0) {
            this.saveStats();
        }
    }
    
    getStats() {
        return {
            ...this.stats,
            estimatedTokensSaved: Math.round(this.stats.totalSaved / 4),
            estimatedCostSaved: `$${(this.stats.totalSaved / 4 / 1000 * 0.015).toFixed(2)}`
        };
    }
}

// Export for use
module.exports = AutoOptimizer;

// CLI interface
if (require.main === module) {
    const optimizer = new AutoOptimizer();
    
    if (process.argv[2] === 'stats') {
        console.log('Context Optimization Statistics:');
        console.log(JSON.stringify(optimizer.getStats(), null, 2));
    } else if (process.argv[2] === 'clean') {
        optimizer.cleanCache();
        console.log('Cache cleaned');
    } else {
        console.log('Auto-Optimizer Hook installed');
        console.log('Usage:');
        console.log('  node auto-optimizer-hook.js stats  - Show optimization statistics');
        console.log('  node auto-optimizer-hook.js clean  - Clean old cache files');
    }
}