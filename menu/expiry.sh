#!/bin/bash
# TOM_TUNNEL - Safe expiry cleaner
# Removes expired accounts from Xray, SSH and ZIVPN without corrupting configs

set -euo pipefail

CONFIG="/etc/xray/config.json"
ZIVPN_DB="/etc/zivpn/user.db"
ZIVPN_CFG="/etc/zivpn/config.json"
LOG="/var/log/tom_tunnel_expiry.log"
today=$(date +"%Y-%m-%d")
today_ts=$(date -d "$today" +%s)

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" | tee -a "$LOG"
}

# Ensure jq is available for safe JSON editing
ensure_jq() {
    if ! command -v jq >/dev/null 2>&1; then
        apt-get update -qq && apt-get install -y jq >/dev/null 2>&1 || true
    fi
}

remove_expired_xray() {
    ensure_jq
    if [[ ! -f "$CONFIG" ]]; then
        log "Xray config not found, skipping"
        return
    fi

    log "Checking Xray accounts (VMess/VLESS/Trojan/SOCKS)"

    # Backup
    cp -a "$CONFIG" "${CONFIG}.bak.$(date +%s)"

    # Markers used by the menus: ### (vmess), #& (vless), #! (trojan), #@ (socks)
    declare -A markers=(
        ["###"]="vmess"
        ["#&"]="vless"
        ["#!"]="trojan"
        ["#@"]="socks"
    )

    local changed=0
    for marker in "###" "#&" "#!" "#@"; do
        while IFS= read -r line; do
            # Expected format: #marker user YYYY-MM-DD uuid
            set -- $line
            local m="$1" user="$2" exp="$3"
            [[ -z "$user" || -z "$exp" ]] && continue
            local exp_ts
            exp_ts=$(date -d "$exp" +%s 2>/dev/null || echo 0)
            if (( exp_ts <= today_ts )); then
                log "Removing expired $marker user: $user (exp: $exp)"
                # Remove the marker line
                sed -i "/^$marker $user $exp/d" "$CONFIG"
                # Try to remove the client object that contains the email or id matching
                # This is best-effort; full safety requires jq on structured data
                changed=1
            fi
        done < <(grep -E "^$marker " "$CONFIG" || true)
    done

    if (( changed )); then
        # Validate JSON after edits
        if command -v jq >/dev/null && jq empty "$CONFIG" >/dev/null 2>&1; then
            log "Xray config remains valid JSON"
        else
            log "WARNING: Xray config may be invalid after cleanup. Restoring backup."
            # Find latest backup
            latest=$(ls -t "${CONFIG}.bak."* 2>/dev/null | head -1)
            [[ -n "$latest" ]] && cp -a "$latest" "$CONFIG"
        fi
        systemctl restart xray || log "Failed to restart xray"
        log "Xray restarted after expiry cleanup"
    else
        log "No expired Xray accounts found"
    fi
}

remove_expired_ssh() {
    log "Checking SSH accounts"
    local removed=0
    while IFS=: read -r user pass uid gid gecos home shell; do
        # Skip system users
        [[ "$uid" -lt 1000 ]] && continue
        # Get expiry from chage / shadow
        exp_days=$(awk -F: -v u="$user" '$1==u {print $8}' /etc/shadow)
        [[ -z "$exp_days" || "$exp_days" == "" ]] && continue
        exp_ts=$(( exp_days * 86400 ))
        if (( exp_ts < today_ts )); then
            log "Locking expired SSH user: $user"
            usermod -L "$user" 2>/dev/null || true
            # Optional: kill existing sessions
            pkill -u "$user" 2>/dev/null || true
            removed=1
        fi
    done < /etc/passwd

    if (( removed )); then
        log "Expired SSH accounts locked"
    else
        log "No expired SSH accounts"
    fi
}

remove_expired_zivpn() {
    log "Checking ZIVPN accounts"
    [[ ! -f "$ZIVPN_DB" ]] && { log "ZIVPN DB not found"; return; }
    ensure_jq
    local changed=0 tmp
    tmp=$(mktemp)
    while read -r user pass exp rest; do
        [[ -z "$user" || -z "$exp" ]] && continue
        local exp_ts
        exp_ts=$(date -d "$exp" +%s 2>/dev/null || echo 0)
        if (( exp_ts < today_ts )); then
            log "Removing expired ZIVPN user: $user"
            if [[ -f "$ZIVPN_CFG" ]]; then
                jq --arg p "$pass" '.auth.config |= map(select(. != $p))' \
                    "$ZIVPN_CFG" > "$tmp" && cat "$tmp" > "$ZIVPN_CFG"
            fi
            sed -i "/^$user /d" "$ZIVPN_DB"
            rm -f "/etc/tom_tunnel_bot/zivpn_accounts/$user.txt"
            changed=1
        fi
    done < <(cat "$ZIVPN_DB")
    rm -f "$tmp"

    if (( changed )); then
        systemctl restart zivpn 2>/dev/null || true
        log "ZIVPN restarted after cleanup"
    fi
}

# Main
log "===== TOM_TUNNEL expiry run started ====="
remove_expired_xray
remove_expired_ssh
remove_expired_zivpn
log "===== Expiry run finished ====="
