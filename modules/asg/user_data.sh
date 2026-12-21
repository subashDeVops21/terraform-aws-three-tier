#!/bin/bash
set -euo pipefail

dnf update -y
dnf install -y nginx amazon-cloudwatch-agent

# simple health endpoint behind the ALB
cat > /etc/nginx/conf.d/app.conf <<CONF
server {
    listen ${app_port};
    location /health { return 200 "OK\n"; }
    location / { root /usr/share/nginx/html; }
}
CONF

systemctl enable --now nginx
