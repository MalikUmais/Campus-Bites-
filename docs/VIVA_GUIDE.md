# Campus Bites viva guide

Campus Bites is a Flutter app for campus café pickup. Firebase Auth verifies the user, Firestore holds shared data, the Dart REST API enforces order rules, and Drift saves the cart and cached data on the current phone or browser. A typical order moves through **Placed → Preparing → Ready → Collected**.

## 1. Project files and important functions

### Flutter entry point and app structure

| File | What it does |
| --- | --- |
| `lib/main.dart` | `main()` initializes Flutter and Firebase, optionally connects to the emulators, and starts `AccountGate`. A `ProviderScope` keyed by UID gives each signed-in account its own app state. `CampusBitesApp` listens for preferences and mobile alerts, opens the matching order, and cancels subscriptions in `dispose()`. |
| `lib/firebase_options.dart` | `DefaultFirebaseOptions.currentPlatform` selects the Web, Android, or iOS config. `String.fromEnvironment()` takes values supplied by `--dart-define-from-file=.env` at build time. |
| `lib/app/account_gate.dart` | Listens to Firebase Auth `userChanges()` with `StreamBuilder`. Shows the signed-out routes, the email verification screen, or the signed-in app. The verification button reloads the user and refreshes the ID token through `Accounts.refreshVerification()`. |
| `lib/app/router.dart` | `createRouter()` maps named routes to pages. A path such as `/orders/:orderId` supplies an order ID. `_cafeScreen()` loads the café for a route and handles loading, error, or missing data. `goToTab()` handles Home and Profile navigation. |
| `lib/app/theme.dart` | Builds the light and dark Material 3 themes. A `BuildContext` extension provides the active `CampusColors` palette to widgets. |
| `lib/app/spacing.dart` | Defines the shared `Gap.s`, `Gap.m`, and `Gap.l` values for consistent padding and spacing. |
| `lib/domain/account_access.dart` | Holds the admin flag and assigned hut ID. `canEdit()` checks whether the account may manage the given hut in the UI. |
| `lib/domain/menu_item.dart` | Defines `MenuPortion`, `MenuItem`, and `MenuSnapshot` and their `fromJson()` constructors. `formatPrice()` uses integer division and remainder to render stored minor units as PKR. |
| `lib/domain/menu_item.freezed.dart` | Generated Freezed model implementations, including value equality and `copyWith()`. Model changes belong in `menu_item.dart`. |
| `lib/domain/menu_item.g.dart` | Generated JSON conversion code used by the models' `fromJson()` factories. |

### Flutter data and storage

