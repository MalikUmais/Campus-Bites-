# Phase 1 · Firebase café catalogue

Use the connected Firebase project to persist the private catalogue for the Connect Your Data lab. Chrome is the development target. A live Chrome run verified a server-acknowledged café write, persistence after Flutter and Chrome restarted, an availability edit, and deletion of the verification record. [Home after restart](../data/home-firebase-live.png)

## Features

Home and Search consume one Riverpod stream. Add, edit, open or close for pickup, favorite, delete, and undo operate on the same café IDs. The catalogue distinguishes loading, empty, failure with Retry, and a write waiting for acknowledgement.

## Implementation

1. Route the production catalogue provider directly to `FirestoreCafeRepository.connect()`. Keep in-memory substitution inside tests. The normal Chrome and IDE launch should reach the connected list.
2. Restore the signed-in Firebase user or sign in anonymously for this lab. Read and write `users/{uid}/cafes/{cafeId}` using the existing repository and owner-scoped rules. Preserve the current schema, including `createdAt`, so existing documents continue to sort correctly.
3. Keep drafts open after rejected saves. Retry a failed read and restore the same document ID on Undo. A fresh user with no documents sees the Add café prompt.
4. Update the Data Map and setup instructions. Keep the remaining menu, profile, and ordering prototypes labeled until their respective phases.

## Run the Current Checkout

The original private catalogue is historical. Use the [combined live walkthrough](01-02-live-verification.md) to verify the same catalogue actions on the shared Phase 2 catalogue. Private records are not auto-published.

## Acceptance and evidence

Run `flutter test` for the widget workflow, error, pending write, and layout cases. For new live evidence, follow the combined walkthrough. Record Home and the matching Firestore document without exposing account details. Local tests and a successful connection alone do not establish live restart persistence.

[Implementation roadmap](../../IMPLEMENTATION_PLAN.md)
