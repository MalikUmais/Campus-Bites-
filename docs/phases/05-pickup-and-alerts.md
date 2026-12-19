# Phase 5 · QR pickup and Ready alerts

Depends on real orders with owner, assigned café, and validated status transitions. Develop the workflow in Chrome and test native hardware in Phase 7.

## Features

One-time collection, short-lived QR display, staff-assisted pickup, notification preference, and alerts that open the matching order.

## Implementation

1. On Ready, expose an order-specific, expiring pickup QR to authorized staff. Validate scans server-side against café, owner, state, and expiry. Commit collection exactly once and update the customer's timeline.
2. Keep staff-assisted confirmation available when the camera is unavailable. Record who confirmed pickup.
3. Trigger a targeted FCM send from the trusted service after Ready is committed. Associate device registrations with the user, respect opt-out, deduplicate deliveries, and remove invalid tokens. Keep sender credentials off the client.
4. In Chrome, exercise the staff display, live timeline, validation logic, and deep-link routing. Wire device permissions, scanning, and native notification registration in Phase 7.

## Bash commands

```bash
flutter test
```

## Acceptance and evidence

Verify expiry, wrong order, repeated scan, staff scope, retries, opt-out and routing after login. Capture Chrome status evidence now. A webcam or a UI toggle alone does not demonstrate native camera or background push delivery.

[Implementation roadmap](../../IMPLEMENTATION_PLAN.md)
