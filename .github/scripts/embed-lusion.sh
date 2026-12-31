#!/usr/bin/env bash
# 内嵌 Lusion 主题（2026-12-31 用户指定，替代 vantage；lusion 仓库根即包体，
# 自带 /etc/config/lusion 与 uci-defaults 85_luci-theme-lusion，首启自动切默认主题。
# 依赖 rpcd-mod-ucode/ucode-mod-* 在两棵源码树内已齐）。
# 用法: embed-lusion.sh <src_dir>
set -euo pipefail
SRC="${1:?usage: embed-lusion.sh <src_dir>}"
# GitHub 拒绝按历史 SHA 拉取，checkout 仅在 SHA==tip 时生效；上游前进后沿用最新
git clone -q --depth=1 https://github.com/cheneylaw/luci-theme-lusion.git /tmp/lusion-src
(cd /tmp/lusion-src && git checkout -q dabed6801799adaa889aa562d7524cd038aafb89) \
  || echo "[warn] lusion 已前进到 $(git -C /tmp/lusion-src rev-parse --short HEAD)，编译沿用最新"
rm -rf "$SRC/package/luci-theme-lusion" && mkdir -p "$SRC/package/luci-theme-lusion"
cp -a /tmp/lusion-src/. "$SRC/package/luci-theme-lusion/"
echo "[embed] luci-theme-lusion 已内嵌进 package/"
