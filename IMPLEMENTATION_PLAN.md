# Campus Bites implementation plan

Use Chrome locally to build and test Campus Bites. Connect an Android phone after the ordering flow works in Chrome. The first release is Google Play internal testing. Keep the same Flutter and Dart codebase for iOS, with TestFlight optional.

Start with one campus café. A customer signs in, browses the menu, adds items, places a **Pay at pickup** order, sees when it is ready, and scans a QR at the named campus pickup point. The central admin manages huts and menus. Each hut operator opens or closes its assigned hut and advances its orders.

## Run the current checkout

From the repository root in **Bash**, run `flutter pub get` on a new checkout or after dependencies change. For a normal run:

```bash
flutter run -d chrome
```

Select **Get started → Open cloud catalog**. Add a café and check that the record appears in Firestore. The catalogue uses Firestore by default.

For the lab's restart check, keep the same Chrome profile and browser address. The [project guide](PROJECT_GUIDE.md#4-run-the-cloud-catalog) gives the local server command for that check.

### Firebase setup only when needed

This checkout already has generated Web options. Confirm that the Web options in [firebase_options.dart](lib/firebase_options.dart) reference the team's Firebase project. In the console, confirm the project is on Spark, the default Firestore database exists, and Anonymous sign-in is enabled for the current lab test. If those are set and the rules are published, start with the Chrome run above.

If a CLI is missing, use the corresponding install command. Log in if needed to check your projects.

```bash
npm install -g firebase-tools
dart pub global activate flutterfire_cli
firebase login
firebase projects:list
```

For configuration or deployment, set `PROJECT_ID` to the ID from Firebase Console → Project settings in the same Bash terminal.

```bash
PROJECT_ID='YOUR_FIREBASE_PROJECT_ID'
```

Regenerate the options only if the Web options are missing or point to a different project. Stop and restart Flutter after regeneration.

```bash
dart pub global run flutterfire_cli:flutterfire configure --project="$PROJECT_ID" --platforms=web --out=lib/firebase_options.dart
```

[firebase.json](firebase.json) already points to [firestore.rules](firestore.rules). Publish the rules the first time and after a rules change. Firebase enforces the published rules on app requests. [FlutterFire setup](https://firebase.google.com/docs/flutter/setup) · [Firestore rules deployment](https://firebase.google.com/docs/firestore/security/get-started#deploying_rules)

```bash
firebase deploy --only firestore:rules --project "$PROJECT_ID"
```

Phase 1 is implemented and verified in Chrome. [Live catalogue after restart](docs/data/home-firebase-live.png)

## Development phases

| Phase | Work | Done when |
| --- | --- | --- |
| [1. Finish the Firebase lab](docs/phases/01-firebase-catalogue.md) | Use Firestore for the existing private café list. Verify Home reads, Add/Edit, Favorite, Delete/Undo, and loading, empty, error, and retry states. Keep the lab evidence and Data Map. | A café added in Chrome appears in Firestore and survives a full restart. This completes the lab's live Home and Add checks while the other features are still being connected. |
| [2. Connect customer and staff accounts](docs/phases/02-accounts-and-roles.md) | Use Email/Password with email verification, password reset, session restore, and sign-out. Allow any valid email domain. Add staff roles, a shared café catalogue, real profiles, and favorites. Protect GoRouter routes and enforce access through Firebase and the API. Replace the anonymous lab entry with verified accounts. | `flutter run -d chrome` and the IDE run use Firebase. A customer can sign in, see approved cafés, and access only their own data. A central admin manages huts and menus. Operators can open or close their assigned huts and process their orders. |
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

Phase 1 currently exposes the availability switch on each user's private lab cafés. Phase 2 introduces shared huts and role-based access. Phase 4 introduces the live operator queue.

## What runs where

- **Firebase Auth and Firestore** own accounts, café and menu records, favorites, orders, and order status. Firestore rules protect client access. The Dart service verifies roles and performs privileged actions such as checkout and pickup.
- **Our mock menu API** is a real endpoint the team builds, such as `GET /v1/cafes/{cafeId}/menu`. The café does not need to provide an existing API. Enter records through the central admin workflow and let the API serve the published menu. Use a no-cost host for the service after checking its terms and limits. For local development, allow the local Chrome origin in CORS.
- **Drift** stores the last successfully fetched menu and the current account's cart. Surface loading, empty, cached, and retry states. Follow Drift's browser asset setup for Chrome and verify native offline behavior on Android. [Drift browser setup](https://drift.simonbinder.eu/platforms/web/)
- **GoRouter and Riverpod** are already in the project. Keep GoRouter for navigation and Riverpod for shared state because the catalogue already uses it and tests can substitute repositories. Move reusable models and contracts into `domain/`, implementations into `data/`, and keep screens in `presentation/`.
- **App cleanup** removes `sample_data.dart`, demo session and repository classes, bundled business records, sample orders and profiles, fake payment options, preview controls, and the Firebase mode switch as their live replacements land. Test fixtures stay in tests. A new app with no published data shows an empty state. Keep private API keys, service credentials, and signing keys out of Git.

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
flutter run -d chrome --web-hostname=localhost --web-port=7357 --dart-define="API_BASE_URL=$API_BASE_URL"
```

Run these checks before submission. Keep the emulator and rule tests isolated from the team database. Publish rule or index changes only after testing them.

```bash
flutter analyze
flutter test --coverage
git status --short
```

For Phase 7, set `PROJECT_ID` in the current shell, replace the API URL, and copy the device ID from `flutter devices`. Configure release signing before building the AAB. [Flutter Android release](https://docs.flutter.dev/deployment/android) · [Google Play internal testing](https://support.google.com/googleplay/android-developer/answer/9845334) · [Flutter iOS release](https://docs.flutter.dev/deployment/ios)

```bash
API_BASE_URL='https://YOUR_API_HOST'
flutter pub add mobile_scanner firebase_messaging
dart pub global run flutterfire_cli:flutterfire configure --project="$PROJECT_ID" --platforms=web,android --out=lib/firebase_options.dart
flutter devices
flutter run -d YOUR_ANDROID_DEVICE_ID --dart-define="API_BASE_URL=$API_BASE_URL"
flutter build appbundle --release --dart-define="API_BASE_URL=$API_BASE_URL"
```

For iOS, use macOS and Xcode. Configure the iOS Firebase app alongside the Chrome and Android registrations, then check a simulator build of the shared app. Configure camera and push permissions if testing on a physical iPhone. [Firebase platform setup](https://firebase.google.com/docs/flutter/setup)

The plan follows the term-project brief and the three lab handouts. [Sketch to Screens](<Lab_Sketch_to_Screens (1).pdf>) · [Events and Layout](Lab_Events_and_Layout.pdf) · [Connect Your Data](<Lab_Connect_Your_Data (1).pdf>)
