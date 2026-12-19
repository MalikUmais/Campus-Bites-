# Campus Bites

[![Verify](https://github.com/MalikUmais/Campus-Bites-/actions/workflows/verify.yml/badge.svg)](https://github.com/MalikUmais/Campus-Bites-/actions/workflows/verify.yml)

A Flutter app for ordering campus café food and paying at pickup. Customers browse the published menu, keep a cart, track their order, and collect it using a time-limited pickup code. Hut operators manage availability and advance their queue. The super admin manages cafés, menus, and operator assignments.

## Run and deploy

Copy `.env.example` to `.env`, then fill in your Firebase Web settings and API URL. Run these commands from the repository root.

```powershell
flutter pub get --enforce-lockfile
flutter run -d chrome --web-hostname=localhost --web-port=7358 --dart-define-from-file=.env
```

The [manual release guide](MANUAL_RELEASE.md) covers Firebase roles and rules, the HTTPS API and cleanup job, the Chrome acceptance checks, the Android internal release, and the shared iOS build. The public [privacy policy](web/privacy.html) and [deletion page](web/delete-account.html) ship with the Flutter web build. The Play link can be added after the first internal release.

## Local emulator development

Install the Firebase CLI and JDK 25 or newer. Run these commands in three PowerShell terminals. The demo project provides isolated local data. Create test users in the app and open their verification links from the Auth emulator output. Add the super admin and hut records through the Emulator UI or an isolated test fixture.

```powershell
firebase.cmd emulators:start --only auth,firestore --project demo-campus-bites
```

```powershell
Set-Location server
dart pub get --enforce-lockfile
$env:FIREBASE_PROJECT_ID = 'demo-campus-bites'
$env:FIREBASE_AUTH_EMULATOR_HOST = '127.0.0.1:9099'
$env:FIRESTORE_EMULATOR_HOST = '127.0.0.1:8081'
dart run bin/server.dart
```

```powershell
flutter run -d chrome --web-hostname=localhost --web-port=7358 --dart-define=USE_FIREBASE_EMULATORS=true --dart-define=FIREBASE_PROJECT_ID=demo-campus-bites --dart-define=FIREBASE_WEB_API_KEY=demo-key --dart-define=FIREBASE_WEB_APP_ID=1:123456789:web:campus --dart-define=FIREBASE_MESSAGING_SENDER_ID=123456789 --dart-define=API_BASE_URL=http://localhost:8080
```

Run `flutter analyze`, `flutter test --coverage`, and `dart tool/check_coverage.dart` before submitting. On Bash, `firebase emulators:exec --only auth,firestore --project demo-campus-bites 'bash tool/test_server.sh'` runs the API and rules acceptance test. The emulators cover delivery targeting using a simulated FCM endpoint. Physical devices verify actual push delivery and camera permissions.

## Stack

Flutter and Material 3 provide the shared interface. GoRouter handles navigation and notification destinations. Riverpod connects live streams and repositories to screens and lets widget tests replace those dependencies. Cloud Firestore stores the shared catalogue, role assignments and live orders. A Dart HTTP service owns checkout, status transitions, pickup validation, and account deletion. Drift retains the last good menu and the cart by account. Freezed and JSON serialization decode the menu response. Firebase Auth verifies accounts and Firebase Cloud Messaging delivers Ready alerts.

## Ordering evidence

This Chrome run used Firebase emulators, the Dart API, and synthetic users. It verified cached menu access after blocking the API and reloading, cart persistence, checkout, and collection using the manual pickup fallback.

| Cached menu | Collected order |
| --- | --- |
| <img src="docs/ordering/cached-menu.png" alt="Campus Bites menu with the cached label after blocking the local API" width="380"> | <img src="docs/ordering/collected-order.png" alt="Campus Bites order timeline showing Placed, Preparing, Ready and Collected" width="380"> |

[Watch the Chrome ordering demo](docs/ordering/checkout-and-pickup.gif).

| Data | Where it lives | User actions |
| --- | --- | --- |
| Cafés, menu items and portions | `huts/{id}` and its `menu` subcollection | The super admin edits and publishes. Staff opens or closes the assigned hut. Customers fetch published menus through the API. |
| Menu cache and cart | Drift on the current device | Opening a menu retains its last valid response. Cart changes persist under the signed-in account. Confirmation clears the submitted cart. |
| Orders and pickup | Firestore orders with private pickup records | The service snapshots the price at checkout. Staff advances Preparing and Ready. The account that placed the order confirms collection by scanning or entering its expiring code. |
| Preferences and Ready alerts | Per-account settings and private device registrations | A customer opts in from Profile. The service targets registered installations and the app opens the matching order when an alert is tapped. |
| Account deletion | Firebase Auth, Firestore and local storage | A fresh password confirmation starts cleanup. The service retries interruptions through the maintenance job. |

## Project structure

```text
lib/
  main.dart
  app/
    router.dart
    theme.dart
    spacing.dart
  data/
    accounts.dart
    account_session.dart
    cafe_catalog.dart
    cafe_repository.dart
    firestore_cafe_repository.dart
    campus_api.dart
    menu_repository.dart
    cart_repository.dart
    orders.dart
  domain/
  presentation/
    screens/
    widgets/
server/
  bin/server.dart
```

Each screen has its own file. The shared widgets include `AppCard` and `PrimaryButton`.

## Screens

These screenshots and the event and layout tables record the original lab prototype. The ordering implementation now uses the Firebase and API data described above.

### Welcome

| Hand-drawn reference | Flutter screen |
| --- | --- |
| <img src="docs/sketches/login.jpg" alt="Hand-drawn reference for Welcome" width="220"> | <img src="docs/screenshots/welcome.png" alt="Welcome screen" width="220"> |

Uses the logo and entry point from the Login sketch.

### Login

| Hand-drawn reference | Flutter screen |
| --- | --- |
| <img src="docs/sketches/login.jpg" alt="Hand-drawn reference for Login" width="220"> | <img src="docs/screenshots/login.png" alt="Login screen" width="220"> |

### Sign-up

| Hand-drawn reference | Flutter screen |
| --- | --- |
| <img src="docs/sketches/sign-up.jpg" alt="Hand-drawn reference for Sign-up" width="220"> | <img src="docs/screenshots/sign-up.png" alt="Sign-up screen" width="220"> |

### Home

| Hand-drawn reference | Flutter screen |
| --- | --- |
| <img src="docs/sketches/home.jpg" alt="Hand-drawn reference for Home" width="220"> | <img src="docs/screenshots/home.png" alt="Home screen" width="220"> |

### Search and filter

| Hand-drawn reference | Flutter screen |
| --- | --- |
| <img src="docs/sketches/home.jpg" alt="Hand-drawn reference for Search and filter" width="220"> | <img src="docs/screenshots/search.png" alt="Search and filter screen" width="220"> |

Expands the search control from the Home sketch.

### Café menu

| Hand-drawn reference | Flutter screen |
| --- | --- |
| <img src="docs/sketches/menu.jpg" alt="Hand-drawn reference for Café menu" width="220"> | <img src="docs/screenshots/menu.png" alt="Café menu screen" width="220"> |

### Item detail

| Hand-drawn reference | Flutter screen |
| --- | --- |
| <img src="docs/sketches/item.jpg" alt="Hand-drawn reference for Item detail" width="220"> | <img src="docs/screenshots/item.png" alt="Item detail screen" width="220"> |

### Cart

| Hand-drawn reference | Flutter screen |
| --- | --- |
| <img src="docs/sketches/cart.jpg" alt="Hand-drawn reference for Cart" width="220"> | <img src="docs/screenshots/cart.png" alt="Cart screen" width="220"> |

### Checkout

| Hand-drawn reference | Flutter screen |
| --- | --- |
| <img src="docs/sketches/checkout.jpg" alt="Hand-drawn reference for Checkout" width="220"> | <img src="docs/screenshots/checkout.png" alt="Checkout screen" width="220"> |

### Order confirmation

| Hand-drawn reference | Flutter screen |
| --- | --- |
| <img src="docs/sketches/confirmation.jpg" alt="Hand-drawn reference for Order confirmation" width="220"> | <img src="docs/screenshots/confirmation.png" alt="Order confirmation screen" width="220"> |

### Order status

| Hand-drawn reference | Flutter screen |
| --- | --- |
| <img src="docs/sketches/status.jpg" alt="Hand-drawn reference for Order status" width="220"> | <img src="docs/screenshots/status.png" alt="Order status screen" width="220"> |

### My Orders

| Hand-drawn reference | Flutter screen |
| --- | --- |
| <img src="docs/sketches/orders.jpg" alt="Hand-drawn reference for My Orders" width="220"> | <img src="docs/screenshots/orders.png" alt="My Orders screen" width="220"> |

### Profile

| Hand-drawn reference | Flutter screen |
| --- | --- |
| <img src="docs/sketches/profile.jpg" alt="Hand-drawn reference for Profile" width="220"> | <img src="docs/screenshots/profile.png" alt="Profile screen" width="220"> |

### Edit profile

| Hand-drawn reference | Flutter screen |
| --- | --- |
| <img src="docs/sketches/profile.jpg" alt="Hand-drawn reference for Edit profile" width="220"> | <img src="docs/screenshots/edit-profile.png" alt="Edit profile screen" width="220"> |

Uses the Edit Profile entry shown on the Profile sketch.

### Unavailable link

| Hand-drawn reference | Flutter screen |
| --- | --- |
| <img src="docs/sketches/menu-states.jpg" alt="Hand-drawn reference for Unavailable link" width="220"> | <img src="docs/screenshots/unavailable.png" alt="Unavailable link screen" width="220"> |

Uses the error treatment from the menu states sketch.

### Menu loading

| Hand-drawn reference | Flutter screen |
| --- | --- |
| <img src="docs/sketches/menu-states.jpg" alt="Hand-drawn reference for Menu loading" width="220"> | <img src="docs/screenshots/menu-loading.png" alt="Menu loading screen" width="220"> |

### Menu empty

| Hand-drawn reference | Flutter screen |
| --- | --- |
| <img src="docs/sketches/menu-states.jpg" alt="Hand-drawn reference for Menu empty" width="220"> | <img src="docs/screenshots/menu-empty.png" alt="Menu empty screen" width="220"> |

### Menu error

| Hand-drawn reference | Flutter screen |
| --- | --- |
| <img src="docs/sketches/menu-states.jpg" alt="Hand-drawn reference for Menu error" width="220"> | <img src="docs/screenshots/menu-error.png" alt="Menu error screen" width="220"> |

## Feature map

| Screen | Feature to connect | When |
| --- | --- | --- |
| Welcome | Remember the signed-in session | Firebase lab |
| Login and sign-up | Firebase Authentication and email verification | Firebase lab |
| Home, Search, and Café Menu | REST café and menu data, including availability and filters | REST lab |
| Item Detail and Cart | Live item options and local cart persistence | REST and database labs |
| Checkout and Order Confirmation | Save an order and retrieve its confirmation number | Database lab |
| Order Status | Live order updates and QR pickup scanning | Firebase and hardware labs |
| My Orders | Fetch active and past orders from the database | Database lab |
| Profile and Edit Profile | Persist the customer's profile and notification preference | Firebase lab |


## Events

The campus café catalog is the lab’s editable list. Home, Search, and Café Menu read the same Riverpod stream. Add, edit, favorite, delete, and undo write to the signed-in user's Firestore catalogue. The **Done** column records implemented behavior. The regression tests exercise the café workflow, menu previews, search, ordering, and profile settings.

| Screen | User action | Result | Done |
| --- | --- | --- | --- |
| Welcome | Get started | Opens the login form. | ✓ |
| Login | Types an email address | Updates the form field. | ✓ |
| Login | Types a password | Updates the masked field. | ✓ |
| Login | Toggles password visibility | Shows or hides the password. | ✓ |
| Login | Submits invalid fields | Shows inline errors and keeps the form open. | ✓ |
| Login | Submits valid fields | Opens Home and uses the entered email in the demo profile. | ✓ |
| Login | Selects Forgot password | Explains the demo password-reset status. | ✓ |
| Login | Selects OK in the reset dialog | Closes the dialog. | ✓ |
| Login | Selects Sign up | Opens the sign-up form. | ✓ |
| Login | Restores a verified session | Opens the shared hut catalogue. | ✓ |
| Sign up | Types a name | Updates the name field. | ✓ |
| Sign up | Types an email address | Updates the email field. | ✓ |
| Sign up | Types a password | Updates the password field. | ✓ |
| Sign up | Types a confirmation | Updates the confirmation field. | ✓ |
| Sign up | Toggles password visibility | Shows or hides both password fields. | ✓ |
| Sign up | Submits invalid fields | Shows missing name, malformed email address, short password, or mismatch errors. | ✓ |
| Sign up | Submits valid fields | Updates the name and email for the demo and opens Home. | ✓ |
| Sign up | Selects Log in | Returns to the login form. | ✓ |
| Home | Selects Add café | Opens a blank café form. | ✓ |
| Home | Selects Search food or cafés | Opens Search & filter. | ✓ |
| Home | Selects Track | Opens the current order by its ID. | ✓ |
| Home | Selects a café card | Opens the café menu for that ID. | ✓ |
| Home | Taps a café’s favorite icon | Toggles the favorite and refreshes the shared list. | ✓ |
| Home | Swipes a café card left | Opens the delete confirmation. | ✓ |
| Add café | Types a café name | Updates the form input with a 48-character limit. | ✓ |
| Add café | Types a campus location | Updates the form input with a 100-character limit. | ✓ |
| Add café | Saves with a blank or whitespace-only field | Shows an inline error and keeps the draft open. | ✓ |
| Add or Edit café | Toggles Open for pickup and saves | Persists availability in Firestore and refreshes the catalogue. | ✓ |
| Add café | Saves valid fields | Adds a café, shows Saved, and returns to Home. | ✓ |
| Search | Types a query | Filters the shared catalog by café name, location, or sample food name. | ✓ |
| Search | Toggles Open now | Includes or excludes closed cafés. | ✓ |
| Search | Toggles Favorites | Shows all results or favorites only. | ✓ |
| Search | Selects a result | Opens that café and carries a matching food query into the menu. | ✓ |
| Search | Taps a café’s favorite icon | Updates the same favorite state used on Home. | ✓ |
| Café menu | Selects a preview state | Shows the normal, loading, empty, or error preview. | ✓ |
| Café menu | Types in Search this menu | Filters menu items by name or description. | ✓ |
| Café menu | Selects a category | Filters menu items by All, Drinks, Snacks, or Meals. | ✓ |
| Café menu | Selects View more items or Show fewer items | Expands or collapses the current results. | ✓ |
| Café menu | Selects an item card | Opens the corresponding food item by ID. | ✓ |
| Café menu | Selects Customize | Opens the same food detail from its shortcut. | ✓ |
| Café menu | Selects Edit café from Café actions | Opens the café form with its current values. | ✓ |
| Café menu | Selects Delete café from Café actions | Opens the delete confirmation. | ✓ |
| Café menu | Selects Retry | Shows loading feedback and restores the demo menu state. | ✓ |
| Café menu | Selects Back to cafés | Returns to Home from the empty or error state. | ✓ |
| Café menu | Selects View cart | Opens the current cart. | ✓ |
| Edit café | Changes the name | Updates the name field. | ✓ |
| Edit café | Changes the location | Updates the location field. | ✓ |
| Edit café | Saves invalid fields | Shows inline validation. | ✓ |
| Edit café | Saves valid fields | Updates the same café, shows Saved, and returns to its details. | ✓ |
| Delete confirmation | Selects Cancel | Keeps the café in the list. | ✓ |
| Delete confirmation | Selects Delete | Removes the café and shows the Undo action. Detail returns to the previous screen. | ✓ |
| Delete message | Selects Undo | Restores the same café, its position, and favorite state. | ✓ |
| Item details | Selects a portion | Updates the portion and unit price. | ✓ |
| Item details | Types a customization note | Adds the note to the pending cart item. | ✓ |
| Item details | Increases quantity | Increments the quantity and displayed price. | ✓ |
| Item details | Decreases quantity | Decrements the quantity and stops at one. | ✓ |
| Item details | Selects Add to cart | Adds the selected configuration and opens Cart. | ✓ |
| Switch café dialog | Selects Keep cart | Closes the dialog and preserves the current cart. | ✓ |
| Switch café dialog | Selects Switch café | Replaces the current cart with the selected item from the new café. | ✓ |
| Cart | Increases an item quantity | Updates the quantity and totals. | ✓ |
| Cart | Decreases an item quantity | Updates totals and removes the line when the quantity reaches zero. | ✓ |
| Cart | Selects Remove | Removes that cart line. | ✓ |
| Cart | Selects Add more items | Returns to the cart’s café menu if pickup is available. | ✓ |
| Cart | Selects Browse cafés | Returns to Home from the empty cart. | ✓ |
| Cart | Selects Proceed to checkout | Opens checkout when the café is available. | ✓ |
| Checkout | Selects As soon as possible | Clears any custom time and shows the default pickup estimate. | ✓ |
| Checkout | Selects Choose a time | Opens the time picker. | ✓ |
| Checkout | Confirms a pickup time | Updates the order’s pickup selection. | ✓ |
| Checkout | Cancels the time picker | Keeps the current pickup selection. | ✓ |
| Checkout | Selects a payment option | Updates the demo order’s payment method. | ✓ |
| Checkout | Selects Place demo order | Creates an in-memory order and opens its confirmation. | ✓ |
| Checkout | Selects Back to cafés when pickup is unavailable | Returns to Home. | ✓ |
| Order confirmation | Selects Track order | Opens the status for the new order. | ✓ |
| Order confirmation | Selects Back to home | Returns to Home. | ✓ |
| Order confirmation | Selects Close | Returns to Home. | ✓ |
| Order status | Toggles the notification icon | Updates the same notification preference shown in Profile. | ✓ |
| Order status | Selects Scan pickup QR | Opens the pickup scanner information dialog. | ✓ |
| Order status | Selects OK in the QR dialog | Closes the dialog. | ✓ |
| My Orders | Selects an active order | Shows that order’s status timeline. | ✓ |
| My Orders | Selects a past order | Shows the corresponding completed or cancelled order. | ✓ |
| Profile | Toggles order notifications | Updates the preference and the order status icon. | ✓ |
| Profile | Selects My orders | Opens the active and past orders. | ✓ |
| Profile | Selects Edit profile | Opens the prefilled profile form. | ✓ |
| Profile | Selects Help & about | Shows the project information dialog. | ✓ |
| Profile | Closes Help & about | Returns to Profile. | ✓ |
| Profile | Selects Log out | Returns to Welcome. | ✓ |
| Edit profile | Changes the name | Updates the display name draft. | ✓ |
| Edit profile | Changes the email address | Updates the email draft. | ✓ |
| Edit profile | Saves invalid fields | Shows the missing name or email error. | ✓ |
| Edit profile | Saves valid fields | Updates the demo profile and returns to Profile. | ✓ |
| Unavailable page | Selects Back to home | Recovers from a missing café, item, or order link. | ✓ |
| App bar | Selects Back | Returns to the previous route when the screen was pushed. | ✓ |
| App bar | Selects the cart icon | Opens the cart and shows the current item count on the badge. | ✓ |
| Bottom navigation | Selects Home | Opens the campus café catalog. | ✓ |
| Bottom navigation | Selects Orders | Opens active and past orders. | ✓ |
| Bottom navigation | Selects Cart | Opens the current cart. | ✓ |
| Bottom navigation | Selects Profile | Opens the demo profile and settings. | ✓ |

## Layout

The responsive widget test exercises the listed routes at **360, 600, and 1000 logical pixels**. The captures below compare Home and Login before and after the events lab. Home uses one, two, and three columns at those widths. Forms and detail screens keep their content centered and scrollable.

| Screens checked | At 360 | At 600 | At 1000 |
| --- | --- | --- | --- |
| Welcome, Login, and Sign up | ✓ | ✓ | ✓ |
| Home, Search, Add café, and Edit café | ✓ | ✓ | ✓ |
| Café Menu, Item Details, and Unavailable | ✓ | ✓ | ✓ |
| Cart, Checkout, and Order Confirmation | ✓ | ✓ | ✓ |
| Order Status, My Orders, Profile, and Edit Profile | ✓ | ✓ | ✓ |

Shared layout checks cover app bar styling, scrollable forms, 8/16/24 content spacing, theme typography, button targets, and the common card and button widgets. Home, Search, Cart, My Orders, and Café Menu have empty-state feedback. The menu preview and Retry show loading feedback.

| Screen | Width (px) | Before | After |
| --- | ---: | --- | --- |
| Home | 360 | <img src="docs/events-layout/before-home-360.png" alt="Before home at 360px" width="250"> | <img src="docs/events-layout/after-home-360.png" alt="After home at 360px" width="250"> |
| Home | 600 | <img src="docs/events-layout/before-home-600.png" alt="Before home at 600px" width="250"> | <img src="docs/events-layout/after-home-600.png" alt="After home at 600px" width="250"> |
| Home | 1000 | <img src="docs/events-layout/before-home-1000.png" alt="Before home at 1000px" width="250"> | <img src="docs/events-layout/after-home-1000.png" alt="After home at 1000px" width="250"> |
| Login | 360 | <img src="docs/events-layout/before-login-360.png" alt="Before login at 360px" width="250"> | <img src="docs/events-layout/after-login-360.png" alt="After login at 360px" width="250"> |
| Login | 600 | <img src="docs/events-layout/before-login-600.png" alt="Before login at 600px" width="250"> | <img src="docs/events-layout/after-login-600.png" alt="After login at 600px" width="250"> |
| Login | 1000 | <img src="docs/events-layout/before-login-1000.png" alt="Before login at 1000px" width="250"> | <img src="docs/events-layout/after-login-1000.png" alt="After login at 1000px" width="250"> |


## Data

**Current data:** Firebase Auth stores the profile and verified account; Firestore stores shared huts under `huts/{hutId}` and each user's favorites and preferences under `users/{uid}`. See the [live walkthrough](docs/phases/01-02-live-verification.md) for field names and setup. Tests substitute an in-memory repository.

**Historical lab data map:** the following table describes the earlier private-catalogue prototype.

| Screen | Data it shows or changes | Source in cloud mode | Actions |
| --- | --- | --- | --- |
| Welcome | Branding and navigation | None | Continue |
| Login and Sign-up | Demo form values and a way into the catalog | Form state. Firebase creates or restores an anonymous session for data access. | Validate, continue |
| Home | Cafés, favorite state, and sample active-order banner | Firestore cafés. Demo session for the order banner. | Read, favorite, delete, undo |
| Add café | Name, campus location, and pickup availability | Firestore | Add |
| Edit café | Existing café name, location, and pickup availability | Firestore | Read, update |
| Search and filter | Café name, location, open status, favorites, and sample food matches | Firestore cafés. Bundled food data. | Read, search, filter, favorite |
| Café Menu | Selected café, pickup availability, and food menu | Firestore café by ID. Bundled food data by café ID. | Read café and menu, edit, delete |
| Item Details | Selected café and food, portion, notes, and quantity | Firestore café availability. Bundled food data and local form state. | Read, add to demo cart |
| Cart | Cart entries, totals, and café availability | Demo session for the cart. Firestore for current café availability. | Read, update quantities, remove |
| Checkout | Café availability, pickup selection, payment option, and totals | Firestore café availability. Demo session and local form state for the order. | Read, add demo order |
| Order Confirmation | Confirmation and order summary | Demo session | Read |
| Order Status | Demo timeline, notification preference, and scanner information | Demo session | Read, change notification preference |
| My Orders | Active and past orders | Demo session | Read |
| Profile | Name, email, and notification preference | Demo session | Read, toggle preference, leave current UI session |
| Edit Profile | Name and email | Demo session | Read, update |
| Unavailable page | Feedback for a missing café, item, order, or invalid link | Firestore café lookup, demo session, or routing | Return Home |

### Data states

Home shows a progress indicator while the repository connects, an empty message when there are no café records, and a readable error with Retry. A rejected save keeps the entered values on the form. An offline write awaiting the server is labeled **Waiting to sync with Firebase**.

<img src="docs/data/home-firebase-error.png" alt="Campus Bites Home with the Firebase configuration error and a Retry button" width="300">

The error capture was made with Firebase mode enabled before client configuration. The tests also exercise repository failures and retry without connecting to your project.

### Team follow-up

- The connected catalogue passed a live Chrome add, restart, availability edit, and delete check. [Home after restart](docs/data/home-firebase-live.png) · [Phase 1 verification steps](docs/phases/01-firebase-catalogue.md)
- Connect live menus in Phase 3 and order history and status in Phase 4. Profile and favorites already use Firebase.

## Verify

```sh
flutter --no-version-check analyze
flutter --no-version-check test
```
