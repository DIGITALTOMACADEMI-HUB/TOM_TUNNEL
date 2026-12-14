#!/bin/bash
# TOM_TUNNEL SSH/WS MENU with real-time quotas and login limits
# All text in English. Menu is a loop (no recursive calls).

export LC_ALL=C
export LANG=C

LN='\033[34m'
BG='\033[44m'
NC='\033[0m'
GR='\033[32m'
RD='\033[31m'

DOMAIN=$(cat /etc/xray/domain 2>/dev/null || echo "unknown")
PUB=$(cat /etc/slowdns/server.pub 2>/dev/null || echo "unknown")
DNS=$(cat /etc/slowdns/nsdomain 2>/dev/null || echo "unknown")
MYIP=$(wget -qO- ipv4.icanhazip.com 2>/dev/null || hostname -I | awk '{print $1}')

DB_DIR="/etc/tom_tunnel/ssh_db"
USAGE_FILE="/var/lib/tom-quota/usage.json"
mkdir -p "$DB_DIR" /var/lib/tom-quota

# Helper: check if tom-quota service is running
check_quota_service() {
    if ! systemctl is-active --quiet tom-quota.service 2>/dev/null; then
        echo -e "${RD}  [WARNING] tom-quota service is not running. Quotas and login limits are not enforced.${NC}"
        echo -e "${RD}  Start it with: systemctl start tom-quota${NC}"
        echo ""
    fi
}

# Get real listening ports for display
get_ports() {
    local service="$1"
    ss -tlnp 2>/dev/null | grep -E "$service" | awk '{print $4}' | sed 's/.*://' | sort -u | tr '\n' ',' | sed 's/,$//'
}

get_udp_ports() {
    local service="$1"
    ss -ulnp 2>/dev/null | grep -E "$service" | awk '{print $4}' | sed 's/.*://' | sort -u | tr '\n' ',' | sed 's/,$//'
}

show_account_details() {
    local Login="$1" Pass="$2" Quotas="$3" LoginLimit="$4" exp="$5"
    clear
    echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
    echo -e "${LN}┃${NC} ${BG}               SSH ACCOUNT DETAILS                ${NC} ${LN}┃${NC}"
    echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
    echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
    echo -e "${LN}┃${NC} Username    : $Login"
    echo -e "${LN}┃${NC} Password    : $Pass"
    echo -e "${LN}┃${NC} Quotas      : ${Quotas:-Unlimited}"
    echo -e "${LN}┃${NC} Login       : ${LoginLimit:-Unlimited}"
    echo -e "${LN}┃${NC} Expiry Date : $exp"
    echo -e "${LN}┃${NC} Host/IP     : $MYIP"
    echo -e "${LN}┃${NC} Domain      : $DOMAIN"
    echo -e "${LN}┃${NC} NS Domain   : $DNS"
    echo -e "${LN}●━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━●${NC}"

    # Real ports
    local ssh_ports=$(get_ports "sshd")
    local drop_ports=$(get_ports "dropbear")
    local stun_ports=$(get_ports "stunnel")
    local nginx_ports=$(get_ports "nginx")
    local udpgw_ports=$(get_udp_ports "badvpn-udpgw|udpgw")
    local squid_ports=$(get_ports "squid")
    local ovpn_ports=$(get_ports "openvpn")
    local slow_ports=$(get_udp_ports "dnstt|slowdns")
    local udpc_ports=$(get_udp_ports "udp-custom")

    echo -e "${LN}┃${NC} OpenSSH      : ${ssh_ports:-22 (default)}"
    echo -e "${LN}┃${NC} Dropbear     : ${drop_ports:-109,143 (configured)}"
    echo -e "${LN}┃${NC} Stunnel      : ${stun_ports:-447,777 (configured)}"
    echo -e "${LN}┃${NC} WS NTLS      : ${nginx_ports:-80,8880 (configured)}"
    echo -e "${LN}┃${NC} WS TLS       : ${nginx_ports:-443 (configured)}"
    echo -e "${LN}┃${NC} UDPGW        : ${udpgw_ports:-7100-7900 (configured)}"
    echo -e "${LN}┃${NC} Squid        : ${squid_ports:-3128}"
    echo -e "${LN}┃${NC} OpenVPN      : ${ovpn_ports:-TCP 1194, SSL 2200, OHP 8000}"
    echo -e "${LN}┃${NC} Slow DNS     : ${slow_ports:-22,53,5300,80,443}"
    echo -e "${LN}●━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━●${NC}"
    echo -e "${LN}┃${NC} UDP Custom"
    echo -e "${LN}┃${NC} $DOMAIN:1-65535@$Login:$Pass"
    if [[ -z "$udpc_ports" ]]; then
        echo -e "${LN}┃${NC} ${RD}(Note: UDP-Custom traffic cannot be attributed to accounts; quota not enforced for pure UDP-Custom)${NC}"
    fi
    echo -e "${LN}●━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━●${NC}"
    echo -e "${LN}┃${NC} Slow DNS"
    echo -e "${LN}┃${NC} PUB : $PUB"
    echo -e "${LN}●━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━●${NC}"
    echo -e "${LN}┃${NC} OpenVPN File"
    echo -e "${LN}┃${NC} Download     : https://$DOMAIN:2081"
    echo -e "${LN}●━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━●${NC}"
    echo -e "${LN}┃${NC} Payload"
    echo -e "${LN}┃${NC} GET / HTTP/1.1[crlf]Host: $DOMAIN[crlf]Upgrade: websocket[crlf][crlf]"
    echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
    echo -e "${LN}●━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━●${NC}"
    echo ""
    read -n 1 -s -r -p "  Press any key to return to the menu..."
}

