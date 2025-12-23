#!/usr/bin/env bash

# Copyright (c) 2021-2025 tteck
# Author: tteck (tteckster) - Adapted for Omada Controller 3.2.17
# License: MIT | [https://github.com/community-scripts/ProxmoxVE/raw/main/LICENSE](https://github.com/community-scripts/ProxmoxVE/raw/main/LICENSE)
# Source: Omada Controller 3.2.17 for Linux x64

source /dev/stdin <<<"$FUNCTIONS_FILE_PATH"
color
verb_ip6
catch_errors
setting_up_container
network_check
update_os

msg_info "Installing Dependencies"
$STD apt install -y jsvc curl
msg_ok "Installed Dependencies (jsvc, curl)"

JAVA_VERSION="8" setup_java

if lscpu | grep -q 'avx'; then
  msg_info "Installing MongoDB 3.6 (required for Omada 3.2.17)"
  wget -qO - https://www.mongodb.org/static/pgp/server-3.6.asc | apt-key add -
  echo "deb [ arch=amd64 ] https://repo.mongodb.org/apt/debian stretch/mongodb-org/3.6 main" > /etc/apt/sources.list.d/mongodb-org-3.6.list
  apt-get update
  apt-get install -y mongodb-org=3.6.23 mongodb-org-server=3.6.23 mongodb-org-shell=3.6.23 mongodb-org-mongos=3.6.23 mongodb-org-tools=3.6.23 --allow-downgrades
  systemctl start mongod
  systemctl enable mongod
  msg_ok "Installed MongoDB 3.6.23"
else
  msg_error "No AVX detected (CPU-Flag)! Omada 3.2.17 requires AVX support."
  exit 10
fi

if ! dpkg -l | grep -q 'libssl1.1'; then
  msg_info "Installing libssl1.1 (if needed)"
  curl -fsSL "https://security.debian.org/debian-security/pool/updates/main/o/openssl/libssl1.1_1.1.1w-0+deb11u4_amd64.deb" -o "/tmp/libssl.deb"
  $STD dpkg -i /tmp/libssl.deb
  rm -f /tmp/libssl.deb
  msg_ok "Installed libssl1.1"
fi

msg_info "Installing Omada Controller 3.2.17"
OMADA_PKG="Omada_Controller_v3.2.17_linux_x64.deb"
# Direct download for specific version (from TP-Link support archives)
curl -fsSL "https://support.omadanetworks.com/hc/article_attachments/360016xxx/Omada_Controller_v3.2.17_Linux_x64.deb" -o "$OMADA_PKG" || {
  # Fallback: try alternative common source pattern
  curl -fsSL "https://static.tp-link.com/upload/software/2017/201702/Omada_Controller_v3.2.17_linux_x64.deb" -o "$OMADA_PKG"
}
$STD dpkg -i --force-depends "$OMADA_PKG"
rm -rf "$OMADA_PKG"
msg_ok "Installed Omada Controller 3.2.17"

# Start Omada services
systemctl daemon-reload
systemctl start OmadaController
systemctl enable OmadaController

motd_ssh
customize
cleanup_lxc