| File | What it does |
| --- | --- |
| `lib/data/accounts.dart` | `register()` creates the account, sets its display name, and sends verification. `accessProvider` checks `system/access` and watches the user's role document. `assignOperator()` writes the role, and `removeOperator()` uses a transaction to check the hut before removing it. |
| `lib/data/account_session.dart` | Holds the active user's UI state in a `ChangeNotifier`. `saveName()` and `saveNotifications()` call the persistence callbacks supplied in `main.dart`. `SessionScope` makes that state available to child widgets. |
| `lib/data/cafe.dart` | Defines the `Cafe` model. `initials` formats the card avatar, and `copyWith()` creates a modified copy, such as a shared café with the current user's favorite flag attached. |
| `lib/data/cafe_repository.dart` | Declares the `CafeRepository` interface for observing and changing cafés. `CafeWrite` describes a confirmed write or one still waiting for Firestore. Tests can supply another implementation of the same interface. |
| `lib/data/firestore_cafe_repository.dart` | `watchAll()` joins the café and favorite streams and can restore a local catalogue snapshot. `add()`, `update()`, `setFavorite()`, `remove()`, and `restore()` persist user actions. `_write()` sets a three-second wait for confirmation and can report a pending write. |
| `lib/data/cafe_catalog.dart` | Riverpod creates the repository for the signed-in user. `cafeCatalogProvider` exposes its stream, and `cafeProvider` selects one café by ID. Home, Search, and café detail share the same data source. |
| `lib/data/campus_api.dart` | `CampusApi.request()` sends GET or POST requests, attaches the Firebase ID token for protected actions, sets timeouts, and converts JSON errors to `ApiException`. Debug mode permits configured local HTTP addresses. Other API URLs require HTTPS. |
| `lib/data/menu_repository.dart` | `load()` fetches and validates the published menu, caches a valid response, and falls back to the last good copy on a request failure. A confirmed unpublish clears that cached menu. `adminMenuProvider` reads the menu collection directly for the admin editor. |
| `lib/data/cart_repository.dart` | Models carts and line items. `add()` and `change()` update the one-café cart inside Drift transactions. `refreshPrices()` checks the live menu and removes unavailable lines. `place()` saves the pending request ID and keeps it across ambiguous checkout failures. |
| `lib/data/local_store.dart` | Declares the Drift schema and database. `read()`, `watch()`, `write()`, and `remove()` read, subscribe to, upsert, and delete records by key. `localStoreProvider` closes the database when the provider is disposed. |
| `lib/data/local_store.g.dart` | Generated Drift code for the SQLite table, rows, inserts, and database access. The schema is declared in `local_store.dart`. |
| `lib/data/orders.dart` | Defines `OrderStatus` and parses Firestore documents into `CampusOrder`. Its providers watch one order or a query filtered by customer or hut. They filter out cache-only snapshots for live order views. |
| `lib/data/mobile_alerts.dart` | Checks device support and OS permission, registers the mobile installation, and calls `/v1/devices` to save or remove it. `alertLink()` validates the user and order data carried by the notification. |

### Screens in `lib/presentation/screens/`

| File | What it does |
| --- | --- |
| `welcome_screen.dart` | Shows customer login and registration plus operator and admin sign-in entries. Selecting a portal supplies a route parameter for its login form. |
| `login_screen.dart` | Opens the shared `AuthForm` in login mode, with an optional staff title. |
| `sign_up_screen.dart` | Opens the shared `AuthForm` with name and password confirmation fields. |
| `home_screen.dart` | Shows the catalogue, search, and shortcuts by role. `_CafeGrid` adapts the layout to the available width and supports confirmed café deletion for admins. |
| `search_screen.dart` | Filters cafés by name, location, availability, and favorites. Matches food names and categories from published menus and shows when matches came from cached menus. |
| `cafe_details_screen.dart` | Hosts the café menu and displays location, availability, and preparation time. Shows management and hut queue actions according to the user's role. |
| `cafe_form_screen.dart` | `_save()` validates café fields and adds or updates the café. `_assignment()` accepts an account ID or resolves a verified email through the API before writing or removing the role. Operators use the form to change availability. |
| `menu_screens.dart` | `CafeMenu` shows live, cached, empty, or failed menu states. `ItemScreen` collects portion, quantity, and notes. `AdminMenuScreen` and `_MenuEditor` validate prices and portions and save menu item documents. |
| `order_screens.dart` | `CartScreen` also handles checkout. `OrdersScreen` displays My Orders or Hut Orders. `OrderScreen` shows confirmation and the timeline, calls the API for status and pickup, and handles manual entry or camera scanning. |
| `profile_screen.dart` | Shows the identity and role, manages the Ready notification switch, links to editing and deletion, and unregisters the device on sign-out when possible. |
| `edit_profile_screen.dart` | Validates and saves the display name. If the email changes, `verifyBeforeUpdateEmail()` sends confirmation to the new inbox. |
| `delete_account_screen.dart` | `delete()` reauthenticates with the current password, refreshes the ID token, and requests server-side deletion. After success it clears this installation's cart and catalogue for that UID and signs out. |
| `unavailable_screen.dart` | Handles missing cafés and unknown routes with a return-to-Home action. |

### Shared widgets in `lib/presentation/widgets/`