create_ssh_account() {
    clear
    echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
    echo -e "${LN}┃${NC} ${BG}                CREATE SSH ACCOUNT                ${NC} ${LN}┃${NC}"
    echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
    echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"

    # Username
    read -p "┃  Enter Username          : " Login
    if [[ -z "$Login" || ! "$Login" =~ ^[A-Za-z0-9._-]{1,32}$ ]]; then
        echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
        echo -e ""
        echo -e "${RD}  [ERROR] Invalid username (A-Za-z0-9._- max 32 chars, not empty)${NC}"
        echo -e ""
        read -n 1 -s -r -p "  Press any key to try again..."
        return
    fi
    if id "$Login" &>/dev/null; then
        echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
        echo -e ""
        echo -e "${RD}  [ERROR] Username '$Login' already exists!${NC}"
        echo -e ""
        read -n 1 -s -r -p "  Press any key to try again..."
        return
    fi

    # Password
    read -p "┃  Enter Password          : " Pass
    if [[ -z "$Pass" ]]; then
        echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
        echo -e ""
        echo -e "${RD}  [ERROR] Password cannot be empty!${NC}"
        echo -e ""
        read -n 1 -s -r -p "  Press any key to try again..."
        return
    fi

    # Days
    read -p "┃  Account Validity (days) : " DaysActive
    if [[ -z "$DaysActive" || ! "$DaysActive" =~ ^[0-9]+$ ]]; then
        echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
        echo -e ""
        echo -e "${RD}  [ERROR] Validity must be a positive number of days!${NC}"
        echo -e ""
        read -n 1 -s -r -p "  Press any key to try again..."
        return
    fi

    # Quota GB
    read -p "┃  Quotas (GB, 0=unlimited): " QuotaGB
    if [[ -z "$QuotaGB" || ! "$QuotaGB" =~ ^[0-9]+(\.[0-9]+)?$ ]]; then
        echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
        echo -e ""
        echo -e "${RD}  [ERROR] Quota must be a number (0 = unlimited)!${NC}"
        echo -e ""
        read -n 1 -s -r -p "  Press any key to try again..."
        return
    fi

    # Login limit
    read -p "┃  Login (max connections) : " MaxLogin
    if [[ -z "$MaxLogin" || ! "$MaxLogin" =~ ^[0-9]+$ ]]; then
        echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
        echo -e ""
        echo -e "${RD}  [ERROR] Login limit must be a number (0 = unlimited)!${NC}"
        echo -e ""
        read -n 1 -s -r -p "  Press any key to try again..."
        return
    fi

    echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"

    # Create user
    local exp_date
    exp_date=$(date -d "$DaysActive days" +"%Y-%m-%d")
    useradd -e "$exp_date" -s /bin/false -M "$Login" 2>/dev/null
    if [[ $? -ne 0 ]]; then
        echo -e "${RD}  [ERROR] Failed to create user!${NC}"
        read -n 1 -s -r -p "  Press any key..."
        return
    fi

    # Password via chpasswd
    echo "$Login:$Pass" | chpasswd 2>/dev/null

    # Write conf
    local created
    created=$(date +"%Y-%m-%d %H:%M:%S")
    cat > "$DB_DIR/$Login.conf" <<EOF
quota_gb=$QuotaGB
max_login=$MaxLogin
created=$created
EOF

    # Display expiry in friendly format
    local exp_display
    exp_display=$(date -d "$exp_date" '+%b %d, %Y')

    local quota_disp="Unlimited"
    [[ "$QuotaGB" != "0" ]] && quota_disp="${QuotaGB} GB"
    local login_disp="Unlimited"
    [[ "$MaxLogin" != "0" ]] && login_disp="$MaxLogin"

    show_account_details "$Login" "$Pass" "$quota_disp" "$login_disp" "$exp_display"
}

