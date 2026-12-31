#!/usr/bin/env bash
# q30pro feeds 差异段。用法: feeds-q30pro.sh <src_dir> [feeds-post]
set -euo pipefail
SRC="${1:?usage: feeds-q30pro.sh <src_dir> [feeds-post]}"
MODE="${2:-}"

if [ -z "$MODE" ]; then
  # lucky（含守护进程二进制内嵌 + LuCI 面板）：sirpdboy 打包，
  # lucky 包在编译期从 gdy666/lucky Release 拉取官方预编译二进制
  echo "src-git lucky https://github.com/sirpdboy/luci-app-lucky.git" >> "$SRC/feeds.conf.default"
  # fxfall/ZWRT 的 luci feed 自带 luci-app-adguardhome，
  # 无需 immortalwrt master 补充 feed
  exit 0
fi

# feeds-post：ADG 中文 po 注入（必须在 feeds install 之前）
# fxfall 的应用只有 en 语言（无 zh_Hans），注入后 luci.mk 生成
# luci-i18n-adguardhome-zh-cn 并被 LUCI_LANG_zh_Hans 选中
./scripts/feeds install luci-app-adguardhome
mkdir -p feeds/luci/applications/luci-app-adguardhome/po/zh_Hans
cp "$GITHUB_WORKSPACE/i18n/luci-app-adguardhome/zh_Hans.po" \
  feeds/luci/applications/luci-app-adguardhome/po/zh_Hans/adguardhome.po
echo "[i18n] adguardhome 中文 po 已注入"
