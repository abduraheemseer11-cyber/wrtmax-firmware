# WrtMax firmware - top-level automation
OPENWRT_VERSION ?= 24.10.8

.PHONY: all build check inject clean distclean lint

all: build

build:            ## full local build (clone, feeds, patches, compile)
	bash ./scripts/build.sh $(OPENWRT_VERSION)

inject:           ## copy packages/files/.config into ./openwrt
	bash ./scripts/inject.sh $(CURDIR)/openwrt

check:            ## verify generated .config
	bash ./scripts/check-config.sh openwrt

lint:             ## syntax-check shell scripts and the C daemon
	@for f in scripts/*.sh files/etc/uci-defaults/* files/etc/rc.button/reset files/etc/init.d/* \
	          package/*/root/usr/libexec/wrtmax/*.sh package/*/files/usr/libexec/wrtmax/*.sh; do \
	  sh -n $$f 2>/dev/null || bash -n $$f || exit 1; done
	$(CC) -Wall -Wextra -Os -o /dev/null package/wrtmax-guard/src/wrtmax-guard.c

clean:
	rm -rf output
	-$(MAKE) -C openwrt clean

distclean:
	rm -rf output openwrt