renew_ssh_account() {
    clear
    echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
    echo -e "${LN}┃${NC} ${BG}               RENEW SSH ACCOUNT                 ${NC} ${LN}┃${NC}"
    echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
    echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
    echo -e "${LN}┃${NC}  Existing SSH Accounts (Username — Expiry)"
    echo -e "${LN}●━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━●${NC}"
    while IFS=: read -r user _ uid _ _ _ shell; do
        if [[ $uid -ge 1000 && "$shell" == "/bin/false" && "$user" != "nobody" ]]; then
            local exp
            exp=$(chage -l "$user" 2>/dev/null | grep "Account expires" | awk -F": " '{print $2}')
            printf "${LN}┃${NC} • %-15s %s\n" "$user" "$exp"
        fi
    done < /etc/passwd
    echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
    echo -e "${LN}●━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━●${NC}"
    echo ""
    read -p "  Enter Username : " User
    if [[ -z "$User" ]]; then
        echo -e "${RD}  [ERROR] Username cannot be empty!${NC}"
        read -n 1 -s -r -p "  Press any key..."
        return
    fi
    if ! id "$User" &>/dev/null || ! grep -q "^$User:" /etc/passwd; then
        echo -e "${RD}  [ERROR] Username '$User' does not exist!${NC}"
        read -n 1 -s -r -p "  Press any key..."
        return
    fi

    # Load current
    local cur_quota="0" cur_login="0" cur_exp
    if [[ -f "$DB_DIR/$User.conf" ]]; then
        cur_quota=$(grep '^quota_gb=' "$DB_DIR/$User.conf" | cut -d= -f2)
        cur_login=$(grep '^max_login=' "$DB_DIR/$User.conf" | cut -d= -f2)
    fi
    cur_exp=$(chage -l "$User" | grep "Account expires" | awk -F": " '{print $2}')

    clear
    echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
    echo -e "${LN}┃${NC} ${BG}               RENEW SSH ACCOUNT                 ${NC} ${LN}┃${NC}"
    echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
    echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
    echo -e "${LN}┃${NC} Current: Days from now, Quota=${cur_quota:-0} GB, Login=${cur_login:-0}"
    read -p "┃  Account Validity (days) : " Days
    read -p "┃  Quotas (GB, 0=unlimited): " QuotaGB
    read -p "┃  Login (max connections) : " MaxLogin
    echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"

    # Validate and default to current if empty
    [[ -z "$Days" || ! "$Days" =~ ^[0-9]+$ ]] && Days=0
    [[ -z "$QuotaGB" || ! "$QuotaGB" =~ ^[0-9.]+$ ]] && QuotaGB="$cur_quota"
    [[ -z "$MaxLogin" || ! "$MaxLogin" =~ ^[0-9]+$ ]] && MaxLogin="$cur_login"

    # Extend from max(today, current expiry)
    local now_ts cur_ts base_ts new_exp
    now_ts=$(date +%s)
    if [[ "$cur_exp" == "never" ]]; then
        base_ts=$now_ts
    else
        cur_ts=$(date -d "$cur_exp" +%s 2>/dev/null || echo "$now_ts")
        base_ts=$(( cur_ts > now_ts ? cur_ts : now_ts ))
    fi
    new_exp=$(date -d "@$((base_ts + Days * 86400))" +"%Y-%m-%d")

    # Unlock, update expiry, reset usage, update conf
    usermod -U "$User" 2>/dev/null
    usermod -e "$new_exp" "$User" 2>/dev/null
    # Reset counter
    if [[ -f "$USAGE_FILE" ]]; then
        python3 -c "
import json, sys
p='$USAGE_FILE'
try:
    d=json.load(open(p))
    d.pop('$User', None)
    json.dump(d, open(p,'w'))
except: pass
" 2>/dev/null || true
    fi
    cat > "$DB_DIR/$User.conf" <<EOF
quota_gb=$QuotaGB
max_login=$MaxLogin
created=$(date +"%Y-%m-%d %H:%M:%S")
EOF

    local exp_display
    exp_display=$(date -d "$new_exp" '+%b %d, %Y')
    echo ""
    echo -e "${GR}  Account [$User] renewed successfully.${NC}"
    echo -e "  New expiry: $exp_display"
    echo -e "  Quota: ${QuotaGB} GB, Login: ${MaxLogin}"
    echo ""
    read -n 1 -s -r -p "  Press any key to return to the menu..."
}

