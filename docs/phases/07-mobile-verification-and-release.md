# Phase 7 · Android verification and release

Start after the Chrome flow passes. Use the hosted HTTPS API, the team Firebase project, and a physical Android phone. Arrange macOS/Xcode access for the iOS build.

## Features

Native offline browsing, camera QR pickup, Ready push delivery, permission fallback, signed Android App Bundle, and shared-codebase iOS verification.

## Implementation

1. Check the Android application ID and Firebase registration. Retain the Web options for local Chrome testing. Configure native camera and FCM integration, and ask for permissions at the action that needs them.
2. On the phone verify fresh sign-in, persistent cart, menu cache after a cold restart in airplane mode, online checkout, camera scan and permission denial. Background the app, mark the order Ready in staff tools, and tap the notification to open the right order.
3. Keep signing keys outside Git. Build the signed AAB, upload to the Google Play internal track, and give the test link to a teammate. Test a clean install from that link.
4. On macOS configure the iOS Firebase app and camera/push entitlements and build the same app with Xcode. TestFlight distribution is optional. Add final evidence and release links to the README.

## Bash commands

```bash
flutter devices
flutter run -d YOUR_ANDROID_DEVICE_ID --dart-define="API_BASE_URL=$API_BASE_URL"
flutter build appbundle --release --dart-define="API_BASE_URL=$API_BASE_URL"
```

## Acceptance and evidence

Set `API_BASE_URL` to the hosted service before running the commands. Record the device, build version, successful QR collection, background notification, denial paths and internal-track install. Confirm iOS builds from the same codebase.

[Implementation roadmap](../../IMPLEMENTATION_PLAN.md)