| File | What it does |
| --- | --- |
| `auth_form.dart` | Reuses the sign-in and signup form. `_submit()` validates input, calls Firebase Auth or `Accounts.register()`, and maps auth errors and password reset results to user feedback. |
| `email_validator.dart` | `validateEmail()` trims and checks basic email format using `RegExp`. A Flutter form validator returns `null` for valid input or an error message. Firebase's verification link proves inbox access. |
| `cafe_card.dart` | Displays location and availability, opens the café route, and toggles the signed-in user's favorite through the repository. |
| `cafe_catalog_status.dart` | Displays loading or error feedback. Retry uses `ref.invalidate()` to rebuild the failed provider. |
| `cafe_delete.dart` | `confirmCafeDeletion()` asks for confirmation. `deleteCafe()` calls the repository and offers Undo, which restores the café under the same ID. |
| `cafe_feedback.dart` | `showCafeWriteResult()` turns repository results into Saved, Waiting to sync, or an error. It can report a later rejection after the initial wait. |
| `common_widgets.dart` | Holds shared widgets such as `BrandMark`, `Panel`, `Tag`, `CampusNav`, `EmptyMessage`, and `FieldLabel`. |
| `app_card.dart` | Reusable tappable card layout with a title, supporting text, and optional leading and trailing content. |
| `primary_button.dart` | Reusable full-width primary button. A null callback disables it during a submission or when an action is unavailable. |
| `screen_body.dart` | Combines `SafeArea`, a width constraint, and a scrolling `ListView` so pages fit phones and desktop windows. |
| `summary_line.dart` | Displays a label and value in an order or checkout summary. |

### Dart server

| File | What it does |
| --- | --- |
| `server/bin/server.dart` | Server `main()` reads runtime environment variables, opens cloud or emulator connections, starts Shelf, and dispatches routes. It handles CORS, JSON responses, and the `--maintenance` mode. |
| `server/lib/auth.dart` | `FirebaseIdentity.verify()` asks Firebase to validate the ID token before using its claims and checks the project, account status, and verification. `verifiedUidForEmail()` resolves staff accounts for the admin. `deleteUser()` removes a user from Firebase Auth. |
| `server/lib/firestore.dart` | Backend wrapper around the Firestore REST API. `get()` and `query()` read documents, `put()` and `delete()` build writes, and `transaction()` commits all writes together and retries aborted transactions. `_encode()` and `_decode()` translate Firestore's typed JSON values. |
| `server/lib/ordering.dart` | `menu()` filters published items. `checkout()` verifies the café, items, portion, quantity, and prices. `advance()` checks the staff role and current order state. `pickupCode()` issues a five-minute code, and `collect()` verifies and consumes it. |
| `server/lib/ready_alerts.dart` | `register()` records opted-in mobile installations. `deliver()` looks up the order owner's devices, checks current eligibility, and tracks delivery per installation. `drain()` retries pending alerts when maintenance runs. |
| `server/lib/account_deletion.dart` | `request()` requires recent password confirmation. `finish()` removes the user's shared records, orders, device registrations, and Auth account. `drain()` can finish interrupted requests and purge expired deletion markers. |
| `server/pubspec.yaml` and `server/pubspec.lock` | Declare the server's dependencies and lock their resolved versions. The API is a separate Dart package. |
| `server/Dockerfile` and `server/.dockerignore` | Build a container with the compiled API executable and restrict what goes into the build context. Local `dart run` starts the same server entry point. |

### Setup, web, native, and tests

