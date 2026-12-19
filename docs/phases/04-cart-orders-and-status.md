# Phase 4 · Cart, checkout, and order tracking

Depends on real accounts, published prices, and the menu repository. Checkout uses Pay at pickup.

## Features

A persistent single-café cart, checkout with pickup selection, confirmation, live status, order history, and a staff queue.

## Implementation

1. Move cart lines out of `DemoSession` into UID-scoped Drift storage. Keep portions, quantities, and customization notes. Confirm before switching cafés.
2. Submit a stable request ID to the authenticated service. Validate item availability, prices, café opening and pickup time. Save item and price snapshots, owner UID, café ID, initial status and timestamps. Return the same order on retry.
3. Clear the cart after server acknowledgement. Keep it on errors or offline checkout. Show changed prices for review. Connect Home, confirmation, status, and My Orders to the user's Firestore orders.
4. Open the operator dashboard with a live queue filtered by assigned hut ID. Each ticket shows item quantities, notes, pickup time, and the next allowed action. Closing the hut blocks new checkout while outstanding tickets remain actionable. Enforce Placed → Preparing → Ready on the service. Reserve Collected for pickup confirmation. Deploy the required Firestore indexes and owner/staff rules after emulator tests.

## Bash commands

```bash
flutter analyze
flutter test
```

## Acceptance and evidence

Use separate customer and staff sessions to place and advance one order. Check refresh, network failure, double submission, empty history, and cross-account access. Change a menu price afterwards and verify the order retains its charged amount.

[Implementation roadmap](../../IMPLEMENTATION_PLAN.md)
