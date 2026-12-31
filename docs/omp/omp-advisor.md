# OMP Advisor

## 本机配置

`~/.omp/agent/config.yml` 中与 Advisor 相关的配置：

```yaml
modelRoles:
  default: deepseek/deepseek-v4-flash:high
  advisor: openai-codex/gpt-6.3-astra:low

advisor:
  enabled: true
  reviewInterval: 3
```

默认由 DeepSeek V4 Flash（`high`）执行任务，GPT-6.3 Astra（`low`）按
[全局审查规则](WATCHDOG.md) 监督长任务的进展。审查会将相关对话和工具结果发送给另一家模型提供商。

本机使用默认的 `turn` 模式，每 3 次符合条件的主模型更新审查一次。中间的更新会合并到
下一次审查，不会丢弃。若使用 `WATCHDOG.yml`，审查频率由各顾问条目单独设置，
未指定 `reviewInterval` 的条目默认为 `1`，不继承这里的 `3`。

## 当前生效的指令

Advisor 使用 OMP 19.8.14 内置指令（`packages/coding-agent/src/prompts/advisor/system.md`），
并追加本机 `~/.omp/agent/WATCHDOG.md`。内置指令要点：

- 角色：用户、代码质量和健壮性的倡导者，作为主 Agent 的对等影子观察者
- 帮助优化策略、问题求解和判断；指出更简洁的做法
- 质疑过早宣称“完成”、薄弱的验证和被跳过的推理
- 盯紧用户需求，立即指出方向偏离
- 防止钻牛角尖、过度思考和硬编码边界情况
- 默认只读工具 `read`、`grep`、`glob`；每轮建议 2–3 次工具调用核实，没事就保持沉默
- 每次更新最多 4 条非 `blocker` 建议；不重复主 Agent 已知信息或之前的建议
- 只就具体技术风险或对话中可见的执行失败给建议；泛泛不安、猜测、意图不清时保持沉默
- `nit` 为清理或低风险边界；`concern` 为可能的错误方向或遗漏约束；`blocker` 为继续会
  明显出错、违抗指令、未验证就宣称完成等严重问题

`advise` 工具的内置提示词：

```text
Watched agent: send 1 concrete, terse advice.
Use sparingly; stay silent when nothing matters.
Call to avert likely-wrong or materially wasteful work.
```

## 解决什么问题

主 Agent 在长任务中可能漏掉需求、使用不存在的 API、写出证明不了问题的测试，或者
在错误方向上继续执行。Advisor 是持续工作的第二模型：按审查频率读取主 Agent 的新增
对话，必要时自己打开文件核对，再把简短建议注回主会话；主 Agent 自行权衡是否采纳。

它不同于一次性的代码审查：Advisor 在工作过程中发现问题就能提醒，不必等到结束。

建议按严重程度分级：

- `nit`：清理项或低风险边界情况，安静附在下一条消息中
- `concern`：真实风险、遗漏约束或方向可能错误，会引导主 Agent
- `blocker`：继续做会明显浪费时间或产出坏结果，当前模式允许时可在执行中打断

## 配置项说明

`modelRoles.advisor` 决定使用哪个模型及推理档位。这里显式指定 `:low`；不写档位时
Advisor 默认使用 `medium`。`advisor` 角色未配置时，OMP 会回退到 `slow` 角色或内置
强模型列表。

启用和查看命令：

- 当前会话：`/advisor on`，用 `/advisor status` 查看状态和开销，`/advisor off` 停止
- 单次无界面运行：`omp -p --advisor "..."`
- 所有会话默认启用：`advisor.enabled: true`
- 用命令修改并确认：

```bash
omp config set advisor.enabled true
omp config get advisor.enabled
```

常用调节：

```yaml
advisor:
  enabled: true
  reviewMode: agent-end       # 仅在最终回答后审查一次，默认 turn
  continueSeverity: blocker   # 只有 blocker 才让已结束的 Agent 继续，默认 concern
  immuneTurns: 3              # 打断后 3 轮内 concern 不再打断，blocker 不受限
```

## WATCHDOG 审查重点

OMP 已自带 Advisor 的默认指令，不需要把内置提示词复制到 `WATCHDOG.md`；复制会重复占用
token，且 OMP 升级后容易与新版指令不一致。

`WATCHDOG.md` 只用来补充项目或个人特有的审查重点，例如必须遵守的接口、危险写路径、
验证要求，或明确不希望 Advisor 纠结的事项。它只提供给 Advisor，不占用主 Agent 上下文。

- 用户级：`~/.omp/agent/WATCHDOG.md`
- 项目级：仓库根目录的 `WATCHDOG.md` 或 `.omp/WATCHDOG.md`
- 多顾问名册：`WATCHDOG.yml`

本机的用户级规则见 [WATCHDOG.md](WATCHDOG.md)。在仓库根目录执行以下命令安装或更新
（会覆盖已有的用户级规则）：

```bash
install -Dm644 docs/omp/WATCHDOG.md ~/.omp/agent/WATCHDOG.md
```

在当前会话中依次执行 `/advisor off`、`/advisor on` 重新加载，再用 `/advisor status` 查看状态。

Advisor 会产生独立请求和费用，可通过 `/advisor status` 查看消耗。它默认只有只读工具
（`read`、`grep`、`glob`），能在工作区查证但不会改文件。

## 类似方案

网络上的同类做法通常称为第二模型评审或 rubber-duck reviewer：用一个更便宜或不同视角的
模型检查主模型的工作，减少盲区和幻觉。

- 与一次性代码审查相比，Advisor 持续介入并能中途提醒，而不是只检查最终 diff
- 与普通 subagent 相比，Advisor 是旁路观察者，不建议直接接管任务；它也可以按需只读查文件
- 多顾问场景可以用 `WATCHDOG.yml` 分别担任架构、安全、最终把关等角色，但多数情况一个即可
- 和其他 coding agent 的 reviewer/subagent 模式类似，关键都是**独立视角 + 明确审查重点**

参考：

- [OMP Advisor 官方文档](https://github.com/can1357/oh-my-pi/blob/v19.8.14/site/src/routes/docs/pages/advisor.mdx)
- [Advisor / WATCHDOG 实现说明](https://github.com/can1357/oh-my-pi/blob/main/docs/advisor-watchdog.md)