| Files | What they do |
| --- | --- |
| `.env`, `.env.example` | Local Flutter build inputs and a shareable template for Firebase client values and `API_BASE_URL`. The Dart server reads its own process environment. |
| `firebase.json`, `firebase.manual.json` | Base Firebase rules, indexes, hosting, and emulator configuration. The manual config in this workspace is the local variant used to enable the Emulator UI. |
| `firestore.rules` | Enforces permissions for Firebase client requests. For orders, the owner, assigned staff, and admin can read the relevant records. Order mutations are performed by the API with its own checks. |
| `firestore.indexes.json` | Defines two composite indexes for filtering orders by `ownerUid` or `cafeId` and sorting by `createdAt` descending. |
| `pubspec.yaml`, `pubspec.lock`, `analysis_options.yaml` | Declare Flutter dependencies and SDK constraints, pin resolved package versions, and configure static analysis and lints. |
| `.gitignore`, `android/.gitignore`, `ios/.gitignore`, `.metadata` | Ignore machine-local credentials and build artifacts, and record Flutter project metadata for tooling. |
| `web/index.html`, `web/manifest.json` | The HTML shell loads Flutter. The web manifest provides the name, launch URL, display mode, and icon references. `web/favicon.png` and `web/icons/` provide the corresponding images. |
| `web/sqlite3.wasm`, `web/drift_worker.dart.js`, `web/drift-LICENSE.txt` | SQLite compiled to WebAssembly, the browser worker Drift can use for database work, and the bundled license. |
| `web/privacy.html`, `web/delete-account.html`, `web/policy.css` | Public privacy and account deletion instructions with shared page styling. The deletion form and API live in the app and server. |
| `android/settings.gradle.kts`, `android/build.gradle.kts`, `android/gradle.properties`, `android/gradle/wrapper/gradle-wrapper.properties` | Configure plugins, top-level Android build settings, Gradle options, and the pinned Gradle distribution. |
| `android/app/build.gradle.kts`, `android/local.properties`, `android/app/google-services.json` | Module build settings and application ID, local SDK paths, and native Firebase app configuration. The two local files are ignored by Git. |
| `android/app/src/main/AndroidManifest.xml`, debug and profile manifests, `MainActivity.kt` | Declare the app and permissions for internet, camera, and notifications. Debug and profile manifests add development configuration. `MainActivity.kt` is the Android entry activity for Flutter. |
| Android `res/` | Contains launch-screen XML, light and dark style variants, colors, and launcher images for multiple screen densities. |
| `ios/Runner/AppDelegate.swift`, `SceneDelegate.swift`, `Info.plist`, `Runner-Bridging-Header.h` | Start the iOS runner, register Flutter plugins, configure scene lifecycle, app properties and camera usage, and expose native Objective-C declarations to Swift. The local `GoogleService-Info.plist` is added when configuring the iOS Firebase app. |
| `ios/Runner.xcodeproj`, `ios/Runner.xcworkspace`, `ios/Flutter/` | Hold Xcode targets, build schemes, workspace metadata, and Flutter build configuration. `Base.lproj/` and `Assets.xcassets/` supply the native storyboards and app images. `ios/RunnerTests/RunnerTests.swift` is the native test scaffold. |
| `test/cafe_data_test.dart`, `test/cafe_events_test.dart` | Cover café loading, retry, failed saves, pending writes, and UI events such as add, favorite, edit, delete, and Undo. |
| `test/phase2_widgets_test.dart`, `test/email_validator_test.dart`, `test/responsive_layout_test.dart` | Check role-dependent controls and account routes, accepted email formats, multiple screen widths, and system dark mode. |
| `test/ordering_flow_test.dart` | Covers menu fallback, per-account carts, checkout retry, price review, QR display, manual pickup, and notification link parsing. |
| `test/support/catalog_app.dart`, `test/support/memory_cafe_repository.dart` | Build a test app with replaceable providers and provide an in-memory implementation of the café repository. |
| `server/test/ordering_test.dart`, `server/test/emulator_test.dart` | Unit-test pickup validity and integration-test the HTTP API with Firebase emulators, including role boundaries, retry, pickup, simulated push, and deletion. |
| `.github/workflows/verify.yml`, `tool/check_coverage.dart`, `tool/test_server.sh` | CI installs dependencies, runs analysis and tests, checks a 60% line coverage minimum for handwritten Flutter library code, and starts the Dart API for emulator integration tests. |
| `README.md`, `PROJECT_GUIDE.md`, `IMPLEMENTATION_PLAN.md`, `MANUAL_RELEASE.md` | Project overview and demo evidence, lab notes, phased plan, and the manual cloud and mobile release walkthrough. Some earlier lab examples document prototype behavior. |
| `docs/phases/`, `docs/data/`, `docs/events-layout/`, `docs/ordering/`, `docs/screenshots/`, `docs/sketches/` | Phase notes and visual evidence for the catalogue, roles, menus, orders, alerts, quality, and mobile release. Root PDFs contain the course briefs and lab exercises. |

