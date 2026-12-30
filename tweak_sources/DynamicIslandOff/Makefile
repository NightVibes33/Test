# DynamicIslandOff - live Dynamic Island suppression for jinsb.
# Structured like the tweak sources in 34306/jinsb/tweak_sources.
TARGET := iphone:clang:latest:15.0
ARCHS = arm64e

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = DynamicIslandOff
DynamicIslandOff_FILES = Tweak.x
DynamicIslandOff_CFLAGS = -fobjc-arc
DynamicIslandOff_FRAMEWORKS = UIKit

include $(THEOS_MAKE_PATH)/tweak.mk
