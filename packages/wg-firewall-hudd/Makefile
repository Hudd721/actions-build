# SPDX-License-Identifier: GPL-2.0-only
#
# wg-firewall-hudd — WireGuard 防火墙规则随固件预置
# 首次启动（含不保留配置升级）由 uci-defaults 自动写入 /etc/config/firewall：
#   WG zone（三向 ACCEPT + masq + mtu_fix）+ WG↔lan 双向转发 + WAN 放行 WG 服务端口
# 保留配置升级时 uci-defaults 已消费，不会重复写入

include $(TOPDIR)/rules.mk

PKG_NAME:=wg-firewall-hudd
PKG_VERSION:=1.0
PKG_RELEASE:=1

include $(INCLUDE_DIR)/package.mk

define Package/$(PKG_NAME)
  SECTION:=net
  CATEGORY:=Network
  TITLE:=WireGuard firewall rules (WG zone + forwardings + wan allow)
endef

define Package/$(PKG_NAME)/description
	Installs a uci-defaults script that seeds /etc/config/firewall with the
	WG zone (input/output/forward ACCEPT, masq, mtu_fix), bidirectional
	WG<->lan forwarding and a WAN allow rule for the WireGuard UDP port.
	Idempotent: sections are created only if absent.
endef

define Build/Compile
endef

define Package/$(PKG_NAME)/install
	$(INSTALL_DIR) $(1)/etc/uci-defaults
	$(INSTALL_CONF) ./files/99-wireguard-firewall $(1)/etc/uci-defaults/99-wireguard-firewall
endef

$(eval $(call BuildPackage,$(PKG_NAME)))
