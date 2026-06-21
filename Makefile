include $(TOPDIR)/rules.mk

PKG_NAME:=luci-app-anytls
PKG_VERSION:=0.1.0
PKG_RELEASE:=7
PKG_LICENSE:=MIT
PKG_MAINTAINER:=Codex

include $(INCLUDE_DIR)/package.mk

define Package/luci-app-anytls
  SECTION:=luci
  CATEGORY:=LuCI
  SUBMENU:=3. Applications
  TITLE:=LuCI AnyTLS client manager
  DEPENDS:=+luci-base +luci-lua-runtime +luci-compat +sing-box
endef

define Package/luci-app-anytls/description
 A simple LuCI app for importing an AnyTLS share link, generating a
 sing-box transparent proxy config, and managing connect/disconnect,
 status, ping, and traffic counters.
endef

define Package/luci-app-anytls/conffiles
/etc/config/anytls
endef

define Build/Compile
endef

define Package/luci-app-anytls/install
	$(INSTALL_DIR) $(1)/etc/config
	$(INSTALL_CONF) ./root/etc/config/anytls $(1)/etc/config/anytls

	$(INSTALL_DIR) $(1)/etc/init.d
	$(INSTALL_BIN) ./root/etc/init.d/anytls $(1)/etc/init.d/anytls

	$(INSTALL_DIR) $(1)/usr/libexec/anytls
	$(INSTALL_BIN) ./root/usr/libexec/anytls/ensure_iface.sh $(1)/usr/libexec/anytls/ensure_iface.sh
	$(INSTALL_BIN) ./root/usr/libexec/anytls/install_singbox.sh $(1)/usr/libexec/anytls/install_singbox.sh
	$(INSTALL_BIN) ./root/usr/libexec/anytls/render.lua $(1)/usr/libexec/anytls/render.lua

	$(INSTALL_DIR) $(1)/usr/lib/lua/luci/controller
	$(INSTALL_DATA) ./luasrc/controller/anytls.lua $(1)/usr/lib/lua/luci/controller/anytls.lua

	$(INSTALL_DIR) $(1)/usr/lib/lua/luci/model/cbi
	$(INSTALL_DATA) ./luasrc/model/cbi/anytls.lua $(1)/usr/lib/lua/luci/model/cbi/anytls.lua

	$(INSTALL_DIR) $(1)/usr/lib/lua/luci/model
	$(INSTALL_DATA) ./luasrc/model/anytls.lua $(1)/usr/lib/lua/luci/model/anytls.lua

	$(INSTALL_DIR) $(1)/usr/lib/lua/luci/view/anytls
	$(INSTALL_DATA) ./luasrc/view/anytls/status.htm $(1)/usr/lib/lua/luci/view/anytls/status.htm

	$(INSTALL_DIR) $(1)/usr/share/rpcd/acl.d
	$(INSTALL_DATA) ./root/usr/share/rpcd/acl.d/luci-app-anytls.json $(1)/usr/share/rpcd/acl.d/luci-app-anytls.json
endef

define Package/luci-app-anytls/postinst
#!/bin/sh
[ -n "$${IPKG_INSTROOT}" ] || {
	/etc/init.d/anytls enable >/dev/null 2>&1 || true
	rm -f /tmp/luci-indexcache
	rm -rf /tmp/luci-modulecache
}
exit 0
endef

define Package/luci-app-anytls/prerm
#!/bin/sh
[ -n "$${IPKG_INSTROOT}" ] || {
	/etc/init.d/anytls stop >/dev/null 2>&1 || true
	/etc/init.d/anytls disable >/dev/null 2>&1 || true
}
exit 0
endef

$(eval $(call BuildPackage,luci-app-anytls))
