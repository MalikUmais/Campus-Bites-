# Phase 3 · Menu REST API and offline cache

Start with a published café and an authorized central admin account. Our team builds the API and supplies the menu records.

## Features

Central admin menu editing and publishing, REST-backed search and item details, Freezed decoding, Drift cache, and visible offline state.

## Implementation

1. Store stable item IDs, category, portion prices in integer minor units, availability, publication state, and menu version in Firestore. Central admins enter the pilot café's actual menu.
2. Implement a Dart HTTP service with `GET /v1/cafes/{cafeId}/menu`. Serve only published records. Set CORS for the local Chrome origin and keep credentials on the server. Check a free host's quotas, access terms, and cold start before deploying.
3. Parse the response with Freezed and JSON serialization in the menu repository. Home search, Menu, and Item Details must resolve the same café and item IDs. Replace bundled menus and manual state previews.
4. Store successful menu versions and timestamps atomically in Drift. Configure the compatible browser worker and SQLite WASM for Chrome. Preserve the last good menu on timeout or invalid data and show Retry or a labeled cached result.

## Bash commands

```bash
flutter pub add http freezed_annotation json_annotation drift drift_flutter
flutter pub add dev:freezed dev:json_serializable dev:drift_dev dev:build_runner
dart run build_runner build
```

## Acceptance and evidence

Publish a change through central admin tools and observe it in the HTTP response and UI. Test an empty menu, missing item, malformed response, first launch offline, and a previously fetched menu after restart with the API unreachable. The cache must retain its last successful version.

[Implementation roadmap](../../IMPLEMENTATION_PLAN.md)
