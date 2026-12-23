clear
export LN='[34m'
export BG='[44m'
export NC='[0m'
export GR='[32m'
export RD='[31m'
export DOMAIN=$(cat /etc/xray/domain);
export PUB=$(cat /etc/slowdns/server.pub)
export DNS=$(cat /etc/slowdns/nsdomain)
export MYIP=$(wget -qO- ipv4.icanhazip.com);
function create_ssh_account() {
clear
echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
echo -e "${LN}┃${NC} ${BG}             CREATE SSH ACCOUNT                 ${NC} ${LN}┃${NC}"
echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
read -p "  Enter Username          : " Login
if [[ -z "$Login" ]]; then
echo -e ""
echo -e "${RD}  [ERROR] Username cannot be empty!${NC}"
echo -e ""
read -n 1 -s -r -p "  Press any key to try again..."
ssh
return
fi
if id "$Login" &>/dev/null; then
echo -e ""
echo -e "${RD}  [ERROR] Username '$Login' already exists!${NC}"
echo -e "${RD}  [INFO] Please choose a different username.${NC}"
echo -e ""
read -n 1 -s -r -p "  Press any key to try again..."
ssh
return
fi
read -p "  Enter Password          : " Pass
if [[ -z "$Pass" ]]; then
echo -e ""
echo -e "${RD}  [ERROR] Password cannot be empty!${NC}"
echo -e ""
read -n 1 -s -r -p "  Press any key to try again..."
ssh
return
fi
read -p "  Account Validity (days) : " DaysActive
if [[ -z "$DaysActive" ]]; then
echo -e ""
echo -e "${RD}  [ERROR] Account validity period cannot be empty!${NC}"
echo -e ""
read -n 1 -s -r -p "  Press any key to try again..."
ssh
return
fi
useradd -e $(date -d "$DaysActive days" +"%Y-%m-%d") -s /bin/false -M "$Login"
exp="$(chage -l $Login | grep "Account expires" | awk -F": " '{print $2}')"
echo -e "$Pass
$Pass
" | passwd "$Login" &>/dev/null
clear
echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
echo -e "${LN}┃${NC} ${BG}              SSH ACCOUNT DETAILS               ${NC} ${LN}┃${NC}"
echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
echo -e "${LN}┃${NC} Username    : $Login"
echo -e "${LN}┃${NC} Password    : $Pass"
echo -e "${LN}┃${NC} Expiry Date : $exp"
echo -e "${LN}┃${NC} Host/IP     : $MYIP"
echo -e "${LN}┃${NC} Domain      : $DOMAIN"
echo -e "${LN}┃${NC} NS Domain   : $DNS"
echo -e "${LN}●━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━●${NC}"
echo -e "${LN}┃${NC} OpenSSH      : 22"
echo -e "${LN}┃${NC} Dropbear     : 109, 143"
echo -e "${LN}┃${NC} Stunnel      : 447, 777"
echo -e "${LN}┃${NC} WS NTLS      : 80, 8880"
echo -e "${LN}┃${NC} WS TLS       : 443"
echo -e "${LN}┃${NC} UDPGW        : 7100–7900"
echo -e "${LN}┃${NC} Squid        : 3128"
echo -e "${LN}┃${NC} OpenVPN      : TCP 1194, SSL 2200, OHP 8000"
echo -e "${LN}┃${NC} Slow DNS     : 22,53,5300,80,443"
echo -e "${LN}●━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━●${NC}"
echo -e "${LN}┃${NC} UDP Custom"
echo -e "${LN}┃${NC} $DOMAIN:1-65535@$Login:$Pass"
echo -e "${LN}●━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━●${NC}"
echo -e "${LN}┃${NC} Slow DNS"
echo -e "${LN}┃${NC} PUB : ${PUB}"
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
ssh
}
function renew_ssh_account() {
clear
echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
echo -e "${LN}┃${NC} ${BG}              RENEW SSH ACCOUNT                 ${NC} ${LN}┃${NC}"
echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
echo -e "${LN}┃${NC}  Existing SSH Accounts (Username — Expiry)"
echo -e "${LN}●━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━●${NC}"
while IFS=: read -r user _ uid _; do
if [[ $uid -ge 1000 && "$user" != "nobody" ]]; then
exp="$(chage -l "$user" | grep "Account expires" | awk -F": " '{print $2}')"
printf "${LN}┃${NC} • %-15s %s\n" "$user" "$exp"
fi
done < /etc/passwd
echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
echo -e "${LN}●━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━●${NC}"
echo -e ""
read -p "  Enter Username : " User
if [[ -z "$User" ]]; then
echo -e ""
echo -e "${RD}  [ERROR] Username cannot be empty!${NC}"
echo -e ""
read -n 1 -s -r -p "  Press any key to try again..."
ssh
return
fi
if ! id "$User" &>/dev/null; then
clear
echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
echo -e "${LN}┃${NC} ${BG}               RENEW SSH ACCOUNT                ${NC} ${LN}┃${NC}"
echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
echo -e "${LN}┃${NC} [ERROR] Username '$User' does not exist!${NC}"
echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
echo -e "${LN}●━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━●${NC}"
echo -e ""
read -n 1 -s -r -p "  Press any key to return to the menu..."
ssh
return
fi
read -p "  Extend for how many days : " Days
if [[ -z "$Days" || ! "$Days" =~ ^[0-9]+$ ]]; then
echo -e ""
echo -e "${RD}  [ERROR] Please enter a valid number of days!${NC}"
echo -e ""
read -n 1 -s -r -p " Press any key to try again..."
ssh
return
fi
current_exp=$(chage -l "$User" | grep "Account expires" | awk -F": " '{print $2}')
if [[ "$current_exp" == "never" ]]; then
old_date=$(date +%s)
current_exp="Never"
else
old_date=$(date -d "$current_exp +1 day" +%s)
fi
extend=$(( Days * 86400 ))
new_expire=$(( old_date + extend ))
Expiration=$(date --date="1970-01-01 $new_expire sec" +%Y-%m-%d)
Expiration_Display=$(date --date="1970-01-01 $new_expire sec" '+%d %b %Y')
passwd -u "$User" &>/dev/null
usermod -e "$Expiration" "$User" &>/dev/null
clear
echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
echo -e "${LN}┃${NC} ${BG}              RENEW SSH ACCOUNT                 ${NC} ${LN}┃${NC}"
echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
echo -e "${LN}┃${NC} SSH account [$User] has been renewed."
echo -e "${LN}┃${NC}"
echo -e "${LN}┃${NC} Username     : $User"
echo -e "${LN}┃${NC} Old Expiry   : $current_exp"
echo -e "${LN}┃${NC} Days Added   : $Days day(s)"
echo -e "${LN}┃${NC} New Expiry   : $Expiration_Display"
echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
echo -e "${LN}●━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━●${NC}"
echo ""
read -n 1 -s -r -p " Press any key to return to the menu..."
ssh
}
function delete_ssh_account() {
clear
echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
echo -e "${LN}┃${NC} ${BG}              DELETE SSH ACCOUNT                ${NC} ${LN}┃${NC}"
echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
echo -e "${LN}┃${NC}  Existing SSH Accounts (Username — Expiry)"
echo -e "${LN}●━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━●${NC}"
while IFS=: read -r user _ uid _; do
if [[ $uid -ge 1000 && "$user" != "nobody" ]]; then
exp="$(chage -l "$user" | grep "Account expires" | awk -F": " '{print $2}')"
printf "${LN}┃${NC} • %-15s %s\n" "$user" "$exp"
fi
done < /etc/passwd
echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
echo -e "${LN}●━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━●${NC}"
echo -e ""
read -p "  Enter Username : " User
if [[ -z "$User" ]]; then
echo -e ""
echo -e "${RD}  [ERROR] Username cannot be empty!${NC}"
echo -e ""
read -n 1 -s -r -p "  Press any key to try again..."
ssh
return
fi
if ! id "$User" &>/dev/null; then
clear
echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
echo -e "${LN}┃${NC} ${BG}              DELETE SSH ACCOUNT                ${NC} ${LN}┃${NC}"
echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
echo -e "${RD}  [ERROR] Username '$User' does not exist!${NC}"
echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
echo -e "${LN}●━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━●${NC}"
echo -e ""
read -n 1 -s -r -p "  Press any key to return to the menu..."
ssh
return
fi

# Kill all processes of the user (force)
pkill -9 -u "$User" 2>/dev/null
sleep 1

# Force delete
userdel -rf "$User" 2>/dev/null

# Verify deletion
if id "$User" &>/dev/null; then
clear
echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
echo -e "${LN}┃${NC} ${BG}              DELETE SSH ACCOUNT                ${NC} ${LN}┃${NC}"
echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
echo -e "${RD}  [ERROR] Failed to delete user '$User'!${NC}"
echo -e "${RD}  Try manually: userdel -rf $User${NC}"
echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
echo -e "${LN}●━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━●${NC}"
echo ""
read -n 1 -s -r -p "  Press any key to return to the menu..."
ssh
return
fi

clear
echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
echo -e "${LN}┃${NC} ${BG}              DELETE SSH ACCOUNT                ${NC} ${LN}┃${NC}"
echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
echo -e "${LN}┃${NC} Username     : $User"
echo -e "${LN}┃${NC} Status       : ${GR}Deleted Successfully${NC}"
echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
echo -e "${LN}●━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━●${NC}"
echo ""
read -n 1 -s -r -p "  Press any key to return to the menu..."
ssh
}
function list_ssh_members() {
clear
echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
echo -e "${LN}┃${NC} ${BG}               SSH MEMBER LIST                  ${NC} ${LN}┃${NC}"
echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
echo -e "${LN}┃${NC}  Username          Expiry Date"
echo -e "${LN}●━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━●${NC}"
while IFS=: read -r user _ uid _; do
if [[ $uid -ge 1000 && "$user" != "nobody" ]]; then
exp="$(chage -l "$user" | grep "Account expires" | awk -F": " '{print $2}')"
printf "${LN}┃${NC}  %-18s %s\n" "$user" "$exp"
fi
done < /etc/passwd
echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
echo -e "${LN}●━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━●${NC}"
echo ""
read -n 1 -s -r -p "  Press any key to return to the menu..."
ssh
}
function menu_ssh() {
clear
echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
echo -e "${LN}┃${NC} ${BG}                  SSH MENU                      ${NC} ${LN}┃${NC}"
echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
echo -e "${LN}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${NC}"
echo -e "${LN}┃${NC} [1] • Create SSH Account"
echo -e "${LN}┃${NC} [2] • Renew SSH Account"
echo -e "${LN}┃${NC} [3] • Delete SSH Account"
echo -e "${LN}┃${NC} [4] • SSH Member List"
echo -e "${LN}┃${NC} [0] • Back to Main Menu"
echo -e "${LN}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${NC}"
echo -e "${LN}●━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━●${NC}"
echo ""
read -rp "  Select option : " opt
case "$opt" in
1) create_ssh_account ;;
2) renew_ssh_account ;;
3) delete_ssh_account ;;
4) list_ssh_members ;;
0|00) menu ;;
*) menu_ssh ;;
esac
}
menu_ssh
