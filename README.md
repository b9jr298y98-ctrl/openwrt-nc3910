# Experimental OpenWrt for Keenetic Extra KN-1710

Builds OpenWrt 25.12.6 for the MT7628A/128 MiB RAM/32 MiB SPI NOR KN-1710.
Sources and package feeds are pinned. This is a new hardware port, not a
relabelled Extra II binary. Boot testing and bootloader acceptance remain
unverified. It must not be substituted for KN-1711 or KN-1713.

The device tree uses reset GPIO38, WPS GPIO37, FN GPIO5, Wi-Fi LED GPIO4,
power LED GPIO11, internet LED GPIO44 and USB power GPIO6. The pinmux includes
i2c, refclk and wdt as GPIO. The FN indicator is connected to MT7612 GPIO0;
it is deliberately left unsupported because its driver route is unverified.
Model: `Keenetic Extra (KN-1710)`; compatible: `keenetic,kn-1710`;
ZNBG device identifier: `0x801710`.

The stock flash has two noncontiguous firmware banks of 14912 KiB each.
OpenWrt combines these banks into a 29824 KiB virtual firmware partition.
Bootloader, calibration and other intervening partitions remain read-only.
Stock dual-firmware switching is not preserved by this layout.

Two configurations are built from the same source tree:

- `bootstrap`: LuCI with Russian translation, small factory image, sysupgrade
  image and initramfs. Factory payload is restricted to one firmware bank.
- `full`: AmneziaWG kernel module, utilities and LuCI protocol, Podkop with its
  LuCI interface and full sing-box. The full sysupgrade image uses both banks;
  an oversized factory image is deliberately omitted.

A full sysupgrade image is for an already running compatible OpenWrt system,
not direct upload to KeeneticOS. The recovery filename and acceptance procedure
for initial installation must be established separately; this repository does
not flash routers. Size, CRC, model, GPIO and partition checks are build gates,
but are not a hardware boot test.

Default LAN on a fresh installation is `192.168.100.1/24`. Wi-Fi remains at
OpenWrt defaults. AmneziaWG and Podkop contain no user profile, server address,
key or household configuration. Podkop and sing-box are disabled initially.
With 128 MiB RAM, proxy throughput and large rule sets require live testing.
The 32 MiB flash also limits later on-device package upgrades; rebuilding the
image is preferable to assuming there will be room for a second sing-box copy.

In the cloud repository, this branch carries the self-contained source archive
`kn1710-build-kit.tar.gz`; extract it into a new directory first. Use the build
script inside that archive (the repository root also retains the NC-3910 kit).
The `Build KN-1710 OpenWrt with VPN` workflow builds bootstrap and full in
parallel, triggered by changes to this archive or the KN-1710 workflow.

Inside the extracted kit, run `bash build-linux.sh /absolute/new/build/path` on a Linux machine with
OpenWrt build dependencies and at least 30 GiB free space. The script checks
both sets of outputs and saves verification results with SHA256 sums.

Hardware evidence: the GPIO assignments and partition map were independently
compared with KN-1710 stock firmware and live device diagnostics. Private
diagnostics and stock firmware exports are not included in this build kit.

Sources:
- https://github.com/openwrt/openwrt/tree/v25.12.6
- https://github.com/Slava-Shchipunov/awg-openwrt
- https://github.com/itdoginfo/podkop/tree/0.7.24
- https://github.com/keenetic/keenetic-sdk/tree/4.03/target/linux/mt7628/KN-1710
