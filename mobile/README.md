<p align="center">
  <img src="icon-golden.png" alt="Virtual Queue Android & iPhone App Icon" width="96" />
</p>

# Virtual Queue — Mobile & Web App (`/mobile`)

Cross-platform Flutter application (Android, iPhone/iOS, and Web) for the Virtual Queue management system.

## App Icons (Android & iPhone)

| Variant | File | Usage |
| :--- | :--- | :--- |
| Golden primary | `icon-golden.png` | Primary Android & iPhone launcher icon (`#F8D061`), Web favicon & PWA icons, Staff sign-in emblem |
| Charcoal dark | `icon-dark.png` | Brand emblem on the golden Home header and dark surfaces |
| Light / white | `icon-white.png` | Light print/brand surfaces |

- **Android** (`android/app/src/main/res/`): Legacy `mipmap-mdpi` through `mipmap-xxxhdpi` icons plus Android 8+ adaptive icon (`mipmap-anydpi-v26/ic_launcher.xml`, safe-zone `drawable-*/ic_launcher_foreground.png`, `#F8D061` background in `values/colors.xml`).
- **iPhone / iOS** (`ios/Runner/Assets.xcassets/AppIcon.appiconset/`): All 15 required iOS/iPadOS sizes (`20pt`–`1024pt`) flattened to solid RGB `#F8D061` (no alpha channel).
- **Web** (`web/`): `favicon.png`, `icons/Icon-192.png`, `icons/Icon-512.png`, and maskable variants.

## Quick Start

```bash
flutter pub get
flutter run -d chrome --web-port=5174 --dart-define=REVERB_PORT=8081
```

For Android emulator or iOS simulator:
```bash
flutter run -d android --dart-define=REVERB_PORT=8081
flutter run -d ios --dart-define=REVERB_PORT=8081
```

## Verification

```bash
flutter analyze && flutter test && flutter build web
```
