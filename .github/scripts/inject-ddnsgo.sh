#!/usr/bin/env bash
# ddns-go 预编译注入（Plan B，单一来源：pt1500h10 与 sg350h 工作流共用）
# 用法: inject-ddnsgo.sh <源码树根目录>   # pt1500=src, sg350h=zwrt
# 产物: <root>/files/usr/bin/ddns-go + files/etc/init.d/ddns-go（procd）
# 注意: ddns-go 不在 manifest 包清单中出现（非 opkg 包），验收走
#       ssh: ls -l /usr/bin/ddns-go + 浏览器 :9876，勿以 LuCI 菜单为凭
set -euo pipefail

ROOT="${1:?用法: inject-ddnsgo.sh <源码树根目录>}"
VERSION="6.18.3"   # 2026-12-21 查证资产存在；升级时改这里 + 校验哈希

mkdir -p "$ROOT/files/usr/bin" "$ROOT/files/etc/init.d"
curl -fsSL --retry 3 --retry-delay 5 -o /tmp/ddnsgo.tar.gz \
  "https://github.com/jeessy2/ddns-go/releases/download/v${VERSION}/ddns-go_${VERSION}_linux_arm64.tar.gz"
rm -rf /tmp/ddnsgo-extract && mkdir -p /tmp/ddnsgo-extract
tar -xzf /tmp/ddnsgo.tar.gz -C /tmp/ddnsgo-extract
BIN="$(find /tmp/ddnsgo-extract -type f -name ddns-go | head -1)"
[ -n "$BIN" ] || { echo "ERROR: 包内未找到 ddns-go 二进制"; exit 1; }
cp "$BIN" "$ROOT/files/usr/bin/ddns-go"
chmod +x "$ROOT/files/usr/bin/ddns-go"
file "$ROOT/files/usr/bin/ddns-go" | grep -q "ELF 64-bit.*ARM aarch64" \
  || { echo "ERROR: 非 aarch64 ELF，二进制校验失败"; exit 1; }

I="$ROOT/files/etc/init.d/ddns-go"
{
  echo '#!/bin/sh /etc/rc.common'
  echo '# ddns-go 官方预编译二进制（Plan B），管理页 http://<ip>:9876'
  echo 'START=98'
  echo 'USE_PROCD=1'
  echo 'start_service() {'
  echo '    mkdir -p /etc/ddns-go    # 配置目录：web 页首次保存前必须存在'
  echo '    procd_open_instance'
  echo '    procd_set_param command /usr/bin/ddns-go -l :9876 -f 300 -c /etc/ddns-go/ddns-go.yaml'
  echo '    procd_set_param respawn 3600 5 0'   # 无限重试：开机早期端口/依赖未就绪时自愈
  echo '    procd_set_param stdout 1'
  echo '    procd_set_param stderr 1'
  echo '    procd_close_instance'
  echo '}'
} > "$I"
chmod +x "$I"
ls -lh "$ROOT/files/usr/bin/ddns-go"
echo "[OK] ddns-go v${VERSION} 注入完成（含 /etc/ddns-go 目录保障）"
