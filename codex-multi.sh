#!/usr/bin/env bash

set -euo pipefail

# ============================================
# Codex 多账号管理工具 - 基于符号链接方案
# ============================================

VERSION="1.0.0"
CODEX_HOME="${HOME}/.codex"
CODEX_MULTI_HOME="${HOME}/.codex-multi"
SCRIPT_NAME="codex-multi"

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# --------------------------------------------
# 辅助函数
# --------------------------------------------

log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[✓]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[⚠]${NC} $1"
}

log_error() {
    echo -e "${RED}[✗]${NC} $1"
}

print_header() {
    echo ""
    echo "=============================================="
    echo "  Codex 多账号管理工具 v${VERSION}"
    echo "=============================================="
    echo ""
}

print_help() {
    print_header
    echo "用法: ${SCRIPT_NAME} <命令> [参数]"
    echo ""
    echo "命令:"
    echo "  init                初始化多账号管理器"
    echo "  add <账号名>        添加新账号（需要先获取 API Key）"
    echo "  use <账号名>        切换到指定账号"
    echo "  list                列出所有账号"
    echo "  current             查看当前账号"
    echo "  remove <账号名>     删除账号"
    echo "  status              查看状态"
    echo "  help                显示帮助"
    echo ""
    echo "示例:"
    echo "  ${SCRIPT_NAME} init"
    echo "  ${SCRIPT_NAME} add personal"
    echo "  ${SCRIPT_NAME} use work"
    echo "  ${SCRIPT_NAME} list"
}

# --------------------------------------------
# 核心函数
# --------------------------------------------

# 检查并创建必要目录
ensure_directories() {
    if [[ ! -d "${CODEX_MULTI_HOME}" ]]; then
        mkdir -p "${CODEX_MULTI_HOME}/accounts"
        mkdir -p "${CODEX_MULTI_HOME}/backup"
        log_success "创建目录结构: ${CODEX_MULTI_HOME}/"
    fi
}

# 获取当前链接的目标
get_current_target() {
    if [[ -L "${CODEX_HOME}" ]]; then
        readlink "${CODEX_HOME}"
    else
        echo ""
    fi
}

# 从路径提取账号名
get_account_name() {
    local target="$1"
    basename "${target}"
}

# 备份当前配置
backup_current_config() {
    local current_target
    current_target=$(get_current_target)

    if [[ -n "${current_target}" ]]; then
        local timestamp
        timestamp=$(date +%Y%m%d_%H%M%S)
        local backup_dir="${CODEX_MULTI_HOME}/backup/backup_${timestamp}"

        mkdir -p "${backup_dir}"
        cp -r "${CODEX_HOME}/"* "${backup_dir}/" 2>/dev/null || true

        log_info "已备份当前配置到: ${backup_dir}"
    fi
}

# 命令: init
cmd_init() {
    print_header
    log_info "初始化 Codex 多账号管理器..."

    ensure_directories

    # 如果 ~/.codex 已存在且不是符号链接，先备份
    if [[ -d "${CODEX_HOME}" ]] && [[ ! -L "${CODEX_HOME}" ]]; then
        local timestamp
        timestamp=$(date +%Y%m%d_%H%M%S)
        local backup_dir="${CODEX_MULTI_HOME}/backup/original_${timestamp}"
        mkdir -p "${backup_dir}"
        cp -r "${CODEX_HOME}/"* "${backup_dir}/"
        log_info "已备份原始配置到: ${backup_dir}"
    fi

    log_success "初始化完成"
    log_info "账号存储目录: ${CODEX_MULTI_HOME}/accounts/"
    echo ""
    log_info "下一步: 使用 '${SCRIPT_NAME} add <账号名>' 添加账号"
}

