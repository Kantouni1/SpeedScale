TARGET := iphone:clang:latest:15.0
ARCHS = arm64

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = SpeedScale
SpeedScale_FILES = Tweak.xm
SpeedScale_CFLAGS = -fobjc-arc -Wall
SpeedScale_FRAMEWORKS = CoreLocation Foundation

BUNDLE_NAME = SpeedScalePrefs
SpeedScalePrefs_FILES = Preferences/RootListController.m
SpeedScalePrefs_INSTALL_PATH = /Library/PreferenceBundles
SpeedScalePrefs_FRAMEWORKS = UIKit
SpeedScalePrefs_PRIVATE_FRAMEWORKS = Preferences
SpeedScalePrefs_CFLAGS = -fobjc-arc -Wall
SpeedScalePrefs_INSTALL_PATH = /Library/PreferenceBundles
SpeedScalePrefs_INFOPLIST = Preferences/Info.plist

include $(THEOS_MAKE_PATH)/tweak.mk
include $(THEOS_MAKE_PATH)/bundle.mk
