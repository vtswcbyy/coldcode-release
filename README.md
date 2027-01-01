**[English]** | [Simplified Chinese](README.zh-CN.md)

---

<p align="center">
  <h1 align="center">ColdCode</h1>
  <p align="center">
    <strong>Deterministic Agentic AI Engineering Framework & Toolchain</strong>
  </p>
  <p align="center">
    <em>"Cold/Warm/Hot Segregation, Issue-Driven State Machine, Worktree Sandbox Isolation, and Cryptographic Evidence Loop."</em>
  </p>
</p>

---

## Core Philosophy

1. **Cold / Warm / Hot Storage Segregation**:
   - **Cold Storage (`.coldcode/knowledge/wiki/`)**: Read-only single source of truth for system architecture, data schemas, and API contracts. Agents read it on demand and cannot modify it during routine delivery.
   - **Warm Storage (`.coldcode/issues/`)**: Structured issue lifecycle. Every production or test code change must be bound to an active issue (`active/` -> `archive/YYYY-MM/`).
   - **Hot Code (Production Code)**: Strictly business logic and companion tests. Background narratives and design trade-offs stay inside Wiki and Issues.
2. **Unified Worktree Sandbox Isolation**:
   - Every active issue executes inside an isolated Git worktree sandbox (`.coldcode-sandbox/<project>/<issue_id>`). The main workspace stays clean until `coldcode ship` verifies and lands the atomic commit.
3. **Deterministic State Machine & Role Separation**:
   - **State 1 (Advisory & Exploration)**: Read-only analysis, blast radius estimation, and consensus building. Zero source modifications.
   - **State 2 (Dispatch Gate)**: Explicit human approval required before opening a sandbox or modifying code.
   - **State 3 (Autonomous Closed-Loop Delivery)**: Guided step-by-step execution via `coldcode guide` (MCP or CLI), real test verification via `coldcode test`, shape checks, and atomic delivery via `coldcode ship`.
4. **Cryptographic Anti-Tamper Evidence Loop**:
   - The native Rust CLI (`coldcode`) captures genuine terminal stdout/stderr, exit codes, and content hashes directly into the issue evidence slots, eliminating fabricated "tests passed" claims.

---

## Quick Start (3 Steps)

### Step 1: Install ColdCode CLI
Use the official commercial installer for your platform:

- **macOS / Linux**:
  ```bash
  curl -fsSL https://coldcode.bytetone.com/install.sh | bash
  ```
- **Windows (PowerShell)**:
  ```powershell
  irm https://coldcode.bytetone.com/install.ps1 | iex
  ```

Verify your installation:
```bash
coldcode --version
```

### Step 2: Initialize Your Project
Initialize ColdCode scaffolding in a new or existing repository:

```bash
coldcode init
```

### Step 3: Start Cruise & Deliver via Normal AI Chat
1. **Start continuous cruise**: Open a terminal in your repository root to keep the cruise watcher running:
   ```bash
   coldcode cruise -w
   ```
2. **Chat with your AI as usual and let it create issues automatically** (no manual files or directory paths needed):
   - **Align first (`Draft` issue)**: Simply tell your AI *"create a draft issue first"*. The AI prepares a `Draft` spec for your review without triggering execution; once approved, ask the AI to mark it ready, or run `coldcode issue set ready 1 2 3` in your terminal (also supports full IDs like `26120001 26120002 26120003` or range selectors like `1..`) to release drafts to the cruise runner.
   - **Ready to build (`Ready` issue)**: Tell your AI *"create a ready issue"*. `coldcode cruise -w` automatically picks it up in the background and completes sandboxed coding, real test verification, archiving, and an atomic Git commit end-to-end.

> **Highlight (Optional): Decouple Planning & Execution Models**  
> Zero config required by default—cruise follows your active host and its default model. To plan with a top-tier reasoning model in chat while delegating background coding to a dedicated or cost-effective runner/model, configure per project anytime:
> ```bash
> coldcode config set cruise.runner antigravity           # Runner: antigravity(agy) | claude | codex
> coldcode config set cruise.model gemini-helium-medium   # Execution model (set "" to reset to default)
> coldcode config show                                    # Inspect effective project config
> ```

---

## Verified 4-Host Support Matrix

ColdCode officially validates and supports the following **4 core hosts**:

| Host Identifier | Host Name | Rule Antenna | MCP Integration | Sandbox & Cruise Support | Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`agy-app`** | Antigravity App | `GEMINI.md` | Native stdio (`coldcode mcp run`) | Full worktree sandbox & `coldcode cruise` | **Verified** |
| **`agy-cli`** | Antigravity CLI | `GEMINI.md` | Native stdio (`coldcode mcp run`) | Full worktree sandbox & `coldcode cruise` | **Verified** |
| **`codex-cli`** | OpenAI Codex CLI | `AGENTS.md` | Native stdio (`coldcode mcp run`) | Full worktree sandbox & `coldcode cruise` | **Verified** |
| **`claude code cli`** | Claude Code CLI | `CLAUDE.md` | Native stdio (`claude mcp add`) | Full worktree sandbox & `coldcode cruise` | **Verified** |

