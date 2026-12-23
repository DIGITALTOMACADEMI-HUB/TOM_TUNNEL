clear
export LN='[34m'
export BG='[44m'
export NC='[0m'
export GR='[32m'
export RD='[31m'
export DOMAIN=$(cat /etc/xray/domain)
export MYIP=$(wget -qO- ipv4.icanhazip.com)

function delete_socks() {
NUMBER_OF_CLIENTS=$(grep -c -E "^#@ " "/etc/xray/config.json")
if [[ ${NUMBER_OF_CLIENTS} -eq 0 ]]; then
clear
echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
echo -e "${LN}┃${NC} ${BG}           DELETE SHADOWSOCKS ACCOUNT           ${NC} ${LN}┃${NC}"
echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
echo -e " ${RD} You don't have any existing clients!${NC}"
echo ""
read -n 1 -s -r -p " Press any key to return to the menu..."
socks
return
fi
clear
echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
echo -e "${LN}┃${NC} ${BG}            DELETE SHADOWSOCKS ACCOUNT           ${NC} ${LN}┃${NC}"
echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
echo -e "${LN}┃${NC} Username        Expiry Date"
echo -e "${LN}●━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━●${NC}"
grep -E "^#@ " "/etc/xray/config.json" | awk '{print $2, $3}' | sort -u | while read -r user exp; do
printf "${LN}┃${NC} %-18s %s\n" "$user" "$exp"
done
echo -e ""
read -rp " Input Username : " user
if [[ -z $user ]]; then
socks
return
fi
exp=$(grep -wE "^#@ $user" "/etc/xray/config.json" | awk '{print $3}' | sort -u)
if [[ -z "$exp" ]]; then
echo -e "${RD} Username not found.${NC}"
sleep 2
socks
return
fi

# Proper deletion
sed -i "/^#@ $user /d" /etc/xray/config.json
sed -i "/\"email\": \"$user\"/d" /etc/xray/config.json
sed -i 's/,,/,/g; s/,]/]/g; s/\[,/\[/g' /etc/xray/config.json
systemctl restart xray > /dev/null 2>&1

if grep -q "\"email\": \"$user\"" /etc/xray/config.json 2>/dev/null || grep -q "^#@ $user " /etc/xray/config.json 2>/dev/null; then
echo -e "${RD} Warning: Some entries of $user may still exist.${NC}"
sleep 2
fi

clear
echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
echo -e "${LN}┃${NC} ${BG}          SHADOWSOCKS ACCOUNT DELETED           ${NC} ${LN}┃${NC}"
echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
echo -e "${LN}┃${NC} Username : ${user}"
echo -e "${LN}┃${NC} Expired  : ${exp}"
echo ""
read -n 1 -s -r -p " Press any key to return to the menu..."
socks
}

function socks_menu() {
clear
echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
echo -e "${LN}┃${NC} ${BG}              SHADOWSOCKS MENU                  ${NC} ${LN}┃${NC}"
echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
echo -e "${LN}┃${NC} [3] • Delete Shadowsocks Account"
echo -e "${LN}┃${NC} [0] • Back to Main Menu"
echo ""
read -rp "  Select option : " opt
case "$opt" in
3) delete_socks ;;
0|00) menu ;;
*) socks_menu ;;
esac
}
socks_menu
