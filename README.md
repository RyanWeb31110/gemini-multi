# Gemini Multi-Account Manager

一个简单、稳定、可靠的 Gemini CLI 多账号管理工具。

## 特性

- ✅ **完全原生**：直接使用官方的 Gemini CLI，不依赖任何第三方工具
- ✅ **稳定可靠**：基于符号链接方案，不受 Gemini CLI 版本影响
- ✅ **简单直观**：每个账号有独立的配置目录，互不干扰
- ✅ **一键切换**：支持添加、切换、删除账号

## 安装

```bash
# 下载脚本
curl -o ~/bin/gm https://raw.githubusercontent.com/RyanWeb31110/gemini-multi/main/gemini-multi.sh

# 添加执行权限
chmod +x ~/bin/gm

# 添加到 PATH（如果 ~/bin 不在 PATH 中）
echo 'export PATH="$HOME/bin:$PATH"' >> ~/.zshrc
source ~/.zshrc
```

## 使用方法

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

## 命令列表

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

## 工作原理

```
~/.gemini-multi/
├── accounts/               # 账号存储目录
│   ├── student1/          # 第一个账号
│   │   └── oauth_creds.json
│   ├── student2/          # 第二个账号
│   │   └── oauth_creds.json
│   └── work/              # 工作账号
│       └── oauth_creds.json
└── backup/                 # 切换时的自动备份
```

脚本通过符号链接 `~/.gemini` 目录来实现账号切换，每次切换前会自动备份当前配置。

## 系统要求

- macOS 或 Linux
- 已安装 Gemini CLI (`npm install -g @google/gemini-cli`)

## License

MIT
