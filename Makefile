TARGET := iphone:clang:latest:15.0
ARCHS = arm64 arm64e
INSTALL_TARGET_PROCESSES = SpringBoard
include $(THEOS)/makefiles/common.mk
TWEAK_NAME = SpeedScale
SpeedScale_FILES = Tweak.xm
SpeedScale_CFLAGS = -fobjc-arc
SpeedScale_FRAMEWORKS = CoreLocation Foundation
include $(THEOS_MAKE_PATH)/tweak.mk
after-install::
	install.exec "killall -9 SpringBoard"
