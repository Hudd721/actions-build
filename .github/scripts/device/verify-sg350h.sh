#!/usr/bin/env bash
# sg350h defconfig 后：自愈注入 + 关键配置校验。用法: verify-sg350h.sh <src_dir>
set -euo pipefail
SRC="${1:?usage: verify-sg350h.sh <src_dir>}"
cd "$SRC"

# 主题自愈：config 旧版仍写 vantage 行时被 defconfig 清除，workflow 侧重注
if ! grep -q "^CONFIG_PACKAGE_luci-theme-lusion=y" .config; then
  echo "WARN: luci-theme-lusion 未随 config 进入 .config, workflow 侧自愈注入"
  echo "CONFIG_PACKAGE_luci-theme-lusion=y" >> .config
  make defconfig
fi
# WG 三件套自愈：54eeb5f7 后 ZTE target 不再 select，config 显式行依赖仓库
# configs/ 是否为最新版；缺失则重注一次再规范化（若包定义被上游删除，defconfig
# 会二次清除，随后校验失败并输出诊断——即真正的上游级问题）
if ! grep -q "^CONFIG_PACKAGE_kmod-wireguard=y" .config; then
  echo "WARN: kmod-wireguard 未随 config 进入 .config, workflow 侧自愈注入"
  for pkg in kmod-wireguard wireguard-tools luci-proto-wireguard; do
    grep -q "^CONFIG_PACKAGE_${pkg}=y" .config || echo "CONFIG_PACKAGE_${pkg}=y" >> .config
  done
  printf '\nCONFIG_DEVEL=y\nCONFIG_CCACHE=y\n' >> .config
  make defconfig
fi

echo "=== 关键配置校验 ==="
grep -q "^CONFIG_TARGET_zte_zx279133_DEVICE_star_sg350h=y" .config || { echo "MISSING: device profile"; exit 1; }
grep -q "^CONFIG_PACKAGE_luci-theme-lusion=y" .config || { echo "MISSING: luci-theme-lusion (主题, workflow 内嵌)"; exit 1; }
grep -q "^CONFIG_PACKAGE_luci-app-fwupdate=y" .config || { echo "WARN: luci-app-fwupdate not selected (OTA 不可用)"; }
grep -q "^CONFIG_PACKAGE_prplmesh=y" .config || { echo "WARN: prplmesh (EasyMesh) not selected — 检查 zmesh feed 是否正常"; }
grep -q "^CONFIG_PACKAGE_prplmesh-helper=y" .config || { echo "WARN: prplmesh-helper not selected"; }
grep -q "^CONFIG_PACKAGE_etherwake=y" .config || { echo "MISSING: etherwake (WOL)"; exit 1; }
grep -q "^CONFIG_PACKAGE_luci-app-wolultra=y" .config || { echo "MISSING: luci-app-wolultra (WOL 面板)"; exit 1; }
grep -q "^CONFIG_PACKAGE_zmeshd=y" .config || { echo "MISSING: zmeshd (ZMesh AC 主控)"; exit 1; }
grep -q "^CONFIG_PACKAGE_luci-app-zmesh=y" .config || { echo "MISSING: luci-app-zmesh (Mesh 组网页面)"; exit 1; }
grep -q "^CONFIG_PACKAGE_miniupnpd-nftables=y" .config || { echo "MISSING: miniupnpd-nftables (UPnP，默认关闭)"; exit 1; }
grep -q "^CONFIG_PACKAGE_luci-app-upnp=y" .config || { echo "MISSING: luci-app-upnp (UPnP 面板)"; exit 1; }
grep -q "^CONFIG_PACKAGE_vnstat2=y" .config || { echo "MISSING: vnstat2 (流量统计)"; exit 1; }
grep -q "^CONFIG_PACKAGE_luci-app-vnstat2=y" .config || { echo "MISSING: luci-app-vnstat2 (流量统计面板)"; exit 1; }
grep -q "^CONFIG_PACKAGE_luci-i18n-wolultra-zh-cn=y" .config || { echo "MISSING: luci-i18n-wolultra-zh-cn (WOL 中文包)"; exit 1; }
grep -q "^CONFIG_PACKAGE_luci-app-samba4=y" .config || { echo "MISSING: luci-app-samba4 (Samba4)"; exit 1; }
# WG 三件套显式校验（上游 54eeb5f7 移除 ZTE target 默认包，必须 config 显式声明）
grep -q "^CONFIG_PACKAGE_kmod-wireguard=y" .config || {
  echo "MISSING: kmod-wireguard (自愈注入后仍缺失 = 包定义可能被上游移除)"
  echo "--- 诊断: .config 中 wireguard 相关行 ---"
  grep -i wireguard .config || echo "(.config 中无任何 wireguard 符号)"
  echo "--- 诊断: 树内包定义存在性 ---"
  grep -rn "KernelPackage/wireguard$" package/kernel/linux/modules/ 2>/dev/null || echo "(kmod-wireguard 包定义不在树内)"
  exit 1
}
grep -q "^CONFIG_PACKAGE_wireguard-tools=y" .config || { echo "MISSING: wireguard-tools"; exit 1; }
grep -q "^CONFIG_PACKAGE_luci-proto-wireguard=y" .config || { echo "MISSING: luci-proto-wireguard"; exit 1; }
grep -q "^CONFIG_PACKAGE_samba4-server=y" .config || { echo "MISSING: samba4-server"; exit 1; }
echo "[OK] star_sg350h 配置校验通过"
