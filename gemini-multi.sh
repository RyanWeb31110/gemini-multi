#!/bin/bash

# ========================================
# Gemini CLI 多账号管理器（符号链接方案）
# ========================================
#
# 原理：使用符号链接切换 ~/.gemini/ 目录
# 优点：稳定可靠，不依赖 Gemini CLI 的环境变量支持
# ========================================

GEMINI_HOME="$HOME/.gemini-multi"
BACKUP_DIR="$GEMINI_HOME/backup"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

init() {
    echo -e "${BLUE}初始化 Gemini 多账号管理器...${NC}"
    mkdir -p "$GEMINI_HOME/accounts"
    mkdir -p "$BACKUP_DIR"
    echo -e "${GREEN}✓ 初始化完成${NC}"
    echo ""
    echo "账号存储目录: $GEMINI_HOME/accounts/"
    echo ""
}

backup_current() {
    if [ -e "$HOME/.gemini" ]; then
        local backup_name="backup_$(date +%Y%m%d_%H%M%S)"
        mv "$HOME/.gemini" "$BACKUP_DIR/$backup_name"
        echo -e "${YELLOW}已备份当前配置到: $backup_name${NC}"
    fi
}

add() {
    local name=$1
    if [ -z "$name" ]; then
        echo -e "${RED}请指定账号名${NC}"
        echo "用法: g add <账号名>"
        exit 1
    fi

    local acc_dir="$GEMINI_HOME/accounts/$name"

    if [ -d "$acc_dir" ]; then
        echo -e "${YELLOW}账号 '$name' 已存在${NC}"
        echo "如果需要重新认证，请先删除: g remove $name"
        exit 1
    fi

    echo -e "${BLUE}添加账号: $name${NC}"
    echo "配置目录: $acc_dir"
    echo ""

    # 备份当前配置
    backup_current

    # 创建账号目录
    mkdir -p "$acc_dir"

    # 创建符号链接
    ln -sfn "$acc_dir" "$HOME/.gemini"
    echo -e "${GREEN}✓ 已创建符号链接: ~/.gemini → $acc_dir${NC}"

    # 运行 Gemini CLI 进行认证
    echo ""
    echo -e "${CYAN}启动 Gemini CLI 进行认证...${NC}"
    echo "浏览器会打开，请用 Google 账号登录"
    echo ""
    gemini

    if [ $? -eq 0 ]; then
        echo ""
        echo -e "${GREEN}✓ 账号 '$name' 认证成功！${NC}"
    else
        echo ""
        echo -e "${RED}✗ 认证失败或被取消${NC}"
        # 清理
        rm -rf "$acc_dir"
        rm -f "$HOME/.gemini"
        exit 1
    fi
}

use() {
    local name=$1
    if [ -z "$name" ]; then
        echo -e "${RED}请指定账号名${NC}"
        echo "用法: g use <账号名>"
        exit 1
    fi

    local acc_dir="$GEMINI_HOME/accounts/$name"

    if [ ! -d "$acc_dir" ]; then
        echo -e "${RED}账号不存在: $name${NC}"
        echo "可用账号:"
        list
        exit 1
    fi

    # 备份当前配置（如果有）
    if [ -e "$HOME/.gemini" ] && [ "$(readlink "$HOME/.gemini")" != "$acc_dir" ]; then
        backup_current
    fi

    # 切换符号链接
    ln -sfn "$acc_dir" "$HOME/.gemini"

    echo -e "${GREEN}✓ 已切换到账号: $name${NC}"
    echo "配置目录: $acc_dir"
    echo ""
    echo "现在可以运行: gemini \"your prompt\""
}

