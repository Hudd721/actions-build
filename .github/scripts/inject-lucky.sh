#!/bin/sh
# Lucky 预编译注入（Plan B，仿 inject-ddnsgo.sh）
# 版本: v3.8.1 稳定版，取自官方发布站 release.66666.host（GitHub releases 落后）
# 产物: <root>/files/usr/bin/lucky + files/etc/init.d/lucky（procd，管理页 :16601）
# 注意: lucky 非 opkg 包，不出现在 manifest；验收走
#       ssh: ls -l /usr/bin/lucky + 浏览器 :16601，勿以 LuCI 菜单为凭

ROOT="${1:?用法: inject-lucky.sh <源码树根目录>}"   # sg350h=zwrt
VERSION="3.8.1"
URL="https://release.66666.host/v${VERSION}/${VERSION}_lucky/lucky_${VERSION}_Linux_arm64.tar.gz"

mkdir -p "$ROOT/files/usr/bin"

curl -fsSL --retry 3 --retry-delay 5 -o /tmp/lucky.tar.gz "$URL"
rm -rf /tmp/lucky-extract && mkdir -p /tmp/lucky-extract
tar -xzf /tmp/lucky.tar.gz -C /tmp/lucky-extract
BIN="$(find /tmp/lucky-extract -type f -name lucky | head -1)"
[ -n "$BIN" ] || { echo "ERROR: 包内未找到 lucky 二进制"; exit 1; }
cp "$BIN" "$ROOT/files/usr/bin/lucky"
chmod +x "$ROOT/files/usr/bin/lucky"
file "$ROOT/files/usr/bin/lucky" | grep -q "ELF 64-bit.*ARM aarch64" \
  || { echo "ERROR: 非 arm64 二进制"; exit 1; }

I="$ROOT/files/etc/init.d/lucky"
mkdir -p "$(dirname "$I")"
{
  echo '#!/bin/sh /etc/rc.common'
  echo '# lucky 官方预编译二进制（Plan B），管理页 http://<ip>:16601'
  echo 'START=99'
  echo 'USE_PROCD=1'
  echo 'start_service() {'
  echo '    mkdir -p /etc/lucky   # 配置目录（cDir），首次启动前必须存在'
  echo '    procd_open_instance'
  echo '    procd_set_param command /usr/bin/lucky -cDir /etc/lucky'
  echo '    procd_set_param respawn'
  echo '    procd_close_instance'
  echo '}'
} > "$I"
chmod +x "$I"

ls -lh "$ROOT/files/usr/bin/lucky" "$I"
echo "[OK] lucky v${VERSION} 注入完成（无 luci 页面，管理页 :16601）"
