#!/usr/bin/env bash
set -euo pipefail

keep=(
  ubuntu-minimal sudo git curl ca-certificates xz-utils nftables
  systemd-resolved cloud-init walinuxagent libicu78
  "linux-image-$(uname -r)" "linux-modules-$(uname -r)"
)

apt-mark showmanual | xargs sudo apt-mark auto > /dev/null
sudo apt-mark manual "${keep[@]}" > /dev/null

apt-get autoremove --purge --simulate \
  -o APT::AutoRemove::RecommendsImportant=false \
  -o APT::AutoRemove::SuggestsImportant=false > plan.txt

awk '/^(Purg|Remv)/ {print $2}' plan.txt | sort -u > gone.txt
dpkg-query -W -f='${Package}\n' | sort -u > all.txt

echo "Now: $(wc -l < all.txt), would go: $(wc -l < gone.txt)"
echo "== Would stay"
comm -23 all.txt gone.txt | xargs
