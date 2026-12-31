#!/usr/bin/env bash
# sg350h feeds 差异段。用法: feeds-sg350h.sh <src_dir> [feeds-post]
set -euo pipefail
SRC="${1:?usage: feeds-sg350h.sh <src_dir> [feeds-post]}"
MODE="${2:-}"

if [ -z "$MODE" ]; then
  # EasyMesh R2（prplMesh 6.2.0 + 盲插自动接管脚本）：fxfall 2026-12-18 实验 feed。
  # 不想用则删掉此行 + configs/sg350h.config 里的 prplmesh 两行
  echo "src-git zmesh https://github.com/fxfall/zmesh-prplmesh.git" >> "$SRC/feeds.conf.default"
  bash "$(dirname "$0")/../embed-lusion.sh" "$SRC"
  exit 0
fi

# feeds-post：无额外操作。
# 注：ADG 自 v18 起走 Plan B（预编译注入），feed 版 adguardhome 与自制 zh po
# 注入已退役（go-mod-cache 三次残缺翻车，见 inject-adguardhome.sh 头注）
echo "[device feeds-post] sg350h 无 feeds 后置操作"