delete_ssh_account() {
    clear
    echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
    echo -e "${LN}┃${NC} ${BG}              DELETE SSH ACCOUNT                ${NC} ${LN}┃${NC}"
    echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
    echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
    echo -e "${LN}┃${NC}  Existing SSH Accounts (Username — Expiry)"
    echo -e "${LN}●━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━●${NC}"
    while IFS=: read -r user _ uid _ _ _ shell; do
        if [[ $uid -ge 1000 && "$shell" == "/bin/false" && "$user" != "nobody" ]]; then
            local exp
            exp=$(chage -l "$user" 2>/dev/null | grep "Account expires" | awk -F": " '{print $2}')
            printf "${LN}┃${NC} • %-15s %s\n" "$user" "$exp"
        fi
    done < /etc/passwd
    echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
    echo ""
    read -p "  Enter Username : " User
    if [[ -z "$User" ]]; then
        echo -e "${RD}  [ERROR] Username cannot be empty!${NC}"
        read -n 1 -s -r -p "  Press any key..."
        return
    fi
    if ! id "$User" &>/dev/null; then
        echo -e "${RD}  [ERROR] Username '$User' does not exist!${NC}"
        read -n 1 -s -r -p "  Press any key..."
        return
    fi
    # Only tunnel accounts
    local shell
    shell=$(getent passwd "$User" | cut -d: -f7)
    if [[ "$shell" != "/bin/false" ]]; then
        echo -e "${RD}  [ERROR] Not a tunnel account!${NC}"
        read -n 1 -s -r -p "  Press any key..."
        return
    fi

    pkill -u "$User" 2>/dev/null
    userdel -r "$User" 2>/dev/null
    rm -f "$DB_DIR/$User.conf"
    # Remove usage
    if [[ -f "$USAGE_FILE" ]]; then
        python3 -c "
import json
p='$USAGE_FILE'
try:
    d=json.load(open(p))
    d.pop('$User', None)
    json.dump(d, open(p,'w'))
except: pass
" 2>/dev/null || true
    fi

    clear
    echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
    echo -e "${LN}┃${NC} ${BG}              DELETE SSH ACCOUNT                ${NC} ${LN}┃${NC}"
    echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
    echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
    echo -e "${LN}┃${NC} Username     : $User"
    echo -e "${LN}┃${NC} Status       : ${GR}Deleted Successfully${NC}"
    echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
    echo ""
    read -n 1 -s -r -p "  Press any key to return to the menu..."
}

