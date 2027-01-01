#!/usr/bin/env bash
# pt1500h10 defconfig 后：自愈注入 + 关键配置校验。用法: verify-pt1500h10.sh <src_dir>
set -euo pipefail
SRC="${1:?usage: verify-pt1500h10.sh <src_dir>}"
cd "$SRC"

# 主题自愈：config 旧版仍写 vantage 行时，vantage 非内嵌包将被 defconfig 清除
if ! grep -q "^CONFIG_PACKAGE_luci-theme-lusion=y" .config; then
  echo "WARN: luci-theme-lusion 未随 config 进入 .config, workflow 侧自愈注入"
  echo "CONFIG_PACKAGE_luci-theme-lusion=y" >> .config
  make defconfig
fi
# DDNS 自愈：2026-12-25 决策引入 ddns-scripts 四件套，仓库旧 config 可能缺整块
if ! grep -q "^CONFIG_PACKAGE_ddns-scripts=y" .config; then
  echo "WARN: ddns-scripts 未随 config 进入 .config, workflow 侧自愈注入"
  for pkg in luci-app-ddns luci-i18n-ddns-zh-cn ddns-scripts ddns-scripts-services ddns-scripts-cloudflare; do
    grep -q "^CONFIG_PACKAGE_${pkg}=y" .config || echo "CONFIG_PACKAGE_${pkg}=y" >> .config
  done
  printf '\nCONFIG_DEVEL=y\nCONFIG_CCACHE=y\n' >> .config
  make defconfig
fi

