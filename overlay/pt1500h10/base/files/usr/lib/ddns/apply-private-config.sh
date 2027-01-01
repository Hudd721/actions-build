#!/bin/sh
# apply-private-config.sh
# 开机时从设备本地文件 /etc/ddns-private.conf 读取域名和 Cloudflare Token，
# 自动生成 DDNS 配置。此脚本随固件编译进镜像，但不含任何域名/Token 信息。
# 隐私文件格式（见 ddns-private.conf.example）：
#   DDNS_ZONE='example.com'
#   DDNS_TOKEN='你的Cloudflare API Token'
#   DDNS_V4HOST='v4'   # 可选，默认 v4
#   DDNS_V6HOST='v6'   # 可选，默认 v6

CONF=/etc/ddns-private.conf
[ -r "$CONF" ] || exit 0
. "$CONF"

[ -n "$DDNS_ZONE" ] || { logger -t ddns-priv "ddns-private.conf 缺少 DDNS_ZONE，跳过配置"; exit 0; }
[ -n "$DDNS_TOKEN" ] || { logger -t ddns-priv "ddns-private.conf 缺少 DDNS_TOKEN，跳过配置"; exit 0; }
DDNS_V4HOST=${DDNS_V4HOST:-v4}
DDNS_V6HOST=${DDNS_V6HOST:-v6}

# 幂等：Token 已一致说明配置过，直接跳过
[ "$(uci -q get ddns.myddns_ipv4.password)" = "$DDNS_TOKEN" ] && exit 0

uci -q delete ddns.myddns_ipv4
uci -q delete ddns.myddns_ipv6

uci set ddns.myddns_ipv4=service
uci set ddns.myddns_ipv4.service_name='cloudflare.com-v4'
uci set ddns.myddns_ipv4.enabled='1'
uci set ddns.myddns_ipv4.use_ipv6='0'
uci set ddns.myddns_ipv4.username='Bearer'
uci set ddns.myddns_ipv4.password="$DDNS_TOKEN"
uci set ddns.myddns_ipv4.lookup_host="$DDNS_V4HOST.$DDNS_ZONE"
uci set ddns.myddns_ipv4.domain="$DDNS_V4HOST@$DDNS_ZONE"
uci set ddns.myddns_ipv4.ip_source='web'
uci set ddns.myddns_ipv4.ip_url='http://members.3322.org/dyndns/getip'
uci set ddns.myddns_ipv4.interface='wan'
uci set ddns.myddns_ipv4.bind_network='wan'
uci set ddns.myddns_ipv4.dns_server='223.5.5.5'
uci set ddns.myddns_ipv4.use_api_check='0'

uci set ddns.myddns_ipv6=service
uci set ddns.myddns_ipv6.service_name='cloudflare.com-v4'
uci set ddns.myddns_ipv6.enabled='1'
uci set ddns.myddns_ipv6.use_ipv6='1'
uci set ddns.myddns_ipv6.username='Bearer'
uci set ddns.myddns_ipv6.password="$DDNS_TOKEN"
uci set ddns.myddns_ipv6.lookup_host="$DDNS_V6HOST.$DDNS_ZONE"
uci set ddns.myddns_ipv6.domain="$DDNS_V6HOST@$DDNS_ZONE"
uci set ddns.myddns_ipv6.ip_source='web'
uci set ddns.myddns_ipv6.ip_url='https://api6.ipify.org'
uci set ddns.myddns_ipv6.interface='wan_6'
uci set ddns.myddns_ipv6.dns_server='223.5.5.5'
uci set ddns.myddns_ipv6.use_api_check='0'

uci commit ddns
logger -t ddns-priv "已从 ddns-private.conf 应用 DDNS 配置"
/etc/init.d/ddns restart
