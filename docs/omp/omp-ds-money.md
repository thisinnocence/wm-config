# omp 状态栏显示 DeepSeek 人民币余额

## 目标

在 omp 底部状态栏显示 DeepSeek API 余额，要求：

- 显示人民币（CNY，`¥`）
- 兼容当前 omp（19.8.14）
- 复用已有 DeepSeek 凭据，无需重复配置密钥

## 插件选择

搜索 omp 包目录、npm 与 GitHub 后：

- `@hk_net/pi-usage-bars`（约 5985 次/月，8★）：omp 安装校验失败（依赖旧 `@earendil-works/pi-tui`）
- `@alexanderfortin/pi-deepseek-usage`（约 4648 次/月，7★）：Pi 专用，优先显示 USD
- `pi-deepseek-balance`（约 1499 次/月）：依赖 Pi 专用 `ctx.model` / `model_select`，omp 上不会激活
- `omp-folio`（约 568 次/月）：omp 安装校验失败
- `omp-spend-bar`：仅显示 USD，不满足人民币需求

最终选用 **`0xlic/omp-custom-statusline`**：原生 omp 插件，支持 CNY，直接请求 `GET https://api.deepseek.com/user/balance`，凭据通过 `omp token deepseek` 读取。

## 安装与配置

```bash
omp plugin install github:0xlic/omp-custom-statusline
omp config set statusLine.rightSegments '["status","session_name","token_total","token_rate"]'
omp config set statusLine.showHookStatus false
```

重启 omp 生效。

插件通过 `ui.setStatus` 写状态文本，因此状态栏需包含 `status` 段；关闭 `showHookStatus` 避免在输入框下方重复显示。

## 验证

- `omp plugin doctor --load-extensions`：无错误
- 重启后状态栏显示：

```text
📁 tmp · ¥59.18
```

- 余额随消费自动刷新（验证时由 ¥59.23 变为 ¥59.18）
