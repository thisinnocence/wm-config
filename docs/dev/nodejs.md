# node.js 环境

## fnm + pnpm 方案

node.js 官方和社区提供了多种安装方式。本环境选择 `fnm + pnpm`，主要是为了让 node.js runtime、全局 CLI 和
项目依赖都尽量维护在用户目录下，不修改系统目录的 nodejs 环境。

- `fnm` 管理 `node.js` runtime 版本，安装和切换都在用户目录内完成;
- `corepack` 管理 `pnpm` 版本选择，可跟随项目的 `packageManager` 声明;
- `pnpm` 管理项目依赖和用户级全局 CLI，避免污染系统目录;

为什么选用 `fnm + pnpm` 呢？原因如下：

- `fnm` 用 Rust 开发，启动和切换速度快，比传统 shell 脚本型 node.js 版本管理器更适合需要频繁切换项目的个人环境
- `fnm` 支持 `.node-version` 和 `.nvmrc`，遇到已有项目时不需要强行改变团队约定
- `pnpm` 相比 `npm` 更节省磁盘空间，安装速度更快，依赖通过内容寻址 store 复用，不会在每个项目里重复保存同一份包
- `pnpm` 默认依赖结构更严格，不容易因为幽灵依赖把项目跑通但实际缺少声明
- `pnpm` 在前端和 monorepo 社区使用越来越多，很多新项目会直接通过 `packageManager` 指定 `pnpm`
- `corepack` 可以按项目的 `packageManager` 声明选择 `pnpm` 版本，让个人默认版本和项目固定版本分开

先安装并初始化 `fnm`：

```bash
# 安装 fnm；也可以改用系统包管理器或发行版推荐方式安装
curl -fsSL https://fnm.vercel.app/install | bash

# 将下面配置加入 ~/.zshrc，让新 shell 自动加载 fnm 管理的 node.js
FNM_DIR="$HOME/.local/share/fnm"
if [ -d "$FNM_DIR" ]; then
    # 删除父 shell 继承的 fnm 路径，避免当前 shell 初始化后 PATH 堆叠
    path=(${path:#$FNM_DIR})
    path=(${path:#*/fnm_multishells/*/bin})

    # 保留一个 fnm executable 路径，再为当前 shell 创建独立的 node.js 路径
    path=("$FNM_DIR" $path)
    export PATH
    eval "$(fnm env --use-on-cd --shell zsh)"
fi
```

修改 `~/.zshrc` 后重新打开 shell，或执行 `source ~/.zshrc`。

子 shell 会继承父 shell 的 `PATH`，但 `fnm env` 又会为当前 shell 创建新的 `fnm_multishells/.../bin` 路径。
这种情况在 tmux session 中尤其常见。建议采用上面的配置，在初始化前删除继承的旧 fnm 路径，避免 `PATH` 重复，
同时保留当前 shell 独立切换 node.js 版本的能力。

```bash
# fnm
fnm install --lts --use
fnm list
fnm current
fnm use --install-if-missing 26  # 当前 shell 使用当前 LTS major；缺失时安装到当前用户目录
fnm default 26                   # 设置当前用户默认 node.js 版本；26 是当前 LTS major

# corepack
corepack enable
```

项目目录里需要固定 `pnpm` 版本时，在项目目录执行：

```bash
# 会写入 package.json 的 packageManager
corepack use pnpm@latest
```

以后只更新项目内的 `pnpm` patch/minor 版本时，在项目目录执行：

```bash
corepack up
```

默认使用官方 npm 源，避免镜像同步滞后导致无法安装刚发布的版本：

```bash
pnpm config set --global registry https://registry.npmjs.org/
pnpm config get registry  # 应输出 https://registry.npmjs.org/
```

如果输出仍是旧镜像地址，检查 `~/.npmrc`，将其中已有的 `registry` 行改为：

```ini
registry=https://registry.npmjs.org/
```

本机 pnpm 的上述命令会写入 `~/.config/pnpm/auth.ini`，但 `~/.npmrc` 中的旧设置可以覆盖它。
修改后再次执行 `pnpm config get registry` 确认生效；以后安装和更新无需附加 `--registry` 参数。
项目自己的 registry 配置仍可覆盖用户级默认值。国内网络需要镜像时可改用
`https://registry.npmmirror.com/`，但取消发布等待期无法消除镜像同步延迟。

## 手动更新版本

node.js 环境建议手动更新，避免 runtime、全局 CLI 和项目依赖互相影响。

### 1. 确认当前是用户级环境

先离开项目目录，在用户目录下检查当前 node.js 和 `pnpm`：

