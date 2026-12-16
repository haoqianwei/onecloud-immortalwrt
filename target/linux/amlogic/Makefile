# SPDX-License-Identifier: GPL-2.0-only
#
# Copyright (C) 2006-2013 OpenWrt.org

include $(TOPDIR)/rules.mk

ARCH:=arm
BOARD:=amlogic
BOARDNAME:=Amlogic Meson family
FEATURES:=fpu
SUBTARGETS:=meson8b

KERNEL_PATCHVER:=6.12

define Target/Description
	Build minimal Docker rootfs for Amlogic Meson8b (OneCloud WS1608).
endef

include $(INCLUDE_DIR)/target.mk

KERNELNAME:=Image dtbs

$(eval $(call BuildTarget))