echo "=== 关键配置校验 ==="
grep -q "^CONFIG_TARGET_taurus_generic_DEVICE_youhua_pt1500_h10_2p5g=y" .config || { echo "MISSING: device profile"; exit 1; }
grep -q "^CONFIG_PACKAGE_luci=y" .config || { echo "MISSING: luci"; exit 1; }
grep -q "^CONFIG_PACKAGE_luci-theme-lusion=y" .config || { echo "MISSING: luci-theme-lusion (主题, workflow 内嵌)"; exit 1; }
grep -q "^CONFIG_PACKAGE_uhttpd=y" .config || { echo "MISSING: uhttpd (web server)"; exit 1; }
grep -q "^CONFIG_PACKAGE_luci-base=y" .config || { echo "MISSING: luci-base"; exit 1; }
grep -q "^CONFIG_PACKAGE_luci-app-firewall=y" .config || { echo "MISSING: luci-app-firewall"; exit 1; }
grep -q "^CONFIG_LUCI_LANG_zh_Hans=y" .config || { echo "MISSING: CONFIG_LUCI_LANG_zh_Hans (中文语言包伞开关)"; exit 1; }
grep -q "^CONFIG_PACKAGE_luci-i18n-base-zh-cn=y" .config || { echo "MISSING: luci-i18n-base-zh-cn (伞开关未生效)"; exit 1; }
grep -q "^CONFIG_PACKAGE_luci-i18n-rtl9617c-multiwan-zh-cn=y" .config || { echo "MISSING: luci-i18n-rtl9617c-multiwan-zh-cn (多WAN中文包)"; exit 1; }
grep -q "^CONFIG_PACKAGE_luci-i18n-rtl9617c-iptv-v2-zh-cn=y" .config || { echo "MISSING: luci-i18n-rtl9617c-iptv-v2-zh-cn (IPTV中文包,作者包定义无自动钩子)"; exit 1; }
grep -q "^CONFIG_PACKAGE_luci-app-rtl9617c-pon=y" .config || { echo "MISSING: luci-app-rtl9617c-pon (PON 管理面板)"; exit 1; }
grep -q "^CONFIG_PACKAGE_luci-app-rtl9617c-qos-v2=y" .config || { echo "MISSING: luci-app-rtl9617c-qos-v2 (QoS 面板)"; exit 1; }
grep -q "^CONFIG_PACKAGE_luci-app-rtl9617c-multiwan=y" .config || { echo "MISSING: luci-app-rtl9617c-multiwan (多WAN面板)"; exit 1; }
# v53 补：rtl9617c-toys feed 挂件（PON bridge 为核心特色，缺失即失败，防 feed 漂移静默丢包）
grep -q "^CONFIG_PACKAGE_luci-app-rtl9617c-pon-bridge=y" .config || { echo "MISSING: luci-app-rtl9617c-pon-bridge (PON bridge 硬件桥接助手, toys feed)"; exit 1; }
grep -q "^CONFIG_PACKAGE_luci-app-rtl9617c-client-stats=y" .config || { echo "MISSING: luci-app-rtl9617c-client-stats (客户端统计, toys feed)"; exit 1; }
grep -q "^CONFIG_PACKAGE_luci-app-rtl9617c-status-temp=y" .config || { echo "MISSING: luci-app-rtl9617c-status-temp (状态页温度, toys feed)"; exit 1; }
grep -q "^CONFIG_PACKAGE_rtp2httpd=y" .config || { echo "MISSING: rtp2httpd (IPTV组播转单播)"; exit 1; }
grep -q "^CONFIG_PACKAGE_luci-app-rtp2httpd=y" .config || { echo "MISSING: luci-app-rtp2httpd (rtp2httpd面板)"; exit 1; }
grep -q "^CONFIG_PACKAGE_wireguard-tools=y" .config || { echo "MISSING: wireguard-tools"; exit 1; }
grep -q "^CONFIG_PACKAGE_kmod-wireguard=y" .config || { echo "MISSING: kmod-wireguard"; exit 1; }
grep -q "^CONFIG_PACKAGE_luci-proto-wireguard=y" .config || { echo "MISSING: luci-proto-wireguard"; exit 1; }
grep -q "^CONFIG_PACKAGE_ddns-scripts=y" .config || { echo "MISSING: ddns-scripts (自愈后仍缺失 = feed 无此包)"; exit 1; }
grep -q "^CONFIG_PACKAGE_ddns-scripts-services=y" .config || { echo "MISSING: ddns-scripts-services (服务商配置档)"; exit 1; }
grep -q "^CONFIG_PACKAGE_ddns-scripts-cloudflare=y" .config || { echo "MISSING: ddns-scripts-cloudflare (CF 更新脚本)"; exit 1; }
grep -q "^CONFIG_PACKAGE_luci-app-ddns=y" .config || { echo "MISSING: luci-app-ddns (DDNS 面板)"; exit 1; }
grep -q "^# CONFIG_PACKAGE_adguardhome is not set" .config || { echo "MISSING: adguardhome 应禁用（Plan B 预编译二进制注入）"; exit 1; }
grep -q "^CONFIG_PACKAGE_etherwake=y" .config || { echo "MISSING: etherwake (WOL)"; exit 1; }
grep -q "^CONFIG_PACKAGE_luci-app-wolultra=y" .config || { echo "MISSING: luci-app-wolultra (WOL 面板)"; exit 1; }
grep -q "^CONFIG_PACKAGE_miniupnpd-nftables=y" .config || { echo "MISSING: miniupnpd-nftables (UPnP，默认关闭)"; exit 1; }
grep -q "^CONFIG_PACKAGE_luci-app-upnp=y" .config || { echo "MISSING: luci-app-upnp (UPnP 面板)"; exit 1; }
grep -q "^CONFIG_PACKAGE_vnstat2=y" .config || { echo "MISSING: vnstat2 (流量统计)"; exit 1; }
grep -q "^CONFIG_PACKAGE_luci-app-vnstat2=y" .config || { echo "MISSING: luci-app-vnstat2 (流量统计面板)"; exit 1; }
grep -q "^CONFIG_PACKAGE_luci-i18n-wolultra-zh-cn=y" .config || { echo "MISSING: luci-i18n-wolultra-zh-cn (WOL 中文包)"; exit 1; }
echo "[OK] 机型 + LuCI 中文 + RTL9617C 面板 + WireGuard + ADG 预编译版 + WOL 配置校验通过"