## 2. Why we built a real REST API

A mock API returns a response we choose. That is useful for building screens and reproducing errors in tests. Campus Bites needs an API that applies rules to **current shared data and the signed-in user**.

- **Checkout** looks up the current portion price, whether the item is available, and whether the café is open. It calculates the total on the server and stores a real order for the operator and customer.
- **Role checks** confirm that the operator is assigned to the right hut and that the customer owns the order. The API checks these even when the UI already hides the corresponding buttons.
- **Transactions** keep dependent changes together. Collection changes the order, consumes the code, and writes an audit record within one transaction.
- **Retries** preserve the same order when checkout receives an unclear response. The API returns the existing order if that request from the same customer and café already succeeded.
- **Privileged operations** such as FCM delivery, Auth account lookup, and account deletion run with server credentials. The app carries a user ID token for protected requests.

Flutter still talks directly to Firestore for live café and order listeners and authorized writes like editing a menu or saving a favorite. The API owns the multi-step ordering and cleanup operations. Firebase emulators run local versions of Auth and Firestore, while our actual Dart API still executes. Widget tests use `MockClient` or an in-memory repository when they need controlled inputs.

| Request | Meaning |
| --- | --- |
| `GET /healthz` | Confirms the Dart process can answer requests. A successful menu request also exercises Firestore. |
| `GET /v1/cafes/{id}/menu` | Returns the published café's published menu items with their availability and portions. |
| `POST /v1/orders` | Validates checkout and creates or recovers the order using `requestId`. |
| `POST /v1/orders/{id}/status` | Lets authorized staff advance the order to Preparing or Ready. |
| `POST /v1/orders/{id}/pickup-code` and `POST /v1/orders/{id}/collect` | Staff obtains a code for a Ready order, and the owner confirms pickup using it. |
| `POST /v1/devices` | Adds or removes an installation's Ready alert registration. |
| `POST /v1/admin/operator-lookup` | Retrieves a verified account ID by email for the super admin. Role assignment itself is a Firestore write. |
| `POST /v1/account/delete` | Starts confirmed account deletion. |

**HTTP terms to know.** `GET` reads data. `POST` submits an operation. JSON is the request and response format. A protected call carries `Authorization: Bearer <ID token>`. HTTP `401` means sign-in is needed or invalid, `403` means access is denied, `404` means a resource is unavailable, `409` means it conflicts with current state, and `503` means a service is temporarily unavailable. CORS tells Chrome which origin may read the API response. The default local web origin is `http://localhost:7358`. Each protected operation still checks the caller's identity and role.

**Authentication and authorization.** Authentication establishes the caller's identity. Authorization decides whether that identity may do something, such as advancing an order at a particular hut. The Firebase client API key identifies the Firebase project for client requests. The user's ID token identifies the signed-in account. Application Default Credentials authorize the Dart backend to call Google APIs. Backend credentials stay on the server.

## 3. Packages and why we use them