```bash
cd ~
which node               # 指向 `fnm` 管理的用户目录说明是 node.js 是用户级环境
node -v                  # 看 node.js 的版本
corepack -v              # 包管理器代理工具，用来管理 pnpm 等包管理器
corepack pnpm -v         # 查看 corepack 解析到的 pnpm 版本
pnpm -v                  # 注意不要在项目目录里查看，要在 ~ 这个 user 目录看
pnpm list -g --depth 0   # 查看用户级全局包；--depth 0 表示只列出直接安装的包
```

Node.js 24 仍自带 Corepack。Node.js 25 及以后的版本如果没有自带 Corepack，先安装或更新 Corepack：

```bash
# 仅在当前 Node.js 没有提供 corepack 时，用 npm 做一次 bootstrap
npm install -g corepack@latest
corepack enable
```

### 2. 更新用户默认 `pnpm`

确认在用户目录后，更新 corepack 激活的默认 `pnpm`：

```bash
cd ~                               # 离开项目目录，避免被项目 packageManager 配置影响
corepack install -g pnpm@latest    # 更新当前用户 node.js 环境下 corepack 激活的默认 pnpm
corepack pnpm -v                   # 查看经过 corepack 解析后的 pnpm 版本
pnpm -v                            # 查看当前 shell 直接执行 pnpm 时的版本
```

确认当前 `pnpm` 命令来自哪里：

```bash
which pnpm              # 查看当前 shell 里 pnpm 命令的实际路径
ls -l "$(which pnpm)"   # 查看 pnpm 是否是软链接; 如果指向 .../corepack/dist/pnpm.js, 就是 corepack 管理
pnpm bin -g             # 查看用户级全局 CLI 可执行程序安装目录, 必须在 PATH 中
pnpm root -g            # 查看用户级全局包安装目录
pnpm list -g --depth 0 | grep pnpm  # 检查 pnpm 自己是否也作为用户级全局包安装
```

- 如果 `pnpm` 指向 `.../corepack/dist/pnpm.js`，用 `corepack install -g pnpm@latest` 更新
- 如果 `pnpm list -g --depth 0 | grep pnpm` 能看到 `pnpm`，优先用 `pnpm self-update` 更新

如果 `pnpm bin -g` 或 `pnpm root -g` 提示 `global bin directory ... is not in PATH`，
检查 `~/.zshrc` 的 pnpm 段落：

```bash
# pnpm 的全局 CLI 可执行程序在 $PNPM_HOME/bin；如果 pnpm setup 生成了不同配置，以实际生成为准
export PNPM_HOME="$HOME/.local/share/pnpm"
case ":$PATH:" in
  *":$PNPM_HOME/bin:"*) ;;
  *) export PATH="$PNPM_HOME/bin:$PATH" ;;
esac
```

修改后重新打开 shell，或执行 `source ~/.zshrc`

### 3. 手动升级 node.js runtime

node.js runtime 不做自动更新，需要升级时手动安装和切换：

```bash
# 26 是当前 LTS major；以后升级时换成当前 Node.js LTS major
fnm install 26
fnm default 26
node -v
```

## 用户级全局包维护

Linux 开发环境中的 node.js 工具应优先安装在用户目录下，注意：

- 不要用 sudo 安装全局包，这会修改系统级目录，导致权限问题和环境污染
- 通过 `fnm` 管理 node.js 版本时，全局包会落在当前用户 node.js 或包管理器目录中
- 用户级全局包用于安装公共 CLI，如 `codex`、`pnpm`、`typescript`、`eslint` 这类需要在多个项目中调用的工具
- 项目级安装如运行时依赖、构建依赖和框架依赖应放在项目自己的 `package.json` 中，避免把全局环境变成隐式依赖
- 环境的用户级 CLI 统一由 `pnpm` 维护，不要在 `npm -g`、`pnpm -g` 和手工二进制安装之间来回切换

### 允许安装刚发布的版本

pnpm 可以用 `minimumReleaseAge`（单位为分钟）要求包发布满指定时间后才允许安装。
若希望新版本发布后立即更新，将用户级 `minimumReleaseAge` 设置为 `0`：

```bash
cd ~
pnpm config set --global minimumReleaseAge 0
pnpm config get minimumReleaseAge  # 应输出 0
pnpm config get globalconfig      # 查看用户级配置文件路径
```

