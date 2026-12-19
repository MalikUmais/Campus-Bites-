# Phase 2 · Customer accounts and café staff

Start after the private catalogue works. Use Firebase Email/Password for permanent accounts and distinguish personal lab records from the shared customer catalogue.

## Features

Customer signup, verification, password reset, session restore, sign-out, profile editing, one super admin, per-hut operators, and per-user favorites. Menu publishing, checkout and the kitchen queue are outside Phase 2.

## Implementation

1. Accept any valid email domain. Enable Email/Password and implement an auth repository backed by Firebase Auth. Link eligible anonymous accounts on registration so their UID and private records survive. Handle an existing email account without copying another user's records.
2. Replace demo profile state with the authenticated profile. Put contracts in `domain`, Firebase implementations in `data`, and Riverpod providers between those repositories and screens.
3. Redirect protected GoRouter routes on sign-in and sign-out, including direct links and account switches. Clear account-specific state on sign-out.
4. Give the super admin control over hut records and publishing. Operators can change only the availability of their assigned published hut. Read shared hut identity, campus location, pickup estimate, and availability from Firestore. Do not ship sample records.

## Decisions before implementation

- Anyone can register as a customer. All accounts verify their address before catalogue access. Verification and reset use real inboxes. The staff login links are entry points, not role grants.
- Link a restored anonymous account on sign-up. Signing in to a different existing account uses that account's UID. Preserve the private Phase 1 documents as an archive and never automatically publish them.
- Shared huts live at `huts/{hutId}`. Admins can save drafts, publish, open, close, delete and undo. Customers read published huts. Operators update only the open flag for their assigned published hut. Kitchen order queues come in Phase 4.
- The Firebase project owner chooses one super-admin UID in `system/access.superAdminUid`. No app client can write that document. Only the super admin can assign an operator UID to a hut. Favorites use `users/{uid}/favorites/{hutId}`; profile names live in Firebase Auth.
- Scope app state to the current account. Tests inject local fixtures; the running app talks only to live Firebase.

## Architecture

```mermaid
flowchart TD
	Local[Flutter on localhost] --> Gate[GoRouter account gate]
	Gate <--> Auth[Firebase Auth: email, verification, UID]
	Gate --> Access[Riverpod account access]
	Access --> Repo[Firestore cafe repository]
	Repo --> Rules[Firestore security rules]
	Rules --> Config[system/access: one super admin UID]
	Rules --> Roles[roles: operator UID and hut ID]
	Rules --> Huts[huts: catalogue and availability]
	Rules --> Private[users: favorites and preferences]
	Owner[Firebase project owner] --> Config
	Legacy[Phase 1 private catalogue] -. archived, not auto-published .-> Huts
	Huts -. Phase 3 .-> Menu[Menu API and cache]
	Menu -. Phase 4 .-> Orders[Checkout and operator order queue]
	Orders -. Phase 5 .-> Pickup[QR pickup and alerts]
```

```mermaid
flowchart TD
	Welcome --> Login[Customer, hut staff, or super admin login]
	Welcome --> Signup[Customer signup]
	Login --> Verify{Verified email?}
	Signup --> Verify
	Verify -- No --> Inbox[Verify email and refresh]
	Inbox --> Verify
	Verify -- Yes --> Role{Firebase role for UID}
	Role -- Super admin --> Manage[Draft, publish, edit, delete, undo, assign staff]
	Role -- Assigned operator --> Availability[Open or close assigned published hut]
	Role -- Customer --> Browse[Published cafes, search and private favorites]
```

## Bash commands

```bash
flutter analyze
flutter test
```

[Live Firebase setup, manual data and verification](01-02-live-verification.md)

## Acceptance and evidence

Use two customer accounts, a super admin, and an operator. Follow the live walkthrough after publishing the rules. Record the account entry, role-specific controls, and shared catalogue persistence after restart.

[Implementation roadmap](../../IMPLEMENTATION_PLAN.md)
