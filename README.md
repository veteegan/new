# Dragon (Standalone Clean Edition)

Standalone iOS `arm64` Metal + Dear ImGui overlay (`Sishen.dylib`) for ARK: Survival Evolved Mobile (UE4 C++20 / Objective-C++).

## Requirements

- **Build environment:** macOS with Xcode 16+ (recommended) or Theos with iOS 16.5+ SDK (`arm64`, deployment target iOS 15.0+, standard Apple Clang, C++20, ARC, `-fno-rtti`).
- **System frameworks:** `UIKit`, `Metal`, `MetalKit`, `Foundation`, `CoreFoundation`, `Security`, `QuartzCore`, `CoreGraphics`, `CoreText`, `AVFoundation`, `Accelerate`, `GLKit`, `GameController`, `ImageIO`, `ModelIO`, `libz`, `libc++`.
- **Bundled dependencies:** `Dragon/libfmt.a` (iOS `arm64` `{fmt}` v11 static library), Dear ImGui (`Dragon/ImGui`), `rapidjson`, `magic_enum`, UE4 CppSDK (`Dragon/Source/CppSDK`).
- **Runtime:** iOS `arm64` device running the target game with Substrate/ElleKit injection (`Dragon/Sishen.plist` bundle filter configured by operator) and writable `$HOME/Documents/` for settings persistence.

## Building

### Theos

```bash
cd Dragon
make package FINALPACKAGE=1
```

### Xcode

Open `Dragon.xcodeproj` and build the `Sishen` scheme for `Any iOS Device (arm64)`.

## Notes

- Fully offline and standalone: no login/key gate, no UDID/device checks, no remote telemetry or external API calls.
- Launches directly into the interactive menu with a draggable floating toggle button.
