TARGET := iphone:clang:latest:15.0
# iPhone X (A11) is arm64. arm64 binaries also run on newer arm64e devices.
ARCHS = arm64

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = SpeedScale
SpeedScale_FILES = Tweak.xm
SpeedScale_CFLAGS = -fobjc-arc -Wall
SpeedScale_FRAMEWORKS = CoreLocation Foundation

include $(THEOS_MAKE_PATH)/tweak.mk
