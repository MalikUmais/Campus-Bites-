# Campus Bites implementation plan

Build one Flutter app and use **Chrome on localhost** for development and everyday testing. Students sign in, browse a published café menu, build a cart, place a **Pay at pickup** order, follow its status, and scan a pickup QR at the counter. Staff manage the menu and move orders through the queue. Use one campus café for the first complete flow. The proposed concept-document twist is a named campus collection point with a pickup time and a visible Ready status.

Connect Android after the core workflow passes in Chrome. Use a physical Android phone to verify camera pickup, push notifications, and native offline behavior before distributing through Google Play internal testing. The course also requires an iOS build from the same Flutter codebase, with TestFlight optional. Hosting for the REST API and the required policy pages is part of the release plan.

## What changes from the prototype

- **Replace all bundled business data.** Cafés, menu items, categories, prices, hours, pickup points, availability, fees if used, profiles, favorites, orders, totals, statuses, and pickup estimates come from the appropriate live source. Remove the sample profile and order history, fake payment options, anonymous sign-in for the app, demo entry points, and forced menu previews. Replace them with real account, menu, checkout, or empty-state behavior.
- **Remove the demo path from the app.** Replace `DemoSession` and `SessionScope` with Riverpod providers, replace the catalogue fallback, and remove `sample_data.dart`, `demo_session.dart`, `demo_cafe_repository.dart`, and `USE_FIREBASE` after their callers have working replacements. Split any reusable models or formatters out of those files before deleting them.
- **Keep test data in tests.** Automated tests can create records in isolated Firebase emulators or use repository fakes from `test/`. A fresh deployed app with no published cafés or orders shows an empty state. UI labels, status definitions, route names, and theme constants remain ordinary code.
- **Use existing lab work.** Reuse the 12 sketches, GoRouter routes, responsive layouts, and useful interaction tests. This checkout has the private café lab repository and no staff screens. Build the small staff workflow into the current app. The generated options already include Web. The live browser connection still needs a smoke test. [Sketches](docs/sketches) · [Screen comparisons](README.md#screens) · [Event Map](README.md#events) · [Data Map](README.md#data)

## Phase 1 · Verify Firebase in local Chrome

All app commands below are for PowerShell from the repository root unless a block changes directories. The current Firebase packages are already installed in the project.

### Install or verify the tools

```powershell
flutter --version
dart --version
node --version
firebase.cmd --version
flutterfire.bat --version
flutter --no-version-check pub get
```

If either Firebase CLI is missing, install it and reopen PowerShell if needed. Use your Firebase project ID from **Project settings → General**, then confirm your terminal account can see it.

```powershell
npm.cmd install -g firebase-tools
dart pub global activate flutterfire_cli
firebase.cmd login
firebase.cmd projects:list
$ProjectId = 'YOUR_FIREBASE_PROJECT_ID'
Test-Path .\firestore.rules
```

In the team Firebase project, check that the Web app registration exists, Firestore is created in production mode, and the project is on Spark. The Web registration lets the local Chrome build use Firebase. For the current lab smoke test, enable **Anonymous** under Authentication → Sign-in method. Phase 2 replaces it with Email/Password. For development email links that redirect to the local app, add `localhost` to the development project's Authentication → Settings → Authorized domains if required. [FlutterFire setup](https://firebase.google.com/docs/flutter/setup) · [Firebase CLI](https://firebase.google.com/docs/cli) · [Firebase Auth domains](https://firebase.google.com/docs/auth/faq-and-troubleshooting)

### Check the existing Web options and run the current lab app

Compare the project ID in the generated **Web** options with the team project ID in the console. Run the configuration command only if the Web block is missing, the project is wrong, or the team switches projects. A Web-only configuration is sufficient now. Recheck the Firestore section of `firebase.json` if the CLI updates the file.

```powershell
Select-String -Path .\lib\firebase_options.dart -Pattern 'static const FirebaseOptions web' -Quiet
flutterfire.bat configure --project=$ProjectId --platforms=web --out=lib/firebase_options.dart
```

`firebase.json` already points to [firestore.rules](firestore.rules). Publish that file once per Firebase project, then publish again after the rules change. Firestore applies the published rules automatically on each client request. Run the deploy command separately from starting Flutter. If the smoke test fails with `permission-denied`, check the UID under Authentication and compare the Firestore path and published rules with the local file. [Firestore rules deployment](https://firebase.google.com/docs/firestore/security/get-started#deploying_rules)

```powershell
firebase.cmd deploy --only firestore:rules --project $ProjectId
```

Start the current lab app in Chrome and select **Get started → Open cloud catalog**. The `USE_FIREBASE` flag is for this lab checkout and goes away in Phase 2. [Flutter browser debugging](https://docs.flutter.dev/platform-integration/web/building)

```powershell
flutter --no-version-check run -d chrome --web-hostname=localhost --web-port=7357 --dart-define=USE_FIREBASE=true
```

For sign-in and cache persistence across full Flutter restarts, use the local server command, then manually open `http://localhost:7357` in your regular Chrome profile. Use the same profile, hostname, and port before and after restart. Stop and rerun Flutter after regenerating Firebase options.

```powershell
flutter --no-version-check run -d web-server --web-hostname=localhost --web-port=7357 --dart-define=USE_FIREBASE=true
```

| What you see | What to verify |
| --- | --- |
| App still reports Firebase setup missing | Confirm the Web block and team project, then fully restart Flutter. Check the terminal and Chrome DevTools Console for the original error. |
| Anonymous sign-in fails | Check the provider for the current lab run. Once Phase 2 lands, check Email/Password and the account's verification state. |
| Firestore denies the request | Check authentication, the project, the document path, and the deployed rules. |
| The café list is empty | Add an instructor-approved café record through the current lab form. Open Firestore and check that it appears under `users/{uid}/cafes/{cafeId}`. |

**Done when** the browser reads and writes to the intended project, and the same record appears after stopping and reopening the app. Capture Home loading, empty, retry, failed save, the matching Firestore document, and the post-restart result for the lab. Keep the private lab records out of the new shared catalogue unless staff explicitly enters them as approved café records. [Connect Your Data handout](<Lab_Connect_Your_Data (1).pdf>)

## Phase 2 · Make accounts and real data the default

- Initialize Firebase once for the app. Use **Email/Password** for students and staff. Enable it in Firebase Authentication, confirm the university domain with the team, and wire sign-up, verification, password reset, session restore, sign-out, and protected GoRouter routes. Enforce verified and approved accounts on protected data paths as well as in the UI. Provision staff roles by UID from a trusted admin action.
- Use **Riverpod** throughout. The existing catalogue already uses it, and providers let tests substitute repositories without changing production screens. Use `domain/` for business models and contracts, `data/` for Firebase, API, and local storage, `presentation/` for widgets, and `app/` for routing and app setup.
- Save profiles and favorites by authenticated UID. Show the signed-in user's name and order banner when that data exists. Scope cached account data to the UID and clear it when the user signs out or deletes the account.
- Make Firebase the default when real sign-in and the live café catalogue are connected. At that point `flutter run -d chrome` should use Firebase automatically, with the same behavior when running from the IDE. Remove `USE_FIREBASE`, lab-only anonymous login, and demo entry points. For a feature still being connected, limit access until its real flow works. Remove unused private-café routes and review legacy lab records with the team before deleting data.
- Set up isolated Auth and Firestore emulator tests once the team adds emulator configuration. The app must explicitly connect to those emulators in a test configuration before running browser tests against them. To run the configured emulators, use `--project` with an emulator-only project ID so these checks stay away from the cloud data. [Firebase Emulator Suite](https://firebase.google.com/docs/emulator-suite/install_and_configure)

```powershell
java -version
firebase.cmd init emulators --project $ProjectId
firebase.cmd emulators:start --only auth,firestore --project demo-campus-bites
```

`demo-campus-bites` is Firebase's local-emulator project ID convention. It has no role in the deployed app.

**Done when** a student can create and verify an account, sign in again after a restart, and load their real profile. Staff routes require a staff grant, and one student cannot access another student's data.

## Phase 3 · Publish real menus through REST and cache them in Drift

| Data | Source and owner |
| --- | --- |
| Café identity, directions, hours, pickup settings, open state, and published menu items | **Cloud Firestore**, maintained by café staff. Staff entering the first approved café and menu is an onboarding task. |
| Menu reads for Home, Search, Menu, and Item Details | **Team-owned REST API**, backed by the published Firestore menu documents. Freezed models validate the response, and the menu repository exposes it to Riverpod. |
| Last successful menu fetch and unsubmitted cart | **Drift** on the current browser or device. Cache menu versions, fetch times, and stable café/item IDs. Scope cart data to the account. |
| Verified account, profile, favorites, and notification registrations | **Firebase Auth and Firestore**. Restrict access by UID and staff assignment as appropriate. |
| Orders, prices charged at pickup, status events, and pickup confirmation | **Firestore**, written through trusted order operations. Store item and amount snapshots so past orders retain their original details. |

Use a small Dart Shelf service for the course's own mock menu API. The API contract is team-owned, and its responses contain the published records entered by staff. Keep unpublished menu items and private staff information out of the public response. Put privileged checkout, QR verification, and FCM sending in the same service so Firebase credentials stay server-side. A free Docker service on Render is the proposed host. Early in this phase, check the project's ability to deploy without billing, plus the free service's cold start, usage limits, and CORS behavior. Show retryable service errors in the app. Keep durable data in Firestore. [Dart server template](https://dart.dev/tools/dart-create) · [Render free service limits](https://render.com/docs/free) · [Render Docker setup](https://render.com/docs/docker)

A small first contract can expose `GET /v1/cafes/{cafeId}/menu` and a health check. The menu includes a version, stable IDs, item names and descriptions, categories, available portions, and prices stored as integer amounts. Use the same Firestore records to calculate totals at checkout. Allow `http://localhost:7357` in the API's development CORS settings. Use the team's HTTPS API endpoint when running the app on Android.

**App dependencies and generated code** run after this phase's models and Drift database files are added.

```powershell
flutter --no-version-check pub add http freezed_annotation json_annotation drift drift_flutter
flutter --no-version-check pub add --dev freezed json_serializable drift_dev build_runner
dart run build_runner build --delete-conflicting-outputs
```

For the Chrome development build, copy `sqlite3.wasm` and the compiled Drift worker from the release compatible with the Drift version in `pubspec.lock` into `web/`. Use the actual worker filename as the configured URI. Keep the local Flutter server running while you make the remote API unavailable and check that the browser can reopen the last fetched menu. Verify a real app restart in airplane mode on the Android phone in Phase 7. [Drift browser setup](https://drift.simonbinder.eu/platforms/web/)

**Service scaffolding** runs once when development reaches the API. Replace the template routes before connecting the app. Store Firebase server credentials in the hosting provider's secret settings. Use a separate development Firebase project for local service testing.

```powershell
dart create -t server-shelf services/campus_bites_api
Push-Location .\services\campus_bites_api
dart pub add http googleapis_auth
dart run bin/server.dart
Pop-Location
```

After the real endpoint is implemented, use the local service URL in Chrome. Set `$ApiBaseUrl` to the service's HTTPS URL when working against the hosted API. `API_BASE_URL` is the planned app setting and must be wired in the code before use. Run the Chrome command from a second terminal if the local service is running in the first one.

```powershell
$ApiBaseUrl = 'http://localhost:8080'
$CafeId = 'YOUR_PUBLISHED_CAFE_ID'
Invoke-RestMethod -Uri "$ApiBaseUrl/v1/cafes/$CafeId/menu"
flutter --no-version-check run -d chrome --web-hostname=localhost --web-port=7357 "--dart-define=API_BASE_URL=$ApiBaseUrl"
```

**Done when** staff can publish and update a real café menu, the browser reads it over HTTP, and an already fetched menu stays readable after a restart when the API is unavailable. Poll or refresh deliberately, validate malformed responses, and show loading, empty, error/Retry, and cached states using the original menu-state sketches.

## Phase 4 · Finish ordering and the café staff queue

- Keep one café per cart. Support portions, quantities, notes, and cart edits. Source the pickup options and prices from the café and menu data. Offer **Pay at pickup** and remove the demo payment choices. Block empty carts and require a network connection for submission.
- The service authenticates the request, checks café availability and current item prices, and recalculates totals before committing one Firestore order. Use a stable submission ID for retries. Refresh changes for the student to review and preserve the cart on a failed write. Clear it after the server confirms the order.
- Add a staff queue scoped to the assigned café and enforce **Placed → Preparing → Ready → Collected**. Show a cancellation status when an allowed cancellation occurs. Record timestamps and actor roles. Stream the matching status and history into Home, Order Confirmation, Order Status, and My Orders. Use Firestore rules for client reads and keep privileged mutations with server authorization.
- Define Firestore indexes under source control for the final student and staff queries. Once the index file and corresponding config exist and the team has tested the rules, publish to the intended team project.

```powershell
firebase.cmd deploy --only 'firestore:rules,firestore:indexes' --project $ProjectId
```

**Done when** a student and staff member can use separate browser profiles to place, open, and advance one order. Refreshing either session preserves the order. Repeated checkout submits create a single record. Cross-account reads and out-of-role status changes are rejected.

## Phase 5 · Build pickup and Ready workflows

- **Pickup.** Display an order-specific, short-lived QR in the staff view. Validate it on the service against the signed-in student's Ready order, then record pickup once. Cover wrong-order, expired, and repeated codes in automated tests. In Chrome, verify that the staff view displays the QR and the timeline reflects a confirmed pickup. Keep a staff-confirmed pickup path available when the student cannot use the camera. Complete scanner integration and permission checks on Android in Phase 7.
- **Ready notifications.** Build the Ready transition and targeted FCM sender in the trusted Dart service. Store delivery state and make retries safe to avoid duplicate alerts. In Chrome, verify that the live status page updates when staff marks an order Ready and test notification routing with automated tests. Configure device registration, notification permission, and delivery on Android in Phase 7. [Trusted FCM sender](https://firebase.google.com/docs/cloud-messaging/server-environment)

**Done when** the local Chrome run shows real Ready and Collected updates, and automated tests verify the pickup and notification logic. The physical camera scan and phone notification are Android acceptance checks.

## Phase 6 · Chrome acceptance, test evidence, and privacy

- Add **Delete account** to Profile. Confirm identity, remove the account and associated data according to the documented retention policy, clear local data, and make interrupted cleanup retryable. Cover profile, favorites, orders, and notification registrations. Publish the privacy policy and a working deletion-request web page for store submission. [Google Play account deletion requirements](https://support.google.com/googleplay/android-developer/answer/13327111)
- Run tests for routing and widths of 360, 600, and 1000 logical pixels, API errors and offline cache, account and staff permissions, checkout retries, status transitions, account deletion, and denied camera or notification permissions. Keep Material 3, readable text, usable keyboard navigation and touch targets, and add the team's own app icon and splash treatment.
- Reach **at least 60% coverage** with a green GitHub Actions badge. Follow the existing lab checklist and refresh the public README with the Data Map, Event Map, tech stack, Riverpod justification, current screenshots, demo GIF, privacy URL, and release links. Keep private API keys, signing material, and server credentials out of Git. Preserve the lab commits as historical checkpoints.

```powershell
flutter --no-version-check analyze
flutter --no-version-check test --coverage
git status --short
rg -n 'DemoSession|SessionScope|DemoCafeRepository|sample_data|sampleOrders|sampleCafes|Explore demo|Open cloud catalog|Preview menu states|USE_FIREBASE' lib
```

The final search should return no matches. Inspect data providers and bundled assets as well so that removing the names does not leave a hidden fallback. Handle missing configuration explicitly.

**Done when** a teammate can start the app on localhost in their own Chrome profile and complete sign-in, menu browsing, checkout, and live order tracking with real service data. Save that evidence and the cache check. Capture the camera and push evidence during Android testing.

## Phase 7 · Android device testing and release

Register the final Android application ID and generate Firebase options for Android and the existing Chrome development target. Use the team's HTTPS API endpoint on the phone. Test QR scanning with the physical camera, notification permission, a real FCM notification with the app in the background, and opening the correct order from that notification. Also check denied permissions, local cart persistence, a cold restart in airplane mode, and an online checkout. Configure signing outside Git and upload the release AAB to Google Play internal testing. Have a teammate install it using the tester link. [Android release and signing](https://docs.flutter.dev/deployment/android) · [Scanner package](https://pub.dev/packages/mobile_scanner) · [Flutter FCM setup](https://firebase.google.com/docs/cloud-messaging/flutter/get-started) · [FCM message handling](https://firebase.google.com/docs/cloud-messaging/flutter/receive-messages)

```powershell
$ApiBaseUrl = 'https://YOUR_API_HOST'
flutter --no-version-check doctor -v
flutterfire.bat configure --project=$ProjectId '--platforms=web,android' --out=lib/firebase_options.dart
flutter --no-version-check pub add mobile_scanner firebase_messaging
flutter --no-version-check devices
flutter --no-version-check run -d YOUR_ANDROID_DEVICE_ID "--dart-define=API_BASE_URL=$ApiBaseUrl"
flutter --no-version-check build appbundle --release "--dart-define=API_BASE_URL=$ApiBaseUrl"
```

Use macOS and Xcode for the iOS build. Register the iOS bundle ID and add iOS to platform generation. Set up camera permission and Apple push configuration when testing on a physical iPhone. Use a signed IPA if the team chooses TestFlight. [Google Play internal testing](https://support.google.com/googleplay/android-developer/answer/9845334) · [Flutter iOS release setup](https://docs.flutter.dev/deployment/ios)

```sh
PROJECT_ID='YOUR_FIREBASE_PROJECT_ID'
API_BASE_URL='https://YOUR_API_HOST'
flutterfire configure --project="$PROJECT_ID" --platforms=web,android,ios --out=lib/firebase_options.dart
flutter build ios --simulator --dart-define="API_BASE_URL=$API_BASE_URL"
```

**Done when** the Android internal build completes the real-data flow on a phone, including the physical QR scan and the Ready notification. Record the iOS build check from the shared codebase and link the lab and release evidence from the public README.

## First development session

Start with the local Chrome smoke test in Phase 1. Confirm the team Firebase project ID, the university email domain, the staff account, and the first café's actual menu and pickup point during the early phases. Start the data cutover with real sign-in and the live café catalogue. Connect an Android device once the core workflow passes in Chrome.

The plan uses the term-project brief and the three lab handouts. [Sketch to Screens](<Lab_Sketch_to_Screens (1).pdf>) · [Events and Layout](Lab_Events_and_Layout.pdf) · [Connect Your Data](<Lab_Connect_Your_Data (1).pdf>)
