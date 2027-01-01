#!/usr/bin/env bash
# 内嵌 Lusion 主题（用户指定主题；lusion 仓库根即包体，自带 /etc/config/lusion
# 与 uci-defaults 85_luci-theme-lusion，首启自动切默认主题）。
# 用法: embed-lusion.sh <src_dir>
#
# v53 改动：默认不再钉死版本。每次构建拉取 cheneylaw/luci-theme-lusion
# 最新 release tag（该主题更新频繁，v0.3.4→v0.3.6 仅隔数日）。API 限流
# 等失败场景回退 master tip，不阻断编译。需要临时钉版时用环境变量
# LUSION_PIN=<sha|tag> 覆盖，兼容旧行为。
#
# v49 修复：GitHub 浅 clone 下 checkout 历史 SHA 必失败、导致"沿用 tip"随机
# 漂移。改用 --filter=blob:none partial clone（含全部 commit 历史），钉版真正
# 生效；并删除包内 root/usr/share/rpcd/ucode/luci.wolultra——该文件与内嵌的
# luci-app-wolultra（VIKINGYFY）同名冲突（apk 严格拒绝 overwrite，2027-01-01
# pt 编译实锤），wolultra 内嵌版自带此文件，删除后由其独占，功能不缺。
set -euo pipefail
SRC="${1:?usage: embed-lusion.sh <src_dir>}"
LUSION_PIN="${LUSION_PIN:-}"
LUSION_TAG=""

git clone -q --filter=blob:none --no-checkout \
  https://github.com/cheneylaw/luci-theme-lusion.git /tmp/lusion-src

if [ -z "$LUSION_PIN" ]; then
  # 取最新 release tag；API 限流/超时则留空，回退 master tip
  LUSION_TAG=$(curl -fsSL --max-time 20 \
    https://api.github.com/repos/cheneylaw/luci-theme-lusion/releases/latest \
    | grep -o '"tag_name": *"[^"]*"' | head -1 | cut -d'"' -f4 || true)
  if [ -n "$LUSION_TAG" ]; then
    # 解析 tag 指向的 commit（annotated tag 取 peeled ^{}）
    PIN=$(git -C /tmp/lusion-src ls-remote --tags origin "refs/tags/${LUSION_TAG}^{}" \
          | awk '{print $1}' | head -1)
    [ -z "$PIN" ] && PIN=$(git -C /tmp/lusion-src ls-remote --tags origin "refs/tags/${LUSION_TAG}" \
          | awk '{print $1}' | head -1)
    if [ -n "$PIN" ]; then
      LUSION_PIN="$PIN"
      echo "[embed] lusion 最新 release: $LUSION_TAG ($LUSION_PIN)"
    fi
  fi
fi

if [ -n "$LUSION_PIN" ]; then
  (cd /tmp/lusion-src && git checkout -q "$LUSION_PIN") \
    || { (cd /tmp/lusion-src && git fetch -q origin "$LUSION_PIN" \
          && git checkout -q FETCH_HEAD); } \
    || { echo "[warn] lusion 钉 $LUSION_PIN 失败，沿用最新 tip: $(git -C /tmp/lusion-src rev-parse --short HEAD)"; LUSION_PIN=""; LUSION_TAG=""; }
else
  echo "[warn] lusion 未能确定最新 release（API 限流？），使用 master tip: $(git -C /tmp/lusion-src rev-parse --short HEAD)"
fi

rm -rf "$SRC/package/luci-theme-lusion" && mkdir -p "$SRC/package/luci-theme-lusion"
cp -a /tmp/lusion-src/. "$SRC/package/luci-theme-lusion/"
# 与内嵌 luci-app-wolultra 的同名 rpcd ucode 文件冲突，删除（wolultra 版自带）
rm -f "$SRC/package/luci-theme-lusion/root/usr/share/rpcd/ucode/luci.wolultra" \
      "$SRC/package/luci-theme-lusion/usr/share/rpcd/ucode/luci.wolultra"
VER_NOTE="${LUSION_TAG:-${LUSION_PIN:+钉 $LUSION_PIN}}"
echo "[embed] luci-theme-lusion 已内嵌（${VER_NOTE:-master tip}），wolultra 冲突文件已清除"
