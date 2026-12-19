# Phase 1 · Firebase café catalogue

Use the connected Firebase project to persist the private catalogue for the Connect Your Data lab. Chrome is the development target. A live Chrome run verified a server-acknowledged café write, persistence after Flutter and Chrome restarted, an availability edit, and deletion of the verification record. [Home after restart](../data/home-firebase-live.png)

## Features

Home and Search consume one Riverpod stream. Add, edit, open or close for pickup, favorite, delete, and undo operate on the same café IDs. The catalogue distinguishes loading, empty, failure with Retry, and a write waiting for acknowledgement.

## Implementation

1. Route the production catalogue provider directly to `FirestoreCafeRepository.connect()`. Keep in-memory substitution inside tests. The normal Chrome and IDE launch should reach the connected list.
2. Restore the signed-in Firebase user or sign in anonymously for this lab. Read and write `users/{uid}/cafes/{cafeId}` using the existing repository and owner-scoped rules. Preserve the current schema, including `createdAt`, so existing documents continue to sort correctly.
3. Keep drafts open after rejected saves. Retry a failed read and restore the same document ID on Undo. A fresh user with no documents sees the Add café prompt.
4. Update the Data Map and setup instructions. Keep the remaining menu, profile, and ordering prototypes labeled until their respective phases.

## Bash commands

```bash
flutter run -d chrome
```

## Acceptance and evidence

Run `flutter test` for the widget workflow, error, pending write, and layout cases. For live evidence, use `flutter run -d web-server --web-hostname=localhost --web-port=7357` and open that address in a regular Chrome profile. Add a uniquely named café, verify its actual UID/document in Firestore, fully stop and restart Flutter, and check the same café returns. Edit its location, favorite and search for it, then delete and Undo. Record the Home list and matching console document without exposing personal account details. Local tests and a successful connection alone do not establish live restart persistence.

[Implementation roadmap](../../IMPLEMENTATION_PLAN.md)
