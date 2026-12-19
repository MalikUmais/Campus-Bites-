# Phase 2 · Customer accounts and café staff

Start after the private catalogue works. Use Firebase Email/Password for permanent accounts and distinguish personal lab records from the shared customer catalogue.

## Features

Sign-up, verification, password reset, restored login, sign-out, profile editing, central admin catalogue management and per-hut operator assignments, and per-user favorites.

## Implementation

1. Accept any valid email domain. Enable Email/Password and implement an auth repository backed by Firebase Auth. Link eligible anonymous accounts on registration so their UID and private records survive. Handle an existing email account without copying another user's records.
2. Replace demo profile state with the authenticated profile. Put contracts in `domain`, Firebase implementations in `data`, and Riverpod providers between those repositories and screens.
3. Redirect protected GoRouter routes on sign-in and sign-out, including direct links and account switches. Clear account-specific state on sign-out.
4. Give central admins control over hut and menu publishing. Allow operators to change open/closed status on assigned huts. Keep role grants out of self-service signup. Add staff assignment by UID and café ID via trusted administration. Publish café identity, hours, pickup point, and open status in a shared collection. Limit customers to published records and their own favorites. Update rules and tests together.

## Bash commands

```bash
flutter analyze
flutter test
```

## Acceptance and evidence

Use two customer accounts and a staff account. Confirm that profile and favorites survive restart, a direct link prompts for login, and operators can update availability only for an assigned café. Verify denied access through emulator rules tests. Record the customer and staff flows.

[Implementation roadmap](../../IMPLEMENTATION_PLAN.md)
