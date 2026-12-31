# OMP（Oh My Pi）

[Advisor 配置与用法](omp-advisor.md) · [全局审查规则](WATCHDOG.md)

## Auto Thinking

`auto` 为每次请求选择当前模型的推理强度，主模型保持不变。
OMP 通过 `judge` 角色评估问题有多难，主要看解法是否明确。
例如，批量重命名上百个变量可能只需低强度，排查偶发死锁则需要更深入的推理。

本机 OMP 19.8.6 的 41 次分类记录都使用了 DeepSeek V4 Flash，每次只输出 1 个 token。
同一个模型分两次调用：

1. **判断难度**。OMP 将内部的 `disableReasoning: true` 转为 DeepSeek API 的
   `"thinking": {"type": "disabled"}`，关闭思考并直接返回分类结果。
2. **执行任务**。OMP 根据分类结果、模型支持的档位和自动推理上限选择强度。
   Flash 开启思考后支持 `low`、`high`、`max` 三档，`low` 仍然会思考。

分类超时（4 秒）或失败时，OMP 沿用上次的推理强度，首次分类则使用预设档位。

参考 [OMP 分类器源码](https://github.com/can1357/oh-my-pi/blob/v19.8.6/packages/coding-agent/src/auto-thinking/classifier.ts)
和 [DeepSeek 思考模式](https://api-docs.deepseek.com/guides/thinking_mode/)。

## 外部编辑器

OMP 的 `Ctrl+G`（编辑输入草稿）和 `Alt+G` / `/local`（编辑会话 `local://` 文件）使用
`VISUAL` / `EDITOR` 环境变量。在 `~/.zshrc` 中设置：

```zsh
export VISUAL=vim
export EDITOR=vim
```
