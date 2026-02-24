# Paradigm Comparison: External CLI vs Native Agents

This document explains the **fundamental architectural differences** between two approaches to building AI-powered K8s troubleshooters.

## 📁 Projects Overview

### Project 1: `ai-k8s-troubleshoot/` (External CLI Tool)
**Architecture**: Python CLI that calls `claude` command externally

### Project 2: `ai-k8s-native-agents/` (Native Agent System)  
**Architecture**: Claude project with built-in agent routing

## 🏗️ Architectural Comparison

### External CLI Tool Approach
```
┌─────────────────────────────────────────────────┐
│  USER                                           │
└──────────────────┬──────────────────────────────┘
                   │ runs command
                   ▼
┌─────────────────────────────────────────────────┐
│  troubleshooter.py (Python CLI)                 │
│  ├─ Parse arguments (--skill, --pod, etc)      │
│  ├─ Select skill class                          │
│  └─ Create K8sTroubleshooter instance           │
└──────────────────┬──────────────────────────────┘
                   │ instantiate
                   ▼
┌─────────────────────────────────────────────────┐
│  Skill (Python Class)                           │
│  ├─ PodDiagnosticsSkill                        │
│  ├─ ResourceAnalysisSkill                       │
│  ├─ NetworkDebugSkill                           │
│  └─ DeploymentCheckSkill                        │
└──────────────────┬──────────────────────────────┘
                   │ uses
                   ▼
┌─────────────────────────────────────────────────┐
│  KubectlCollector (Python Class)                │
│  ├─ Run kubectl commands via subprocess         │
│  ├─ Parse JSON/YAML output                      │
│  └─ Return structured data                      │
└──────────────────┬──────────────────────────────┘
                   │ data collected
                   ▼
┌─────────────────────────────────────────────────┐
│  troubleshooter.py                              │
│  ├─ Build prompt (data + skill prompt)          │
│  └─ subprocess.run(['claude', '-'])             │
│       ↳ Pipe prompt to claude-cli                │
└──────────────────┬──────────────────────────────┘
                   │ external call
                   ▼
┌─────────────────────────────────────────────────┐
│  claude-cli (External Process)                  │
│  ├─ Receives prompt via stdin                   │
│  ├─ Calls Claude API                            │
│  └─ Returns analysis                            │
└──────────────────┬──────────────────────────────┘
                   │ stdout
                   ▼
┌─────────────────────────────────────────────────┐
│  troubleshooter.py                              │
│  └─ Display result to user                      │
└─────────────────────────────────────────────────┘
```

### Native Agent Approach
```
┌─────────────────────────────────────────────────┐
│  USER talks to CLAUDE                           │
│  "My pod is crashing"                           │
└──────────────────┬──────────────────────────────┘
                   │ natural language
                   ▼
┌─────────────────────────────────────────────────┐
│  CLAUDE (Already Running)                       │
│  ├─ Reads CLAUDE.md instructions                │
│  ├─ Understands problem domain                  │
│  └─ Decides which agent to invoke               │
└──────────────────┬──────────────────────────────┘
                   │ runSubagent tool
                   ▼
┌─────────────────────────────────────────────────┐
│  Specialist Agent (Claude Instance)             │
│  ├─ pod-diagnostics.md                          │
│  ├─ resource-analyzer.md                        │
│  ├─ network-debugger.md                         │
│  └─ deployment-checker.md                       │
│  (Agent reads its .md config)                   │
└──────────────────┬──────────────────────────────┘
                   │ agent sources tools
                   ▼
┌─────────────────────────────────────────────────┐
│  Bash Helper Functions                          │
│  source .claude/tools/k8s/k8s-helpers.sh        │
│  ├─ k8s_pod_info                                │
│  ├─ k8s_service_endpoints                       │
│  ├─ k8s_deployment_status                       │
│  └─ etc... (bash functions)                     │
└──────────────────┬──────────────────────────────┘
                   │ execute kubectl
                   ▼
┌─────────────────────────────────────────────────┐
│  kubectl (Kubernetes CLI)                       │
│  ├─ Direct execution in shell                   │
│  └─ Returns live cluster data                   │
└──────────────────┬──────────────────────────────┘
                   │ data returned
                   ▼
┌─────────────────────────────────────────────────┐
│  Specialist Agent                               │
│  ├─ Analyzes data using AI reasoning            │
│  ├─ Can call more functions if needed           │
│  └─ Formulates diagnosis                        │
└──────────────────┬──────────────────────────────┘
                   │ report back
                   ▼
┌─────────────────────────────────────────────────┐
│  Main Claude                                    │
│  ├─ Receives agent findings                     │
│  ├─ Can ask follow-up questions                 │
│  ├─ Can invoke another agent if needed          │
│  └─ Presents to user conversationally           │
└──────────────────┬──────────────────────────────┘
                   │ response
                   ▼
┌─────────────────────────────────────────────────┐
│  USER                                           │
│  ├─ Sees analysis                               │
│  ├─ Can ask follow-ups                          │
│  └─ Continues conversation                      │
└─────────────────────────────────────────────────┘
```

