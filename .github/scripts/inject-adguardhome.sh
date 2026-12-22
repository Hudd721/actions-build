#!/usr/bin/env bash
# AdGuardHome 预编译注入（Plan B，单一来源：pt1500h10 与 sg350h 工作流共用）
# 用法: inject-adguardhome.sh <源码树根目录>   # pt1500=src, sg350h=zwrt
# 病根: packages feed 源码编译 ADG 依赖 go-mod-cache，Actions 缓存三次残缺
#       解压（2026-12-19/21/22 sg350h 再翻车同一签名），预编译二进制根治。
# 产物: <root>/files/usr/bin/AdGuardHome + files/etc/init.d/adguardhome（procd）
# 依赖: yaml 由 overlay <设备>/adguardhome 模块提供；启用由 buildroot rc.d 自动完成
# 验收: ssh 后 :3000 可达即成；此包非 opkg 管理，不出现在 release manifest
set -euo pipefail

ROOT="${1:?用法: inject-adguardhome.sh <源码树根目录>}"
VERSION="1.0.2"   # 与 pt1500 r37 设备端实证版本一致；升级改这里

mkdir -p "$ROOT/files/usr/bin" "$ROOT/files/etc/init.d"
curl -fsSL --retry 3 --retry-delay 5 -o /tmp/adg.tar.gz \
  "https://github.com/AdguardTeam/AdGuardHome/releases/download/v${VERSION}/AdGuardHome_linux_arm64.tar.gz"
rm -rf /tmp/adg-extract && mkdir -p /tmp/adg-extract
tar -xzf /tmp/adg.tar.gz -C /tmp/adg-extract
BIN="$(find /tmp/adg-extract -type f -name AdGuardHome | head -1)"
[ -n "$BIN" ] || { echo "ERROR: 包内未找到 AdGuardHome 二进制"; exit 1; }
cp "$BIN" "$ROOT/files/usr/bin/AdGuardHome"
chmod +x "$ROOT/files/usr/bin/AdGuardHome"
file "$ROOT/files/usr/bin/AdGuardHome" | grep -q "ELF 64-bit.*ARM aarch64" \
  || { echo "ERROR: 非 aarch64 ELF，二进制校验失败"; exit 1; }

I="$ROOT/files/etc/init.d/adguardhome"
{
  echo '#!/bin/sh /etc/rc.common'
  echo '# AdGuardHome 官方预编译二进制（Plan B），管理页 http://<ip>:3000'
  echo '# 配置: /etc/adguardhome/adguardhome.yaml（overlay 预置）'
  echo '# 内存软上限 128MiB（GOMEMLIMIT）：防止 Go 堆无上限增长触发 OOM 误杀 dnsmasq'
  echo 'START=99'
  echo 'USE_PROCD=1'
  echo 'start_service() {'
  echo '    mkdir -p /etc/adguardhome/work    # work 目录：首启统计/过滤数据落盘'
  echo '    procd_open_instance'
  echo '    procd_set_param command /usr/bin/AdGuardHome --no-check-update -w /etc/adguardhome/work -c /etc/adguardhome/adguardhome.yaml'
  echo '    procd_set_param env GOMEMLIMIT=134217728'
  echo '    # 无限重试（默认仅 5 次）：开机早期 dnsmasq/uci-defaults 尚未完成 53 端口'
  echo '    # 交接时可能瞬时冲突，ADG 空蹬 5 次即永久躺平（r37 设备端实证症状）'
  echo '    procd_set_param respawn 3600 5 0'
  echo '    procd_set_param stdout 1'
  echo '    procd_set_param stderr 1'
  echo '    procd_close_instance'
  echo '}'
} > "$I"
chmod +x "$I"
ls -lh "$ROOT/files/usr/bin/AdGuardHome"
echo "[OK] AdGuardHome v${VERSION} 注入完成（Plan B）"
