#!/usr/bin/env bash
# Build only. No router communication or flashing commands.
set -euo pipefail
kit_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
build_dir=${1:?Usage: bash build-linux.sh /absolute/empty/path/openwrt-nc3910}
[[ $(uname -s) == Linux ]] || { echo 'A Linux build host is required.' >&2; exit 1; }
[[ $EUID -ne 0 ]] || { echo 'Run the build as a regular user.' >&2; exit 1; }
[[ $build_dir == /* && $build_dir != *[[:space:]]* ]] || { echo 'Use an absolute build path without spaces.' >&2; exit 1; }
[[ ! -e $build_dir ]] || { echo 'Build destination already exists; choose a new directory.' >&2; exit 1; }
for command in git make gcc g++ python3 patch rsync unzip bzip2 xz zstd file perl awk; do
    command -v "$command" >/dev/null || { echo "Missing dependency: $command" >&2; exit 1; }
done
mkdir -p -- "$(dirname -- "$build_dir")"
free_kb=$(df -Pk "$(dirname -- "$build_dir")" | awk 'END {print $4}')
(( free_kb >= 30 * 1024 * 1024 )) || { echo 'Provide at least 30 GiB of free build space.' >&2; exit 1; }
base_commit=64900e756efa667774214f9c6b17c113222e01f7
git clone --depth 1 --branch v25.12.6 https://github.com/openwrt/openwrt.git "$build_dir"
cd -- "$build_dir"
[[ $(git rev-parse HEAD) == "$base_commit" ]] || { echo 'Unexpected release commit.' >&2; exit 1; }
git apply --check "$kit_dir/patches/0001-netcraze-nc3910.patch"
git apply "$kit_dir/patches/0001-netcraze-nc3910.patch"
cp "$kit_dir/evidence/feeds.buildinfo" feeds.conf
cat >> feeds.conf <<'VPN_FEEDS'
src-git amneziawg https://github.com/Slava-Shchipunov/awg-openwrt.git^22ccd8aaf6dce86184b6476493098ed8609e6a9c
src-git podkop https://github.com/itdoginfo/podkop.git^da8bd40983aaab4d29614d38c8d6214d0a217e3e
VPN_FEEDS
export PODKOP_VERSION=0.7.24
./scripts/feeds update -a
./scripts/feeds install -a
cp "$kit_dir/config.seed" .config
mkdir -p files/etc/uci-defaults
cp "$kit_dir/files/etc/uci-defaults/99-nc3910-lan" files/etc/uci-defaults/
# Retain a configured LAN during sysupgrade; use the requested subnet on a fresh install.
cat > files/etc/uci-defaults/99-nc3910-lan <<'LAN_DEFAULTS'
#!/bin/sh
address=$(uci -q get network.lan.ipaddr)
case "$address" in
    ''|192.168.1.1) uci set network.lan.ipaddr='192.168.1.1/24'; uci commit network ;;
esac
exit 0
LAN_DEFAULTS
# VPN routing is enabled only after a real client profile has been configured.
cat > files/etc/uci-defaults/98-nc3910-vpn <<'VPN_DEFAULTS'
#!/bin/sh
if [ -z "$(uci -q get network.awg0.private_key)" ]; then
    /etc/init.d/podkop disable
    /etc/init.d/sing-box disable
fi
exit 0
VPN_DEFAULTS
chmod 755 files/etc/uci-defaults/98-nc3910-vpn files/etc/uci-defaults/99-nc3910-lan
make defconfig
grep -qx 'CONFIG_TARGET_mediatek_filogic_DEVICE_netcraze_nc-3910=y' .config
for package in kmod-amneziawg amneziawg-tools luci-proto-amneziawg podkop luci-app-podkop sing-box kmod-nft-tproxy kmod-tun; do
    grep -qx "CONFIG_PACKAGE_${package}=y" .config || { echo "Missing VPN package: $package" >&2; exit 1; }
done
make download -j4
make -j"${JOBS:-2}" V=s 2>&1 | tee build.log
image_dir="$build_dir/bin/targets/mediatek/filogic"
shopt -s nullglob
factory_images=("$image_dir"/*-mediatek-filogic-netcraze_nc-3910-squashfs-factory.bin)
[[ ${#factory_images[@]} == 1 ]] || { echo 'Expected exactly one NC-3910 factory image.' >&2; exit 1; }
factory=${factory_images[0]}
python3 "$kit_dir/tools/verify_factory.py" "$factory" | tee "$image_dir/nc3910-container-check.json"
cp .config "$image_dir/nc3910-build.config"
git diff > "$image_dir/nc3910-source.patch"
cp "$kit_dir/patches/0001-netcraze-nc3910.patch" "$image_dir/nc3910-complete.patch"
echo "Build artifacts: $image_dir"
echo 'Container validated; hardware boot test is still required. Nothing was flashed.'
