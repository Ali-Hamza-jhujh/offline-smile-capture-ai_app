# SmileSnap AI

An offline, real-time **smile detection camera app** built with Flutter (pure Cupertino / iOS-style frosted-glass UI), powered by **OpenCV Zoo YuNet** and **MobileFaceNet FER** running fully on-device via **ONNX Runtime**.

No photos, frames, or facial landmarks ever leave the device.

---

## Features

- **100% Offline AI Smile Detection** — Real-time face detection, 5-landmark similarity alignment, and 7-class facial expression recognition (`angry`, `disgust`, `fearful`, `happy`, `neutral`, `sad`, `surprised`) using ONNX Runtime.
- **Anti-False-Positive Gating** — Requires top expression `happy`, configurable confidence threshold (default `70%` → `MIN_HAPPY_PROB = 0.58`), EMA smoothing, low `surprised` probability, minimum mouth-width ratio, and consecutive-frame hold before auto-capture.
- **Smart Auto-Capture & Smiling Frame Fallback** — Shutter flash and audio fire only after a smiling photo is verified. If you relax right as CameraX runs `takePicture()`, the app encodes and saves the verified smiling trigger frame instead of discarding the shot.
- **Group Smile Mode & Best Shot Mode** — Wait until everyone in frame smiles, or capture two frames and keep the sharpest peak-smile shot.
- **Live ONNX AI HUD** — Optional translucent overlay showing live probabilities for all 7 expressions, EMA, threshold, mouth ratio, and hold progress.
- **12-Frame Polaroid Studio** — Slide-up frosted-glass tray with live canvas preview and double-tap **Yes / No** save confirmation:
  `Pure White`, `iOS Glass`, `Cinema`, `Linen`, `Luxe Gold`, `Aurora`, `Sunset`, `Museum`, `Pro Cam`, `Blossom`, `Sandstone`, `Emerald`.
- **Smart Gallery & Passcode Lock** — Filter (`All`, `Favorites`, `Today`, `This Week`, `This Month`), sort (`Newest`, `Top Smiles`, `Auto-Captured`), 2/3-column grid toggle, multi-select delete/share/save, swipeable full-photo viewer with zoom & detection metadata, and optional 4-digit PIN lock.
- **8-Language Localization (with RTL)** — Live switching across English (`en`), Urdu (`ur`), Arabic (`ar`), Spanish (`es`), French (`fr`), German (`de`), Chinese (`zh`), and Hindi (`hi`).
- **Analytics & Notifications** — Smile Analytics pop-up (total smiles, average happy score, best score, 7-day activity) and in-app notification center with unread badge.
- **iOS-Style Navigation & UX** — Frosted-glass bottom navigation, custom `Cupertino` pop-ups, Android 12+ themed splash screen, parallel startup initialization, and double-tap back confirmation to exit.

---

## App Screens

| Screen | File | Purpose |
| :--- | :--- | :--- |
| **Splash Screen** | `lib/screens/splash_screen.dart` | Localized first-frame launch screen that loads settings, gallery index, and ONNX models in parallel. |
| **Permission Screen** | `lib/screens/permission_screen.dart` | Explains 100% on-device privacy and requests camera & photo library permissions. |
| **Home Screen** | `lib/screens/home_screen.dart` | Quick access to Live Camera, My Gallery, Settings, Smile Analytics, and Notifications. |
| **Live Camera Screen** | `lib/screens/camera_screen.dart` | Full-screen camera with face/landmark overlay, Smile Status pill, Live AI HUD, zoom (`0.5x / 1x / 2x` + pinch), tap-to-focus & exposure slider, flash (`Off / Auto / On / Torch`), aspect ratios (`4:3 / 16:9 / 1:1`), and front/back switching. |
| **Photo Preview Screen** | `lib/screens/photo_preview_screen.dart` | Post-capture preview with expression confidence, Save to Gallery, Retake, Share, and Polaroid Studio. |
| **Gallery Screen** | `lib/screens/gallery_screen.dart` | Filterable/sortable grid with Favorites, multi-select batch actions, and optional 4-digit PIN lock. |
| **Full Photo Viewer** | `lib/screens/full_photo_viewer_screen.dart` | Swipeable viewer with pinch/button zoom, Favorites, Polaroid Studio, metadata sheet, Share, Delete, and Save. |
| **Settings Screen** | `lib/screens/settings_screen.dart` | Auto-Capture, Smile Sensitivity, Capture Delay, Group Smile Mode, Best Shot Mode, Live AI HUD, Zoom, Aspect Ratio, Flash, Sound & Vibration, Gallery Passcode Lock, Language, and About dialog. |

