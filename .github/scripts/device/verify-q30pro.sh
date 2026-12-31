#!/usr/bin/env bash
# q30pro defconfig 后：关键配置校验。用法: verify-q30pro.sh <src_dir>
set -euo pipefail
SRC="${1:?usage: verify-q30pro.sh <src_dir>}"
cd "$SRC"

echo "=== 关键配置校验 ==="
grep -q "^CONFIG_TARGET_mediatek_filogic_DEVICE_jcg_q30-pro=y" .config || { echo "MISSING: device profile (jcg_q30-pro)"; exit 1; }
grep -q "^CONFIG_PACKAGE_luci=y" .config || { echo "MISSING: luci"; exit 1; }
grep -q "^CONFIG_PACKAGE_uhttpd=y" .config || { echo "MISSING: uhttpd (web server)"; exit 1; }
grep -q "^CONFIG_PACKAGE_luci-base=y" .config || { echo "MISSING: luci-base"; exit 1; }
grep -q "^CONFIG_PACKAGE_luci-app-firewall=y" .config || { echo "MISSING: luci-app-firewall"; exit 1; }
grep -q "^CONFIG_LUCI_LANG_zh_Hans=y" .config || { echo "MISSING: CONFIG_LUCI_LANG_zh_Hans (中文语言包伞开关)"; exit 1; }
grep -q "^CONFIG_PACKAGE_luci-i18n-base-zh-cn=y" .config || { echo "MISSING: luci-i18n-base-zh-cn (伞开关未生效)"; exit 1; }
grep -q "^CONFIG_PACKAGE_adguardhome=y" .config || { echo "MISSING: adguardhome"; exit 1; }
grep -q "^CONFIG_PACKAGE_luci-app-adguardhome=y" .config || { echo "MISSING: luci-app-adguardhome"; exit 1; }
grep -q "^CONFIG_PACKAGE_luci-i18n-adguardhome-zh-cn=y" .config || { echo "MISSING: luci-i18n-adguardhome-zh-cn (ADG 中文包)"; exit 1; }
grep -q "^CONFIG_PACKAGE_lucky=y" .config || { echo "MISSING: lucky (守护进程)"; exit 1; }
grep -q "^CONFIG_PACKAGE_luci-app-lucky=y" .config || { echo "MISSING: luci-app-lucky (lucky 面板)"; exit 1; }
echo "[OK] jcg_q30-pro + LuCI 中文 + AdGuard Home + Lucky 配置校验通过"
