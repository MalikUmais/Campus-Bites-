# Campus Bites Project Guide

Campus Bites is a Flutter capstone prototype for finding university cafés, choosing food, and placing an order for campus pickup.

This guide records the lab prototype. The development plan starts with local Chrome testing and ends with Android device testing and release. [Implementation plan](IMPLEMENTATION_PLAN.md)

**Current setup:** Follow the [live Firebase walkthrough](docs/phases/01-02-live-verification.md) for Firebase configuration, role provisioning, and manual test data. See the [Phase 2 architecture](docs/phases/02-accounts-and-roles.md#architecture) for current flows. The sections below record the earlier anonymous Phase 1 build and do not describe how to configure the current checkout.

## Phase 1 lab record

- **Screens and navigation.** The app includes Welcome, Login, Sign-up, Home, Search, Café Menu, Item Details, Cart, Checkout, Order Confirmation, Order Status, My Orders, and Profile. The [README](README.md#screens) includes the original sketch comparisons and responsive layout evidence.
- **Café catalog.** Home and Search use one Riverpod stream. In Firebase mode, the repository reads and writes Cloud Firestore at `users/{uid}/cafes/{cafeId}`. Adding, editing, favoriting, deleting, and undoing use the same repository. Home shows loading, empty, and retryable error states. A rejected save leaves the form and its values open.
- **Ordering and profile demo.** The app can customize an item, update a cart, select pickup and a payment option, place a sample order, and edit the demo profile. Food menus use bundled sample data. Cart, orders, and profile changes remain in memory.
- **Catalogue access.** The app restores or creates an anonymous Firebase session for the current lab. Customer email forms are still prototypes.

## Historical Phase 1 Setup

Use Flutter 3.50.1 with Dart 3.14.0, or a compatible Flutter/Dart SDK, and Google Chrome for local testing.

Run from the repository root in Bash. Run `flutter pub get` on a new checkout or when dependencies change.

For the current checkout, use `flutter run -d chrome --dart-define-from-file=.env` instead.

Select **Get started → Open cloud catalog** and use **Add café** to create a record for the current Firebase user.

## Manual Firebase setup for the team

### 1. Create the project and enable Firebase services

1. Open the [Firebase console](https://console.firebase.google.com/) with your own Google account. Create or choose your team's project and copy the **project ID** from Project settings. Keep the project on the **Spark** plan for the lab.
2. Open **Authentication → Get started → Sign-in method → Anonymous**, enable it, and save. The app restores the same anonymous account when its authentication data is still present. [Firebase anonymous sign-in guide](https://firebase.google.com/docs/auth/flutter/anonymous-auth)
3. Open **Firestore Database → Create database** and create the default **Standard** database. Choose the location with your team and start in **Production mode**. [Firestore setup guide](https://firebase.google.com/docs/firestore/quickstart#create)

### 2. Install the CLIs and generate the app configuration

Use the [Firebase CLI instructions](https://firebase.google.com/docs/cli#install_the_firebase_cli). On Windows, either use the standalone Firebase CLI or install a current Node.js LTS release and use npm.

```bash
npm install -g firebase-tools
firebase login
firebase projects:list
dart pub global activate flutterfire_cli
```

The old build generated options using FlutterFire. The current checkout reads its Web settings from `.env`; do not overwrite [the current options loader](lib/firebase_options.dart) with generated output.

### 3. Publish the café security rules

In **Firestore Database → Rules**, paste the entire [firestore.rules](firestore.rules) file and select **Publish**. Use the team's lab project when replacing a ruleset. The rules restrict café reads and writes to the signed-in UID and validate the café document fields. [Firebase security rules guide](https://firebase.google.com/docs/firestore/security/get-started)

The equivalent CLI command uses the rules file declared in [firebase.json](firebase.json). Set `PROJECT_ID` as above if you opened a new terminal or skipped configuration. Publish once for the chosen Firebase project and again when the rules change. Firestore uses the published rules automatically when you run the app.

```bash
firebase deploy --only firestore:rules --project "$PROJECT_ID"
```

Keep any service-account JSON, passwords, tokens, keystores, and other service keys out of Git. This lab uses client configuration and Firebase Authentication. It does not require a service account or Firebase Storage.

### 4. Run the cloud catalog

For persistence checks, run the local server with a fixed hostname and port, then open the same URL in your normal Chrome profile after each restart.

Firestore is the default catalogue in Chrome and in the IDE.

Use the [current browser command](docs/phases/01-02-live-verification.md#2-run-locally) to run this checkout.

Open `http://localhost:7357` in Chrome and select **Get started → Open cloud catalog**. On first use, the app signs in anonymously and a new user will see an empty catalog.

### 5. Verify the cloud checkpoints

| Checkpoint | What to do and what to look for |
| --- | --- |
| Read and add | Open the cloud catalog. Add a café with a name and location. Wait for **Saved**, then check that the card appears on Home and a document exists under `users → YOUR_ANONYMOUS_UID → cafes` in Firestore. Find the UID under **Authentication → Users**. |
| Restart | Stop Flutter completely and run the same local server command again. Open the same URL in the same Chrome profile, then confirm the café is still there. Clearing Chrome site data changes the anonymous session. |
| Edit, favorite, search, delete, and undo | Edit the café, favorite it, and filter it in Search. Delete it with confirmation, then tap Undo. Verify the document and its values in Firestore. |
| Offline | Run the Android check in the device phase. Sign in online and let the catalog load, then turn on airplane mode and add a café. After a short wait, the current lab app should return to Home and show **Waiting to sync with Firebase**. Reconnect and verify the document in Firestore. [Firestore offline behavior](https://firebase.google.com/docs/firestore/manage-data/enable-offline) |
| Read error and retry | On a fresh development checkout, run cloud mode before generating the Firebase options. Home displays a setup error and Retry. With a configured lab project, the Rules Playground can also verify that another UID is denied access. |
| Write error | In a disposable lab project, temporarily change the create/update rule to `allow create, update: if false;` and publish it. Leave owner reads enabled. Try to save a café, check that **Could not save** appears and the form keeps its values, then republish the checked-in rules. |
| Submission evidence | Capture the cloud Home list, the matching document in Firestore, and the café still present after restart. Show these to your instructor for the live checkpoints. |

### Optional sample menu for the cloud catalog

Cloud mode does not seed cafés automatically. For a cloud ordering walkthrough, first add a café through the app so you can find the collection for your UID. In that same Firestore collection, add this sample document with ID `MH`. Its ID connects it to the existing Majeed Huts sample menu.

| Field | Firestore type | Example value |
| --- | --- | --- |
| `name` | string | Majeed Huts |
| `location` | string | Near the basketball ground |
| `open` | boolean | true |
| `minutes` | number (integer) | 15 |
| `favorite` | boolean | false |
| `createdAt` | timestamp | Current date and time |

The Add and Edit café forms both include an **Open for pickup** switch. New cafés start closed unless opened on the form. Publishing items in the menu is a separate step. The app does not create sample records in your project.

## Requirements covered

| Lab requirement | Implementation or team verification |
| --- | --- |
| Pick one data path | Firestore for cafés. Widget tests inject an in-memory repository. |
| Use a repository and string IDs | [Contract](lib/data/cafe_repository.dart), [Firestore implementation](lib/data/firestore_cafe_repository.dart), and [Riverpod providers](lib/data/cafe_catalog.dart). |
| Read and add through the data source | Home listens for updates and the café form saves through the repository. Verify in the team's project and after restarting. |
| Toggle, delete, edit, and search | Café actions and filtering work through the same live catalog. |
| Loading, empty, error, and write feedback | Home states and save failure are covered by [widget tests](test/cafe_data_test.dart). [Error capture](docs/data/home-firebase-error.png). |
| Data Map and setup notes | [README Data section](README.md#data) and this guide. |
| Commit checkpoints | The Git history records repository setup, screen wiring, and the final `lab-data` checkpoint. |
| Live setup and evidence | Live add, restart persistence, availability edit, and delete were checked in Chrome. [Restart evidence](docs/data/home-firebase-live.png). |

## Remaining Work After Phase 1

Phase 2 added permanent accounts, profile persistence, and the shared catalogue. The roadmap schedules live menus, cart, checkout, order status, notifications and QR scanning separately.


$config = Get-Content .\firebase.json -Raw | ConvertFrom-Json
$config.emulators.ui.enabled = $true
$config | ConvertTo-Json -Depth 20 | Set-Content .\firebase.manual.json -Encoding ascii

firebase.cmd emulators:start --only auth,firestore --project demo-campus-bites --config firebase.manual.json



Set-Location .\server
dart pub get --enforce-lockfile
$env:FIREBASE_PROJECT_ID = 'demo-campus-bites'
$env:FIREBASE_AUTH_EMULATOR_HOST = '127.0.0.1:9099'
$env:FIRESTORE_EMULATOR_HOST = '127.0.0.1:8081'
$env:PORT = '8080'
dart run bin/server.dart


flutter pub get --enforce-lockfile
flutter run -d web-server --web-hostname=localhost --web-port=7358 `
  --dart-define=USE_FIREBASE_EMULATORS=true `
  --dart-define=FIREBASE_PROJECT_ID=demo-campus-bites `
  --dart-define=FIREBASE_WEB_API_KEY=demo-key `
  --dart-define=FIREBASE_WEB_APP_ID=1:123456789:web:campus `
  --dart-define=FIREBASE_MESSAGING_SENDER_ID=123456789 `
  --dart-define=API_BASE_URL=http://127.0.0.1:8080