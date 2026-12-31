#!/usr/bin/env bash
# pt1500h10 feeds 差异段。用法: feeds-pt1500h10.sh <src_dir> [feeds-post]
#   无 $2   = feeds update 之前：树内内嵌包（VIKINGYFY 两应用 + Lusion）
#   feeds-post = feeds update 之后：rtl9617c 子模块 / multiwan 锁版本 / LuCI 补丁
set -euo pipefail
SRC="${1:?usage: feeds-pt1500h10.sh <src_dir> [feeds-post]}"
MODE="${2:-}"

if [ -z "$MODE" ]; then
  # 内嵌 VIKINGYFY 两应用（v24：feed 方式触发 scripts/feeds 静默 exit 1，
  # 改用内嵌模式——package/ 树内嵌包天然优先于同名 feed 包，
  # miniupnpd 内嵌版(20261222+租期补丁)自动压过 packages feed 的 2.3.11）
  # partial clone 真钉 c7ccfed（miniupnpd 租期补丁版；浅 clone checkout 历史
  # SHA 必失败导致沿用 tip，2027-01-01 实锤随机漂移不可接受）
  git clone -q --filter=blob:none --no-checkout https://github.com/VIKINGYFY/packages.git /tmp/vk-src
  (cd /tmp/vk-src && git checkout -q c7ccfed34777) \
    || { (cd /tmp/vk-src && git fetch -q origin c7ccfed34777 \
          && git checkout -q FETCH_HEAD); } \
    || echo "[warn] VIKINGYFY 钉 c7ccfed34777 失败，沿用最新 tip: $(git -C /tmp/vk-src rev-parse --short HEAD)"
  rm -rf "$SRC/package/luci-app-wolultra" "$SRC/package/miniupnpd"
  cp -a /tmp/vk-src/luci-app-wolultra "$SRC/package/"
  cp -a /tmp/vk-src/miniupnpd "$SRC/package/"
  bash "$(dirname "$0")/../embed-lusion.sh" "$SRC"
  exit 0
fi

# feeds-post
if [ -f "$SRC/feeds/rtl9617c/.gitmodules" ]; then
  (cd "$SRC/feeds/rtl9617c" && git submodule update --init --recursive)
fi
# 锁定 multiwan 到已确认版本 d237b16（防 feed 子模块指针漂移导致不可复现编译）
(cd "$SRC/feeds/rtl9617c/luci-app-rtl9617c-multiwan" 2>/dev/null && \
  git checkout d237b16cfb9416c730ef3a2e7e8c3a6c462c7bfe) || true
# LuCI 首页温度与硬件熵源补丁（feed 作者提供，幂等）
if [ -x "$SRC/feeds/rtl9617c/apply-luci-patches.sh" ]; then
  "$SRC/feeds/rtl9617c/apply-luci-patches.sh" "$SRC" || true
fi
