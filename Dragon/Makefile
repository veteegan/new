# Clean standalone iOS Theos Makefile (arm64)
# No obfuscator toolchain, no online license / UDID / curl / OpenSSL dependencies.

ARCHS = arm64
TARGET = iphone:clang:16.5:15.0

DEBUG = 0
FINALPACKAGE = 1
FOR_RELEASE = 1

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = Sishen

$(TWEAK_NAME)_USE_MODULES = 0
$(TWEAK_NAME)_FRAMEWORKS = UIKit Metal MetalKit Foundation CoreFoundation Security QuartzCore CoreGraphics CoreText AVFoundation Accelerate GLKit GameController ImageIO

COMMON_FLAGS = \
  -Wall \
  -Wno-deprecated-declarations \
  -Wno-unused-variable \
  -Wno-unused-value \
  -Wno-unused-function \
  -Wno-reorder \
  -Wno-array-bounds \
  -Wno-misleading-indentation \
  -Wno-format-security \
  -I./ \
  -I./Utilities \
  -I./ImGui \
  -I./ImGui/backends \
  -I./Resources \
  -I./Source/CppSDK \
  -I./Menu

$(TWEAK_NAME)_CFLAGS = -fobjc-arc $(COMMON_FLAGS)
$(TWEAK_NAME)_CCFLAGS = -std=c++20 -fno-rtti -Wno-writable-strings -Wno-unused-private-field -Wno-class-conversion $(COMMON_FLAGS)

$(TWEAK_NAME)_LDFLAGS += -L./ -lfmt
$(TWEAK_NAME)_LIBRARIES += z

IMGUI_SRC = \
  ImGui/backends/metal_additive.mm \
  ImGui/imgui.cpp \
  ImGui/imgui_draw.cpp \
  ImGui/imgui_tables.cpp \
  ImGui/imgui_widgets.cpp \
  ImGui/DRGui/dr_gui.cpp

LOADERS_SRC = \
  MenuLoad/MenuLoad.mm \
  MenuLoad/ImGuiDrawView.mm

UTILITIES_SRC = \
  Source/Libraries/UrlOpener/UrlOpener.mm \
  Source/Libraries/CGuardMemory/CGPMemory.cpp \
  Source/Libraries/CGuardMemory/fishhook.cpp \
  Utilities/iOSAlerts.mm

SOURCE_BASE = \
  Source/CppSDK/SDK/Basic.cpp \
  Source/CppSDK/SDK/CoreUObject_functions.cpp \
  Source/CppSDK/SDK/Engine_functions.cpp \
  Source/CppSDK/SDK/ShooterGame_functions.cpp \
  Source/CppSDK/SDK/UMG_functions.cpp \
  Source/CppSDK/Math.mm

MENU_SRC = \
  DinoNames.cpp \
  Menu/AdminMaps.cpp \
  Menu/EnumPage.cpp \
  Menu/Map.mm \
  Menu/UserMenu.mm \
  FrameTaskManager.mm

FONTS_SRC = \
  Resources/Fonts/ark_font.cpp \
  Resources/Fonts/IconsFontAwesome6_Bytes.cpp

CFLAGS  += -fvisibility=hidden -fvisibility-inlines-hidden
CCFLAGS += -fvisibility=hidden -fvisibility-inlines-hidden

$(TWEAK_NAME)_FILES = $(IMGUI_SRC) $(LOADERS_SRC) $(UTILITIES_SRC) $(SOURCE_BASE) $(MENU_SRC) $(FONTS_SRC)

include $(THEOS_MAKE_PATH)/tweak.mk
include $(THEOS)/makefiles/aggregate.mk