list_ssh_members() {
    clear
    check_quota_service
    echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
    echo -e "${LN}┃${NC} ${BG}                    SSH MEMBER LIST                       ${NC} ${LN}┃${NC}"
    echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
    echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
    echo -e "${LN}┃${NC} USERNAME        EXP DATE         STATUS      QUOTA    LOGIN"
    echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
    echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"

    local count=0
    while IFS=: read -r user _ uid _ _ _ shell; do
        if [[ $uid -ge 1000 && "$shell" == "/bin/false" && "$user" != "nobody" ]]; then
            local exp status quota_disp login_disp
            exp=$(chage -l "$user" 2>/dev/null | grep "Account expires" | awk -F": " '{print $2}')
            status=$(passwd -S "$user" 2>/dev/null | awk '{print $2}')
            if [[ -f "$DB_DIR/$user.conf" ]]; then
                local qg ml
                qg=$(grep '^quota_gb=' "$DB_DIR/$user.conf" | cut -d= -f2)
                ml=$(grep '^max_login=' "$DB_DIR/$user.conf" | cut -d= -f2)
                quota_disp=$([[ "$qg" == "0" || -z "$qg" ]] && echo "Unlimited" || echo "${qg} GB")
                login_disp=$([[ "$ml" == "0" || -z "$ml" ]] && echo "Unlimited" || echo "${ml} IP")
            else
                quota_disp="Unlimited"
                login_disp="Unlimited"
            fi
            local st_color="${GR}UNLOCKED${NC}"
            [[ "$status" == "L" ]] && st_color="${RD}LOCKED${NC}"
            printf "  %-15s %-15s %-10s %-8s %s\n" "$user" "$exp" "$st_color" "$quota_disp" "$login_disp"
            ((count++))
        fi
    done < /etc/passwd

    echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
    echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
    echo -e "${LN}┃${NC} Total Accounts : $count user(s)"
    echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
    echo -e "${LN}●━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━●${NC}"
    echo ""
    read -n 1 -s -r -p " Press any key to return to the menu..."
}

active_ssh_logins() {
    clear
    check_quota_service
    echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
    echo -e "${LN}┃${NC} ${BG}                 ACTIVE SSH/DROPBEAR LOGINS               ${NC} ${LN}┃${NC}"
    echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
    echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
    echo -e "${LN}┃${NC} PID     │ Username       │ IP Address        │ QUOTA   │ LOGIN"
    echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"

    local found=0
    # Get sessions via ss and ps (simplified, matches daemon logic)
    local ss_out
    ss_out=$(ss -tinp 2>/dev/null | grep -E 'sshd|dropbear' || true)
    # Fallback to ps + logs
    while read -r pid user; do
        [[ -z "$pid" ]] && continue
        local ip="127.0.0.1:?"
        local quota_disp="Unlimited" login_disp="Unlimited"
        if [[ -f "$DB_DIR/$user.conf" ]]; then
            local qg ml
            qg=$(grep '^quota_gb=' "$DB_DIR/$user.conf" | cut -d= -f2)
            ml=$(grep '^max_login=' "$DB_DIR/$user.conf" | cut -d= -f2)
            quota_disp=$([[ "$qg" == "0" || -z "$qg" ]] && echo "Unlimited" || echo "${qg} GB")
            login_disp=$([[ "$ml" == "0" || -z "$ml" ]] && echo "Unlimited" || echo "${ml} IP")
        fi
        printf "  %-7s │ %-13s │ %-17s │ %-7s │ %s\n" "$pid" "$user" "$ip" "$quota_disp" "$login_disp"
        found=1
    done < <(ps -eo pid,user,comm 2>/dev/null | awk '$3 ~ /sshd|dropbear/ && $2 != "root" {print $1, $2}' | head -20)

    if [[ $found -eq 0 ]]; then
        echo -e "${RD}  [INFO] No active SSH/Dropbear users found.${NC}"
    fi
    echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
    echo -e "${LN}┃${NC} End of Active Session List"
    echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
    echo -e "${LN}●━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━●${NC}"
    echo ""
    read -n 1 -s -r -p " Press any key to return to the menu..."
}

