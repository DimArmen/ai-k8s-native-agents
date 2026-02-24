# AI K8s Troubleshooter - Native Agent Approach

An AI-powered Kubernetes troubleshooting system using **Claude's native agent architecture**. This demonstrates a fundamentally different paradigm from the external CLI tool approach.

## 🎯 Architecture Paradigm

### This Approach (Native Agents)
```
User → Claude (running) → Routes to specialized agent → Agent calls bash functions → Analyzes
         ↓
    Claude IS the environment
```

**Key Characteristics:**
- Claude is always running (Code or API)
- Agents defined in Markdown files
- Functions are bash scripts sourced at runtime
- Multi-turn conversations with context
- Dynamic routing between specialized agents

## 🏗️ Project Structure

```
ai-k8s-native-agents/
├── CLAUDE.md                    # Main orchestrator and router
├── .claude/
│   ├── agents/
│   │   ├── pod-diagnostics.md       # Pod troubleshooting specialist
│   │   ├── resource-analyzer.md     # Resource constraint expert
│   │   ├── network-debugger.md      # Network/service specialist
│   │   └── deployment-checker.md    # Deployment rollout expert
│   ├── tools/
│   │   └── k8s/
│   │       └── k8s-helpers.sh       # Bash diagnostic functions
│   └── docs/
│       └── FUNCTION_REFERENCE.md    # Tool documentation
└── README.md
```

## 🚀 How to Use

### 1. Open in Claude Code or Claude API

This is a **Claude project**, not a command-line tool. You interact with it by talking to Claude:

```bash
# Open in Claude Code
code /path/to/ai-k8s-native-agents

# In Claude Code or API:
# Just ask Claude questions naturally
```

### 2. Natural Conversation

```
You: "My pod nginx-abc is crashing in the production namespace"

Claude: 
- Reads CLAUDE.md instructions
- Routes to pod-diagnostics agent
- Agent sources k8s-helpers.sh functions
- Collects pod info, logs, events
- Analyzes and presents findings
- Can ask follow-up questions
- Can invoke other agents if needed
```

### 3. Example Interactions

**Pod Issues:**
```
"Can you investigate why my-app-pod keeps restarting?"
"All pods in namespace default are pending, what's wrong?"
```

**Resource Problems:**
```
"Check if we have resource pressure in production namespace"
"Why are my pods getting OOMKilled?"
```

**Network Debugging:**
```
"Service my-service has no endpoints, can you investigate?"
"Debug DNS resolution issues for backend service"
```

**Deployment Issues:**
```
"My deployment isn't rolling out, stuck at 2/3 replicas"
"Check why deployment my-app failed to update"
```

## 🔧 Requirements

- Claude Code, Claude API, or Claude.ai with project support
- kubectl configured with cluster access
- bash shell (zsh/bash)
- Read-only cluster permissions

## 📚 Key Differences from CLI Tool

| Aspect | **CLI Tool** | **Native Agents** (This) |
|--------|--------------|--------------------------|
| Launch | `python troubleshooter.py` | Talk to Claude |
| Interaction | One command = one result | Conversational, iterative |
| Skill Selection | Manual via `--skill` flag | Automatic routing by Claude |
| Context | None between runs | Full conversation context |
| Agent Coordination | None | Can call multiple agents |
| Data Collection | Python subprocess | Bash functions sourced directly |
| Response | Single AI output | Can ask clarifying questions |
| Error Handling | Returns error message | Can retry, adjust approach |

## 🎓 Learning Objectives

This project teaches:
1. **Native Claude Agent Architecture**: How to structure agents with `.md` configs
2. **Agent Routing**: Main orchestrator delegates to specialists
3. **Tool Integration**: Bash helper functions vs Python classes
4. **Conversational Debugging**: Iterative vs one-shot troubleshooting
5. **Multi-Agent Coordination**: Agents can invoke other agents

## 🔄 Comparison Projects

**Parallel Implementation:**
- `ai-k8s-troubleshoot/` - External CLI tool that calls claude-cli
- `ai-k8s-native-agents/` - This project (native agent approach)

Study both to understand the paradigm difference!

## 🛡️ Safety

All operations are **read-only**:
- Only `kubectl get`, `describe`, `logs`, `top` commands
- No cluster modifications
- No `apply`, `delete`, `edit`, or `patch`
- Safe for production use

## 📖 Documentation

- [Main Orchestrator](CLAUDE.md) - Router and coordinator
- [Function Reference](.claude/docs/FUNCTION_REFERENCE.md) - Available K8s helpers
- [Agent Configs](.claude/agents/) - Individual agent behaviors

## Next Steps

1. Open this folder in Claude Code
2. Talk to Claude about your K8s issues
3. Observe how agents are invoked
4. Compare with the CLI tool approach
5. Extend with your own agents