| Package | Why Campus Bites uses it |
| --- | --- |
| `flutter` and `material_ui` | Flutter provides widgets, layout, and app lifecycle. The project imports Material components through `material_ui` and uses a Material 3 theme. |
| `flutter_riverpod` | Shares dependencies and async state, ties widget updates to providers, and lets tests substitute repositories and services. |
| `go_router` | Provides named routes, IDs in paths, browser URLs, and a destination for opening an order from a notification. |
| `firebase_core` | Initializes Firebase using the platform's settings. |
| `firebase_auth` | Provides email/password sign-in, verification, password reset, Firebase ID tokens, profile identity, and reauthentication. |
| `cloud_firestore` | Provides document reads and writes, realtime snapshots, queries, and client transactions. |
| `firebase_messaging` | Gets mobile notification permission and installation registration and handles incoming or tapped Ready alerts. |
| `drift` and `drift_flutter` | Drift defines and queries typed SQLite tables. The Flutter connector opens the database appropriately on mobile and web. |
| `http` | Sends HTTP requests from the app to the Dart API and from the server to Google APIs. `http/testing.dart` supplies `MockClient`. |
| `freezed_annotation` and `json_annotation` | Supply annotations for immutable menu models and JSON conversion. |
| `mobile_scanner` and `qr_flutter` | Read pickup QR codes using the camera and render the pickup QR shown by staff. |
| `uuid` | Supplies identifiers for checkout requests, local mobile installations, and pickup code generation. |
| `shelf` | Gives the Dart server a request and response model and serves the HTTP handler. |
| `googleapis_auth` | Gets Application Default Credentials for the backend's authorized requests to Google services. |
| `build_runner`, `freezed`, `json_serializable`, `drift_dev` | Generate model implementations, JSON converters, and Drift database classes during development. |
| `flutter_test`, `test`, `flutter_lints` | Run Flutter widget and Dart tests and provide static analysis rules. |

`dart:async`, `dart:convert`, `dart:io`, and `dart:math` are Dart SDK libraries. They supply asynchronous primitives, JSON conversion, server and environment access, and the random delay variation used for transaction retries. The lockfiles also list indirect packages installed because these direct dependencies need them.

## 4. Storage in depth

### What lives where

| Storage | Data and lifetime |
| --- | --- |
| **Flutter memory** | Form controllers, loading flags, selected portion, temporary search filters, and current session display values. These live with the widget or application state. |
| **Firebase Auth** | UID, verified email, sign-in account, and display name. Firebase handles passwords and sessions. Campus Bites has no password field in its Firestore documents or Drift table. |
| **Firestore** | Shared, durable documents visible from different devices according to Firebase rules. Menus, favorite records, preferences, and order snapshots are stored here. |
| **Firestore SDK cache** | The Firebase client's local view of snapshots and pending writes. `isFromCache` and `hasPendingWrites` tell our code whether the data came from cache and whether a write still needs server confirmation. |
| **Drift over SQLite** | Persistent data belonging to the current phone installation or browser origin/profile. Holds carts, cached menus and catalogue, and a generated local push installation ID. |

The project uses Firestore as its shared database. Firebase Cloud Storage is the separate file/object storage product. The `storageBucket` Firebase setting exists in the client config, but this workflow stores application records in Firestore and ships its images as project assets.

### Firestore document map

Firestore is a NoSQL document database. A **collection** groups documents. A **document** has an ID and named fields. A **subcollection** can live under a document. For example, `huts/{hutId}/menu/{itemId}` identifies one item under one hut. A document can hold nested maps and lists, such as a list of menu portions or order lines.

| Path | What is stored |
| --- | --- |
| `system/access` | `superAdminUid`, the UID of the one super admin. |
| `roles/{uid}` | The user's operator assignment with `role` and `hutId`. Customers have no operator assignment. |
| `huts/{hutId}` | Name, location, preparation minutes, publish and open flags, and creation time. |
| `huts/{hutId}/menu/{itemId}` | Name, category, description, publication and availability, and a list of portion names and prices. |
| `users/{uid}/favorites/{hutId}` | Existence of this document represents a saved café for this user. Unfavoriting deletes it. The café document stays shared. |
| `users/{uid}/settings/preferences` | The account's `notifications` boolean. Chrome can save this setting. The mobile device needs permission and registration to receive an alert. |
| `orders/{orderId}` | Owner and café IDs, café name and location, item and price snapshots, total, pickup time, payment choice, status, and timestamps for the timeline. |
| `pickupCodes/{orderId}`, `pickupAudit/{orderId}` | The private expiring pickup code and a separate confirmation audit. The code is deleted when collection succeeds. |
| `pushDevices/{installationId}`, `readyAlerts/{orderId}`, `readyAlerts/{orderId}/deliveries/{installationId}` | Owner-to-device registration, alert event, and per-device delivery state. User UID identifies an account and the installation identifier identifies a particular app installation. |
| `deletions/{uid}` | Tracks cleanup progress and temporarily blocks access while old sessions expire. |
| `users/{uid}/cafes/{cafeId}` | Older lab catalogue path retained in the rules and deletion cleanup. The current shared catalogue uses `huts`. |

