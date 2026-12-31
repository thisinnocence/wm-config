# wm-config

My personal Linux development environment configuration, setup notes, and maintenance scripts.

## Repository layout

- `docs/dev/`: shared development-tool configuration and setup notes
- `docs/omp/`: OMP and REA configuration and setup notes
- `docs/ubuntu/`: bare-metal Ubuntu Desktop hardware, system, [fonts](docs/ubuntu/font.md), boot, and network notes,
  including [Clash Verge proxy and window settings](docs/ubuntu/proxy.md)
  and [DSH desktop startup size](docs/ubuntu/desktop.md#dsh-启动窗口大小)
- `update/`: scripts for updating the system and user-level development environments
- [`AGENTS.md`](AGENTS.md): repository-specific guidance for coding agents

## Development configuration

| Tool    | Configuration                                         |
| ------- | ----------------------------------------------------- |
| Vim     | <https://github.com/thisinnocence/vim>                |
| Git     | [docs/dev/git.md](docs/dev/git.md)                    |
| tmux    | [docs/dev/tmux.md](docs/dev/tmux.md)                  |
| Zsh     | [docs/dev/zsh.md](docs/dev/zsh.md)                    |
| VS Code | [docs/dev/vscode.md](docs/dev/vscode.md)              |
| Node.js | [docs/dev/nodejs.md](docs/dev/nodejs.md)              |
| Python  | [docs/dev/python.md](docs/dev/python.md)              |
| OMP     | [docs/omp/omp.md](docs/omp/omp.md)                    |
| REA     | [docs/omp/rea.md](docs/omp/rea.md)                    |

Because Vim configuration is somewhat complex, I maintain the Vim configuration in a separate code repository.

## Update scripts

Run update scripts individually according to the environment being maintained:

| Script | Purpose |
| --- | --- |
| [`update_all.sh`](update/update_all.sh) | Update Ubuntu packages and clean obsolete dependencies |
| [`update_chrome.sh`](update/update_chrome.sh) | Install or update Google Chrome Stable |
| [`update_clash_verge.sh`](update/update_clash_verge.sh) | Install or update the matching Clash Verge DEB package |
| [`update_nodejs_env.sh`](update/update_nodejs_env.sh) | Update the user-level `fnm + Corepack/pnpm` environment |
| [`update_omp.sh`](update/update_omp.sh) | Install or update the stable Oh My Pi standalone binary in `~/.local/bin` and its plugins |
| [`update_python_env.sh`](update/update_python_env.sh) | Update the user-level `uv` Python environment |
| [`update_rea.sh`](update/update_rea.sh)               | Update the pnpm-global REA CLI and refresh its OMP registration |
| [`update_rust.sh`](update/update_rust.sh)             | Update the user-level Rust toolchain and installed tools |

The scripts fail fast when their expected environment is not available. Read each script's header before running it.
System package scripts use `sudo`; user-level language environment scripts reject root execution and keep changes under
the current user's home directory.

`update_nodejs_env.sh` checks fnm's latest GitHub release, the latest Node.js LTS, and registry `latest`
versions for Corepack, pnpm, and global CLI packages including dsh. Matching versions skip installation;
only differing versions are updated, and an fnm newer than the latest published release is left untouched.
Node.js stays on the LTS channel. Missing pnpm shims are still repaired, and the fnm default is aligned
with the selected LTS when needed. Release checks require network access.
The script then runs `codex --version`.
It stops if the Codex command is missing, resolves outside the user's home directory, or fails to start.
It also checks the separately managed Codex daemon, whether or not it is running. If its installed or running
version differs, the script copies and pins the current CLI package with
`codex app-server daemon update --from-cli --yes`, then verifies the versions match. Daemon sync runs after
the other updates and can interrupt active Codex sessions.
If the daemon hosts the updater, sync runs in a separate process session and writes the result to the
printed log path so it can finish across the restart.
When the daemon is stopped, the script still updates its installed package and never starts the service.
A daemon that is not installed is left alone. Matching versions do not trigger a daemon update.

The updater installs dsh with `pnpm add -g @deepseek-ai/dsh@<version>` when missing or when the registry
has a different version. The installed package appears in `pnpm list -g --depth 0`.

`update_rea.sh` compares pnpm-global `rea-agents` with the registry `latest` version. When they differ it runs
`pnpm add -g`, approves the Frida native build capability, and reruns `rea setup --client omp --yes` because
the OMP MCP registration pins the versioned pnpm global directory. It then requires
`rea doctor --client omp --skill` to report healthy; missing native analysis engines do not fail this check.
Matching versions skip installation but still run the scoped readiness check. A missing registered Node.js or
`rea.mjs` path, such as after a Node.js upgrade, also triggers `rea setup --client omp --yes` before the check.

Chrome and Clash Verge already compare installed versions with their APT candidate or latest GitHub release
before downloading/installing. The Python updater reuses uv's self-update dry-run and skips an up-to-date uv.
Python runtimes and uv tools use uv's native version/dependency checks without forced reinstalls.
The Rust updater checks stable and rustup releases first and adds only missing components. Cargo tools use
cargo-update's native registry/Git checks without forced rebuilds. Release-check failures stop the scripts.

`update_all.sh` runs `apt-get full-upgrade -y` and `apt-get autoremove -y`. Review the pending APT changes before using
it on a machine where automatic package removal is not acceptable.
