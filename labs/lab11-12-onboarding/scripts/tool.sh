#!/usr/bin/env bash
set -euo pipefail
trap 'echo "tool.sh: error on line $LINENO" >&2' ERR

usage() {
    cat << 'USAGE' >&2
Usage: ./tool.sh [disk | users | check <user> | newuser <user> | -h]
  disk            Show disk usage (df -h)
  users           Show currently logged-on users (who)
  check <user>    Show one account and its groups (id)
  newuser <user>  Onboard a new employee (requires sudo)
  -h              Show this help message
USAGE
}

validate_user() {
    local user="${1:-}"
    if [[ -z "$user" ]]; then
        echo "tool.sh: give a user name, for example: tool.sh check dabenova" >&2
        exit 2
    fi
    if [[ ! "$user" =~ ^[a-z][a-z0-9]{2,15}$ ]]; then
        echo "tool.sh: user name must be 3–16 lowercase letters or digits, got '$user'" >&2
        exit 2
    fi
}

do_disk() { df -h; }
do_users() { who; }

do_check() {
    local user="${1:-}"
    validate_user "$user"
    id "$user"
}

do_newuser() {
    local user="${1:-}"
    validate_user "$user"
    if [[ "$EUID" -ne 0 ]]; then
        echo "tool.sh: newuser requires root privileges (run with sudo)." >&2
        exit 1
    fi
    if id "$user" &>/dev/null; then
        echo "tool.sh: account '$user' already exists - nothing changed." >&2
        exit 3
    fi
    getent group staff >/dev/null || groupadd staff
    useradd -m -s /bin/bash -G staff "$user"
    chmod 750 "/home/$user"
    echo "Set initial password for '$user':"
    passwd "$user"
    chage -d 0 "$user"
    echo "tool.sh: account '$user' created in group 'staff' (password change forced at first login)."
}

show_menu() {
    echo "=== Admin Tool (bash) ==="
    echo "1) disk"
    echo "2) users"
    echo "3) check"
    echo "4) newuser"
    read -r -p "Choose an entry [1-4 or name]: " choice
    case "$choice" in
        1|disk)    do_disk ;;
        2|users)   do_users ;;
        3|check)   read -r -p "User name: " u; do_check "$u" ;;
        4|newuser) read -r -p "User name: " u; do_newuser "$u" ;;
        *) echo "tool.sh: '$choice' is not an entry. Use disk, users, check or newuser." >&2; exit 2 ;;
    esac
}

if [[ $# -eq 0 ]]; then
    show_menu
    exit 0
fi

case "$1" in
    -h|--help) usage; exit 0 ;;
    disk)      do_disk ;;
    users)     do_users ;;
    check)     do_check "${2:-}" ;;
    newuser)   do_newuser "${2:-}" ;;
    *) echo "tool.sh: '$1' is not an entry. Use disk, users, check or newuser." >&2; exit 2 ;;
esac
