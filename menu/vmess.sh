clear
readonly LN='[34m'
readonly BG='[44m'
readonly NC='[0m'
readonly GR='[32m'
readonly RD='[31m'
readonly DOMAIN=$(cat /etc/xray/domain)
readonly MYIP=$(ip addr show eth0 | grep 'inet ' | awk '{print $2}' | cut -d/ -f1)

function add_vmess() {
while true; do
echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
echo -e "${LN}┃${NC} ${BG}                ADD VMESS ACCOUNT               ${NC} ${LN}┃${NC}"
echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
echo -e "${LN}●━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━●${NC}"
echo -e ""
read -rp "  Enter username: " -e user
if [[ -z "$user" ]]; then
echo -e ""
echo -e " ${RD}Username cannot be empty. Please try again.${NC}"
continue
fi
if [[ ! "$user" =~ ^[a-zA-Z0-9_]+$ ]]; then
echo -e ""
echo -e " ${RD}Username may only contain letters, numbers, and underscores.${NC}"
continue
fi
CLIENT_EXISTS=$(grep -w "$user" /etc/xray/config.json | wc -l)
if [[ "$CLIENT_EXISTS" -gt 0 ]]; then
echo -e ""
echo -e " ${RD}This username already exists. Please choose another one.${NC}"
echo -e ""
read -n 1 -s -r -p " Press any key to try again..."
clear
continue
fi
break
done
while true; do
read -p "  Validity (days): " masaaktif
if [[ -z "$masaaktif" || ! "$masaaktif" =~ ^[0-9]+$ || "$masaaktif" -le 0 ]]; then
echo -e ""
echo -e "${RD}Expiry days must be a positive number. Please try again.${NC}"
echo -e ""
continue
fi
break
done
uuid=$(cat /proc/sys/kernel/random/uuid)
exp=$(date -d "$masaaktif days" +"%Y-%m-%d")
sed -i '/#vmess$/a\### '"$user $exp $uuid"'\
},{"id": "'""$uuid""'","alterId": '"0"',"email": "'""$user""'"' /etc/xray/config.json
sed -i '/#vmessgrpc$/a\### '"$user $exp $uuid"'\
},{"id": "'""$uuid""'","alterId": '"0"',"email": "'""$user""'"' /etc/xray/config.json
systemctl restart xray > /dev/null 2>&1
clear
echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
echo -e "${LN}┃${NC} ${BG}              VMESS ACCOUNT CREATED             ${NC} ${LN}┃${NC}"
echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
echo -e "${LN}┃${NC} Username    : ${user}"
echo -e "${LN}┃${NC} Expiry Date : ${exp}"
echo -e "${LN}┃${NC} UUID        : ${uuid}"
echo ""
read -n 1 -s -r -p " Press any key to return to the menu..."
vmess
}

function delete_vmess() {
NUMBER_OF_CLIENTS=$(grep -c -E "^### " "/etc/xray/config.json")
if [[ ${NUMBER_OF_CLIENTS} -eq 0 ]]; then
clear
echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
echo -e "${LN}┃${NC} ${BG}             DELETE VMESS ACCOUNT             ${NC} ${LN}┃${NC}"
echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
echo -e " ${RD} You don't have any existing clients!${NC}"
echo ""
read -n 1 -s -r -p " Press any key to return to the menu..."
vmess
return
fi
clear
echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
echo -e "${LN}┃${NC} ${BG}              DELETE VMESS ACCOUNT              ${NC} ${LN}┃${NC}"
echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
echo -e "${LN}┃${NC} Username        Expiry Date"
echo -e "${LN}●━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━●${NC}"
grep -E "^### " "/etc/xray/config.json" | awk '{print $2, $3}' | sort -u | while read -r user exp; do
printf "${LN}┃${NC} %-18s %s\n" "$user" "$exp"
done
echo -e ""
read -rp " Input Username : " user
if [[ -z $user ]]; then
vmess
return
fi
exp=$(grep -wE "^### $user" "/etc/xray/config.json" | awk '{print $3}' | sort -u)
if [[ -z "$exp" ]]; then
echo -e "${RD} Username not found.${NC}"
sleep 2
vmess
return
fi

# Proper deletion
sed -i "/^### $user /d" /etc/xray/config.json
sed -i "/\"email\": \"$user\"/d" /etc/xray/config.json
sed -i 's/,,/,/g; s/,]/]/g; s/\[,/\[/g' /etc/xray/config.json
systemctl restart xray > /dev/null 2>&1

if grep -q "\"email\": \"$user\"" /etc/xray/config.json 2>/dev/null || grep -q "^### $user " /etc/xray/config.json 2>/dev/null; then
echo -e "${RD} Warning: Some entries of $user may still exist.${NC}"
sleep 2
fi

clear
echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
echo -e "${LN}┃${NC} ${BG}             VMESS ACCOUNT DELETED              ${NC} ${LN}┃${NC}"
echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
echo -e "${LN}┃${NC} Username : ${user}"
echo -e "${LN}┃${NC} Expired  : ${exp}"
echo ""
read -n 1 -s -r -p " Press any key to return to the menu..."
vmess
}

function vmess_menu() {
clear
echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
echo -e "${LN}┃${NC} ${BG}                 VMESS MENU                     ${NC} ${LN}┃${NC}"
echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
echo -e "${LN}┃${NC} [1] • Add VMESS Account"
echo -e "${LN}┃${NC} [2] • Delete VMESS Account"
echo -e "${LN}┃${NC} [0] • Back to Main Menu"
echo ""
read -rp "  Select option : " opt
case "$opt" in
1) add_vmess ;;
3|2) delete_vmess ;;
0|00) menu ;;
*) vmess_menu ;;
esac
}
vmess_menu
