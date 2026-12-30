#!/usr/bin/env bash
set -euo pipefail

keep=(
  ubuntu-minimal sudo git curl ca-certificates xz-utils nftables
  systemd-resolved cloud-init walinuxagent libicu78
  "linux-image-$(uname -r)" "linux-modules-$(uname -r)"
)

apt-mark showmanual | xargs sudo apt-mark auto > /dev/null
sudo apt-mark manual "${keep[@]}" > /dev/null

time sudo DEBIAN_FRONTEND=noninteractive apt-get autoremove --purge --yes \
  -o APT::AutoRemove::RecommendsImportant=false \
  -o APT::AutoRemove::SuggestsImportant=false > removed.txt

echo "- Packages left: $(dpkg-query -W | wc -l)" | tee -a "$GITHUB_STEP_SUMMARY"
