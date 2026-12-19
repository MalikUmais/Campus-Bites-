# Campus Bites manual release guide

Use this guide for actions that require access to the team's Firebase, Google Cloud, GitHub, Apple, or Play Console accounts, or a physical device. Run the PowerShell commands from the repository root unless a step gives a different directory. Use a separate Firebase project for destructive test cases.

## 1. Set up Firebase and the pilot accounts

1. In Firebase Console, open the project you want to release. Copy its **Project ID** from **Project settings** and enable **Authentication → Sign-in method → Email/Password**. Create the default Cloud Firestore database if it does not exist.
2. Copy `.env.example` to `.env` if you need a fresh local configuration. Under **Project settings → Your apps**, register a Web app and copy its API key, app ID, sender ID, auth domain, project ID and storage bucket to the matching variables. Keep the team's existing values if the checkout is already configured.
3. In **Authentication → Settings → Authorized domains**, add `localhost` for local browser testing if it is missing. Add any custom web host you plan to use.
4. Register the super admin's email in Authentication and copy the UID from **Firebase Console → Authentication → Users**. In **Firestore → Data**, create document `system/access` with one string field, `superAdminUid`, and paste that UID. If the document already exists, confirm it identifies the intended admin.
5. Publish the rules and indexes to the intended project. Wait for both composite indexes to become enabled under **Firestore → Indexes** before testing the orders screens. [Firebase CLI](https://firebase.google.com/docs/cli) · [Firestore security rules](https://firebase.google.com/docs/firestore/security/get-started)

```powershell
winget install Google.CloudSDK
npm.cmd install -g firebase-tools
firebase.cmd login
firebase.cmd projects:list
$project = 'YOUR_FIREBASE_PROJECT_ID'
firebase.cmd deploy --only firestore:rules,firestore:indexes --project $project
```

## 2. Deploy the HTTPS API and maintenance job

Enable billing on the Google Cloud project linked to Firebase. This guide uses Cloud Run with zero minimum instances. Cloud Run offers a free usage allowance. Artifact Registry, builds, Scheduler, Firestore, and traffic can incur charges. Check your usage and the linked pricing pages before deployment. [Cloud Run pricing](https://cloud.google.com/run/pricing) · [Cloud Run source and image deployment](https://docs.cloud.google.com/run/docs/deploying-source-code)

1. Open a new terminal if you installed the Google Cloud CLI in Step 1. Choose the project and a region approved by your team. Set `$webKey` to the Firebase Web API key from the same project. If you use a separate restricted server key, allow the Identity Toolkit API and the server's request origin.
2. Run the commands below once. The runtime service account uses Google application-default credentials in Cloud Run. Grant its project roles to the service account and keep the Flutter app configured with Firebase client settings.

```powershell
gcloud auth login
$project = 'YOUR_FIREBASE_PROJECT_ID'
$region = 'us-central1'
$webKey = 'YOUR_FIREBASE_WEB_API_KEY'
$runtimeAccount = "campus-bites-runtime@$project.iam.gserviceaccount.com"
$schedulerAccount = "campus-bites-scheduler@$project.iam.gserviceaccount.com"
$image = "${region}-docker.pkg.dev/$project/campus-bites/api:v1"
$origins = "http://localhost:7358,https://$project.web.app,https://$project.firebaseapp.com"
gcloud services enable run.googleapis.com cloudbuild.googleapis.com artifactregistry.googleapis.com cloudscheduler.googleapis.com firestore.googleapis.com identitytoolkit.googleapis.com fcm.googleapis.com --project $project
gcloud iam service-accounts create campus-bites-runtime --project $project
gcloud iam service-accounts create campus-bites-scheduler --project $project
foreach ($role in 'roles/datastore.user','roles/firebaseauth.admin','roles/firebasecloudmessaging.admin') {
  gcloud projects add-iam-policy-binding $project "--member=serviceAccount:$runtimeAccount" "--role=$role"
}
gcloud artifacts repositories create campus-bites --repository-format=docker --location=$region --project $project
gcloud builds submit server "--tag=$image" --region=$region --project $project
gcloud run deploy campus-bites-api "--image=$image" --region=$region --project $project "--service-account=$runtimeAccount" --allow-unauthenticated --min-instances=0 --max-instances=3 "--set-env-vars=^|^FIREBASE_PROJECT_ID=$project|FIREBASE_API_KEY=$webKey|CORS_ORIGINS=$origins"
$api = gcloud run services describe campus-bites-api --region=$region --project $project --format='value(status.url)'
Invoke-RestMethod "$api/healthz"
```

The Cloud Run service accepts public HTTPS connections so the app can call it with a Firebase ID token. Checkout, staff actions, device registration, and account deletion verify that token and check authorization in the service. If your organization blocks public Cloud Run endpoints, ask its project administrator to configure approved public ingress. Add any custom browser origin to `CORS_ORIGINS` before testing that host.

If the image build fails on permissions, run `gcloud builds get-default-service-account --region=$region --project $project` to identify the build account. Have the project owner grant that identity Artifact Registry Writer on the `campus-bites` repository and any Cloud Build or log permissions identified by the build error. Then rerun `gcloud builds submit`. [Cloud Build default account permissions](https://docs.cloud.google.com/build/docs/securing-builds/configure-access-for-cloud-build-service-account)

3. Deploy the scheduled job with the same image. The job retries delivery of pending Ready alerts, completes interrupted deletions, and purges expired deletion markers. Run it once before creating the schedule. [Cloud Run jobs](https://docs.cloud.google.com/run/docs/create-jobs) · [Cloud Scheduler HTTP authentication](https://docs.cloud.google.com/scheduler/docs/http-target-auth)

```powershell
gcloud run jobs deploy campus-bites-maintenance "--image=$image" --region=$region --project $project "--service-account=$runtimeAccount" --args=--maintenance "--set-env-vars=FIREBASE_PROJECT_ID=$project,FIREBASE_API_KEY=$webKey"
gcloud run jobs execute campus-bites-maintenance --wait --region=$region --project $project
gcloud run jobs add-iam-policy-binding campus-bites-maintenance --region=$region --project $project "--member=serviceAccount:$schedulerAccount" --role=roles/run.invoker
$jobUrl = "https://run.googleapis.com/v2/projects/$project/locations/$region/jobs/campus-bites-maintenance:run"
gcloud scheduler jobs create http campus-bites-maintenance --location=$region --project $project --schedule='*/15 * * * *' --time-zone=Etc/UTC "--uri=$jobUrl" --http-method=POST "--oauth-service-account-email=$schedulerAccount" --oauth-token-scope=https://www.googleapis.com/auth/cloud-platform
```

4. Edit `.env` and set `API_BASE_URL` to the HTTPS URL saved in `$api`. After each code release build, push a new image tag and redeploy both the API service and the job to that image. If an IAM error occurs when creating or deploying resources, have the project owner grant your deployer the required Cloud Run, build, and service-account permissions. The runtime account above is for the deployed code.

## 3. Verify Chrome and publish the public pages

1. Run the app and keep the hostname and port consistent so Chrome reopens the same cache. For emulator-only development see the [README](README.md#local-emulator-development).

```powershell
flutter pub get --enforce-lockfile
flutter run -d chrome --web-hostname=localhost --web-port=7358 --dart-define-from-file=.env
```

2. Sign in using **Super admin login** and complete email verification. Register and verify two test customers and two test hut operators using separate email addresses. As admin, create and publish two cafés with named pickup locations and preparation times. On each café open **Café actions → Edit café**, enter the operator’s verified email, and choose **Assign operator**. The super admin can also enter the UID from Firebase Console under **Authentication → Users**. Open **Manage menu**, enter the pilot's items, portions, and prices in PKR, and turn on **Published** and **Available** for sale items. Keep one draft item to verify publication in the test project.
3. Open separate Chrome profiles for the customer and operator. As admin, publish a menu edit and check the item appears after reopening or refreshing the menu. As customer, search for the item, add a portion with notes, reload and check the cart, then place a **Pay at pickup** order.
4. In **Hut orders**, open the ticket, check the quantity, notes and pickup time, then mark it Preparing and Ready. Close the hut while an order is in progress. Verify the ticket stays available and new checkout is declined. Verify the other hut's operator and the second customer cannot open the first customer's order.
5. As staff on a Ready order, choose **Show pickup QR**. On the customer's Order status screen, choose **Enter pickup code** when the camera is unavailable. Verify an incorrect code is declined, the displayed code succeeds, and the customer's timeline shows Collected. Use another Ready order to check that a five-minute-old code is declined and staff can retrieve a fresh one. Repeat a checkout after interrupting the connection and verify just one order appears.
6. Open a menu with the API online, then block requests to the API in Chrome DevTools. Reopen the same menu and check for the cached label. Restore network access and retry. Use a separate browser profile to test an empty cache.
7. In your test project, sign in with a throwaway customer that has favorites, an order, and a cart. Open **Profile → Delete account**, enter the current password and confirm. Check that the account is removed from Authentication and its orders, favorites, settings and registration records disappear from Firestore. Its temporary deletion marker remains until scheduled cleanup.
8. Build and publish the web release. Review both pages in a signed-out browser and confirm that the deletion page links to the working app. Enter the published privacy and deletion URLs in your store listing. [Firebase Hosting](https://firebase.google.com/docs/hosting) · [Google Play account deletion](https://support.google.com/googleplay/android-developer/answer/13327111)

```powershell
flutter build web --release --dart-define-from-file=.env
firebase.cmd deploy --only hosting --project $project
```

The default URLs are `https://YOUR_FIREBASE_PROJECT_ID.web.app/privacy.html` and `https://YOUR_FIREBASE_PROJECT_ID.web.app/delete-account.html`.

## 4. Android verification and internal release

1. Set up the Android toolchain. This checkout's `android/local.properties` currently has `sdk.dir` pointing to the root of the C drive. Install Android Studio if needed. Open **Tools → SDK Manager**, copy **Android SDK Location**, install **Android API 36**, **Android SDK Build-Tools**, **Android SDK Command-line Tools**, and **Android SDK Platform-Tools**. Use **Show Package Details → NDK (Side by side)** to install `28.2.13676358`. Run the commands below with the SDK location shown in Studio, review the SDK licenses, then confirm `flutter doctor -v` reports a working Android toolchain. If `android/local.properties` still points to the drive root, replace its `sdk.dir` value with the SDK location using forward slashes. [Flutter Android setup](https://docs.flutter.dev/platform-integration/android/setup) · [Android NDK setup](https://developer.android.com/studio/projects/install-ndk)

```powershell
$androidSdk = "$env:LOCALAPPDATA/Android/Sdk"
flutter config --android-sdk "$androidSdk"
flutter doctor --android-licenses
flutter doctor -v
```

2. In **Firebase → Project settings → Your apps**, register Android with application ID `com.campusbites.campus_bites`. Download `google-services.json` to `android/app/google-services.json`. Set `FIREBASE_ANDROID_APP_ID` and `FIREBASE_ANDROID_API_KEY` in `.env`. Use the hosted HTTPS API URL. To check compilation before connecting the phone, run `flutter build apk --debug --dart-define-from-file=.env`.
3. Enable Developer options and USB debugging on a phone with Google Play services. Connect it, acknowledge the debugging prompt, and use the ID shown by `flutter devices`.

```powershell
flutter devices
flutter run -d YOUR_ANDROID_DEVICE_ID --dart-define-from-file=.env
```

4. Sign in, load a menu and add an item. Enable airplane mode and fully restart the app. Verify the cached menu and persisted cart open. Reconnect, check out, and opt in to **Ready notifications** when prompted. Background the app and mark the order Ready in the operator browser. Tap Android's notification and confirm it opens that order. Scan the staff QR using the device camera. Repeat with a throwaway order after denying camera permission and verify the code fallback. For alert denial, turn off the app's notification permission in Android Settings and check that the timeline still updates in the app.
5. Use the team's existing upload key if this Play listing has one. To create a key for a new listing, use the command below and keep the keystore and its password in the team's secure storage. Create `android/key.properties` with the actual values. Forward slashes work in the Windows path.

```powershell
keytool -genkeypair -v -keystore "$env:USERPROFILE/campus-bites-upload.jks" -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

```properties
storeFile=C:/Users/YOUR_WINDOWS_USER/campus-bites-upload.jks
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=upload
```

6. Increase the build number in `pubspec.yaml` if this version code was previously uploaded. Build the signed bundle and verify the signer with `jarsigner`. Confirm it says the bundle was verified and lists your upload certificate.

```powershell
flutter build appbundle --release --dart-define-from-file=.env
jarsigner -verify -verbose -certs build/app/outputs/bundle/release/app-release.aab
```

7. In Play Console, finish setup for **Campus Bites**, enroll in Play App Signing, and open **Testing → Internal testing**. Create a release, upload the signed AAB, add your testers by email, review and roll it out. Copy the opt-in link. Ask one teammate to install it from Play and repeat sign-in, checkout, background notification, and QR pickup. Keep the build and Play Console evidence with the team and add the opt-in link to the README when it is available. [Flutter Android release](https://docs.flutter.dev/deployment/android) · [Play internal testing](https://support.google.com/googleplay/android-developer/answer/9845334)

## 5. iOS verification and submission evidence

1. On a Mac with Xcode, register an iOS Firebase app with bundle ID `com.campusbites.campusBites`. Download `GoogleService-Info.plist`. In `ios/Runner.xcworkspace`, add it to the Runner target under `ios/Runner` with target membership checked. Set `FIREBASE_IOS_APP_ID`, `FIREBASE_IOS_API_KEY`, and `FIREBASE_IOS_BUNDLE_ID` in the Mac's local `.env`.
2. Run `flutter pub get --enforce-lockfile`, then `flutter build ios --simulator --dart-define-from-file=.env`. Launch the shared app in a simulator and verify sign-in, catalogue, and Order status. For push on a physical iPhone, select the Apple signing team, enable Push Notifications and the **Background fetch** and **Remote notifications** modes, and upload the team's APNs key in **Firebase → Project settings → Cloud Messaging**. Repeat the Android functional checks on the iPhone. TestFlight is optional. [Flutter iOS release](https://docs.flutter.dev/deployment/ios) · [Firebase Messaging on Flutter](https://firebase.google.com/docs/cloud-messaging/flutter/get-started)
3. Push the repository changes so the **Verify** GitHub Actions workflow runs on the team's repository. Confirm its analysis, tests, coverage, and emulator test results. In Chrome, check keyboard navigation, visible focus, labels, and zoom at 360, 600, and 1000 logical pixels. Check the OS text size setting and permission denial on a phone. Take screenshots of the confirmed live browser and device flow, without account IDs, emails, or real pickup codes.
4. Update the public README with the project's published privacy and deletion URLs, the internal testing link, and the latest screenshots or demo GIF. Preserve the existing lab evidence and rehearse the order loop before submission.