---

## Host Integration Guide

ColdCode enforces the **Single Root Antenna Rule**: your repository root maintains only one active antenna file at a time, while master templates reside inside `.coldcode/antennas/`.

### 1. Antigravity App (`agy-app`) & Antigravity CLI (`agy-cli`)
```bash
coldcode tool use gemini
coldcode mcp config
```
This activates `GEMINI.md` and registers the `coldcode` stdio MCP server for both `agy-app` and `agy-cli`.

### 2. OpenAI Codex CLI (`codex-cli`)
```bash
coldcode tool use agents
coldcode mcp config
```
This activates `AGENTS.md` and configures the `coldcode` stdio MCP server for `codex-cli`.

### 3. Claude Code CLI (`claude code cli`)
```bash
coldcode tool use claude
claude mcp add -s user coldcode -- coldcode mcp run
```
This activates `CLAUDE.md` and registers the `coldcode` stdio MCP server for `claude code cli`.

---

## Core CLI Reference (`coldcode`)

| Subcommand | Description |
| :--- | :--- |
| `coldcode init [path] [--tool <tool>]` | Scaffolds `.coldcode/`, activates the selected host antenna, and installs Git `pre-commit` hooks |
| `coldcode ship [issue]` | **Atomic Delivery**: Formats code, runs checks, verifies evidence, archives the issue to `archive/YYYY-MM/`, and creates a Conventional Commit |
| `coldcode check` | Executes fast code self-healing and static checks (`fmt + clippy` concise output) |
| `coldcode sandbox [enter \| list \| merge \| discard]` | Manages isolated Git worktree sandbox lifecycle under `.coldcode-sandbox/` |
| `coldcode config` | Views or updates ColdCode runtime, host, notification, and workspace configuration |
| `coldcode cruise [--once] [--watch]` | **Autonomous Cruise**: Headless issue queue watcher that dispatches active issues across verified hosts |
| `coldcode audit [--since <ref>]` | **Anti-Corruption Engine**: Scans full or incremental diffs for oversized files, long functions, and structural decay |
| `coldcode test --issue <issue> -- <cmd...>` | Executes test commands inside the sandbox, captures authentic logs, and signs evidence hashes into the issue |
| `coldcode lint <issue> [--archive-check]` | Validates issue schema, AC completeness, and anti-tamper evidence signatures |
| `coldcode tool [list \| use <tool> \| clean]` | Inspects host antenna status, switches between supported antennas, or cleans the root |
| `coldcode mcp [run \| config]` | Starts the native stdio MCP server or injects host MCP configuration |
| `coldcode migrate [--check-only]` | Upgrades `.coldcode/` rules and schemas cleanly without overwriting project assets |
| `coldcode locale [zh-CN\|en-US]` | Gets or switches the project interaction locale |

---

## Autonomous Cruise & Anti-Corruption Workflow

### Autonomous Cruise (`coldcode cruise`)
```mermaid
flowchart LR
    A["Active Issues<br/>.coldcode/issues/active/"] --> B["coldcode cruise<br/>Queue Watcher"]
    B --> C["Verified Host<br/>(agy-app / agy-cli / codex-cli / claude code cli)"]
    C --> D["Worktree Sandbox<br/>Implementation & Evidence"]
    D --> E["coldcode ship<br/>(Check, Archive, Commit)"]
    E --> F["Archived Issue<br/>& Atomic Commit"]
```

- Continuous background watch (recommended): `coldcode cruise -w` (shorthand for `coldcode cruise --watch`)
- Watch with desktop notifications: `coldcode cruise -w --notify`
- Run a single issue and exit: `coldcode cruise --once`

### Anti-Corruption Engine (`coldcode audit`)
- Full repository scan: `coldcode audit`
- Incremental diff scan: `coldcode audit --since HEAD~1`
- Intentional exception marker: add `// @coldcode-audit-ignore` on approved legacy boundaries to suppress repetitive draft warnings.

---

## Directory Layout

```text
.
├── .coldcode/
│   ├── rules/                     # Workflow protocol & adaptive language specs
│   ├── roles/                     # Role contracts (Commander, Coder, QA)
│   ├── antennas/                  # Master antenna templates
│   ├── knowledge/                 # Cold storage: architecture wiki/ and gotchas/
│   ├── issues/                    # Warm storage: active/ and archive/YYYY-MM/
│   └── migrations/                # Schema and rule migration guides
├── AGENTS.md / GEMINI.md / CLAUDE.md  # Single active root antenna for your host
├── README.md                      # English documentation (primary)
└── README.zh-CN.md                # Simplified Chinese documentation
```

---

## License

Copyright (c) 2026 ColdCode. All Rights Reserved.

This project is proprietary commercial software. See [LICENSE](LICENSE) for full terms and conditions.
