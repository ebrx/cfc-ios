# cfc-ios

iOS port of [cfc (CameraFileCopy)](https://github.com/sz3/cfc) — a cimbar barcode decoder app.

Receives files by scanning animated [cimbar codes](https://github.com/sz3/libcimbar) displayed on another screen. No network, Bluetooth, or NFC required.

## Architecture

```
┌─────────────────────────────────┐
│  SwiftUI Layer                  │
│  ContentView / CameraPreview    │
│  CameraManager (AVFoundation)   │
│  CimbarDecoder (Swift wrapper)  │
└──────────┬──────────────────────┘
           │ Bridging Header
┌──────────▼──────────────────────┐
│  ObjC++ Bridge                  │
│  CimbarDecoderBridge.mm         │
│  Wraps MultiThreadedDecoder     │
└──────────┬──────────────────────┘
           │
┌──────────▼──────────────────────┐
│  C++ Core (libcimbar)           │
│  Scanner → Deskewer → Decoder   │
│  fountain_decoder_sink          │
│  wirehair, zstd, libcorrect     │
│  OpenCV (image processing)      │
└─────────────────────────────────┘
```

## Project Structure

```
cfc-ios/
├── bridge/
│   ├── CimbarDecoderBridge.h     # C API for Swift interop
│   ├── CimbarDecoderBridge.mm    # ObjC++ implementation
│   └── concurrent/               # thread_pool, monitor (from cfc)
├── ios/
│   ├── cfc_iosApp.swift          # App entry point
│   ├── ContentView.swift         # Main UI with guide brackets
│   ├── CameraManager.swift       # AVFoundation camera capture
│   ├── CimbarDecoder.swift       # Swift wrapper around bridge
│   ├── CimbarDecoder-Bridging-Header.h
│   ├── Info.plist
│   └── Views/
│       ├── CameraPreview.swift   # UIViewRepresentable for preview
│       └── FilesListView.swift   # Received files list + share sheet
├── libs/                         # Place opencv2.framework here
├── build.sh                      # Builds C++ static libs for iOS
├── project.yml                   # XcodeGen spec
└── CMakeLists.txt                # CMake for bridge static lib
```

## Build

### Prerequisites

1. **Xcode** (15.0+) with iOS 17 SDK
2. **[XcodeGen](https://github.com/yonaskolb/XcodeGen)** — `brew install xcodegen`
3. **OpenCV for iOS** — download `opencv-4.x.x-ios-framework.zip` from [opencv.org/releases](https://opencv.org/releases/) and extract `opencv2.framework` into `cfc-ios/libs/`
4. **cmake** — `brew install cmake`
5. **libcimbar source as a sibling directory.** `build.sh` and `project.yml` expect the C++ core at `../libcimbar` (unmodified upstream):

   ```bash
   # from the parent of cfc-ios/
   git clone https://github.com/sz3/libcimbar
   ```

   Resulting layout:

   ```
   <parent>/
   ├── cfc-ios/      # this repo
   └── libcimbar/    # github.com/sz3/libcimbar
   ```

### Build Steps

```bash
cd cfc-ios

# 1. Build C++ static libraries for iOS
./build.sh

# 2. Generate Xcode project
#    (optional) pre-fill your Apple Team ID, kept out of the repo:
source team.env   # contains: export DEVELOPMENT_TEAM=XXXXXXXXXX
xcodegen generate

# 3. Open in Xcode
open cfc-ios.xcodeproj

# 4. Set your Development Team in Signing & Capabilities
# 5. Build & run on device (camera requires physical device)
```

## Key Differences from Android (cfc)

| Android | iOS |
|---|---|
| OpenCV `CameraBridgeViewBase` | AVFoundation `AVCaptureSession` |
| Java `MainActivity` | SwiftUI `ContentView` |
| JNI (`jni.cpp`) | ObjC++ bridge (`.mm`) |
| `Intent ACTION_CREATE_DOCUMENT` | `UIActivityViewController` share sheet |
| `ModeSelToggle` widget | Auto-detect + status badge |
| `FlingGestureListener` → WebView | Button → Safari (cimbar.org) |

## Mode Auto-Detection

Like cfc, the iOS app cycles through cimbar modes (B, 4C, Bu, Bm) on successive frames. Once a mode successfully decodes data, it locks onto that mode.