## 🔑 Key Differences

### 1. **Execution Model**

| Aspect | External CLI | Native Agents |
|--------|--------------|---------------|
| How you start | `python troubleshooter.py` | Talk to Claude (already running) |
| Claude's role | External tool you call | The environment itself |
| Session type | One-shot | Conversational |
| Context | None between runs | Full conversation history |

### 2. **Skill/Agent Definition**

**External CLI:**
```python
# Python class
class PodDiagnosticsSkill(BaseSkill):
    def __init__(self):
        super().__init__(name="Pod Diagnostics", ...)
    
    def collect_data(self, namespace, pod):
        return self.collector.get_pod_details(pod, namespace)
    
    def get_prompt(self):
        return "Focus on pod-level issues..."
```

**Native Agents:**
```markdown
---
name: pod-diagnostics
description: Pod troubleshooting specialist
model: sonnet
---

You are a Pod Diagnostics Specialist...

## Your Expertise
- CrashLoopBackOff
- ImagePullBackOff
...
```

**Difference**: 
- CLI = Imperative code (Python classes, methods)
- Native = Declarative config (Markdown, natural language instructions)

### 3. **Data Collection**

**External CLI:**
```python
# Python subprocess wrapper
class KubectlCollector:
    def get_pod_details(self, pod, namespace):
        result = subprocess.run(
            ['kubectl', 'get', 'pod', pod, '-n', namespace, '-o', 'json'],
            capture_output=True
        )
        return json.loads(result.stdout)
```

**Native Agents:**
```bash
# Bash function called directly
k8s_pod_info() {
    local namespace="$1"
    local pod="$2"
    kubectl get pod "$pod" -n "$namespace" -o wide
}

# Agent calls it:
source k8s-helpers.sh
k8s_pod_info production my-pod
```

**Difference**:
- CLI = Double-wrapped (Python → subprocess → kubectl)
- Native = Direct execution (bash function → kubectl)

### 4. **Agent Routing**

**External CLI:**
```bash
# Manual selection via CLI flags
python troubleshooter.py --skill pod-diagnostics --pod my-pod

# Hardcoded in main()
if skill == 'pod-diagnostics':
    self.skills['pod-diagnostics'].run()
```

**Native Agents:**
```
User: "My pod is crashing"

Claude (CLAUDE.md):
- Parses request: pod issue
- Routes to: pod-diagnostics agent
- Invokes via: runSubagent tool

# Intelligent, dynamic routing
# No hardcoded if/else
```

**Difference**:
- CLI = Explicit, user selects skill
- Native = Implicit, Claude decides agent

### 5. **Claude Integration**

**External CLI:**
```python
# Claude is called as external subprocess
result = subprocess.run(
    ['claude', '-'],
    input=full_prompt,
    capture_output=True,
    text=True
)
```

**Native Agents:**
```
# Claude IS the runtime
# You're already INSIDE Claude
# Agents are Claude instances
# No external calls needed
```

**Difference**:
- CLI = Claude as a subprocess
- Native = Claude as the platform

### 6. **Conversation Flow**

**External CLI:**
```bash
$ python troubleshooter.py --skill pod-diagnostics --pod my-pod
[Analysis output]

$ # Want more info? Run another command
$ python troubleshooter.py --skill resource-analysis --namespace production
[Different analysis]

# No connection between runs
```

**Native Agents:**
```
You: "My pod is crashing"
Claude: [Invokes pod-diagnostics agent]
        "Root cause: Missing environment variable"

You: "What environment variable?"
Claude: [Uses conversation context]
        "DATABASE_URL is missing. Check your ConfigMap."

You: "Can you check if the ConfigMap exists?"
Claude: [Calls kubectl to check ConfigMap]
        "Yes, configmap exists but pod isn't referencing it."

# Continuous conversation with context
```

**Difference**:
- CLI = Stateless commands
- Native = Stateful conversation

### 7. **Multi-Agent Coordination**

**External CLI:**
```bash
# Can't coordinate between skills
# Each run is independent
# User must manually chain commands

$ python troubleshooter.py --skill pod-diagnostics --pod my-pod
# Says "resource issue"

$ python troubleshooter.py --skill resource-analysis --namespace production
# User manually invokes second skill
```

**Native Agents:**
```
Claude: [Invokes pod-diagnostics]
Agent: "Pod failing due to OOMKilled"

Claude: [Recognizes resource issue]
       [Automatically invokes resource-analyzer]
Agent: "Memory limit too low: 128Mi, needs 512Mi"

Claude: [Synthesizes findings from both agents]
       "Your pod keeps crashing because..."

# Automatic agent coordination
```

