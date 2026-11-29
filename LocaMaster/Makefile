TARGET = iphone:clang:latest:15.0
ARCHS = arm64 arm64e

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = LocaMaster
LocaMaster_FILES = Tweak.xm
LocaMaster_CFLAGS = -fobjc-arc -Wall -Wextra
LocaMaster_FRAMEWORKS = Foundation CoreLocation

BUNDLE_NAME = LocaMasterPrefs
LocaMasterPrefs_FILES = Preferences/RootListController.m
LocaMasterPrefs_INSTALL_PATH = /Library/PreferenceBundles
LocaMasterPrefs_FRAMEWORKS = UIKit
LocaMasterPrefs_CFLAGS = -fobjc-arc -Wall
LocaMasterPrefs_LDFLAGS = -undefined dynamic_lookup
LocaMasterPrefs_PLIST = Preferences/Info.plist

include $(THEOS_MAKE_PATH)/tweak.mk
include $(THEOS_MAKE_PATH)/bundle.mk
