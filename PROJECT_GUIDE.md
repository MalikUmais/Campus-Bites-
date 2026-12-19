# Campus Bites Project Guide

Campus Bites is a Flutter capstone prototype for finding university cafés, choosing food, and placing an order for campus pickup.

## What we have built

- **Screens and navigation.** The app includes Welcome, Login, Sign-up, Home, Search, Café Menu, Item Details, Cart, Checkout, Order Confirmation, Order Status, My Orders, and Profile. The [README](README.md#screens) includes the original sketch comparisons and responsive layout evidence.
- **Café catalog.** Home and Search use one Riverpod stream. In Firebase mode, the repository reads and writes Cloud Firestore at `users/{uid}/cafes/{cafeId}`. Adding, editing, favoriting, deleting, and undoing use the same repository. Home shows loading, empty, and retryable error states. A rejected save leaves the form and its values open.
- **Ordering and profile demo.** The app can customize an item, update a cart, select pickup and a payment option, place a sample order, and edit the demo profile. Food menus use bundled sample data. Cart, orders, and profile changes remain in memory.
- **Two ways to run.** The default demo uses sample cafés and needs no Firebase setup. Cloud mode uses the same UI with the team's Firestore project. Firebase uses an anonymous account for this lab. The university email forms remain demo forms.

## Run the demo

Use Flutter 3.50.1 with Dart 3.14.0, or a compatible Flutter/Dart SDK. Install Microsoft Edge for the web preview. For Android, configure the Android SDK and use an Android 7.0 (API 24) or newer device or emulator with Google Play services.

Run from the repository root.

```powershell
flutter --no-version-check pub get
flutter --no-version-check run -d edge
```

Select **Get started → Explore demo**. Open **Majeed Huts** to try ordering, or select **Add café** to try the catalog. Demo additions reset when the app restarts.

## Manual Firebase setup for the team

### 1. Create the project and enable Firebase services

1. Open the [Firebase console](https://console.firebase.google.com/) with your own Google account. Create or choose your team's project and copy the **project ID** from Project settings. Keep the project on the **Spark** plan for the lab.
2. Open **Authentication → Get started → Sign-in method → Anonymous**, enable it, and save. The app restores the same anonymous account when its authentication data is still present. [Firebase anonymous sign-in guide](https://firebase.google.com/docs/auth/flutter/anonymous-auth)
3. Open **Firestore Database → Create database** and create the default **Standard** database. Choose the location with your team and start in **Production mode**. [Firestore setup guide](https://firebase.google.com/docs/firestore/quickstart#create)

### 2. Install the CLIs and generate the app configuration

Use the [Firebase CLI instructions](https://firebase.google.com/docs/cli#install_the_firebase_cli). On Windows, either use the standalone Firebase CLI or install a current Node.js LTS release and use npm.

```powershell
npm install -g firebase-tools
firebase login
firebase projects:list
dart pub global activate flutterfire_cli
```

If PowerShell cannot find `flutterfire`, add `%LOCALAPPDATA%\Pub\Cache\bin` to your user PATH, reopen the terminal, or run `dart pub global run flutterfire_cli:flutterfire configure`.

From the project folder, run this command with your own project ID. Select the platforms you will actually run, such as Android and Web. The Android application ID is `com.campusbites.campus_bites`.

```powershell
flutterfire.bat configure --project=YOUR_FIREBASE_PROJECT_ID
```

Let FlutterFire replace the checked-in stub at `lib/firebase_options.dart`. This generates the client configuration for your selected platforms. The Firebase packages and initialization code are already in the project. If you change projects or add a platform, rerun the configuration and stop and rebuild the app. [FlutterFire setup guide](https://firebase.google.com/docs/flutter/setup)

### 3. Publish the café security rules

In **Firestore Database → Rules**, paste the entire [firestore.rules](firestore.rules) file and select **Publish**. Use the team's lab project when replacing a ruleset. The rules restrict café reads and writes to the signed-in UID and validate the café document fields. [Firebase security rules guide](https://firebase.google.com/docs/firestore/security/get-started)

The equivalent CLI command uses the rules file declared in [firebase.json](firebase.json).

```powershell
firebase deploy --only firestore:rules --project YOUR_FIREBASE_PROJECT_ID
```

Keep any service-account JSON, passwords, tokens, keystores, and other service keys out of Git. This lab uses client configuration and Firebase Authentication. It does not require a service account or Firebase Storage.

### 4. Run the cloud catalog

For browser testing, use a fixed local origin in the same normal browser profile so anonymous sign-in can survive restarts.

```powershell
flutter --no-version-check pub get
flutter --no-version-check run -d web-server --web-port=7357 --dart-define=USE_FIREBASE=true
```

Open [http://localhost:7357](http://localhost:7357) in Edge or Chrome. For Android, start your emulator or connect your phone, then run the following.

```powershell
flutter --no-version-check devices
flutter --no-version-check run -d YOUR_DEVICE_ID --dart-define=USE_FIREBASE=true
```

Select **Get started → Open cloud catalog**. On first use, the app signs in anonymously and a new user will see an empty catalog. To visit the offline demo again, stop the app and run without `--dart-define=USE_FIREBASE=true`.

### 5. Verify the cloud checkpoints

| Checkpoint | What to do and what to look for |
| --- | --- |
| Read and add | Open the cloud catalog. Add a café with a name and location. Wait for **Saved**, then check that the card appears on Home and a document exists under `users → YOUR_ANONYMOUS_UID → cafes` in Firestore. Find the UID under **Authentication → Users**. |
| Restart | Stop Flutter completely and run the same cloud command again on the same Android install, or use the same web origin and browser profile. Open the cloud catalog and confirm the café is still there. Clearing app data, uninstalling, or clearing browser site data changes the anonymous session. |
| Edit, favorite, search, delete, and undo | Edit the café, favorite it, and filter it in Search. Delete it with confirmation, then tap Undo. Verify the document and its values in Firestore. |
| Offline | Use Android, connect once, and let the catalog load. Turn on airplane mode and add a café. After a short wait, the app should return to Home and show **Waiting to sync with Firebase**. Turn airplane mode off and verify the document in Firestore. Complete the first sign-in online. [Firestore offline behavior](https://firebase.google.com/docs/firestore/manage-data/enable-offline) |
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

Cafés created through the app start closed with an empty menu. The app does not create sample records in your project.

## Requirements covered

| Lab requirement | Implementation or team verification |
| --- | --- |
| Pick one data path | Firestore for cafés, with an explicitly selected local demo for development. |
| Use a repository and string IDs | [Contract](lib/data/cafe_repository.dart), [Firestore implementation](lib/data/firestore_cafe_repository.dart), and [Riverpod providers](lib/data/cafe_catalog.dart). |
| Read and add through the data source | Home listens for updates and the café form saves through the repository. Verify in the team's project and after restarting. |
| Toggle, delete, edit, and search | Café actions and filtering work through the same live catalog. |
| Loading, empty, error, and write feedback | Home states and save failure are covered by [widget tests](test/cafe_data_test.dart). [Error capture](docs/data/home-firebase-error.png). |
| Data Map and setup notes | [README Data section](README.md#data) and this guide. |
| Commit checkpoints | The Git history records repository setup, screen wiring, and the final `lab-data` checkpoint. |
| Live setup and evidence | Your team creates the Firebase project, generates the configuration, publishes the rules, and completes the cloud verification above. |

## What remains for later labs

Connect the food menu, cart, checkout orders, order status, and profile to persistent data. Add permanent university accounts, real payments, notifications, and QR scanning in the appropriate labs. The Firestore change in this lab covers the café catalog and its favorites.
