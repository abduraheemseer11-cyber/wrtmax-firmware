include $(TOPDIR)/rules.mk

PKG_NAME:=wrtmax-guard
PKG_VERSION:=1.0.0
PKG_RELEASE:=1
PKG_LICENSE:=GPL-2.0-only
PKG_MAINTAINER:=WrtMax Firmware Solutions

include $(INCLUDE_DIR)/package.mk

define Package/wrtmax-guard
  SECTION:=net
  CATEGORY:=Network
  TITLE:=WrtMax Guard - port guard, eco mode and metrics daemon
  DEPENDS:=+swconfig +iw +iwinfo +ip-tiny
endef

define Package/wrtmax-guard/description
  Lightweight C daemon: switch port error/collision monitor with auto-shutdown,
  idle radio eco-mode, silent spectrum scan trigger and real-time metrics (JSON).
endef

define Package/wrtmax-guard/conffiles
/etc/config/wrtmax
endef

define Build/Prepare
	mkdir -p $(PKG_BUILD_DIR)
	$(CP) ./src/* $(PKG_BUILD_DIR)/
endef

define Build/Compile
	$(MAKE) -C $(PKG_BUILD_DIR) CC="$(TARGET_CC)" \
		CFLAGS="$(TARGET_CFLAGS) -Wall -Wextra" LDFLAGS="$(TARGET_LDFLAGS)"
endef

define Package/wrtmax-guard/install
	$(INSTALL_DIR) $(1)/usr/sbin $(1)/etc/init.d $(1)/etc/config $(1)/usr/libexec/wrtmax
	$(INSTALL_BIN)  $(PKG_BUILD_DIR)/wrtmax-guard $(1)/usr/sbin/
	$(INSTALL_BIN)  ./files/etc/init.d/wrtmax-guard $(1)/etc/init.d/
	$(INSTALL_CONF) ./files/etc/config/wrtmax $(1)/etc/config/wrtmax
	$(INSTALL_BIN)  ./files/usr/libexec/wrtmax/spectrum-scan.sh $(1)/usr/libexec/wrtmax/
	$(INSTALL_BIN)  ./files/usr/libexec/wrtmax/autoupgrade.sh $(1)/usr/libexec/wrtmax/
endef

$(eval $(call BuildPackage,wrtmax-guard))
