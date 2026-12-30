#!/usr/bin/env bash
set -euo pipefail

# What stays. Everything else goes.
keep_packages=(
  sudo git curl ca-certificates xz-utils nftables iproute2 procps kmod
  systemd-sysv systemd-resolved libpam-systemd dbus netplan-generator libicu78
  "linux-image-$(uname -r)" "linux-modules-$(uname -r)"
)
keep_units='^(hosted-compute-agent|systemd-|dbus|user@|user-runtime-dir@)'
keep_opt='^/opt/(hca|runner-cache)$'

echo "::group::Units"
systemctl list-units --type=timer,socket,service --state=active --no-legend --plain \
  | awk '{print $1}' | grep -Ev "$keep_units" > units.txt || true
xargs -r sudo systemctl stop < units.txt || echo "Some units did not stop"
echo "::endgroup::"

echo "::group::Packages"
apt-mark showmanual | xargs sudo apt-mark auto > /dev/null
sudo apt-mark manual "${keep_packages[@]}" > /dev/null
sudo DEBIAN_FRONTEND=noninteractive apt-get autoremove --purge --yes \
  -o APT::AutoRemove::RecommendsImportant=false \
  -o APT::AutoRemove::SuggestsImportant=false
echo "::endgroup::"

echo "::group::Files"
sudo mkdir /trash
{
  find /usr/local -mindepth 1 -maxdepth 1
  find /opt -mindepth 1 -maxdepth 1 | grep -Ev "$keep_opt"
  find /home -mindepth 1 -maxdepth 1 ! -name "$USER"
  find /var/lib -mindepth 1 -maxdepth 1 -regex '.*/\(mysql\|postgresql\|docker\|containerd\|snapd\)'
  for path in /usr/share/*; do
    dpkg-query -S "$path" > /dev/null 2>&1 || echo "$path"
  done
} | sort -u | while read -r path; do
  echo "$path"
  sudo mv "$path" "/trash/${path//\//_}"
done
sudo systemd-run --quiet --collect rm -rf /trash
echo "::endgroup::"

{
  echo "- Packages left: $(dpkg-query -W | wc -l)"
  echo "- Services left: $(systemctl list-units --type=service --state=running --no-legend --plain | awk '{print $1}' | xargs)"
  echo "- Listening: $(sudo ss -Htuln | awk '{print $5}' | sort -u | xargs)"
} | tee -a "$GITHUB_STEP_SUMMARY"
