#!/usr/bin/env bash
set -euo pipefail

# 更新当前用户通过 pnpm 全局安装的 REA（Reverse Engineer Anything）
# - 比较 pnpm 全局包 rea-agents 与 npm registry 的 latest 版本，一致时跳过安装
# - 需要更新时在 HOME 下的临时空目录执行 pnpm add -g，并批准 Frida 原生构建脚本
# - 包版本变化或 MCP 注册路径失效时重新运行 rea setup --client omp，刷新 MCP 注册
# - 使用 rea doctor --client omp --skill 校验 OMP 注册和 REA skill 是否就绪
# - 仅支持 fnm + Corepack/pnpm 管理的用户级 Node.js 环境，禁止使用 sudo/root 运行
# - 更新完成后显示 rea-agents 包版本和实际运行的 rea CLI 版本

FNM_INSTALL_DIR=""
HOME_REAL=""
PACKAGE_UPDATED="no"
PNPM_BIN_DIR=""
WORK_DIR=""

require_user_path() {
  local label="$1"
  local path="$2"
  local resolved_path

  resolved_path="$(readlink -m "$path")"
  if [[ "$resolved_path" != "$HOME_REAL/"* ]]; then
    echo "error: $label is outside the current user's home directory: $resolved_path" >&2
    exit 1
  fi
}

require_command() {
  local name="$1"

  if ! command -v "$name" >/dev/null 2>&1; then
    echo "error: required command is missing: $name" >&2
    exit 1
  fi
}

require_user_command() {
  local name="$1"
  local command_path

  require_command "$name"
  command_path="$(readlink -f "$(command -v "$name")")"
  require_user_path "$name" "$command_path"
}

# 使用 registry 的 latest dist-tag，解析失败时直接终止，避免误判为无需更新
registry_version() {
  npm view "$1@latest" version --json | jq -er 'select(type == "string" and length > 0)'
}

current_package_version() {
  local packages_json

  packages_json="$(pnpm list --global --depth 0 --json)"
  jq -r '[.[] | .dependencies // {}] | add | .["rea-agents"].version // empty' <<<"$packages_json"
}

preflight() {
  local fnm_path
  local node_path
  local pnpm_path
  local rea_path

  if (( EUID == 0 )); then
    echo "error: do not run this user-level updater with sudo or as root" >&2
    exit 1
  fi
  if [[ -z "${HOME:-}" || ! -d "$HOME" ]]; then
    echo "error: HOME is not set to a valid directory" >&2
    exit 1
  fi

  HOME_REAL="$(readlink -f "$HOME")"
  require_user_command fnm
  fnm_path="$(readlink -f "$(command -v fnm)")"
  FNM_INSTALL_DIR="$(dirname "$fnm_path")"

  require_user_command node
  node_path="$(readlink -f "$(command -v node)")"
  if [[ "$node_path" != "$FNM_INSTALL_DIR"/node-versions/*/installation/bin/node ]]; then
    echo "error: node is not managed by the fnm installation: $node_path" >&2
    exit 1
  fi

  require_user_command pnpm
  pnpm_path="$(readlink -f "$(command -v pnpm)")"
  if [[ "$pnpm_path" != "$FNM_INSTALL_DIR"/node-versions/*/installation/lib/node_modules/corepack/* ]]; then
    echo "error: pnpm is not provided by the active fnm Node.js installation: $pnpm_path" >&2
    exit 1
  fi

  require_user_command npm
  require_command jq
  PNPM_BIN_DIR="$(pnpm bin --global)"
  require_user_path "pnpm global bin directory" "$PNPM_BIN_DIR"
  if command -v rea >/dev/null 2>&1; then
    rea_path="$(readlink -f "$(command -v rea)")"
    require_user_path "rea" "$rea_path"
    if [[ "$(dirname "$rea_path")" != "$(readlink -f "$PNPM_BIN_DIR")" ]]; then
      echo "error: rea is not installed by the pnpm global bin directory: $rea_path" >&2
      exit 1
    fi
  fi

  # 在 HOME 下的临时空目录运行 pnpm，避免发现项目 workspace 配置
  WORK_DIR="$(mktemp -d "$HOME/.rea-update.XXXXXX")"
  trap 'rm -rf "$WORK_DIR"' EXIT
  cd "$WORK_DIR"
}

update_package() {
  local current_version
  local latest_version
  local printed_version

  current_version="$(current_package_version)"
  latest_version="$(registry_version rea-agents)"
  if [[ "$current_version" == "$latest_version" ]]; then
    echo "rea-agents: $current_version matches latest release; skipping update."
    return 0
  fi

  echo "Updating rea-agents: ${current_version:-not installed} -> $latest_version..."
  pnpm add -g "rea-agents@$latest_version"
  # 新版本可能再次请求 Frida 原生构建脚本授权；指定包名可非交互批准
  pnpm approve -g --capability build frida
  hash -r
  require_user_command rea

  printed_version="$(rea --version)"
  if [[ "$printed_version" != "$latest_version" ]]; then
    echo "error: rea --version reports $printed_version, expected $latest_version" >&2
    exit 1
  fi
  PACKAGE_UPDATED="yes"
}

# pnpm 全局包目录包含版本和安装哈希，包更新后必须重新绑定 MCP 注册的绝对路径
refresh_setup() {
  local setup_json

  setup_json="$(rea setup --client omp --yes --json)" || {
    echo "error: rea setup --client omp failed" >&2
    exit 1
  }
  if [[ "$(jq -r '.status // empty' <<<"$setup_json")" != "ready" ]]; then
    echo "error: rea setup --client omp did not finish with status ready" >&2
    printf '%s\n' "$setup_json" >&2
    exit 1
  fi
  echo "rea setup: OMP registration and skill refreshed."
}

registration_path_missing() {
  local mcp_config="$HOME/.omp/agent/mcp.json"
  local command_path
  local script_path

  if [[ ! -f "$mcp_config" ]]; then
    return 0
  fi
  command_path="$(jq -r '.mcpServers.rea.command // empty' "$mcp_config")"
  script_path="$(jq -r '.mcpServers.rea.args[0] // empty' "$mcp_config")"
  if [[ -z "$command_path" || ! -x "$command_path" ]]; then
    return 0
  fi
  if [[ -z "$script_path" || ! -f "$script_path" ]]; then
    return 0
  fi
  return 1
}

verify_readiness() {
  local doctor_json
  local doctor_status=0

  doctor_json="$(rea doctor --client omp --skill --json)" || doctor_status=$?
  if [[ "$doctor_status" != 0 || "$(jq -r '.healthy // false' <<<"$doctor_json")" != "true" ]]; then
    echo "error: OMP registration or REA skill is not ready" >&2
    jq '{healthy, scope_checks: [.scope_checks[]? | select(.ok == false)]}' <<<"$doctor_json" >&2 || true
    echo "tip: run rea setup --client omp and restart OMP, then rerun this script." >&2
    exit 1
  fi
  echo "REA readiness: OMP registration and skill healthy."
}

main() {
  preflight
  update_package
  if [[ "$PACKAGE_UPDATED" == "yes" ]]; then
    refresh_setup
  elif registration_path_missing; then
    echo "MCP registration path is missing; refreshing OMP setup."
    refresh_setup
  fi
  verify_readiness
  echo "rea-agents package: $(current_package_version)"
  echo "rea CLI: $(rea --version)"
}

main "$@"
