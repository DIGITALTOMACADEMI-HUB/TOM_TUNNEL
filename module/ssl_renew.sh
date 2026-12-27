#!/bin/bash
systemctl stop nginx xray
/root/.acme.sh/acme.sh --cron --home /root/.acme.sh > /root/renew_ssl.log 2>&1
systemctl start xray nginx