**Reads and writes.** `collection().doc()` builds a reference. `get()` returns one snapshot, `set()` creates or replaces document data, `update()` changes fields on an existing document, and `delete()` removes the document. `snapshots()` streams changes so both the customer timeline and hut queue refresh automatically. The two order-list queries filter by owner or café and then sort by `createdAt`, which is why the project includes composite indexes. A transaction couples reads and writes and can retry when concurrent updates conflict.

**Order snapshot.** At checkout the API copies the café name, pickup location, lines, quantities, and price into the order. This is denormalization, a deliberate copy of related data that preserves the original order when a menu changes. Money uses integer minor units. For example, PKR 150.00 is `15000`, and quantity two is `30000`. Integer arithmetic keeps totals exact.

### How the Drift database works

`LocalRecords` is one SQLite table with `key`, `body`, and `savedAt`. `key` is the unique primary key. `body` is JSON text. `savedAt` records when the row was written. `write()` uses `insertOnConflictUpdate()` to replace the value under the same key. `watch()` emits a row again when the matching data changes.

| Local key | Contents |
| --- | --- |
| `cart:<uid>` | One user's cart on this installation, with café, line items, and any pending checkout request ID and pickup delay. |
| `menu:<cafeId>` | The last valid published menu response for the café. The timestamp is shown as cache information. |
| `catalog:<uid>` | Last confirmed published catalogue combined with this user's favorite flags. |
| `push-installation` | The local installation UUID used to associate this copy of the mobile app with a server-side push registration. |

On Android and iOS, the database is an app-local SQLite file named `campus_bites.sqlite`. In Chrome, Drift opens SQLite through `sqlite3.wasm` and uses browser-backed storage when available. The available browser features determine the storage backend. Opening a different browser profile, changing hostname or port, or clearing site data can change which local database the app sees. The project's SQLite data stays tied to that install or browser, while Firestore documents follow the signed-in account.

### Three ways we handle network failure

1. **Cached reads.** The menu repository tries the API first and validates the response before overwriting its saved copy. On a transient failure, it returns the saved copy with a cache label. A confirmed unpublish clears that copy. The catalogue repository can show its saved published list while live reads recover.
2. **Pending Firestore writes.** A café or favorite write can appear locally before the server confirms it. The app can show **Waiting to sync with Firebase**, and Firestore completes the write when it can reconnect. If it is denied, the app can report that failure.
3. **Pending checkout.** Drift stores the request ID and submitted cart before the API call. A timeout could happen after the order was saved, so retry sends the same request. The API uses `requestId` as the order ID and returns the existing order if it already succeeded. This is **idempotency**, where retrying the same checkout still creates at most one order. A confirmed rejection leaves the cart for correction, and a confirmed success clears it. Checkout uses live prices and availability.

**Deletion scope.** When the user confirms deletion, the server removes their orders, settings, favorites, registrations, and Auth account. The requesting client clears its own cart and catalogue. Each other device or browser has its own local database. The public deletion page explains how to clear that app or site data. Maintenance can resume incomplete server cleanup.

## 5. Dart and Flutter concepts you should be able to explain