**Difference**:
- CLI = Single skill per run
- Native = Multi-agent collaboration

### 8. **Error Handling & Iteration**

**External CLI:**
```python
# If data collection fails, tool exits
if not context_data:
    console.print("No data collected")
    return False

# User must debug and re-run
```

**Native Agents:**
```
Agent: [Tries to collect data]
       "Error: namespace not found"

Claude: [Recognizes error]
        "Let me check available namespaces"
        [Calls k8s_list_namespaces]
        
Agent: "Did you mean 'prod' instead of 'production'?"

# Self-correcting, iterative
```

**Difference**:
- CLI = Fail and exit
- Native = Recover and adapt

## 📊 Detailed Feature Comparison

| Feature | External CLI | Native Agents |
|---------|--------------|---------------|
| **Launch** | Command line | Claude conversation |
| **Skill Selection** | Manual (`--skill` flag) | Automatic (AI routing) |
| **Data Collection** | Python classes | Bash functions |
| **Claude Role** | External subprocess | The platform |
| **Context Retention** | None | Full conversation |
| **Multi-turn** | No | Yes |
| **Agent Coordination** | None | Automatic |
| **Follow-up Questions** | Re-run command | Ask naturally |
| **Error Recovery** | Exit and restart | Adapt and retry |
| **Portability** | Very portable | Requires Claude env |
| **Automation** | Easy (scripts, CI/CD) | Harder (API needed) |
| **Learning Curve** | Moderate (Python) | Low (just talk) |
| **Extensibility** | Code new classes | Write new .md files |
| **Setup** | Install deps | Open in Claude |

## 🎯 When to Use Each

### Use External CLI Tool When:
- ✅ Need automation (CI/CD pipelines, scripts)
- ✅ One-shot diagnostics sufficient
- ✅ Want standalone tool
- ✅ Multiple team members without Claude access
- ✅ Need to embed in other tools
- ✅ Prefer imperative programming

### Use Native Agents When:
- ✅ Interactive troubleshooting sessions
- ✅ Need conversational flow
- ✅ Want multi-agent coordination
- ✅ Iterative problem-solving
- ✅ Users have Claude Code/API access
- ✅ Prefer declarative configuration

## 🔄 Conversion Guide

### Converting CLI Skill → Native Agent

**From (CLI):**
```python
class PodDiagnosticsSkill(BaseSkill):
    def collect_data(self, namespace, pod):
        return self.collector.get_pod_details(pod, namespace)
    
    def get_prompt(self):
        return "Focus on pod issues..."
```

**To (Native):**
```markdown
---
name: pod-diagnostics
description: Pod troubleshooting specialist
---

You are a Pod Diagnostics Specialist...

## Diagnostic Approach

### Phase 1: Gather Data
\`\`\`bash
source k8s-helpers.sh
k8s_pod_info <namespace> <pod>
\`\`\`

### Phase 2: Analyze...
```

**Steps:**
1. Create `.md` file instead of `.py` class
2. Write agent behavior as natural language instructions
3. Reference bash helper functions instead of Python methods
4. Define prompt as agent instructions, not string

### Converting Python Collector → Bash Functions

**From (CLI):**
```python
def get_pod_details(self, pod, namespace):
    result = subprocess.run(
        ['kubectl', 'get', 'pod', pod, '-n', namespace, '-o', 'json'],
        capture_output=True
    )
    return json.loads(result.stdout)
```

**To (Native):**
```bash
k8s_pod_info() {
    local namespace="$1"
    local pod="$2"
    kubectl get pod "$pod" -n "$namespace" -o wide
}
```

**Steps:**
1. Remove Python subprocess wrapper
2. Write bash function directly
3. Use kubectl directly (no JSON parsing needed)
4. Export function for agent use

## 💡 Best Practices

### External CLI Tool
- Keep skills focused and single-purpose
- Cache kubectl results to avoid repeated calls
- Provide verbose mode for debugging
- Handle kubectl failures gracefully
- Document exact command equivalents

### Native Agents  
- Write clear, detailed agent instructions
- Include examples in agent .md files
- Source helper functions at start of investigation
- Structure reports consistently
- Let agents request clarification from user
- Use conversation context to avoid repeating info

## 📚 Summary

**External CLI = Tool that USES Claude**
- Standalone Python application
- Calls claude-cli as subprocess
- One-shot analysis
- Good for automation

**Native Agents = Claude with BUILT-IN skills**
- Claude project configuration
- Agents defined in Markdown
- Conversational, iterative
- Good for interactive troubleshooting

Both are valid approaches for different use cases!
