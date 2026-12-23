clear
export LN='[34m'
export BG='[44m'
export NC='[0m'
export GR='[32m'
export RD='[31m'
export DOMAIN=$(cat /etc/xray/domain)
export MYIP=$(wget -qO- ipv4.icanhazip.com)

function delete_trojan() {
NUMBER_OF_CLIENTS=$(grep -c -E "^#! " "/etc/xray/config.json")
if [[ ${NUMBER_OF_CLIENTS} -eq 0 ]]; then
clear
echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
echo -e "${LN}┃${NC} ${BG}             DELETE TROJAN ACCOUNT              ${NC} ${LN}┃${NC}"
echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
echo -e "${LN}┃${NC} ${RD}You don't have any existing clients!${NC}"
echo ""
read -n 1 -s -r -p " Press any key to return to the menu..."
trojan_menu
return
fi
clear
echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
echo -e "${LN}┃${NC} ${BG}             DELETE TROJAN ACCOUNT              ${NC} ${LN}┃${NC}"
echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
echo -e "${LN}┃${NC} Username        Expiry Date"
echo -e "${LN}●━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━●${NC}"
grep -E "^#! " "/etc/xray/config.json" | awk '{print $2, $3}' | sort -u | while read -r user exp; do
printf "${LN}┃${NC} %-18s %s\n" "$user" "$exp"
done
echo -e ""
read -rp " Input Username : " duser
if [[ -z $duser ]]; then
trojan_menu
return
fi
exp=$(grep -wE "^#! $duser" "/etc/xray/config.json" | awk '{print $3}' | sort -u)
if [[ -z "$exp" ]]; then
echo -e "${RD} Username not found.${NC}"
sleep 2
trojan_menu
return
fi

# Proper deletion
sed -i "/^#! $duser /d" /etc/xray/config.json
sed -i "/\"email\": \"$duser\"/d" /etc/xray/config.json
sed -i 's/,,/,/g; s/,]/]/g; s/\[,/\[/g' /etc/xray/config.json
systemctl restart xray > /dev/null 2>&1

if grep -q "\"email\": \"$duser\"" /etc/xray/config.json 2>/dev/null || grep -q "^#! $duser " /etc/xray/config.json 2>/dev/null; then
echo -e "${RD} Warning: Some entries of $duser may still exist.${NC}"
sleep 2
fi

clear
echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
echo -e "${LN}┃${NC} ${BG}            TROJAN ACCOUNT DELETED             ${NC} ${LN}┃${NC}"
echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
echo -e "${LN}┃${NC} Username : ${duser}"
echo -e "${LN}┃${NC} Expired  : ${exp}"
echo ""
read -n 1 -s -r -p " Press any key to return to the menu..."
trojan_menu
}

function trojan_menu() {
clear
echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
echo -e "${LN}┃${NC} ${BG}                TROJAN MENU                     ${NC} ${LN}┃${NC}"
echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
echo -e "${LN}┃${NC} [3] • Delete Trojan Account"
echo -e "${LN}┃${NC} [0] • Back to Main Menu"
echo ""
read -rp "  Select option : " opt
case "$opt" in
3) delete_trojan ;;
0|00) menu ;;
*) trojan_menu ;;
esac
}
trojan_menu
