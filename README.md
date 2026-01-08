# AI CLI 多账号管理工具集合

同时支持 **Google Gemini CLI** 和 **OpenAI Codex CLI** 的多账号管理。

> 同样的配方，同样的味道。

## 两个工具，一个仓库

| 工具 | 支持的 CLI | 认证方式 |
|------|-----------|----------|
| `gm` | Google Gemini CLI | Google OAuth |
| `codex-multi` | OpenAI Codex CLI | ChatGPT OAuth / API Key |

## Gemini CLI 多账号管理

### 特性

- ✅ **完全原生**：直接使用官方的 Gemini CLI，不依赖任何第三方工具
- ✅ **稳定可靠**：基于符号链接方案，不受 Gemini CLI 版本影响
- ✅ **简单直观**：每个账号有独立的配置目录，互不干扰
- ✅ **一键切换**：支持添加、切换、删除账号

### 安装

```bash
# 下载脚本
curl -o ~/bin/gm https://raw.githubusercontent.com/RyanWeb31110/gemini-multi/main/gemini-multi.sh

# 添加执行权限
chmod +x ~/bin/gm

# 添加到 PATH（如果 ~/bin 不在 PATH 中）
echo 'export PATH="$HOME/bin:$PATH"' >> ~/.zshrc
source ~/.zshrc
```

### 使用方法

```bash
# 初始化
gm init

# 添加账号（会打开浏览器 OAuth 认证）
gm add student1
gm add student2
gm add work

# 切换账号
gm use student1

# 查看所有账号
gm list

# 查看当前账号
gm current

# 删除账号
gm remove student2

# 运行 Gemini CLI
gemini "hello world"
```

### 命令列表

| 命令 | 说明 |
|------|------|
| `gm init` | 初始化多账号管理器 |
| `gm add <账号名>` | 添加新账号 |
| `gm use <账号名>` | 切换到指定账号 |
| `gm list` | 列出所有账号 |
| `gm current` | 查看当前账号 |
| `gm remove <账号名>` | 删除账号 |
| `gm status` | 查看状态 |
| `gm help` | 显示帮助 |

---

## Codex CLI 多账号管理

### 特性

- ✅ **双模式认证**：支持 ChatGPT OAuth 浏览器登录和 API Key 两种方式
- ✅ **完全原生**：直接使用官方的 Codex CLI
- ✅ **自动备份**：每次切换前自动备份当前配置
- ✅ **安全存储**：凭证文件以 600 权限存储

### 安装

```bash
# 下载脚本
curl -o ~/bin/codex-multi https://raw.githubusercontent.com/RyanWeb31110/gemini-multi/main/codex-multi.sh

# 添加执行权限
chmod +x ~/bin/codex-multi

# 添加到 PATH（如果 ~/bin 不在 PATH 中）
echo 'export PATH="$HOME/bin:$PATH"' >> ~/.zshrc
source ~/.zshrc
```

### 使用方法

```bash
# 初始化
codex-multi init

# 添加账号
codex-multi add personal
codex-multi add work

# 添加账号时可以选择认证方式：
#   1) ChatGPT OAuth 登录（浏览器登录）
#   2) 直接输入 API Key

# 切换账号
codex-multi use personal

# 查看所有账号
codex-multi list

# 查看当前账号
codex-multi current

# 删除账号
codex-multi remove work

# 运行 Codex CLI
codex "请帮我写一个 Python 脚本"
```

### 命令列表

| 命令 | 说明 |
|------|------|
| `codex-multi init` | 初始化多账号管理器 |
| `codex-multi add <账号名>` | 添加新账号 |
| `codex-multi use <账号名>` | 切换到指定账号 |
| `codex-multi list` | 列出所有账号 |
| `codex-multi current` | 查看当前账号 |
| `codex-multi remove <账号名>` | 删除账号 |
| `codex-multi status` | 查看状态 |

---

## 工作原理

两个工具都使用**符号链接方案**：

```
~/.gemini-multi/           ~/.codex-multi/
├── accounts/              ├── accounts/
│   ├── student1/          │   ├── personal/
│   │   └── oauth_creds.json  │   ├── auth.json
│   └── work/              │   └── config.toml
└── backup/                └── backup/
```

通过将 `~/.gemini` 或 `~/.codex` 目录符号链接到不同的账号目录，实现账号切换。

每次切换前会自动备份当前配置到 `backup/` 目录。

## 系统要求

- macOS 或 Linux
- 已安装对应的 CLI：
  - Gemini: `npm install -g @google/gemini-cli`
  - Codex: `npm install -g @openai/codex`

## License

MIT
