# Phases 1 and 2: Live Firebase verification

Localhost serves Flutter only. Authentication, verification emails, rules and data use the selected Firebase project. Nothing is seeded automatically.

## 1. Firebase console setup

1. Open the team project in [Firebase Console](https://console.firebase.google.com/). Check that the default Firestore database exists and **Authentication > Sign-in method > Email/Password** is enabled. Check **Authentication > Settings > Authorized domains** for `localhost` if it is not already listed. Check the verification and password reset templates under **Authentication > Templates**.
2. In an existing checkout the ignored `.env` may already be populated. For a fresh clone, use the fields in [the env template](../../.env.example) and copy the client values from **Project settings > Your apps**. The Web fields are enough to run in Chrome. Android also needs its ignored native Firebase JSON downloaded from the same project to `android/app/`. Do not regenerate the Dart config file. Never put an admin password, service account, or server key in Flutter's build inputs.
3. In **Authentication > Users**, add the one super-admin account with an inbox you control and a unique password. Copy its UID. In **Firestore Database > Data**, create collection `system`, document ID `access`, field `superAdminUid` of type **string**, with that UID as the value. Only a trusted Firebase project administrator changes this document. Existing `roles/{uid}` docs with `role: admin` no longer grant privileges; remove old admin records after confirming the new account works. Keep existing operator records if they are still needed.
4. Publish the entire checked-in [Firestore rules file](../../firestore.rules) in **Firestore Database > Rules**. Review the diff and confirm the project ID first. Alternatively run `firebase deploy --only firestore:rules --project YOUR_PROJECT_ID` after authenticating the CLI. This replaces live rules; coordinate with the team. The app does not publish rules.

## 2. Run locally

```powershell
flutter pub get
flutter run -d web-server --web-hostname=localhost --web-port=7358 --dart-define-from-file=.env
```

Open [localhost:7358](http://localhost:7358/) in Chrome. Use different Chrome profiles for the super admin, operator, and two customers, or sign out between them. Inspect Firebase on the same project referenced by `.env`. Keep the same URL and browser profile when testing session restore.

| Account | How to create it | Sign-in entry |
| --- | --- | --- |
| Super admin | Firebase Console; put the account UID in `system/access` | Super admin login |
| Hut operator | Create the email/password account in Firebase Console; assign its UID in the app | Hut staff login |
| Customer A and B | Create customer account in the app, using different inboxes or aliases you control | Customer login |

Each account must verify its email. For console-created users, sign in, choose **Resend verification email**, open the email link, then choose **I verified my email**. For customers the app sends the first email at signup. No fixed emails or passwords are supplied.

## 3. Enter these records in localhost

As super admin, use **Add café**, set the switches as shown, and save each café. These are manual test records, not production data. Use a disposable Firebase project configured in `.env` or clearly named test records approved by the team.

| Café name | Campus location | Open for pickup | Published to customers |
| --- | --- | --- | --- |
| QA Garden Hut | East courtyard | On | On |
| QA Library Kiosk | Ground floor, main library | Off | On |
| QA Staff Draft | West gate | Off | Off |

The app creates `huts/{hutId}` with `name`, `location`, `open`, `published`, `minutes` (integer, initially `0`), and `createdAt` (timestamp). Copy the operator UID from Firebase Authentication or the operator's Profile. Open **QA Garden Hut > Café actions > Edit café**, enter the UID in **Operator account ID**, and select **Assign operator**. This writes `roles/{operatorUid}` with `role: operator` and `hutId: <Garden Hut ID>`; a UID can be assigned to one hut at a time.

## 4. Verify and capture evidence

| Check | Expected result |
| --- | --- |
| Signed-out entry | Opening `/#/cafes/new` while signed out sends you to the account entry. Staff login pages do not offer signup. A customer using a staff login page still has customer access. |
| Email and session | Without verification, no catalogue is shown. Verify from the inbox, refresh from the app, and confirm Home opens. Test password reset and an incorrect password. Restart Flutter on the same origin and reopen Chrome; the verified session is restored. |
| Phase 1 catalogue workflow | Add, edit, open/close, search by name/location, and verify Firebase fields. Delete a test hut, click Undo, and confirm restoration under the same ID. To test a clean empty state, use a project with no published huts. Use the widget tests for deterministic loading, error, retry, and pending writes. |
| Customer isolation | Customer A sees only the two published huts. Favorite Garden Hut, then check `users/{customerAUid}/favorites/{hutId}`. Customer B must not see A's favorite. A customer direct-linking to `/#/cafes/new` must not get the form. |
| Operator scope | Sign in as operator, open **My assigned hut**, then **Café actions > Change availability**. Toggle Open and confirm the customer sees the change. Library Kiosk must not have edit controls. Remove the assignment as admin and verify the operator loses the control. |
| Profile | Edit the display name and change the notification preference. Confirm the settings after signing out and in. This saves a preference only; push delivery is a later phase. |

Capture Home, a matching hut document, persistence after restart, and the different role views. Redact emails and UIDs in shared screenshots. Remove the test huts, test role assignment, and test accounts when done. Never delete the only production super-admin account as part of QA.