[English](README.md) | **[简体中文]**

---

# ColdCode — 确定性 Agentic AI 工程框架与工具链

> **“冷热分离，工单驱动，沙盒隔离，证据闭环。”**  
> ColdCode 是一套面向团队与商业研发的确定性 Agentic AI 工程框架与工具链。通过纯本地 Git 文件化状态机、Worktree 物理沙盒隔离与防篡改测试证据闭环，彻底解决 AI 研发中的上下文漂移、越权修改、未测先交与缺乏可信凭证等核心痛点。

---

## 核心设计哲学

1. **冷热物理隔离 (Cold / Warm / Hot Segregation)**：
   - **冷存储 (`.coldcode/knowledge/wiki/`)**：全局架构、数据字典与接口契约真理之源。AI 默认只读，禁止在日常施工中擅自篡改。
   - **温存储 (`.coldcode/issues/`)**：结构化工单生命周期管理。所有业务代码与测试改动必须绑定活跃工单（`active/` -> `archive/YYYY-MM/`）。
   - **热代码 (Production Code)**：仅承载业务逻辑与伴随测试，设计背景与权衡沉淀在 Wiki 与工单中。
2. **统一 Worktree 沙盒隔离**：
   - 每个活跃工单都在独立的 Git worktree 沙盒（`.coldcode-sandbox/<project>/<issue_id>`）中执行，主仓工作区始终保持干净，直到 `coldcode ship` 验证通过并完成原子合入。
3. **三态协作与确定性状态机**：
   - **State 1（探索与建议）**：只读分析、爆炸半径评估与方案收敛，严禁偷跑改代码。
   - **State 2（明确派单门禁）**：必须获得人类明确批准后，才允许创建沙盒并修改代码。
   - **State 3（自治闭环交付）**：由 `coldcode guide`（MCP 或 CLI）逐步制导，执行真实测试取证（`coldcode test`）、结构校验与原子交付（`coldcode ship`）。
4. **防篡改测试证据闭环**：
   - 原生 Rust CLI (`coldcode`) 自动捕获真实终端输出、退出码与内容哈希，并回写工单凭证槽位，杜绝幻觉式“测试通过”。

---

## 3 步快速上手

### Step 1：一键安装 ColdCode CLI
使用对应平台的商业安装包脚本完成安装：

- **macOS / Linux**：
  ```bash
  curl -fsSL https://coldcode.bytetone.com/install.sh | bash
  ```
- **Windows (PowerShell)**：
  ```powershell
  irm https://coldcode.bytetone.com/install.ps1 | iex
  ```

校验安装结果：
```bash
coldcode --version
```

### Step 2：初始化项目
在新建或现有仓库中初始化脚手架：

```bash
coldcode init
```

### Step 3：开启巡航，像平时一样跟 AI 对话交付
1. **启动常驻巡航**：在项目根目录开一个终端运行以下命令，让巡航器持续待命：
   ```bash
   coldcode cruise -w
   ```
2. **正常与 AI 聊天，按需让 AI 自动建单**（全程无需手动创建文件或关心工单目录）：
   - **想先对齐再动手（草稿工单）**：直接告诉 AI“先帮我生成草稿工单”。AI 会把需求整理为 `Draft` 草案供你确认，此时巡航不会动工；确认无误后，可让 AI 转为待执行，或直接在终端运行 `coldcode issue set ready 1 2 3`（也支持完整编号 `26120001 26120002 26120003` 或范围 `1..`）批量放行给巡航执行。
   - **需求已明确（待执行工单）**：直接告诉 AI“生成待执行工单（Ready）”。后台的 `coldcode cruise -w` 会自动接单，在独立沙盒中完成编码、真实测试取证、质量检查、工单归档与原子 Git Commit，全程无需人工盯守。

> **特色能力（可选）：规划与施工解耦，自定义后台施工模型**  
> 默认无需配置，巡航会自动跟随当前宿主与默认模型。如果你想“前台用强模型聊需求，后台指定专属/高性价比模型干活”，可按项目随时配置：
> ```bash
> coldcode config set cruise.runner antigravity           # 切换施工宿主: antigravity(agy) | claude | codex
> coldcode config set cruise.model gemini-helium-medium   # 指定后台施工模型（设为 "" 恢复默认）
> coldcode config show                                    # 查看当前项目生效配置
> ```

---

## 已验证 4 宿主支持矩阵

ColdCode 官方实测并正式支持以下 **4 个核心宿主**：

| 宿主标识 | 宿主名称 | 规则天线 | MCP 集成 | 沙盒与巡航支持 | 状态 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`agy-app`** | Antigravity App | `GEMINI.md` | 原生 stdio (`coldcode mcp run`) | 完整 Worktree 沙盒与 `coldcode cruise` | **已验证** |
| **`agy-cli`** | Antigravity CLI | `GEMINI.md` | 原生 stdio (`coldcode mcp run`) | 完整 Worktree 沙盒与 `coldcode cruise` | **已验证** |
| **`codex-cli`** | OpenAI Codex CLI | `AGENTS.md` | 原生 stdio (`coldcode mcp run`) | 完整 Worktree 沙盒与 `coldcode cruise` | **已验证** |
| **`claude code cli`** | Claude Code CLI | `CLAUDE.md` | 原生 stdio (`claude mcp add`) | 完整 Worktree 沙盒与 `coldcode cruise` | **已验证** |

