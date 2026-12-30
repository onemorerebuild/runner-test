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

# This machine never boots again, but apt protects its boot loader.
boot_packages='^(grub|shim|nullboot|mokutil|sbsigntool|efibootmgr|os-prober)'

apt_quiet() {
  sudo DEBIAN_FRONTEND=noninteractive apt-get --yes \
    -o APT::AutoRemove::RecommendsImportant=false \
    -o APT::AutoRemove::SuggestsImportant=false "$@"
}

echo "::group::Units"
systemctl list-units --type=timer,socket,service --state=active --no-legend --plain \
  | awk '{print $1}' | grep -Ev "$keep_units" > units.txt || true
xargs -r sudo systemctl stop < units.txt || echo "Some units did not stop"
echo "::endgroup::"

echo "::group::Packages"
apt-mark showmanual | xargs sudo apt-mark auto > /dev/null
sudo apt-mark manual "${keep_packages[@]}" > /dev/null
apt_quiet autoremove --purge
mapfile -t boot < <(dpkg-query -W -f='${Package}\n' | grep -E "$boot_packages")
if (( ${#boot[@]} )); then
  apt_quiet purge --allow-remove-essential "${boot[@]}" || echo "Boot packages stayed"
fi
apt_quiet autoremove --purge
sudo apt-get clean
echo "::endgroup::"

echo "::group::Files"
sudo mkdir /trash
{
  find /usr/local /var/lib/apt/lists /usr/share/{doc,man,info,locale} -mindepth 1 -maxdepth 1 2> /dev/null || true
  find /opt -mindepth 1 -maxdepth 1 | grep -Ev "$keep_opt" || true
  find /home -mindepth 1 -maxdepth 1 ! -name "$USER"
  find "$HOME" -mindepth 1 -maxdepth 1 -type d -name '.*'
  find /var/lib -mindepth 1 -maxdepth 1 -regex '.*/\(mysql\|postgresql\|docker\|containerd\|snapd\)'
  for path in /usr/share/*; do
    dpkg-query -S "$path" > /dev/null 2>&1 || echo "$path"
  done
} | sort -u | while read -r path; do
  [[ -e "$path" || -L "$path" ]] || continue
  echo "$path"
  sudo mv "$path" "/trash/${path//\//_}"
done
# Many small files: delete in parallel, and wait until it is done.
time {
  sudo find /trash -mindepth 4 -maxdepth 4 -print0 | sudo xargs -0 -r -P 32 -n 20 rm -rf
  sudo rm -rf /trash
}
echo "::endgroup::"

{
  echo "- Packages left: $(dpkg-query -W | wc -l)"
  echo "- Services left: $(systemctl list-units --type=service --state=running --no-legend --plain | awk '{print $1}' | xargs)"
  echo "- Listening: $(sudo ss -Htuln | awk '{print $5}' | sort -u | xargs)"
  echo "- Runs as root for anyone: $(sudo find / -xdev -perm -4000 -type f 2> /dev/null | xargs)"
  echo "- Biggest directories: $(sudo du -xh --max-depth=2 / 2> /dev/null | sort -rh | sed -n '2,13p' | awk '{print $2 "=" $1}' | xargs)"
  echo "- Packages: $(dpkg-query -W -f='${Package} ')"
} | tee -a "$GITHUB_STEP_SUMMARY"