本机配置文件为 `~/.config/pnpm/config.yaml`，上述命令会写入 `minimumReleaseAge: 0`。
这里的 `--global` 表示当前用户的配置，不需要 `sudo`；项目的 `pnpm-workspace.yaml` 可以覆盖该默认值。
不要把该设置写进全局包目录的 `pnpm-workspace.yaml`：pnpm 12.22+ 已弃用该位置，且其中的发布等待期设置
对全局安装不生效（见下节）。
此设置只取消安装和更新时的发布等待期，不会自动更新包。

### 查看和更新全局包

先查看过期包，再更新：

```bash
# 下面命令要在用户目录执行，避免被项目 packageManager 配置影响
# -g 表示操作用户级的全局包，不是当前项目依赖
pnpm outdated -g
pnpm update -g
pnpm list -g --depth 0  # --depth 0 表示只列出直接安装的包，不展开依赖树
```

更新指定 CLI 时，直接安装 latest 版本：

```bash
# 统一使用 pnpm, 不要混用 npm
# 离开项目目录，避免被项目 packageManager 或项目配置影响, cd 默认到 $HOME 目录
cd
pnpm install -g <package>@latest

# 例如更新 codex CLI
pnpm install -g @openai/codex@latest
type -a codex
codex --version
```

### Codex app-server daemon 排障

Codex TUI 只是客户端，账号查询和会话创建通过 unix socket 交给常驻的
Codex app-server daemon 执行。daemon 双 fork 后由 `systemd --user` 托管，
**启动时从当时 shell 继承的环境变量（proxy、seccomp 等）会一直保留**，
之后的 shell 环境变化不会影响它。

daemon 没有代理环境时，TUI 启动报：

```text
Error: account/read failed: account/read failed: workspace routing discovery timed out (code -32603)
```

此时在已开启代理的正常终端里重启 daemon：

```bash
codex app-server daemon restart
```

不要在带 seccomp 的沙箱命令环境中重启或启动 daemon（例如 OMP 的沙箱化 bash）。
seccomp 过滤器会跨 fork/exec 继承且无法移除，受影响的 daemon 在新建会话时报：

```text
thread-store internal error: Function not implemented (os error 38) (code -32603)
```

遇到时先在正常终端停止该 daemon（`codex app-server daemon stop`），再重新执行
`codex` 或 `codex app-server daemon restart`。

确认运行中的 daemon 状态：

```bash
daemon_pid="$(pgrep -f 'app-server --managed-daemon' | head -1)"
codex app-server daemon version
tr '\0' '\n' < "/proc/$daemon_pid/environ" | grep -i proxy
grep -E 'Seccomp|NoNewPrivs' "/proc/$daemon_pid/status"
```

正常应有代理变量且 `Seccomp: 0`、`NoNewPrivs: 0`。

### 全局构建批准与旧配置

pnpm 12.22 起，全局包的构建批准（`allowBuilds` / `permissions`）保存在用户配置
`~/.config/pnpm/config.yaml` 的 `globalPackagesConfig.permissions` 下。旧版 pnpm 会把批准写进全局包目录的
`pnpm-workspace.yaml`（`$(pnpm root -g)/pnpm-workspace.yaml`）。pnpm 仍会读取该文件，但每次 `pnpm install -g`
都会提示它已弃用，并且其中的 `minimumReleaseAge`、`minimumReleaseAgeExclude` 对全局安装不生效。

清理旧版 pnpm 的全局配置时，先确认现有全局包不再依赖这些批准，
再备份并删除该文件：

```bash
pnpm list -g --depth 0   # 确认现有全局包
pnpm root -g             # 全局包目录；旧配置是其下的 pnpm-workspace.yaml
mkdir -p ~/.cache/wm-config
mv "$(pnpm root -g)/pnpm-workspace.yaml" ~/.cache/wm-config/pnpm-global-workspace.yaml.bak
pnpm approve-builds -g   # 应只输出 "There are no packages awaiting approval"，且不再出现 WARN
```

如果仍需保留构建批准，把它们迁到用户配置，再删除旧文件：

```yaml
# ~/.config/pnpm/config.yaml
globalPackagesConfig:
  permissions:
    node-pty:
      build: true
```

没有待批准包时，`pnpm approve-builds -g --all` 不会自动迁移旧配置，只会打印警告后退出。

## 参考

- fnm 安装说明: <https://www.fnmnode.com/guide/install.html>
- fnm shell setup: <https://github.com/Schniz/fnm#shell-setup>
- Node.js release 状态: <https://nodejs.org/en/about/previous-releases>
- pnpm setup: <https://pnpm.io/cli/setup>
- pnpm 11 发布等待期说明: <https://github.com/pnpm/pnpm.io/blob/main/blog/releases/11.0.md>