total_quota_used() {
    clear
    check_quota_service
    echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
    echo -e "${LN}┃${NC} ${BG}                   TOTAL QUOTA USED                     ${NC} ${LN}┃${NC}"
    echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
    echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
    echo -e "${LN}┃${NC} USERNAME        USED / QUOTA          PERCENT"
    echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"

    local total_used=0
    if [[ -f "$USAGE_FILE" ]]; then
        python3 - <<'PY' 2>/dev/null
import json, os
from pathlib import Path
usage = {}
try:
    usage = json.load(open("/var/lib/tom-quota/usage.json"))
except: pass
db = Path("/etc/tom_tunnel/ssh_db")
print("┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓")
total = 0
for conf in db.glob("*.conf"):
    user = conf.stem
    qg = 0
    with open(conf) as f:
        for line in f:
            if line.startswith("quota_gb="):
                try: qg = float(line.split("=")[1])
                except: pass
    used = usage.get(user, 0)
    total += used
    quota_b = int(qg * 1024**3) if qg > 0 else 0
    if quota_b > 0:
        pct = min(100, int(used * 100 / quota_b))
        used_gb = used / 1024**3
        print(f"  {user:<15} {used_gb:.2f} GB / {qg} GB     {pct}%")
    else:
        used_gb = used / 1024**3
        print(f"  {user:<15} {used_gb:.2f} GB / Unlimited    -")
print("┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛")
print(f"  Global total used: {total / 1024**3:.2f} GB")
PY
    else
        echo -e "  No usage data yet."
    fi
    echo -e "${LN}●━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━●${NC}"
    echo ""
    read -n 1 -s -r -p " Press any key to return to the menu..."
}

menu_ssh() {
    while true; do
        clear
        check_quota_service
        echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
        echo -e "${LN}┃${NC} ${BG}                   SSH MENU                       ${NC} ${LN}┃${NC}"
        echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
        echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
        echo -e "${LN}┃${NC} [01] • Create Account     [04] • List Accounts"
        echo -e "${LN}┃${NC} [02] • Renew Account      [05] • Online Users"
        echo -e "${LN}┃${NC} [03] • Delete Account     [06] • Total quota used"
        echo -e "${LN}┃${NC}"
        echo -e "${LN}┃${NC} [00] • Back to Main Menu"
        echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
        echo -e "${LN}●━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━●${NC}"
        echo ""
        read -p " Select an option: " opt
        echo ""
        case $opt in
            1|01) create_ssh_account ;;
            2|02) renew_ssh_account ;;
            3|03) delete_ssh_account ;;
            4|04) list_ssh_members ;;
            5|05) active_ssh_logins ;;
            6|06) total_quota_used ;;
            0|00) clear; return ;;
            *)
                echo -e "${RD} [ERROR] Invalid selection!${NC}"
                sleep 1
                ;;
        esac
    done
}

# Entry point
menu_ssh