list() {
    echo -e "${BLUE}已配置的账号:${NC}"
    echo ""

    if [ ! -d "$GEMINI_HOME/accounts" ]; then
        echo "暂无账号，请先添加: g add <账号名>"
        return
    fi

    local current=""
    if [ -L "$HOME/.gemini" ]; then
        current=$(readlink "$HOME/.gemini")
    fi

    local count=0
    for acc_dir in "$GEMINI_HOME/accounts"/*; do
        if [ -d "$acc_dir" ]; then
            local name=$(basename "$acc_dir")
            count=$((count + 1))

            local status="○"
            local status_text="未认证"

            if [ -f "$acc_dir/oauth_creds.json" ]; then
                status="●"
                status_text="已认证"
            fi

            if [ "$acc_dir" = "$current" ]; then
                echo -e "${GREEN}$status $name${NC} ← 当前使用"
            else
                echo "$status $name"
            fi

            echo "    └─ $status_text | $acc_dir"
            echo ""
        fi
    done

    if [ $count -eq 0 ]; then
        echo "暂无账号，请先添加: g add <账号名>"
    fi
}

remove() {
    local name=$1
    if [ -z "$name" ]; then
        echo -e "${RED}请指定账号名${NC}"
        echo "用法: g remove <账号名>"
        exit 1
    fi

    local acc_dir="$GEMINI_HOME/accounts/$name"

    if [ ! -d "$acc_dir" ]; then
        echo -e "${RED}账号不存在: $name${NC}"
        exit 1
    fi

    # 如果当前正在使用，先切换走
    if [ -L "$HOME/.gemini" ] && [ "$(readlink "$HOME/.gemini")" = "$acc_dir" ]; then
        rm -f "$HOME/.gemini"
        echo -e "${YELLOW}已断开当前账号链接${NC}"
    fi

    echo -e "${YELLOW}确定要删除账号 '$name' 吗？这将删除所有本地数据。${NC}"
    echo "目录: $acc_dir"
    read -p "输入 y 确认: " confirm
    if [ "$confirm" = "y" ]; then
        rm -rf "$acc_dir"
        echo -e "${GREEN}✓ 已删除账号: $name${NC}"
    else
        echo "已取消"
    fi
}

current() {
    if [ -L "$HOME/.gemini" ]; then
        local current=$(readlink "$HOME/.gemini")
        local name=$(basename "$current")
        echo -e "${GREEN}当前账号: $name${NC}"
        echo "配置目录: $current"
    else
        echo -e "${YELLOW}未设置当前账号${NC}"
        echo "请先切换: g use <账号名>"
    fi
}

run() {
    local name=$1
    shift
    local args="$@"

    if [ -n "$name" ]; then
        use "$name"
    fi

    if [ ! -L "$HOME/.gemini" ]; then
        echo -e "${YELLOW}未设置当前账号${NC}"
        echo "请先切换: g use <账号名>"
        exit 1
    fi

    gemini $args
}

status() {
    echo -e "${BLUE}Gemini CLI 多账号管理器状态${NC}"
    echo ""

    # 检查链接
    if [ -L "$HOME/.gemini" ]; then
        local target=$(readlink "$HOME/.gemini")
        local name=$(basename "$target")
        echo -e "${GREEN}当前链接:${NC} ~/.gemini → $target"
        echo -e "${GREEN}当前账号:${NC} $name"
    else
        echo -e "${YELLOW}当前无活动链接${NC}"
        echo "可用账号:"
        list
    fi

    echo ""
    echo "账号存储目录: $GEMINI_HOME/accounts/"
    echo "备份目录: $BACKUP_DIR"
}

help() {
    cat << EOF
${BLUE}Gemini CLI 多账号管理器${NC}
${YELLOW}使用符号链接方案，稳定可靠${NC}

用法:
    g <命令> [参数]

命令:
    init                    初始化（首次使用需要）
    add <账号名>            添加新账号（会打开浏览器认证）
    use <账号名>            切换到指定账号
    list                    列出所有账号
    current                 显示当前账号
    remove <账号名>         删除账号
    status                  查看状态
    run [账号名] [命令]     运行 Gemini CLI
    help                    显示此帮助

示例:
    g init                  # 初始化
    g add student1          # 添加第一个学生号
    g add student2          # 添加第二个学生号
    g use student1          # 切换到 student1
    gemini "hello"          # 直接运行

    g add work              # 添加工作账号
    g use work              # 切换到工作账号

快捷用法:
    g student2 "hello"      # 切换到 student2 并运行

原理:
    使用符号链接 ~/.gemini/ 目录
    每个账号有独立的配置目录，互不干扰

目录结构:
    ~/.gemini-multi/
    ├── accounts/
    │   ├── student1/
    │   │   └── oauth_creds.json
    │   └── student2/
    │       └── oauth_creds.json
    └── backup/                  # 自动备份

EOF
}

main() {
    init

    local cmd=$1
    shift 2>/dev/null

    case "$cmd" in
        add)
            add "$1"
            ;;
        use)
            use "$1"
            ;;
        list|ls)
            list
            ;;
        current|cur)
            current
            ;;
        remove|rm|del)
            remove "$1"
            ;;
        run)
            run "$@"
            ;;
        status)
            status
            ;;
        init)
            echo -e "${GREEN}✓ 已初始化${NC}"
            ;;
        help|--help|-h|"")
            help
            ;;
        *)
            # 尝试作为账号名使用
            if [ -d "$GEMINI_HOME/accounts/$cmd" ]; then
                use "$cmd"
                if [ $# -gt 0 ]; then
                    shift
                    gemini "$@"
                fi
            else
                echo -e "${RED}未知命令: $cmd${NC}"
                echo "输入 'g help' 查看帮助"
            fi
            ;;
    esac
}

main "$@"
