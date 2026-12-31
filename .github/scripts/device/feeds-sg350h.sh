#!/usr/bin/env bash
# sg350h feeds 差异段。用法: feeds-sg350h.sh <src_dir> [feeds-post]
set -euo pipefail
SRC="${1:?usage: feeds-sg350h.sh <src_dir> [feeds-post]}"
MODE="${2:-}"

if [ -z "$MODE" ]; then
  # EasyMesh R2（prplMesh 6.2.0 + 盲插自动接管脚本）：fxfall 2026-12-18 实验 feed。
  # 不想用则删掉此行 + configs/sg350h.config 里的 prplmesh 两行
  echo "src-git zmesh https://github.com/fxfall/zmesh-prplmesh.git" >> "$SRC/feeds.conf.default"
  # 内嵌 VIKINGYFY 两应用（与 pt1500 同款：feed 方式触发 scripts/feeds 静默
  # exit 1，改用内嵌模式；miniupnpd 内嵌版(20261222+租期补丁)压过 packages
  # feed 的 2.3.11）。sg350h 校验清单里的 wolultra/miniupnpd-nftables 依赖它们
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

# feeds-post：无额外操作。
# 注：ADG 自 v18 起走 Plan B（预编译注入），feed 版 adguardhome 与自制 zh po
# 注入已退役（go-mod-cache 三次残缺翻车，见 inject-adguardhome.sh 头注）
echo "[device feeds-post] sg350h 无 feeds 后置操作"
