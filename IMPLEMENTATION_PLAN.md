# Campus Bites implementation plan

Campus Bites lets students browse a campus café menu, build a cart, order for pickup, and follow the order until collection. Start with Majeed Huts as the pilot café. Use the pickup time and the named campus collection point as the proposed twist for the concept document. Checkout uses **Pay at pickup**. The minimum release target is the Google Play internal test track. Use the same Flutter and Dart codebase for Android and iOS, with TestFlight optional.

## What the team has today

| Requirement | Evidence in this checkout | Remaining work |
| --- | --- | --- |
| Sketch to Screens | Twelve [hand-drawn sketches](docs/sketches), [screen comparisons and feature map](README.md#screens), and 16 named GoRouter routes in [router.dart](lib/app/router.dart). The Home, Menu, Checkout, and Order Status sketches already describe the core flow. | Keep the existing screens and connect them to the working features. Update screenshots after the release flow stabilizes. |
| Events and Layout | The [Event Map](README.md#events), [layout evidence](README.md#layout), and widget tests cover the catalogue events, ordering prototype, and widths of 360, 600, and 1000 logical pixels. | Repeat the checks once the screens use live data. Update the Event Map for account deletion, staff updates, QR pickup, and notifications. |
| Connect Your Data | The [Data Map](README.md#data), Firestore café repository, security rules, and error-state capture are present. Local history contains the `lab-screens`, `lab-events`, and `lab-data` checkpoint commits. | Verify live reads, writes, persistence after restarting, and offline café sync in the team project. Capture the evidence for the lab. |
| Final term project | GoRouter and Riverpod are in place. The Firestore lab uses anonymous auth. Menus come from sample data. Cart, orders, and profile live in `DemoSession`. The QR action opens an informational dialog, and the notification toggle stores a demo preference. | Finish student authentication, the REST menu and its offline cache, checkout and order status, both hardware features, then testing and release. |

The local branch is at `e1dade2` (`lab-data`). The local `origin/main` reference already includes `a5ca5c4` (`added admin screens`), which adds published huts, a separate admin sign-in, menu editing, and campus settings. It still uses demo ordering. Bring that work into the development baseline before deciding which admin features need changes. Preserve the team's local Firebase setup edits when doing so.

## Phase 1 · Get the Firebase lab working

**Confirmed from the files.** [firebase_options.dart](lib/firebase_options.dart) still throws `UnsupportedError` when the repository asks for platform options. Android has a `google-services.json` with the expected package, and the FlutterFire platform metadata in [firebase.json](firebase.json) currently lists only Android. The app imports `lib/firebase_options.dart` explicitly. When Firebase has no initialized app, that stub produces the same message shown in the [saved error screenshot](docs/data/home-firebase-error.png). The latest device run and the Firebase console settings still need verification. [FlutterFire setup](https://firebase.google.com/docs/flutter/setup)

1. Record the actual run target and exact error. Check the intended team Firebase project ID and confirm that the app IDs match. Start with Android `com.campusbites.campus_bites`. Include Web if the team uses Edge for cloud demos. For iOS setup later, the current bundle ID is `com.campusbites.campusBites`.
2. Regenerate the Dart options from the repository root and confirm the stub is replaced by generated options for the selected platforms. Confirm that the generated platform files and Dart options point to the same Firebase project. For an Android-only first pass, use the commands below. Add `web` to `--platforms` if you plan to run the configured app in a browser.

   ```powershell
   flutterfire.bat configure --project=YOUR_FIREBASE_PROJECT_ID --platforms=android --out=lib/firebase_options.dart
   flutter --no-version-check run -d YOUR_ANDROID_DEVICE_ID --dart-define=USE_FIREBASE=true
   ```

3. Check that the project is on Spark, the default Firestore database exists, and Anonymous sign-in is enabled for the lab. Review the rules against the code version being tested before publishing them to the team project. In cloud mode, open **Get started → Open cloud catalog** in this checkout. If setup succeeds but data fails, check Auth for `operation-not-allowed` and check the signed-in UID, document path, and deployed rules for `permission-denied`.
4. Verify Add, Edit, Favorite, Delete, Undo, and Search. Add a café online, confirm the record under `users/{uid}/cafes`, stop the app, and confirm it survives restart on the same install. On Android, load the list online first, then add a café in airplane mode and check that it syncs after reconnecting. Record Home loading, empty, error/Retry, and failed-save feedback. Keep the error screenshot and add evidence of the successful cloud run and restart. [Firebase lab instructions](PROJECT_GUIDE.md#manual-firebase-setup-for-the-team)

**Exit check.** The team can repeat the Firebase run and show a real document that survives a restart. Keep client setup reproducible and follow the course rules for configuration files. Keep service-account credentials, private API keys, tokens, and signing keystores out of Git.

## Phase 2 · Put real accounts and one state approach behind the existing screens

- Bring in the teammate's published-hut and staff-access work. Check student and staff access against the corresponding rules. Retain the lab's private café records as a separate personal feature during the transition.
- Wire Welcome, Login, Sign-up, password reset, and Profile to Firebase Email/Password. Confirm the university email domain before enforcing it. Handle verification, session restore, logout, and GoRouter redirects for protected routes. Plan for existing anonymous lab data by linking a guest account when appropriate or keeping its records separate with a clear migration decision.
- Use **Riverpod** for shared app state. The café catalogue already uses it, and provider overrides let the team test the same screens against fake repositories. Move the `DemoSession` responsibilities into Riverpod as persistent features replace them. Keep ephemeral inputs such as unsaved text in their widgets. Place business models and repository contracts in `domain`, implementations and serializers in `data`, and screens and widgets in `presentation`. Keep routing and theme in `app`.
- Plan the in-app **Delete account** flow alongside the data model. Track all account-owned data, including profile, favorites, orders, and notification registrations. Confirm identity before deletion, require online completion, and make partial cleanup retryable. Test that local data is cleared and the deleted account can no longer sign in. [Google Play account deletion requirements](https://support.google.com/googleplay/android-developer/answer/13327111)

**Exit check.** A student can sign up, verify their account, sign in, restart, and sign out. Rules tests cover student isolation and staff-only access. The deletion flow is complete once the final order and notification data paths are added.

## Phase 3 · Connect the menu REST API and offline cache

- Publish a small keyless, read-only mock menu API over HTTPS. Start with a versioned endpoint such as `GET /v1/menus.json` and stable café and item IDs. Include categories, item availability, portion prices, and descriptions in PKR. Check the host's free-tier terms, limits, and browser CORS before adopting it.
- Decode REST responses with **Freezed** models and expose them through a menu repository. Use **Drift** as the proposed local cache and cart store. Check dependency and code-generation compatibility early. Load the last good menu on restart and refresh when online. Home, Search, Menu, and Item Details should use the same data so item links and search results agree.
- Use REST as the baseline menu catalogue and Firestore for shared hut details, open/closed status, and staff-controlled availability. Review the branch's Firestore menu editor with the team before changing the source of prices or names. Give each field one owner so student screens display consistent prices and availability.
- Show loading, empty, error with Retry, and a labeled cached state. Reuse the [menu states sketch](docs/sketches/menu-states.jpg). Validate the cold start with an empty cache, cached browsing after a full restart in airplane mode, and recovery when connectivity returns.

**Exit check.** A student can browse the pilot menu online, restart offline, and still open previously fetched menus and item details. The repository tests cover successful and failed responses and cache fallback.

## Phase 4 · Complete checkout, order history, and staff status updates

- Keep the single-café cart, item options, quantities, and pickup time from the prototype. Persist the cart locally per account. Refresh prices and availability before placing the order. Use **Pay at pickup** and label the action **Place order**.
- Save a Firestore order with a stable ID, authenticated owner, café ID, item and price snapshots, pickup selection, and status timestamps. Use the same order ID when retrying an uncertain submission. Show confirmation and clear the cart after the write is acknowledged. If checkout is offline, keep the draft and explain how to retry.
- Stream live status and history to Home, Order Confirmation, Order Status, and My Orders. Extend the existing admin area with a small staff order queue for the pilot café. Staff moves an order from **Placed** to **Preparing** to **Ready**. Phase 5 handles collection. Enforce owner and staff roles and valid status changes through the Firebase data layer and rules.

**Exit check.** On two sessions, a student places an order and a staff account marks it ready. The student's timeline updates, survives restart, and opens from My Orders. A repeated submission creates one order and a second student cannot read it.

## Phase 5 · Add pickup QR and ready notifications

- Start the camera from **Scan pickup QR** on the status screen. For the pilot, staff displays an order-specific pickup QR at the counter. Accept it only for the signed-in student's ready order and record collection once. Exercise camera permission denial, wrong or expired codes, and repeat scans. Keep the current order visible and let staff confirm pickup if camera access is denied.
- Notify the student once when their order becomes **Ready** and open the matching order when the notification is tapped. Ask for notification permission when the student opts in. The live timeline remains usable when permission is denied. Decide the background delivery approach early in this phase. For automatic push, validate Firebase Cloud Messaging with a trusted sender on a free runtime before committing to it. Prove background delivery on Android and confirm iOS provisioning if the team tests push there. If only device-local alerts while tracking is active are feasible, confirm that behavior with the instructor before calling the notification requirement complete. [FCM trusted sender](https://firebase.google.com/docs/cloud-messaging/server-environment) · [Flutter notification behavior](https://firebase.google.com/docs/cloud-messaging/flutter/receive-messages) · [Firebase plans](https://firebase.google.com/pricing)

**Exit check.** On a real device, the student receives a Ready notification and scans the matching QR to finish the order. Wrong codes and denied permissions leave the app usable. Capture both hardware features for the demo.

## Phase 6 · Test, document, and release

- Keep the existing widget tests for navigation and responsive layouts. Add focused tests for REST parsing and caching, cart and checkout, Firestore access and status transitions, auth and account deletion, and permission denial. Run analysis, tests, and coverage in GitHub Actions. Reach **at least 60% coverage**, add the green workflow badge to the README, and verify a clean checkout can run the tests.
- Check the existing Material 3 design at 360, 600, and 1000 logical pixels. Check contrast, readable text, touch targets, and forms with the keyboard open. Add the team's own app icon and splash screen. Arrange Mac or macOS CI access for an iOS build from the same codebase, and check the student flow on iOS and on an Android phone.
- Publish the privacy policy and a reachable account-deletion request page. Verify the in-app deletion path against the complete Firestore model. Audit the public repo and its history for credentials. Keep the public README current with the tech stack and Riverpod justification, setup, Data Map, Event Map, screenshots, a demo GIF, the CI badge, and store or test links. Update the project guide's reference to future real payments to reflect the Pay at pickup scope. [Google Play user-data policy](https://support.google.com/googleplay/android-developer/answer/10144311)
- Build a signed Android App Bundle and distribute it via Google Play internal testing. Have a teammate install from the tester link and run the core loop. Prepare the live semester demo and divide the code walkthrough so each team member can explain their work. [Google Play internal testing](https://support.google.com/googleplay/android-developer/answer/9845334)

**Exit check.** A teammate can install the internal build, run the complete flow, and find the required evidence and submission links from the public README.

## First development session

Complete Phase 1 using the current lab screens. Before starting the full app work, confirm the university email domain, the pilot café and pickup point, and which staff account will run the demo. Settle the REST host and background notification approach before implementing their dependent features.

The plan draws on the term-project brief and the three lab handouts. [Sketch to Screens](<Lab_Sketch_to_Screens (1).pdf>) · [Events and Layout](Lab_Events_and_Layout.pdf) · [Connect Your Data](<Lab_Connect_Your_Data (1).pdf>)