---

## Smile Detection Pipeline

| Step | Detail |
| :--- | :--- |
| **Face & Landmarks** | YuNet ONNX (`face_detection_yunet_2023mar.onnx`), 5 facial landmarks |
| **Alignment** | Similarity warp of 5 landmarks to `112 × 112` MobileFaceNet template |
| **Expression Model** | MobileFaceNet FER ONNX (`facial_expression_recognition_mobilefacenet_2022july.onnx`), 7 classes |
| **Preprocessing** | RGB normalization `(x / 255 - 0.5) / 0.5` in NCHW `[1, 3, 112, 112]` tensor |
| **Default Thresholds** | `MIN_HAPPY_PROB = 0.58` (70% slider), EMA smoothing, low `surprised`, mouth-width ratio gate |
| **Hold & Cooldown** | Configurable hold frames (default `1.0s` / 10 frames) and cooldown between auto-captures |

---

## Tech Stack & Dependencies (`pubspec.yaml`)

- **Flutter / Dart SDK:** `^3.11.1` (Cupertino UI, `uses-material-design: false`)
- `camera: ^0.12.0+2` — Native camera preview, live frame stream, zoom, focus/exposure, flash, and lens switching
- `flutter_onnxruntime: ^1.10.0` — On-device ONNX Runtime inference for YuNet & MobileFaceNet
- `permission_handler: ^12.0.1` — Runtime camera permission checks and requests
- `gal: ^3.0.1` — Saving original and Polaroid-framed photos to the device gallery
- `share_plus: ^13.3.1` — Native OS share sheet
- `shared_preferences: ^2.5.6` — Persisting settings, language, PIN, and onboarding state
- `path_provider: ^2.1.6` — Storing local captures and index files
- `image: ^4.13.1` — JPEG decoding, Polaroid frame rendering in isolates, and fallback frame encoding
- `cupertino_icons: ^1.0.8` — iOS-style icon set

### Bundled ONNX Models (`assets/models/`)
- `face_detection_yunet_2023mar.onnx`
- `facial_expression_recognition_mobilefacenet_2022july.onnx`

---

## Project Structure

```text
lib/
├── core/         # Theme, localization (8 languages), smile detection constants
├── models/       # AppSettings, CapturedPhoto, SmileDetectionResult
├── screens/      # Splash, Permission, MainShell, Home, Camera, Preview, Gallery, Viewer, Settings
├── services/     # SmileAiService, YuNetFerMath, PhotoStorageService, SettingsService, NotificationService
└── widgets/      # Polaroid studio, glass dialogs, status pill, face overlay, bottom nav, wave background
```

---

## Getting Started

### Prerequisites
- Flutter SDK (`^3.11.1` Dart)
- Android `minSdk >= 24` (preconfigured in `android/app/build.gradle.kts`)
- iOS `>= 16.0` (preconfigured in `ios/Runner.xcodeproj/project.pbxproj`)

### Run Locally
```powershell
flutter pub get
flutter analyze
flutter test
flutter run
```

### Build Release APKs (Android)
**Recommended (smaller per-ABI APKs):**
```powershell
flutter build apk --release --split-per-abi
```
Outputs in `build/app/outputs/flutter-apk/`:
- `app-arm64-v8a-release.apk` (~51.8 MB) — Modern 64-bit Android devices
- `app-armeabi-v7a-release.apk` (~42.0 MB) — Older 32-bit Android devices
- `app-x86_64-release.apk` (~58.9 MB) — Emulators / x86_64 devices

**Single universal APK:**
```powershell
flutter build apk --release
```

---

## License

Built as an HCI / Final Year Project. Add a `LICENSE` file if you plan to distribute it publicly.