---

## 宿主接入指南

ColdCode 遵循**“根目录单天线法则”**——项目根目录同一时刻仅保留一份激活的规则天线，全部母版托管于 `.coldcode/antennas/`。

### 1. Antigravity App (`agy-app`) 与 Antigravity CLI (`agy-cli`)
```bash
coldcode tool use gemini
coldcode mcp config
```
激活 `GEMINI.md`，并为 `agy-app` 与 `agy-cli` 自动注册 `coldcode` stdio MCP 服务。

### 2. OpenAI Codex CLI (`codex-cli`)
```bash
coldcode tool use agents
coldcode mcp config
```
激活 `AGENTS.md`，并为 `codex-cli` 配置 `coldcode` stdio MCP 服务。

### 3. Claude Code CLI (`claude code cli`)
```bash
coldcode tool use claude
claude mcp add -s user coldcode -- coldcode mcp run
```
激活 `CLAUDE.md`，并为 `claude code cli` 注册 `coldcode` stdio MCP 服务。

---

## 核心 CLI 命令速查 (`coldcode`)

| 子命令 | 功能说明 |
| :--- | :--- |
| `coldcode init [path] [--tool <tool>]` | 初始化 `.coldcode/` 目录结构、激活目标宿主天线并安装 Git `pre-commit` 门禁 |
| `coldcode ship [issue]` | **原子交付**：自动格式化、校验检查、验资签章、按月归档工单至 `archive/YYYY-MM/` 并生成 Conventional Commit |
| `coldcode check` | 执行快速代码自愈与静态检查（`fmt + clippy` 极简输出） |
| `coldcode sandbox [enter \| list \| merge \| discard]` | 管理 `.coldcode-sandbox/` 下的隔离工作区沙箱生命周期（开辟、列出、合并、丢弃） |
| `coldcode config` | 查看或更新运行环境、宿主偏好、通知与工作区配置 |
| `coldcode cruise [--once] [--watch]` | **无头自动巡航**：监听待办工单队列并驱动已验证宿主自动闭环执行 |
| `coldcode audit [--since <ref>]` | **架构防腐体检**：全量或增量扫描超长文件、过长函数与架构腐化问题 |
| `coldcode test --issue <issue> -- <cmd...>` | 在沙盒中执行真实测试命令，捕获终端日志并签章回写工单 |
| `coldcode lint <issue> [--archive-check]` | 校验工单结构合法性、AC 完整性与防篡改测试证据签名 |
| `coldcode tool [list \| use <tool> \| clean]` | 查看天线状态、切换已支持宿主天线或清理根目录天线 |
| `coldcode mcp [run \| config]` | 启动原生 stdio MCP 服务或自动注入宿主 MCP 配置 |
| `coldcode migrate [--check-only]` | 平滑升级 `.coldcode/` 规则与结构，不覆盖用户业务资产 |
| `coldcode locale [zh-CN\|en-US]` | 查看或切换项目协作语言偏好（`zh-CN` / `en-US`） |

---

## 无头巡航与架构防腐闭环

### 无头自动巡航 (`coldcode cruise`)
```mermaid
flowchart LR
    A["待办工单队列<br/>.coldcode/issues/active/"] --> B["coldcode cruise<br/>队列状态机调度"]
    B --> C["已验证宿主<br/>(agy-app / agy-cli / codex-cli / claude code cli)"]
    C --> D["Worktree 沙盒<br/>编码与真实取证"]
    D --> E["coldcode ship<br/>(检查 / 归档 / 提交)"]
    E --> F["已归档工单<br/>与原子 Git Commit"]
```

- 持续后台挂起监听（推荐）：`coldcode cruise -w`（等价于 `coldcode cruise --watch`）
- 开启桌面通知提醒：`coldcode cruise -w --notify`
- 仅执行队列首单后退出：`coldcode cruise --once`

### 架构防腐体检 (`coldcode audit`)
- 全量体检：`coldcode audit`
- 增量 diff 体检：`coldcode audit --since HEAD~1`
- 豁免标记：对有意保留的遗留边界可添加 `// @coldcode-audit-ignore`，避免重复生成防腐草稿。

---

## 目录结构

```text
.
├── .coldcode/
│   ├── rules/                     # 核心工作流协议与多语言自适应规范
│   ├── roles/                     # 角色契约（指挥官、开发者、审计员）
│   ├── antennas/                  # 宿主规则天线母版
│   ├── knowledge/                 # 冷存储：架构 wiki/ 与避坑沉淀 gotchas/
│   ├── issues/                    # 温存储：active/ 与 archive/YYYY-MM/
│   └── migrations/                # 结构与规则版本迁移指引
├── AGENTS.md / GEMINI.md / CLAUDE.md  # 当前激活的唯一根目录天线
├── README.md                      # 英文主文档
└── README.zh-CN.md                # 简体中文对照文档
```

---

## 商业许可 (License)

Copyright (c) 2026 ColdCode. All Rights Reserved.

本项目为闭源商业软件，未经书面商业授权严禁复制、修改或再分发。完整条款请参阅 [LICENSE](LICENSE)。
