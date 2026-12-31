#!/usr/bin/env bash
# 内嵌 Lusion 主题（用户指定主题；lusion 仓库根即包体，自带 /etc/config/lusion
# 与 uci-defaults 85_luci-theme-lusion，首启自动切默认主题）。
# 用法: embed-lusion.sh <src_dir>
#
# v49 修复：GitHub 浅 clone 下 checkout 历史 SHA 必失败、导致"沿用 tip"随机
# 漂移。改用 --filter=blob:none partial clone（含全部 commit 历史），钉版真正
# 生效；并删除包内 root/usr/share/rpcd/ucode/luci.wolultra——该文件与内嵌的
# luci-app-wolultra（VIKINGYFY）同名冲突（apk 严格拒绝 overwrite，2027-01-01
# pt 编译实锤），wolultra 内嵌版自带此文件，删除后由其独占，功能不缺。
set -euo pipefail
SRC="${1:?usage: embed-lusion.sh <src_dir>}"
LUSION_PIN="dabed6801799adaa889aa562d7524cd038aafb89"   # v0.3.4

git clone -q --filter=blob:none --no-checkout \
  https://github.com/cheneylaw/luci-theme-lusion.git /tmp/lusion-src
(cd /tmp/lusion-src && git checkout -q "$LUSION_PIN") \
  || { (cd /tmp/lusion-src && git fetch -q origin "$LUSION_PIN" \
        && git checkout -q FETCH_HEAD); } \
  || echo "[warn] lusion 钉 $LUSION_PIN 失败，沿用最新 tip: $(git -C /tmp/lusion-src rev-parse --short HEAD)"

rm -rf "$SRC/package/luci-theme-lusion" && mkdir -p "$SRC/package/luci-theme-lusion"
cp -a /tmp/lusion-src/. "$SRC/package/luci-theme-lusion/"
# 与内嵌 luci-app-wolultra 的同名 rpcd ucode 文件冲突，删除（wolultra 版自带）
rm -f "$SRC/package/luci-theme-lusion/root/usr/share/rpcd/ucode/luci.wolultra" \
      "$SRC/package/luci-theme-lusion/usr/share/rpcd/ucode/luci.wolultra"
echo "[embed] luci-theme-lusion 已内嵌（钉 $LUSION_PIN），wolultra 冲突文件已清除"
