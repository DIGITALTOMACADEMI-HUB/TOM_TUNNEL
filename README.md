# TOM_TUNNEL

Script d’installation automatique d’un serveur de tunneling : SSH, SSH WebSocket, Xray, OpenVPN et protocoles UDP.

**Telegram :** https://t.me/tom_tunneltunnelpro

## Prérequis

- Un VPS **neuf**, architecture x86_64 (les VPS OpenVZ ne sont pas pris en charge)
- Un accès **root**
- Un nom de domaine dont l’enregistrement A pointe vers l’IP du VPS
- Les ports nécessaires ouverts dans le pare-feu de l’hébergeur

> ⚠️ L’installation supprime `ufw`, Apache, Nginx et Dropbear existants, puis redémarre le serveur. Ne l’utilisez pas sur un serveur qui héberge autre chose.

## Installation

```bash
wget -O /root/tom_tunnel.sh https://raw.githubusercontent.com/DIGITALTOMACADEMI-HUB/TOM_TUNNEL/main/tom_tunnel.sh && bash /root/tom_tunnel.sh
```

Après le redémarrage, ouvrez le menu avec :

```bash
menu
```

## Compatibilité

| Système | État |
|---|---|
| Ubuntu 20.04 / 22.04 | Pris en charge |
| Ubuntu 24.04 / 26.04 | Adapté, à valider sur un VPS réel |
| Debian | Accepté par l’installateur, à valider |

## Ports

| Service | Ports |
|---|---|
| OpenSSH | 22, 81, 500, 666, 40000, 51443, 58080 |
| Dropbear | 69, 109, 110, 143, 50000 |
| SSH WebSocket | 80 (sans TLS), 443 (TLS), 8880 (direct, sans TLS) |
| Stunnel vers Dropbear | 447 |
| Stunnel vers OpenSSH | 777, 8181 |
| Stunnel vers OpenVPN | 442 |
| OpenVPN | 1194 (TCP), 2200 (UDP) |
| OHP | 8000 |
| Squid | 3128 |
| BadVPN (UDPGW, local) | 7100, 7200, 7300 |
| UDP Custom | 36712 |
| ZIVPN | 5667 (et 6000-19999 redirigés) |
| SlowDNS | 53 (redirigé vers 5300) |

## Xray (WebSocket)

| Protocole | Chemin (80 / 443) | Ports dédiés sans TLS / TLS |
|---|---|---|
| VLESS | `/vless` | 2086 / 2087 |
| VMess | `/vmess` | 2082 / 2083 |
| Trojan | `/trws` | — |
| Shadowsocks | `/ssws` | — |

## SSH WebSocket

Payload :

```
GET / HTTP/1.1[crlf]Host: votre.domaine[crlf]Upgrade: websocket[crlf][crlf]
```

L’en-tête `Upgrade: websocket` est nécessaire sur les ports 80 et 443.

## Dépannage

Vérifier les services :

```bash
systemctl status ssh dropbear nginx ws-stunnel ws-dropbear stunnel5 xray
```

Voir les erreurs d’un service :

```bash
journalctl -u ws-stunnel -n 50 --no-pager
```

Vérifier les ports ouverts :

```bash
ss -tulpn
```

## Sécurité

- Utilisez des mots de passe forts : l’authentification SSH par mot de passe est activée.
- Si le dépôt est public, régénérez les clés OpenVPN contenues dans `module/vpn.zip`.
- L’installation télécharge des binaires tiers (Xray modifié, ZIVPN). Vérifiez que vous leur faites confiance.

## Avertissement

Script fourni gratuitement, sans garantie. Utilisez-le uniquement sur des serveurs et des réseaux où vous y êtes autorisé, dans le respect des lois de votre pays.
