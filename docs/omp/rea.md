# REA（Reverse Engineer Anything）

REA 让 AI coding agent 在本地检查程序、游戏或网站，例如定位功能对应的函数、模块关系、网络请求，
并返回可追溯的证据。功能通过 MCP 或命令行提供，由 agent 调用分析工具，本身不上传目标文件。

官网和文档：

- <https://rea.tools/>
- <https://github.com/morluto/rea>

## 安装

本环境使用 `pnpm` 全局安装，遵循 [nodejs.md](nodejs.md) 的 `fnm + pnpm` 约定。不要用 `npx`
或 `pnpm dlx` 做持久安装：`rea setup` 会把 MCP 注册写成绝对路径，指向当时的 package runner
缓存目录，缓存被清理后注册会失效。

安装前确认：

- Node.js 22（>= 22.23.4）、24（>= 24.22.1）或 26.12.1+，由 `fnm` 管理
- 在项目目录和 REA 源码目录之外的可信目录执行安装和 setup

```bash
cd ~
pnpm add -g rea-agents@latest
pnpm approve -g --capability build frida
rea setup --client omp
```

`pnpm approve -g --capability build frida` 批准 REA 依赖的 Frida 原生构建脚本；pnpm 默认不执行依赖的
install 脚本。`rea-agents skills` 权限条目属于 pnpm 的 skill 安装机制，本环境不使用它，由
`rea setup` 安装 REA 自带 skill。

`rea setup` 会先展示变更计划并要求确认，再修改配置、备份原文件和安装 skill。修改完成后需要重启
OMP 才能加载 REA。

也可以直接运行 `rea setup`，在交互式列表中选择 OMP、Codex、OpenCode 等多个客户端；只注册一个
客户端时使用 `--client` 可以跳过选择。

## 配置

`rea setup --client omp` 写入 `~/.omp/agent/mcp.json`，注册使用当前 fnm Node.js 和 pnpm 全局包
目录中的绝对路径：

```json
{
  "mcpServers": {
    "rea": {
      "type": "stdio",
      "command": "/home/<user>/.local/share/fnm/node-versions/<version>/installation/bin/node",
      "args": [
        "/home/<user>/.local/share/pnpm/global/v11/<hash>/node_modules/rea-agents/scripts/rea.mjs",
        "mcp"
      ]
    }
  }
}
```

同时把 REA 自带 workflow skill 安装到 `~/.agents/skills/reverse-engineer-anything`。
已有 OMP 配置会保留，REA 会保留已存在的 server 环境变量覆盖（如
`REA_MCP_OUTPUT_SCHEMA_PROFILE`、`REA_MCP_MAX_RESPONSE_BYTES`、`REA_MCP_TOOL_FAMILIES`）。

自定义客户端时也可以手动注册，启动命令为 `rea mcp`（stdio 传输）。

### 原生分析引擎

REA 内置检查 JavaScript/Electron、网页、.NET、Go 二进制、版本控制产物、固件、模型文件等。
分析编译后的原生二进制（ELF、PE、Mach-O）需要额外引擎：

- **Ghidra 12.2**：开源反编译/反汇编工具，为 REA 提供原生二进制的伪代码、汇编、函数和调用图分析
- Hopper：Linux x64 可用，免费 demo 模式下功能受限；可通过 `rea setup` 安装
- IDA / Kuna / JADX：需要手动提供对应工具或环境变量，见 `rea doctor` 的提示

本环境已安装到用户目录：

```text
~/.local/opt/ghidra_12.2_PUBLIC    Ghidra 12.2（软链 ~/.local/opt/ghidra），官方 GitHub release
~/.local/opt/jdk-25.0.5.1+2        Temurin JDK 25 LTS（软链 ~/.local/opt/jdk-25），Ghidra 12.2 要求 JDK 25+
```

通过环境变量指向安装目录，`rea setup` 会把它们写入 `~/.omp/agent/mcp.json` 的 `rea.env`：

```bash
export GHIDRA_INSTALL_DIR="$HOME/.local/opt/ghidra_12.2_PUBLIC"
export JAVA_HOME="$HOME/.local/opt/jdk-25"
```

在终端直接运行 `rea` 或 `rea doctor --provider ghidra` 时，需要先在当前 shell 导出这两个变量
（或加入 shell profile）。WSL2 下需要在同一个 Linux 发行版里运行 Node.js、REA 和 provider，使用 Linux 路径。

## 验证

```bash
rea doctor --json
```

健康检查项：

- `node`：fnm 管理的 Node.js 版本满足要求
- `host`：Linux 发行版受支持（本机为 Ubuntu 24.04）
- `skill`：`identity.skill.state` 为 `aligned`
- `registration:omp`：未出现在失败项中表示注册正常

`missing_analysis_engine` 只表示对应原生分析引擎未安装，不影响内置分析和 MCP 使用。
`config_drift` 表示检测到其他客户端存在旧注册，需要时运行 `rea setup --client <id>` 刷新。

更新后如果不能连接，检查 `mcp.json` 中的 `args` 路径是否仍存在；路径变化后重新运行
`rea setup --client omp`。

## 更新

REA 自带的 `rea update` 只管理 npm 或 Bun 全局安装，不识别 pnpm 全局安装。本环境使用
[`update/update_rea.sh`](../../update/update_rea.sh) 更新：

```bash
./update/update_rea.sh
```

脚本比较 pnpm 全局包 `rea-agents` 与 registry `latest` 版本，版本不同时执行 `pnpm add -g`、
批准 Frida 原生构建脚本，并重新运行 `rea setup --client omp --yes`；版本相同时跳过安装，
但 `~/.omp/agent/mcp.json` 中注册的 Node 或 `rea.mjs` 路径已失效时（例如升级 Node.js 后）
仍会重新运行 `rea setup`。最后通过 `rea doctor --client omp --skill` 校验 OMP 注册和 skill 就绪，
并显示包版本与 CLI 版本。

pnpm 全局包目录路径包含版本号，升级后必须重新运行 `rea setup --client omp`，把注册刷新到新版本，
再重启 OMP。`pnpm approve` 的授权在依赖更新后如再次询问，需要重新批准 Frida 构建。

## 卸载

查看并清理客户端注册与 skill（交互式选择客户端，会先展示计划）：

```bash
rea uninstall
pnpm remove -g rea-agents
```

`rea uninstall` 会保留无法安全删除的文件和备份，并在输出中列出。