| Concept or function | How it is used here |
| --- | --- |
| `main()`, `WidgetsFlutterBinding.ensureInitialized()`, `runApp()` | Dart enters `main()`. Flutter's binding is initialized before Firebase uses platform services, then `runApp()` mounts the root widget. |
| `StatelessWidget`, `StatefulWidget`, `build()`, `BuildContext` | Widgets describe the UI. Stateful widgets hold changing information in `State`. `build()` describes the current layout, and `BuildContext` locates that widget in the tree for theme, navigation, and inherited session data. |
| `initState()`, `setState()`, `mounted`, `dispose()` | Initialize controllers or subscriptions, request a rebuild after a UI change, check that a widget still exists after an `await`, and clean up controllers and listeners. |
| `Form`, `GlobalKey<FormState>`, `TextEditingController` | Group and validate form fields together. A controller holds editable text and must be disposed when the screen is removed. |
| `ref.watch()`, `ref.read()`, `ref.invalidate()` | Subscribe to a provider reactively, look up its value for an action, or invalidate it so it can fetch fresh data. `.family` creates separate provider instances by parameter, and `.autoDispose` releases unused instances. |
| `Future`, `async`, `await`, `timeout()` | A Future completes once. Await lets the UI keep running while a query or HTTP call finishes. A timeout limits how long the caller waits. The remote operation may still complete, which matters for checkout and Firestore writes. |
| `Stream`, `listen()`, `StreamBuilder`, `async*`, `yield*` | A stream emits multiple values. Auth and Firestore streams drive changing screens. `async*` creates a stream, and `yield*` forwards another stream's values. |
| `ChangeNotifier`, `notifyListeners()`, `InheritedNotifier` | Account session updates notify widgets using the inherited session scope. Persistence is handled separately by Firebase callbacks. |
| `jsonEncode()`, `jsonDecode()`, `fromJson()`, `toJson()` | Serialization converts values into a form that can be stored or sent. `jsonEncode()` and `jsonDecode()` convert Dart values and JSON text. `fromJson()` and `toJson()` are model methods that map the fields. |
| `.where()`, `.map()`, `.fold()`, `.firstOrNull` | Filter cafés, transform snapshots into models, sum order totals, and select a match while handling an empty result. These are common iterable operations. |
| `final`, `const`, `late`, `?`, `?.`, `??`, `!` | `final` allows one assignment, `const` is a compile-time constant, and `late` defers initialization. `?` makes a type nullable, `?.` accesses a member only when non-null, `??` supplies a default, and `!` asserts non-null at runtime. |
| `enum`, `switch`, records, `.copyWith()` | `OrderStatus` limits valid states. `switch` chooses behavior based on state. Records group related values like `(snapshot, cachedAt)`. `copyWith()` creates a modified model copy and comes from model code or code generation. |
| `try`, `catch`, `finally`, `throw` | Separate failure feedback from cleanup. For example, a checkout error shows a message while `finally` resets the busy state. |
| `DateTime.now()`, `Duration`, `toUtc()`, `toLocal()` | Create order and expiration times, apply preparation or pickup delays, store portable timestamps, and show times in the user's local format. |
| `pushNamed()`, `goNamed()`, `Navigator.pop()` | Push a route that can be returned from, navigate to a named destination, or close a page/dialog and optionally return a value. |
| `LayoutBuilder`, `SafeArea`, `ListView`, `Semantics` | Use the available width for responsive layouts, avoid system insets, scroll content, and add labels or feedback for assistive technology. |

## 6. Trace one order out loud

1. The operator and customer sign in through Firebase Auth. The client loads each account's role and listens to Firestore.
2. The customer opens a menu through the API, chooses two Large chai portions at PKR 150 each, and adds a note. Drift saves the cart under `cart:<uid>`.
3. Checkout sends the cart and a stable request ID. The server validates the user and current menu in Firestore, calculates PKR 300, and stores the **Placed** order. The cart clears when confirmed.
4. The assigned operator sees the order through the hut queue stream and advances it to **Preparing** and **Ready**. The customer sees the same Firestore data. In live mode, a registered phone can also receive the FCM alert.
5. Staff requests the QR. The customer scans it or enters the code. The API checks ownership, readiness, and expiry, then saves **Collected** and consumes the code in a single transaction. Payment takes place in person.

**Short viva answer.** “We built a real Dart REST backend because checkout, order status, and pickup need shared data and server-side validation. Firestore is the shared source of truth, and Drift keeps the cart and last good data on each device. Firebase Auth identifies the user, Firestore rules protect direct Firebase access, and the API checks business rules for each order action.”
