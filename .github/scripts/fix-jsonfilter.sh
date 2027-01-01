#!/usr/bin/env bash
# 修复 jsonfilter stdin 管道回归（上游 openwrt#22439 / openwrt/packages#28873）。
#
# 背景：25.12.0 基线的 jsonfilter-2026.03.12 (e086664e) 因上游提交 e5a07f4
# "main: defer processing until options are processed" 弄坏了管道读 STDIN：
#   `ubus call ... | jsonfilter -e ...` 与 `ip ... | jsonfilter -e ...` 全部
#   无输出并 rc=1。ddns-scripts 接口法取 IP、jshn/jsoncmd 系工具均受影响，
#   只有改用 -s 传参才能绕开。
#
# 官方修复：openwrt 25.12.1 `827b8c8` —— jsonfilter bump 到 Git HEAD
# 2026-03-16 (b9034210)，含 d67578d "fix stdin parsing after option deferral"
# 与 b903421 "fix multiple -e/-t expressions after option deferral"。
# 本脚本直接对齐该修复（改 package/utils/jsonfilter/Makefile 三行）；
# 基线已 >= 2026-03-16 时自动跳过。
#
# 用法: fix-jsonfilter.sh <src_dir>
set -euo pipefail
SRC="${1:?usage: fix-jsonfilter.sh <src_dir>}"
MK="$SRC/package/utils/jsonfilter/Makefile"

FIXED_VER="b9034210bd331749673416c6bf389cccd4e23610"     # 2026-03-16 HEAD
FIXED_DATE="2026-03-16"
FIXED_HASH="e8616b3eee53c6dd3420a7d800337e13a61e1333dfbd8551b50ab15bafd94a0e"

if [ ! -f "$MK" ]; then
  echo "[warn] 未找到 $MK，基线结构可能变动，跳过（ddns 接口法仍不可用，web 法不受影响）"
  exit 0
fi

CUR=$(grep -m1 '^PKG_SOURCE_VERSION:=' "$MK" | cut -d:= -f2 | tr -d '[:space:]' || true)
if [ "$CUR" = "$FIXED_VER" ]; then
  echo "[fix-jsonfilter] 基线已含修复（$FIXED_VER），无需处理"
  exit 0
fi

sed -i \
  -e "s|^PKG_SOURCE_DATE:=.*|PKG_SOURCE_DATE:=$FIXED_DATE|" \
  -e "s|^PKG_SOURCE_VERSION:=.*|PKG_SOURCE_VERSION:=$FIXED_VER|" \
  -e "s|^PKG_MIRROR_HASH:=.*|PKG_MIRROR_HASH:=$FIXED_HASH|" \
  "$MK"

echo "[fix-jsonfilter] 修改结果："
grep -E '^PKG_SOURCE_(DATE|VERSION)|^PKG_MIRROR_HASH' "$MK"
echo "[fix-jsonfilter] jsonfilter 已对齐 25.12.1 官方修复（stdin 管道回归 openwrt#22439）"
