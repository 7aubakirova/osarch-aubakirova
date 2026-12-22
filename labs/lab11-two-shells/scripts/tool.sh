#!/usr/bin/env bash
set -euo pipefail
trap 'echo "error: line $LINENO: $BASH_COMMAND failed" >&2' ERR

show_disk() {
    df -h
}

show_largest() {
    local target="${1:-.}"
    if [[ ! -d "$target" ]]; then
        echo "error: directory '$target' does not exist. Provide a valid folder path." >&2
        exit 2
    fi
    find "$target" -type f -exec du -h {} + 2>/dev/null | sort -rh | head -n 10
}

show_log() {
    journalctl -n 20 --no-pager
}

show_users() {
    who
}

show_menu() {
    echo "=== System Admin Tool (bash) ==="
    echo "1) disk    - Show disk usage"
    echo "2) largest - Show 10 largest files under a path"
    echo "3) log     - Show last 20 log entries"
    echo "4) users   - Show currently logged-on users"
    read -r -p "Choose an entry [1-4 or name]: " choice
    if [[ "$choice" == "2" || "$choice" == "largest" ]]; then
        read -r -p "Enter directory path [default: .]: " path_input
        run_action "$choice" "${path_input:-.}"
    else
        run_action "$choice"
    fi
}

run_action() {
    local action="$1"
    local path="${2:-.}"
    case "$action" in
        1|disk)    show_disk ;;
        2|largest) show_largest "$path" ;;
        3|log)     show_log ;;
        4|users)   show_users ;;
        *)
            echo "error: unknown entry '$action'. Use: 1|disk, 2|largest [path], 3|log, or 4|users." >&2
            exit 2
            ;;
    esac
}

if [[ $# -eq 0 ]]; then
    show_menu
elif [[ $# -eq 1 ]]; then
    run_action "$1"
elif [[ $# -eq 2 ]]; then
    run_action "$1" "$2"
else
    echo "error: too many arguments. Usage: $0 [disk|largest [path]|log|users]" >&2
    exit 2
fi
