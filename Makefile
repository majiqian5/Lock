ARCHS = arm64 arm64e
TARGET = iphone:clang:16.5:15.0
INSTALL_TARGET_PROCESSES = SpringBoard

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = LuxePlayer

LuxePlayer_FILES = Tweak.x
LuxePlayer_CFLAGS = -fobjc-arc -fuse-ld=lld
LuxePlayer_LDFLAGS = -fuse-ld=lld
LuxePlayer_FRAMEWORKS = UIKit Foundation QuartzCore

include $(THEOS_MAKE_PATH)/tweak.mk

# 安装后自动 respring
after-install::
	install.exec "killall -9 SpringBoard"
