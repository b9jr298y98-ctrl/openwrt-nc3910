# Experimental OpenWrt for Netcraze NC-3910

Cloud build of OpenWrt 25.12.6 for Netcraze Challenger NC-3910. This is an experimental adaptation; hardware boot testing is pending. Building an image does not establish that it is safe to flash.

Based on the KN-3910 port by Ioann Komarov: https://github.com/openwrt/openwrt/pull/25498 (commit a3b0c0c549d8a2ad99463c806c9ece9fef87c829). The 12 physical partition offsets and sizes were checked against an NC-3910 stock diagnostic log. GPIOs and bootloader acceptance have not been independently tested on NC-3910. Source file licenses are preserved in the patch.

## Build

Open Actions → Build NC-3910 OpenWrt → Run workflow. Download the nc3910-experimental-firmware artifact after success. Build logs are retained even on failure. Artifacts expire after three days.

The workflow uses a disposable Ubuntu 24.04 GitHub runner, frees space from unused SDKs and requires at least 30 GiB before compiling. It pins OpenWrt and feed revisions. Standard hosted runners are free for public repositories, subject to GitHub service rules.

The build contains LuCI and its Russian translation. Default LAN address: 192.168.100.1. No household network credentials or diagnostic files are included.

The NC-3910 factory container uses device ID 0xC03910. The validator checks this ID, CRC32 and the FIT header. The port combines both stock firmware partitions; it does not preserve stock dual-firmware switching. Bootloader and calibration partitions are marked read-only.

No flashing is performed by this repository. A factory image targets first installation through the device-specific recovery procedure; sysupgrade is for an existing OpenWrt installation. Recovery acceptance on NC-3910 still requires verification. Do not substitute an image for KN-3911.