# 命令: add
cmd_add() {
    local account_name="${1:-}"

    if [[ -z "${account_name}" ]]; then
        log_error "请指定账号名"
        echo "用法: ${SCRIPT_NAME} add <账号名>"
        exit 1
    fi

    # 账号名只能包含字母、数字、下划线
    if ! [[ "${account_name}" =~ ^[a-zA-Z0-9_]+$ ]]; then
        log_error "账号名只能包含字母、数字和下划线"
        exit 1
    fi

    local account_dir="${CODEX_MULTI_HOME}/accounts/${account_name}"

    if [[ -d "${account_dir}" ]]; then
        log_error "账号 '${account_name}' 已存在"
        exit 1
    fi

    print_header
    log_info "添加账号: ${account_name}"
    echo ""

    # 创建账号目录
    mkdir -p "${account_dir}"

    echo "请选择认证方式:"
    echo "  1) ChatGPT OAuth 登录（浏览器登录）"
    echo "  2) 直接输入 API Key"
    echo ""
    echo -n "请选择 (1/2): "
    read -r auth_method

    if [[ "${auth_method}" == "1" ]]; then
        # OAuth 登录方式
        log_info "启动 ChatGPT OAuth 登录..."
        echo ""
        log_info "浏览器会打开，请用 ChatGPT 账号登录"
        echo ""

        # 临时切换到账号目录进行登录
        local temp_link="${CODEX_MULTI_HOME}/accounts/temp_link"
        if [[ -L "${temp_link}" ]]; then
            rm "${temp_link}"
        fi
        ln -s "${account_dir}" "${temp_link}"

        # 使用临时符号链接运行 codex login
        CODEX_HOME="${CODEX_MULTI_HOME}/accounts/temp_link" codex login

        # 登录成功后，auth.json 会在 temp_link 目录（即 account_dir）
        if [[ -f "${account_dir}/auth.json" ]]; then
            chmod 600 "${account_dir}/auth.json"
            rm -f "${temp_link}"
            log_success "账号 '${account_name}' OAuth 认证成功!"
        else
            rm -f "${temp_link}"
            rm -rf "${account_dir}"
            log_error "认证失败，未找到凭证文件"
            exit 1
        fi
    else
        # API Key 登录方式
        echo ""
        echo "请输入 OpenAI API Key (sk-...):"
        read -r api_key

        if [[ -z "${api_key}" ]]; then
            log_error "API Key 不能为空"
            rm -rf "${account_dir}"
            exit 1
        fi

        if [[ ! "${api_key}" =~ ^sk- ]]; then
            log_warning "API Key 格式可能不正确（应该以 sk- 开头）"
            echo "确认继续? (y/n)"
            read -r confirm
            if [[ "${confirm}" != "y" ]]; then
                rm -rf "${account_dir}"
                exit 1
            fi
        fi

        # 创建认证文件
        cat > "${account_dir}/auth.json" << EOF
{
  "api_key": "${api_key}"
}
EOF

        chmod 600 "${account_dir}/auth.json"
        log_success "账号 '${account_name}' 添加成功!"
    fi

    log_info "配置目录: ${account_dir}"
    echo ""
    log_info "使用 '${SCRIPT_NAME} use ${account_name}' 切换到该账号"
}

# 命令: use
cmd_use() {
    local account_name="${1:-}"

    if [[ -z "${account_name}" ]]; then
        log_error "请指定账号名"
        echo "用法: ${SCRIPT_NAME} use <账号名>"
        exit 1
    fi

    local account_dir="${CODEX_MULTI_HOME}/accounts/${account_name}"

    if [[ ! -d "${account_dir}" ]]; then
        log_error "账号 '${account_name}' 不存在"
        echo "使用 '${SCRIPT_NAME} list' 查看已添加的账号"
        exit 1
    fi

    print_header
    log_info "切换到账号: ${account_name}"

    # 备份当前配置（如果有）
    backup_current_config

    # 如果 ~/.codex 是符号链接，先删除
    if [[ -L "${CODEX_HOME}" ]]; then
        rm "${CODEX_HOME}"
    elif [[ -d "${CODEX_HOME}" ]]; then
        mv "${CODEX_HOME}" "${CODEX_MULTI_HOME}/backup/temp_$$"
        log_info "已移动原始配置到备份目录"
    fi

    # 创建符号链接
    ln -s "${account_dir}" "${CODEX_HOME}"

    log_success "已切换到账号: ${account_name}"
    log_info "配置目录: ${account_dir}"
    echo ""
    log_info "运行 'codex' 开始使用"
}

# 命令: list
cmd_list() {
    print_header
    log_info "已配置的账号:"

    local current_target
    current_target=$(get_current_target)
    local current_account=""
    if [[ -n "${current_target}" ]]; then
        current_account=$(get_account_name "${current_target}")
    fi

    echo ""

    if [[ ! -d "${CODEX_MULTI_HOME}/accounts" ]]; then
        log_warning "暂无已配置的账号"
        echo ""
        return
    fi

    local has_account=false
    for account_dir in "${CODEX_MULTI_HOME}/accounts/"*/; do
        if [[ -d "${account_dir}" ]]; then
            has_account=true
            local account_name
            account_name=$(basename "${account_dir}")

            if [[ "${account_name}" == "${current_account}" ]]; then
                echo -e "  ${GREEN}●${NC} ${account_name} ← 当前使用"
            else
                echo -e "  ○ ${account_name}"
            fi

            # 检查是否有认证文件
            if [[ -f "${account_dir}/auth.json" ]]; then
                echo -e "      └─ 已配置 | ${account_dir}"
            else
                echo -e "      └─ 未认证 | ${account_dir}"
            fi
        fi
    done

    if [[ "${has_account}" == false ]]; then
        log_warning "暂无已配置的账号"
    fi

    echo ""
}

