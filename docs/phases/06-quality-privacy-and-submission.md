# Phase 6 · Quality, privacy, and course evidence

Start collecting evidence as each feature lands. Complete this review before the mobile release build.

## Features

In-app account deletion, privacy and deletion-request pages, accessibility checks, meaningful CI coverage, and an installable-build README.

## Implementation

1. Require recent sign-in for deletion. Remove account-owned profile, favorites, cart, orders and notification registrations under the documented retention policy. Make interrupted cleanup retryable and finish by signing out.
2. Verify Material 3 contrast, keyboard and screen-reader labels, text scaling, touch targets, empty/error states and layouts at 360, 600 and 1000 logical pixels. Add the team's own app icon and splash screen.
3. Configure GitHub Actions for analysis and tests. Measure line coverage from `coverage/lcov.info`, enforce the 60% threshold and show the green build badge.
4. Update the public README with the stack, Riverpod justification, setup, screenshots, GIF, Event Map, Data Map, privacy/deletion links, and internal test link once available. Check Git history for credentials. Rehearse the order loop and team code walkthrough.

## Bash commands

```bash
flutter analyze
flutter test --coverage
```

## Acceptance and evidence

Use a new account to complete the flow, request deletion, and check cleanup and subsequent access. Verify both public policy links, CI status and measured coverage. Match screenshot evidence to the three labs and current screens.

[Implementation roadmap](../../IMPLEMENTATION_PLAN.md)
