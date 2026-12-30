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
