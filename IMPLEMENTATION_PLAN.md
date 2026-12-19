# Campus Bites implementation plan

The [manual release guide](MANUAL_RELEASE.md) gives the current setup, deployment and device verification procedure. The phase briefs below record the project requirements.

Use Chrome locally to build and test Campus Bites. Connect an Android phone after the ordering flow works in Chrome. The first release is Google Play internal testing. Keep the same Flutter and Dart codebase for iOS, with TestFlight optional.

Start with one campus café. A customer signs in, browses the menu, adds items, places a **Pay at pickup** order, sees when it is ready, and scans a QR at the named campus pickup point. The central admin manages huts and menus. Each hut operator opens or closes its assigned hut and advances its orders.

## Run the current checkout

From the repository root in **Bash**, run `flutter pub get` on a new checkout or after dependencies change. For a normal run:

```bash
flutter run -d chrome --web-hostname=localhost --web-port=7358 --dart-define-from-file=.env
```

Use the [Phase 1 and 2 live walkthrough](docs/phases/01-02-live-verification.md) for Firebase provisioning, manual test records, and browser checks. The [Phase 2 architecture](docs/phases/02-accounts-and-roles.md#architecture) shows the current app, role flows, and planned service boundaries.

### Firebase setup only when needed

The app reads local Firebase client configuration from `.env`; use [the template](.env.example) on a fresh checkout. In Firebase Console, check Email/Password, the default Firestore database, and the one super-admin UID. The live walkthrough covers the exact fields and verification steps.

If a CLI is missing, use the corresponding install command. Log in if needed to check your projects.

```bash
npm install -g firebase-tools
firebase login
firebase projects:list
```

For configuration or deployment, set `PROJECT_ID` to the ID from Firebase Console → Project settings in the same Bash terminal.

```bash
PROJECT_ID='YOUR_FIREBASE_PROJECT_ID'
```

Stop and restart Flutter when `.env` changes. Do not regenerate the options loader.

[firebase.json](firebase.json) already points to [firestore.rules](firestore.rules). Publish the rules the first time and after a rules change. Firebase enforces the published rules on app requests. [FlutterFire setup](https://firebase.google.com/docs/flutter/setup) · [Firestore rules deployment](https://firebase.google.com/docs/firestore/security/get-started#deploying_rules)

```bash
firebase deploy --only firestore:rules --project "$PROJECT_ID"
```

Phase 1 is implemented and verified in Chrome. [Live catalogue after restart](docs/data/home-firebase-live.png)

## Development phases

| Phase | Work | Done when |
| --- | --- | --- |
| [1. Finish the Firebase lab](docs/phases/01-firebase-catalogue.md) | Phase 1 delivered the private café list. Phase 2 uses shared huts for the same catalogue interactions. Verify Home reads, Add/Edit, Favorite, Delete/Undo, and loading, empty, error, and retry states. Keep the lab evidence and Data Map. | A café added in Chrome appears in Firestore and survives a full restart. This completes the lab's live Home and Add checks while the other features are still being connected. |
| [2. Connect customer and staff accounts](docs/phases/02-accounts-and-roles.md) | Use verified Firebase email accounts, profile persistence, favorites, and a shared live catalogue. The Firebase project owner provisions one super admin; the super admin assigns hut operators. | A verified customer sees published huts and private favorites. The super admin manages draft and published huts. An operator can change only the availability of their assigned published hut. Complete live verification after publishing the rules. |
| [3. Build our menu REST API](docs/phases/03-menu-api-and-cache.md) | Central admins enter menu items and prices in Firestore. Our Dart service reads published menu records and serves them over HTTP. Flutter reads them through a repository, decodes them with Freezed, and stores the last good result in Drift. Wire Home, Search, Menu, and Item Details to consistent café and item IDs. | An admin edit appears through the API and the app. After an API failure, a previously fetched menu still opens from cache and is labeled as cached. |
| [4. Finish checkout and order tracking](docs/phases/04-cart-orders-and-status.md) | Replace the in-memory cart and orders. Store the cart in Drift by account. Checkout uses Pay at pickup. The service verifies availability and calculates prices, then saves a Firestore order. Retry using the same submission ID. Staff moves it through **Placed → Preparing → Ready → Collected**. Stream changes into confirmation, status, and order history. | A customer and staff member can use separate Chrome profiles to place and advance an order. The order survives a restart, retries create one record, and users cannot see another customer's order. |
| [5. Add pickup and Ready alerts](docs/phases/05-pickup-and-alerts.md) | Generate an order-specific, expiring QR. Validate it against the signed-in customer and the Ready order, and confirm pickup once. Send a targeted FCM notification when staff marks the order Ready. Check the timeline, pickup validation, and notification routing in Chrome and tests. | The Chrome flow shows Ready and Collected from live data. Automated tests cover expired, wrong, and repeated pickup codes. The physical scan and push delivery are verified in Phase 7. |
| [6. Finish testing and submission evidence](docs/phases/06-quality-privacy-and-submission.md) | Add account deletion and publish the privacy policy and deletion-request page. Keep the Material 3 design and check contrast, keyboard access, and widths of 360, 600, and 1000. Add an original app icon and splash screen. Reach **60% test coverage** and a green GitHub Actions badge. Update the public README with setup, screenshots, a demo GIF, the tech stack, state management justification, and release links. | A teammate can repeat the Chrome flow using real services. The lab evidence, passing tests, and coverage are ready. |
| [7. Test on Android and release](docs/phases/07-mobile-verification-and-release.md) | Add Android to Firebase configuration and use the HTTPS API on a physical phone. Ask for camera access when scanning and notification permission when the customer opts in. Test sign-in, offline menu after restart, QR scanning, push when the app is in the background, notification routing, and denied permissions. Sign the AAB and distribute it through Google Play internal testing. Check the shared app build on iOS. | A teammate installs from the Play test link and completes the core flow, including camera pickup and an order-ready notification. |

## How a hut receives an order

| Role | Screens and permissions in the shared catalogue |
| --- | --- |
| Customer | Anyone with a valid email can register. Browse published huts, order from an open hut, and track only their own orders. |
| Central admin | Create and publish huts, manage menus and prices, assign operator accounts to hut IDs, and oversee availability. Role grants are controlled outside customer sign-up. |
| Hut operator | Sign in to a hut dashboard, open or close the assigned hut, and see incoming orders filtered by its ID. Advance a placed order to Preparing, then Ready. Confirm collection through the pickup flow. |

Checkout records the hut ID and customer UID. The operator's live queue and the customer's tracking page observe the same order. Closing a hut stops new orders while its existing queue stays available. The service checks the hut assignment on every operator action. Test with two huts and verify that their operators cannot read or change each other's orders.

Phase 1 shipped a private lab catalogue. Phase 2 replaces its app data source with shared huts and role-based access. Phase 4 introduces the live operator queue.

## What runs where

- **Firebase Auth and Firestore** own accounts, café and menu records, favorites, orders, and order status. Firestore rules protect client access. The Dart service verifies roles and performs privileged actions such as checkout and pickup.
- **Our mock menu API** is a real endpoint the team builds, such as `GET /v1/cafes/{cafeId}/menu`. The café does not need to provide an existing API. Enter records through the central admin workflow and let the API serve the published menu. Use a no-cost host for the service after checking its terms and limits. For local development, allow the local Chrome origin in CORS.
- **Drift** stores the last successfully fetched menu and the current account's cart. Surface loading, empty, cached, and retry states. Follow Drift's browser asset setup for Chrome and verify native offline behavior on Android. [Drift browser setup](https://drift.simonbinder.eu/platforms/web/)
- **GoRouter and Riverpod** are already in the project. Keep GoRouter for navigation and Riverpod for shared state because the catalogue already uses it and tests can substitute repositories. Move reusable models and contracts into `domain/`, implementations into `data/`, and keep screens in `presentation/`.
- **App cleanup** removed the bundled business records, sample menus and orders, preview controls, and Firebase mode switch. Test fixtures stay in tests. A new project with no published data shows an empty state. Keep private API keys, service credentials, and signing keys out of Git and client builds.

## Commands for later phases

Add dependencies when implementing the menu, then generate code after creating the Freezed models and Drift tables. [Dart package dependency syntax](https://dart.dev/tools/pub/cmd/pub-add)

```bash
flutter pub add http freezed_annotation json_annotation drift drift_flutter
flutter pub add dev:freezed dev:json_serializable dev:drift_dev dev:build_runner
dart run build_runner build --delete-conflicting-outputs
```

Once the Dart service exists and is running, test its real menu URL. The URL and café ID below are placeholders. The Flutter run setting is used after the app reads `API_BASE_URL`.

```bash
API_BASE_URL='http://localhost:8080'
CAFE_ID='YOUR_PUBLISHED_CAFE_ID'
curl --fail --show-error "$API_BASE_URL/v1/cafes/$CAFE_ID/menu"
flutter run -d chrome --web-hostname=localhost --web-port=7358 --dart-define-from-file=.env --dart-define="API_BASE_URL=$API_BASE_URL"
```

Run these checks before submission. Use a separate Firebase project for destructive QA. Publish rule or index changes only after reviewing and testing them.

```bash
flutter analyze
flutter test --coverage
git status --short
```

For Phase 7, configure the Android variables in `.env`, download the native Firebase JSON for the same project, replace the API URL, and copy the device ID from `flutter devices`. Configure release signing before building the AAB. [Flutter Android release](https://docs.flutter.dev/deployment/android) · [Google Play internal testing](https://support.google.com/googleplay/android-developer/answer/9845334) · [Flutter iOS release](https://docs.flutter.dev/deployment/ios)

```bash
API_BASE_URL='https://YOUR_API_HOST'
flutter pub add mobile_scanner firebase_messaging
flutter devices
flutter run -d YOUR_ANDROID_DEVICE_ID --dart-define-from-file=.env --dart-define="API_BASE_URL=$API_BASE_URL"
flutter build appbundle --release --dart-define-from-file=.env --dart-define="API_BASE_URL=$API_BASE_URL"
```

For iOS, use macOS and Xcode. Configure the iOS Firebase app alongside the Chrome and Android registrations, then check a simulator build of the shared app. Configure camera and push permissions if testing on a physical iPhone. [Firebase platform setup](https://firebase.google.com/docs/flutter/setup)

The plan follows the term-project brief and the three lab handouts. [Sketch to Screens](<Lab_Sketch_to_Screens (1).pdf>) · [Events and Layout](Lab_Events_and_Layout.pdf) · [Connect Your Data](<Lab_Connect_Your_Data (1).pdf>)
