#!/usr/bin/env bash
set -euo pipefail

units=(
  docker.socket docker.service containerd.service
  ssh.socket ssh.service
  'php*-fpm.service'
  ModemManager.service
)

for unit in "${units[@]}"; do
  sudo systemctl stop "$unit" || echo "Not stopped: $unit"
done

paths=(
  /opt/hostedtoolcache /opt/microsoft /opt/google /opt/az /opt/pipx
  /opt/actionarchivecache /opt/pipelinesagent-cache
  /home/linuxbrew /home/packer /etc/skel
  /usr/local/lib/android /usr/local/.ghcup /usr/local/n
  /usr/local/aws-cli /usr/local/aws-sam-cli
  /usr/local/share/powershell /usr/local/share/chromium /usr/local/share/vcpkg
  /usr/share/dotnet /usr/share/swift /usr/share/az_*
  /var/lib/containerd
)

time sudo rm -rf "${paths[@]}"