# 命令: current
cmd_current() {
    print_header
    log_info "当前账号信息:"

    local current_target
    current_target=$(get_current_target)

    if [[ -z "${current_target}" ]]; then
        log_warning "当前未设置任何账号"
        echo ""
        log_info "使用 '${SCRIPT_NAME} init' 初始化，然后 '${SCRIPT_NAME} add <账号名>' 添加账号"
    else
        local account_name
        account_name=$(get_account_name "${current_target}")
        echo ""
        echo -e "  当前账号: ${GREEN}${account_name}${NC}"
        echo -e "  配置目录: ${current_target}"
        echo ""

        # 显示 API Key 前几位
        local auth_file="${current_target}/auth.json"
        if [[ -f "${auth_file}" ]]; then
            local api_key
            api_key=$(grep -o '"api_key"[[:space:]]*:[[:space:]]*"[^"]*"' "${auth_file}" 2>/dev/null | sed 's/.*"\(sk-[^"]*\)".*/\1/' | head -c 8)
            if [[ -n "${api_key}" ]]; then
                echo -e "  API Key: ${api_key}..."
            fi
        fi
    fi
    echo ""
}

# 命令: remove
cmd_remove() {
    local account_name="${1:-}"

    if [[ -z "${account_name}" ]]; then
        log_error "请指定账号名"
        echo "用法: ${SCRIPT_NAME} remove <账号名>"
        exit 1
    fi

    local account_dir="${CODEX_MULTI_HOME}/accounts/${account_name}"

    if [[ ! -d "${account_dir}" ]]; then
        log_error "账号 '${account_name}' 不存在"
        exit 1
    fi

    local current_target
    current_target=$(get_current_target)
    local current_account=""
    if [[ -n "${current_target}" ]]; then
        current_account=$(get_account_name "${current_target}")
    fi

    print_header
    log_warning "确定要删除账号 '${account_name}' 吗？这将删除所有本地数据。"
    echo ""

    # 如果是当前账号，给出警告
    if [[ "${account_name}" == "${current_account}" ]]; then
        log_warning "这是当前使用的账号，删除后会自动切换到无账号状态"
    fi

    echo "输入 '${account_name}' 确认删除: "
    read -r confirm

    if [[ "${confirm}" != "${account_name}" ]]; then
        log_info "取消删除"
        exit 0
    fi

    # 如果是当前账号，先移除符号链接
    if [[ "${account_name}" == "${current_account}" ]]; then
        if [[ -L "${CODEX_HOME}" ]]; then
            rm "${CODEX_HOME}"
        fi
    fi

    # 删除账号目录
    rm -rf "${account_dir}"

    log_success "已删除账号: ${account_name}"
}

# 命令: status
cmd_status() {
    print_header
    log_info "Codex 多账号状态"

    echo ""
    echo "目录信息:"
    echo "  主配置目录: ${CODEX_HOME}"
    echo "  多账号目录: ${CODEX_MULTI_HOME}"
    echo "  备份目录:   ${CODEX_MULTI_HOME}/backup/"
    echo ""

    local current_target
    current_target=$(get_current_target)

    if [[ -n "${current_target}" ]]; then
        local account_name
        account_name=$(get_account_name "${current_target}")
        echo -e "  当前账号: ${GREEN}${account_name}${NC}"
        echo -e "  链接目标: ${current_target}"
    else
        echo -e "  当前账号: ${RED}未设置${NC}"
    fi

    echo ""
    echo "账号数量:"
    local count=0
    if [[ -d "${CODEX_MULTI_HOME}/accounts" ]]; then
        for account_dir in "${CODEX_MULTI_HOME}/accounts/"*/; do
            if [[ -d "${account_dir}" ]]; then
                ((count++))
            fi
        done
    fi
    echo "  已配置: ${count} 个账号"
    echo ""

    echo "备份数量:"
    local backup_count=0
    if [[ -d "${CODEX_MULTI_HOME}/backup" ]]; then
        for backup_dir in "${CODEX_MULTI_HOME}/backup/"*/; do
            if [[ -d "${backup_dir}" ]]; then
                ((backup_count++))
            fi
        done
    fi
    echo "  备份目录: ${backup_count} 个"
}

# --------------------------------------------
# 主程序入口
# --------------------------------------------

main() {
    local command="${1:-}"

    case "${command}" in
        init)
            cmd_init
            ;;
        add)
            cmd_add "${2:-}"
            ;;
        use)
            cmd_use "${2:-}"
            ;;
        list)
            cmd_list
            ;;
        current)
            cmd_current
            ;;
        remove|rm)
            cmd_remove "${2:-}"
            ;;
        status)
            cmd_status
            ;;
        help|--help|-h)
            print_help
            ;;
        "")
            print_help
            ;;
        *)
            log_error "未知命令: ${command}"
            echo "使用 '${SCRIPT_NAME} help' 查看帮助"
            exit 1
            ;;
    esac
}

main "$@"
